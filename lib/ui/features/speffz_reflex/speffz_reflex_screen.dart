import 'dart:math';

import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../../../domain/models/app_settings.dart';
import '../../core/app_dependencies.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/cube_viewer_switcher.dart';
import '../../core/widgets/module_settings_sheets.dart';
import '../../core/widgets/single_piece_widget.dart';
import '../../core/widgets/speffz_keyboard.dart';

enum ReflexMode {
  colorsToLetter('Colors → Letter', 'Kolory → Litera'),
  cubeToLetter('Cube → Letter', 'Kostka → Litera'),
  letterToCube('Letter → Cube', 'Litera → Kostka');

  const ReflexMode(this._labelEn, this._labelPl);
  final String _labelEn;
  final String _labelPl;
  String get labelPl => AppStrings.t(_labelEn, _labelPl);

  static ReflexMode fromName(String name) => ReflexMode.values
      .firstWhere((m) => m.name == name, orElse: () => ReflexMode.colorsToLetter);
}

enum ReflexPieceFilter {
  edges('Edges', 'Krawędzie'),
  corners('Corners', 'Narożniki'),
  mixed('Mixed', 'Mieszane');

  const ReflexPieceFilter(this._labelEn, this._labelPl);
  final String _labelEn;
  final String _labelPl;
  String get labelPl => AppStrings.t(_labelEn, _labelPl);

  static ReflexPieceFilter fromName(String name) => ReflexPieceFilter.values
      .firstWhere((m) => m.name == name, orElse: () => ReflexPieceFilter.edges);
}

enum ReflexSetFilter {
  all('All', 'Wszystkie'),
  hardBD('B & D faces', 'Ściany B i D'),
  adaptive('Adaptive', 'Adaptacyjne');

  const ReflexSetFilter(this._labelEn, this._labelPl);
  final String _labelEn;
  final String _labelPl;
  String get labelPl => AppStrings.t(_labelEn, _labelPl);

  static ReflexSetFilter fromName(String name) => ReflexSetFilter.values
      .firstWhere((m) => m.name == name, orElse: () => ReflexSetFilter.adaptive);
}

class SpeffzReflexScreen extends StatefulWidget {
  const SpeffzReflexScreen({
    super.key,
    required this.deps,
    this.startAdaptive = false,
  });

  final AppDependencies deps;
  final bool startAdaptive;

  @override
  State<SpeffzReflexScreen> createState() => _SpeffzReflexScreenState();
}

class _SpeffzReflexScreenState extends State<SpeffzReflexScreen> {
  final _rng = Random();
  final _solvedCube = CubeState.solved();

  late ReflexMode _mode;
  late ReflexPieceFilter _pieceFilter;
  late ReflexSetFilter _setFilter;
  late CubeViewMode _viewMode;

  late SpeffzSticker _current;
  int _quarterTurns = 0;
  DateTime _questionStart = DateTime.now();

  String? _selectedWrong;
  StickerKey? _wrongKey;
  bool? _lastCorrect;
  String _feedbackPl = '';
  int _sessionAttempts = 0;
  int _sessionCorrect = 0;
  int _sessionTotalMs = 0;

  @override
  void initState() {
    super.initState();
    _syncFromSettings(overrideAdaptive: widget.startAdaptive);
    _nextQuestion();
  }

  void _syncFromSettings({bool overrideAdaptive = false}) {
    final s = widget.deps.settingsRepository.settings;
    _mode = ReflexMode.fromName(s.reflexMode);
    _pieceFilter = ReflexPieceFilter.fromName(s.reflexPieceFilter);
    _setFilter = overrideAdaptive
        ? ReflexSetFilter.adaptive
        : ReflexSetFilter.fromName(s.reflexSetFilter);
    _viewMode = s.preferredViewMode;
  }

  Future<void> _openSettings() async {
    final prevMode = _mode;
    final prevPiece = _pieceFilter;
    final prevSet = _setFilter;
    await ModuleSettingsSheets.showReflexSettings(context, widget.deps);
    if (!mounted) return;
    _syncFromSettings();
    if (_mode != prevMode || _pieceFilter != prevPiece || _setFilter != prevSet) {
      _nextQuestion();
    } else {
      setState(() {});
    }
  }

  List<SpeffzSticker> _candidates() {
    final base = switch (_pieceFilter) {
      ReflexPieceFilter.edges => Speffz.edges,
      ReflexPieceFilter.corners => Speffz.corners,
      ReflexPieceFilter.mixed => [...Speffz.edges, ...Speffz.corners],
    };
    if (_setFilter == ReflexSetFilter.hardBD) {
      return base
          .where((s) => s.face == CubeFace.b || s.face == CubeFace.d)
          .toList();
    }
    return base;
  }

