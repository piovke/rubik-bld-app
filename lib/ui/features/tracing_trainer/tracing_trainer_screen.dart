import 'package:flutter/material.dart';

import '../../../domain/cube/bld_verifier.dart';
import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/scramble_generator.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../../../domain/models/training_stats.dart';
import '../../core/app_dependencies.dart';
import '../../core/widgets/cube_viewer_switcher.dart';
import '../../core/widgets/module_settings_sheets.dart';
import '../../core/widgets/speffz_keyboard.dart';
import '../../core/widgets/verification_result_card.dart';

class TracingTrainerScreen extends StatefulWidget {
  const TracingTrainerScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<TracingTrainerScreen> createState() => _TracingTrainerScreenState();
}

class _TracingTrainerScreenState extends State<TracingTrainerScreen> {
  final _generator = ScrambleGenerator();

  late TracingScope _scope;
  late SpecialCaseFilter _filter;
  late bool _showBudgetCounter;
  late bool _enableVisitedMarkers;
  late bool _showDictHints;

  late GeneratedScramble _current;
  final List<String> _edgeInput = [];
  final List<String> _cornerInput = [];
  bool _hasParity = false;
  PieceType _activeField = PieceType.edge;
  final Set<String> _visitedPieceIds = {};
  MemoVerificationResult? _result;
  DateTime _startTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _syncFromSettings();
    _newScramble();
  }

  void _syncFromSettings() {
    final s = widget.deps.settingsRepository.settings;
    _scope = TracingScope.values.firstWhere(
      (e) => e.name == s.tracingScope,
      orElse: () => TracingScope.edgesOnly,
    );
    _filter = SpecialCaseFilter.values.firstWhere(
      (e) => e.name == s.tracingFilter,
      orElse: () => SpecialCaseFilter.random,
    );
    _showBudgetCounter = s.showBudgetCounterDefault;
    _enableVisitedMarkers = s.tracingFingerMarkers;
    _showDictHints = s.tracingDictHints;
  }

  Future<void> _openSettings() async {
    final prevScope = _scope;
    final prevFilter = _filter;
    await ModuleSettingsSheets.showTracingSettings(context, widget.deps);
    if (!mounted) return;
    _syncFromSettings();
    if (_scope != prevScope || _filter != prevFilter) {
      _newScramble();
    } else {
      setState(() {});
    }
  }

  void _newScramble() {
    final g = _generator.generate(scope: _scope, filter: _filter);
    setState(() {
      _current = g;
      _edgeInput.clear();
      _cornerInput.clear();
      _hasParity = false;
      _visitedPieceIds.clear();
      _result = null;
      _activeField =
          _scope == TracingScope.cornersOnly ? PieceType.corner : PieceType.edge;
      _startTime = DateTime.now();
    });
  }

  static final Set<String> _bufferPieceIds = {
    Speffz.edge(Speffz.edgeBufferLetter).pieceId,
    Speffz.corner(Speffz.cornerBufferLetter).pieceId,
  };

  void _toggleVisited(StickerKey key) {
    if (!_enableVisitedMarkers) return;
    final s = Speffz.fromKey(key);
    if (s == null) return;
    setState(() {
      if (_visitedPieceIds.contains(s.pieceId)) {
        _visitedPieceIds.remove(s.pieceId);
      } else {
        _visitedPieceIds.add(s.pieceId);
      }
    });
  }

  int _visitedCountFor(PieceType type) => _visitedPieceIds
      .where((id) =>
          id.startsWith('${type.name}:') && !_bufferPieceIds.contains(id))
      .length;

  Future<void> _submit() async {
    final elapsedSec =
        DateTime.now().difference(_startTime).inMilliseconds / 1000.0;
    final res = BldVerifier.verifyMemo(
      scrambled: _current.cube,
      edgeLetters: _edgeInput,
      cornerLetters: _cornerInput,
      hasParity: _hasParity,
      scope: _scope,
    );

    await widget.deps.statsRepository.recordSolve(
      SolveRecord(
        module: 'tracing',
        scope: _scope.name,
        isSolved: res.isSolved,
        memoSeconds: elapsedSec,
        timestampIso: DateTime.now().toIso8601String(),
        letterCount: _edgeInput.length + _cornerInput.length,
      ),
    );

    if (!mounted) return;
    setState(() => _result = res);
  }

  String _pairHints(List<String> letters) {
    final parts = <String>[];
    for (var i = 0; i + 1 < letters.length; i += 2) {
      final pair = '${letters[i]}${letters[i + 1]}';
      final w = widget.deps.letterPairRepository.wordFor(pair);
      if (w != null) parts.add('$pair: $w');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeList =
        _activeField == PieceType.edge ? _edgeInput : _cornerInput;
    final disabledBuf = _activeField == PieceType.edge
        ? Speffz.edgeBufferLetters
        : Speffz.cornerBufferLetters;

    final bodyContent = _result != null
        ? ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
            children: [
              VerificationResultCard(
                result: _result!,
                scope: _scope,
                onNext: _newScramble,
              ),
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CubeViewerSwitcher(
                        cube: _current.cube,
                        visitedPieceIds: _enableVisitedMarkers
                            ? _visitedPieceIds
                            : const {},
                        showBufferMarkers: _enableVisitedMarkers,
                        dimPieceType: _scope == TracingScope.cornersOnly
                            ? PieceType.edge
                            : _scope == TracingScope.edgesOnly
                                ? PieceType.corner
                                : null,
                        onStickerTap: _toggleVisited,
                        height: 220,
                      ),
                      const Divider(height: 18),
                      Text(
                        AppStrings.t('Your solution', 'Twoje rozwiązanie'),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                      ),
                      const SizedBox(height: 4),
                      if (_scope != TracingScope.cornersOnly)
                        Text(
                          AppStrings.t(
                            'Edges (${_edgeInput.length}): ${ReferenceMemo.formatPairs(_edgeInput)}',
                            'Krawędzie (${_edgeInput.length}): ${ReferenceMemo.formatPairs(_edgeInput)}',
                          ),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      if (_scope != TracingScope.edgesOnly)
                        Text(
                          AppStrings.t(
                            'Corners (${_cornerInput.length}): ${ReferenceMemo.formatPairs(_cornerInput)}',
                            'Narożniki (${_cornerInput.length}): ${ReferenceMemo.formatPairs(_cornerInput)}',
                          ),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      if (_scope == TracingScope.full) ...[
                        Text(
                          AppStrings.t(
                            'Parity: ${_hasParity ? "YES" : "NO"}',
                            'Parity: ${_hasParity ? "TAK" : "NIE"}',
                          ),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Scramble',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _current.scrambleText,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontFamily: 'monospace',
                                    color: scheme.onSurface,
                                  ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
            child: Column(
              children: [
                // 1) TOP: Edges, Parity, Corners (per user layout)
                if (_scope != TracingScope.cornersOnly)
                  _MemoInputBox(
                    title: AppStrings.t(
                      'Edges (buffer UR)',
                      'Krawędzie (bufor UR)',
                    ),
                    letters: _edgeInput,
                    isActive: _activeField == PieceType.edge,
                    dictHints: _showDictHints ? _pairHints(_edgeInput) : '',
                    onTap: () => setState(() => _activeField = PieceType.edge),
                  ),
                if (_scope == TracingScope.full) ...[
                  const SizedBox(height: 4),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.t(
                              'Parity (both counts odd)',
                              'Parity (obie liczby nieparzyste)',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.82,
                          child: Switch(
                            value: _hasParity,
                            onChanged: (v) => setState(() => _hasParity = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                if (_scope != TracingScope.edgesOnly)
                  _MemoInputBox(
                    title: AppStrings.t(
                      'Corners (buffer LBU)',
                      'Narożniki (bufor LBU)',
                    ),
                    letters: _cornerInput,
                    isActive: _activeField == PieceType.corner,
                    dictHints: _showDictHints ? _pairHints(_cornerInput) : '',
                    onTap: () =>
                        setState(() => _activeField = PieceType.corner),
                  ),
                const SizedBox(height: 6),
                // 2) MIDDLE: Pure 3D cube filling all remaining vertical space
                Expanded(
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: CubeViewerSwitcher(
                                cube: _current.cube,
                                visitedPieceIds: _enableVisitedMarkers
                                    ? _visitedPieceIds
                                    : const {},
                                showBufferMarkers: _enableVisitedMarkers,
                                dimPieceType: _scope == TracingScope.cornersOnly
                                    ? PieceType.edge
                                    : _scope == TracingScope.edgesOnly
                                        ? PieceType.corner
                                        : null,
                                onStickerTap: _toggleVisited,
                                height: 260,
                              ),
                            ),
                          ),
                          if (_scope == TracingScope.full)
                            Padding(
                              padding: const EdgeInsets.only(top: 2, bottom: 2),
                              child: Text(
                                _current.scrambleText,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontFamily: 'monospace',
                                      fontSize: 10.5,
                                      height: 1.2,
                                      color: scheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          if (_showBudgetCounter)
                            Text(
                              _scope == TracingScope.full
                                  ? AppStrings.t(
                                      'Edges: ${_visitedCountFor(PieceType.edge)}/11 · Corners: ${_visitedCountFor(PieceType.corner)}/7',
                                      'Krawędzie: ${_visitedCountFor(PieceType.edge)}/11 · Narożniki: ${_visitedCountFor(PieceType.corner)}/7',
                                    )
                                  : _scope == TracingScope.cornersOnly
                                      ? AppStrings.t(
                                          'Marked corners: ${_visitedCountFor(PieceType.corner)}/7',
                                          'Zaznaczone narożniki: ${_visitedCountFor(PieceType.corner)}/7',
                                        )
                                      : AppStrings.t(
                                          'Marked edges: ${_visitedCountFor(PieceType.edge)}/11',
                                          'Zaznaczone krawędzie: ${_visitedCountFor(PieceType.edge)}/11',
                                        ),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // 3) BOTTOM: Letter keyboard + 3-button row (30% / 30% / 40%)
                SpeffzKeyboard(
                  compact: true,
                  disabledLetters: disabledBuf,
                  onLetterTap: (l) => setState(() {
                    activeList.add(l);
                    _result = null;
                  }),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: () => setState(() {
                          activeList.clear();
                          _result = null;
                        }),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(AppStrings.t('Clear', 'Wyczyść')),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: _submit,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(AppStrings.t('Check', 'Sprawdź')),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 4,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          backgroundColor: scheme.surfaceContainerHigh,
                        ),
                        onPressed: () {
                          if (activeList.isNotEmpty) {
                            setState(() {
                              activeList.removeLast();
                              _result = null;
                            });
                          }
                        },
                        icon: const Icon(Icons.backspace_outlined, size: 17),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(AppStrings.t('Undo', 'Cofnij')),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t('Cycle Tracing', 'Śledzenie Cykli'),
              style: const TextStyle(fontSize: 18),
            ),
            Text(
              _scope.labelPl,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.t('New state', 'Nowy stan'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _newScramble,
          ),
          IconButton(
            tooltip: AppStrings.t('Mode settings', 'Ustawienia trybu'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: SafeArea(child: bodyContent),
    );
  }
}

class _MemoInputBox extends StatelessWidget {
  const _MemoInputBox({
    required this.title,
    required this.letters,
    required this.isActive,
    required this.dictHints,
    required this.onTap,
  });

  final String title;
  final List<String> letters;
  final bool isActive;
  final String dictHints;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final formatted = ReferenceMemo.formatPairs(letters);
    final parityLabel = letters.length.isOdd
        ? AppStrings.t('odd', 'nieparz.')
        : AppStrings.t('even', 'parz.');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive
              ? scheme.primaryContainer.withValues(alpha: 0.45)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.4),
            width: isActive ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isActive
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${letters.length} ($parityLabel)',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            Text(
              formatted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    letterSpacing: 1.1,
                  ),
            ),
            if (dictHints.isNotEmpty)
              Text(
                dictHints,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
          ],
        ),
      ),
    );
  }
}