  void _nextQuestion() {
    final list = _candidates();
    SpeffzSticker chosen;
    if (_setFilter == ReflexSetFilter.adaptive) {
      final ids = list.map((s) => s.statsId).toList();
      final pickedId = widget.deps.statsRepository.pickAdaptive(ids, _rng);
      chosen = list.firstWhere((s) => s.statsId == pickedId);
    } else {
      chosen = list[_rng.nextInt(list.length)];
    }
    setState(() {
      _current = chosen;
      _quarterTurns = _rng.nextInt(4);
      _selectedWrong = null;
      _wrongKey = null;
      _lastCorrect = null;
      _feedbackPl = '';
      _questionStart = DateTime.now();
    });
  }

  Future<void> _answerLetter(String letter) async {
    if (_lastCorrect != null) return;
    final elapsed = DateTime.now().difference(_questionStart).inMilliseconds;
    final ok = letter == _current.letter;

    await widget.deps.statsRepository.recordDrill(
      id: _current.statsId,
      isCorrect: ok,
      reactionMs: elapsed,
    );

    if (!mounted) return;
    setState(() {
      _sessionAttempts++;
      _sessionTotalMs += elapsed;
      if (ok) _sessionCorrect++;
      _lastCorrect = ok;
      _selectedWrong = ok ? null : letter;
      _feedbackPl = ok
          ? AppStrings.t(
              'Correct! ${_current.letter} (${_current.pieceName}) · ${(elapsed / 1000).toStringAsFixed(2)} s',
              'Dobrze! ${_current.letter} (${_current.pieceName}) · ${(elapsed / 1000).toStringAsFixed(2)} s',
            )
          : AppStrings.t(
              'Wrong: it is ${_current.letter} (${_current.pieceName}), not $letter. ${_contrastHint()}',
              'Błąd: to ${_current.letter} (${_current.pieceName}), nie $letter. ${_contrastHint()}',
            );
    });

    if (ok) {
      Future.delayed(const Duration(milliseconds: 420), () {
        if (mounted && _lastCorrect == true) _nextQuestion();
      });
    }
  }

  Future<void> _answerStickerTap(StickerKey tappedKey) async {
    if (_lastCorrect != null) return;
    final tapped = Speffz.fromKey(tappedKey);
    if (tapped == null || tapped.type != _current.type) return;
    final elapsed = DateTime.now().difference(_questionStart).inMilliseconds;
    final ok =
        tapped.type == _current.type && tapped.letter == _current.letter;

    await widget.deps.statsRepository.recordDrill(
      id: _current.statsId,
      isCorrect: ok,
      reactionMs: elapsed,
    );

    if (!mounted) return;
    setState(() {
      _sessionAttempts++;
      _sessionTotalMs += elapsed;
      if (ok) _sessionCorrect++;
      _lastCorrect = ok;
      _wrongKey = ok ? null : tappedKey;
      _feedbackPl = ok
          ? AppStrings.t(
              'Hit! ${_current.letter} (${_current.pieceName}) · ${(elapsed / 1000).toStringAsFixed(2)} s',
              'Trafione! ${_current.letter} (${_current.pieceName}) · ${(elapsed / 1000).toStringAsFixed(2)} s',
            )
          : AppStrings.t(
              'Picked ${_pieceAccusative(tapped.type)} ${tapped.letter}, target: ${_current.letter} (${_current.pieceName}).',
              'Wybrano ${_pieceAccusative(tapped.type)} ${tapped.letter}, cel: ${_current.letter} (${_current.pieceName}).',
            );
    });

    if (ok) {
      Future.delayed(const Duration(milliseconds: 520), () {
        if (mounted && _lastCorrect == true) _nextQuestion();
      });
    }
  }

  String _pieceAccusative(PieceType t) => t == PieceType.edge
      ? AppStrings.t('edge', 'krawędź')
      : AppStrings.t('corner', 'narożnik');

  String _contrastHint() {
    if (_current.type == PieceType.edge) {
      final mateL = _current.pieceLetters.firstWhere((l) => l != _current.letter);
      final mate = Speffz.edge(mateL);
      return '${_current.homeColor.code}${mate.homeColor.code}=${_current.letter} (${_current.face.code}), ${mate.homeColor.code}${_current.homeColor.code}=${mate.letter} (${mate.face.code}).';
    }
    return AppStrings.t(
      'Face ${_current.face.code}, piece ${_current.pieceLetters.join('/')}.',
      'Ściana ${_current.face.code}, klocek ${_current.pieceLetters.join('/')}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final avgSec = _sessionAttempts == 0
        ? '—'
        : '${(_sessionTotalMs / _sessionAttempts / 1000).toStringAsFixed(1)}s';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Speffz Reflex', style: TextStyle(fontSize: 18)),
            Text(
              '${_mode.labelPl} · $_sessionCorrect/$_sessionAttempts ($avgSec)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.t('Mode settings', 'Ustawienia trybu'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Column(
            children: [
              // Prompt card fills all available height — zero scrolling needed!
              Expanded(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availH = constraints.maxHeight;
                        final viewerH =
                            (availH - (_mode == ReflexMode.letterToCube ? 110 : 72))
                                .clamp(150.0, 320.0);
                        final pieceSz = (availH - 68).clamp(130.0, 230.0);

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _current.type.singularPl,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: scheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                                if (_current.isBuffer &&
                                    _lastCorrect != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.tertiaryContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      AppStrings.t('BUFFER', 'BUFOR'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                ],
                                if (_mode == ReflexMode.colorsToLetter) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    AppStrings.t(
                                      'Turn ${_quarterTurns * 90}°',
                                      'Obrót ${_quarterTurns * 90}°',
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (_mode == ReflexMode.colorsToLetter) ...[
                              Expanded(
                                child: Center(
                                  child: SinglePieceWidget(
                                    sticker: _current,
                                    quarterTurns: _quarterTurns,
                                    size: pieceSz,
                                  ),
                                ),
                              ),
                              Text(
                                AppStrings.t(
                                  'Main color on front → pick the letter',
                                  'Główny kolor z przodu → wybierz literę',
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                              ),
                            ] else if (_mode == ReflexMode.cubeToLetter) ...[
                              Expanded(
                                child: Center(
                                  child: CubeViewerSwitcher(
                                    cube: _solvedCube,
                                    mode: _viewMode,
                                    onModeChanged: (m) {
                                      setState(() => _viewMode = m);
                                      widget.deps.settingsRepository
                                          .setPreferredViewMode(m);
                                    },
                                    highlightedKey: _current.key,
                                    autoFocusKey: _current.key,
                                    hideLetterInSemantics: true,
                                    dimPieceType:
                                        _current.type == PieceType.edge
                                            ? PieceType.corner
                                            : PieceType.edge,
                                    height: viewerH,
                                  ),
                                ),
                              ),
                            ] else ...[
                              Text(
                                _current.letter,
                                style: Theme.of(context)
                                    .textTheme
                                    .displaySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: scheme.primary,
                                    ),
                              ),
                              Text(
                                AppStrings.t(
                                  'Tap this sticker (${_current.type.singularPl.toLowerCase()}) on the cube',
                                  'Dotknij tę naklejkę (${_current.type.singularPl.toLowerCase()}) na kostce',
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: Center(
                                  child: CubeViewerSwitcher(
                                    cube: _solvedCube,
                                    mode: _viewMode,
                                    onModeChanged: (m) {
                                      setState(() => _viewMode = m);
                                      widget.deps.settingsRepository
                                          .setPreferredViewMode(m);
                                    },
                                    highlightedKey: _lastCorrect == false
                                        ? _current.key
                                        : null,
                                    secondaryHighlightedKeys: _wrongKey == null
                                        ? const {}
                                        : {_wrongKey!},
                                    hideLetterInSemantics: _lastCorrect == null,
                                    dimPieceType:
                                        _current.type == PieceType.edge
                                            ? PieceType.corner
                                            : PieceType.edge,
                                    onStickerTap: _answerStickerTap,
                                    height: viewerH,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (_feedbackPl.isNotEmpty) ...[
                const SizedBox(height: 6),
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: (_lastCorrect == true
                              ? CubePalette.success(brightness)
                              : CubePalette.error(brightness))
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_lastCorrect == true
                                ? CubePalette.success(brightness)
                                : CubePalette.error(brightness))
                            .withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _lastCorrect == true
                              ? Icons.check_circle_rounded
                              : Icons.error_rounded,
                          size: 18,
                          color: _lastCorrect == true
                              ? CubePalette.success(brightness)
                              : CubePalette.error(brightness),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _feedbackPl,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_lastCorrect == false) ...[
                          const SizedBox(width: 6),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 36),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: _nextQuestion,
                            child: Text(AppStrings.t('Next', 'Dalej')),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              if (_mode != ReflexMode.letterToCube) ...[
                const SizedBox(height: 8),
                SpeffzKeyboard(
                  onLetterTap: _answerLetter,
                  highlightedCorrect:
                      _lastCorrect != null ? _current.letter : null,
                  highlightedWrong: _selectedWrong,
                  compact: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
