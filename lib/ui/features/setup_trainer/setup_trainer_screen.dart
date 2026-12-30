import 'dart:math';

import 'package:flutter/material.dart';

import '../../../domain/cube/bld_verifier.dart';
import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../../../domain/models/app_settings.dart';
import '../../core/app_dependencies.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/cube_viewer_switcher.dart';
import '../../core/widgets/module_settings_sheets.dart';

/// Single-screen Setup Trainer (no Drill Undo tab — removed per user feedback).
/// Moves cleanly fit on 1 phone screen with eager 3D rotation and instant
/// in-place validation feedback when pressing "Sprawdź".
class SetupTrainerScreen extends StatefulWidget {
  const SetupTrainerScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<SetupTrainerScreen> createState() => _SetupTrainerScreenState();
}

class _SetupTrainerScreenState extends State<SetupTrainerScreen> {
  final _rng = Random();
  final _solvedCube = CubeState.solved();

  late PieceType _pieceType;
  late bool _showCubePreview;
  late CubeViewMode _viewMode;
  late SpeffzSticker _target;
  final List<String> _moves = [];
  SetupValidationResult? _setupResult;
  DateTime _startTime = DateTime.now();

  static const _edgeMoveButtons = [
    'L', "L'", 'L2',
    'Lw', "Lw'", 'Lw2',
    'Dw', "Dw'", 'Dw2',
    'D', "D'", 'D2',
  ];

  static const _cornerMoveButtons = [
    'D', "D'", 'D2',
    'F', "F'", 'F2',
    'R', "R'", 'R2',
  ];

  @override
  void initState() {
    super.initState();
    _syncFromSettings();
    _nextSetup();
  }

  void _syncFromSettings() {
    final s = widget.deps.settingsRepository.settings;
    _pieceType =
        s.setupPieceType == 'corner' ? PieceType.corner : PieceType.edge;
    _showCubePreview = s.setupShowCube;
    _viewMode = s.preferredViewMode;
  }

  Future<void> _openSettings() async {
    final prevType = _pieceType;
    await ModuleSettingsSheets.showSetupSettings(context, widget.deps);
    if (!mounted) return;
    _syncFromSettings();
    if (_pieceType != prevType) {
      _nextSetup();
    } else {
      setState(() {});
    }
  }

  void _nextSetup() {
    final candidates = _pieceType == PieceType.edge
        ? Speffz.nonBufferEdges
        : Speffz.nonBufferCorners;
    final ids =
        candidates.map((s) => 'setup_${s.type.name}:${s.letter}').toList();
    final picked = widget.deps.statsRepository.pickAdaptive(ids, _rng);
    final letter = picked.split(':').last;
    setState(() {
      _target = Speffz.byType(_pieceType, letter);
      _moves.clear();
      _setupResult = null;
      _startTime = DateTime.now();
    });
  }

  Future<void> _checkSetup() async {
    final elapsed = DateTime.now().difference(_startTime).inMilliseconds;
    final res = BldVerifier.validateSetup(_target.type, _target.letter, _moves);
    await widget.deps.statsRepository.recordDrill(
      id: 'setup_${_target.type.name}:${_target.letter}',
      isCorrect: res.isValid,
      reactionMs: elapsed,
    );
    if (!mounted) return;
    setState(() => _setupResult = res);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final moveButtons = _pieceType == PieceType.edge
        ? _edgeMoveButtons
        : _cornerMoveButtons;
    final cols = _pieceType == PieceType.edge ? 4 : 3;
    final rows = (moveButtons.length / cols).ceil();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t('Setup Trainer', 'Trener Setupów'),
              style: const TextStyle(fontSize: 18),
            ),
            Text(
              _pieceType == PieceType.edge
                  ? AppStrings.t('Edges · target UL (D)', 'Krawędzie · cel UL (D)')
                  : AppStrings.t('Corners · target DFR (V)', 'Narożniki · cel DFR (V)'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.t('Skip / new letter', 'Pomiń / nowa litera'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _nextSetup,
          ),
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
              // Target + Cube preview
              Expanded(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final viewerH = 290.0;
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${_target.type.singularPl}: ${_target.letter} (${_target.pieceName})',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: scheme.primary,
                                  ),
                            ),
                            Text(
                              _target.type == PieceType.edge
                                  ? AppStrings.t(
                                      'Allowed moves: L, Lw, Dw, D',
                                      'Dozwolone ruchy: L, Lw, Dw, D',
                                    )
                                  : AppStrings.t(
                                      'Allowed moves: D, F, R',
                                      'Dozwolone ruchy: D, F, R',
                                    ),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            if (_showCubePreview) ...[
                              const SizedBox(height: 6),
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
                                    highlightedKey: _target.key,
                                    autoFocusKey: _target.key,
                                    dimPieceType:
                                        _target.type == PieceType.edge
                                            ? PieceType.corner
                                            : PieceType.edge,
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
              const SizedBox(height: 8),
              // Entered moves bar
              Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _moves.isEmpty
                            ? AppStrings.t('(no setup)', '(brak setupu)')
                            : _moves.join(' '),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontFamily: 'monospace',
                            ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: AppStrings.t('Undo move', 'Cofnij ruch'),
                      onPressed: _moves.isEmpty
                          ? null
                          : () => setState(() {
                                _moves.removeLast();
                                _setupResult = null;
                              }),
                      icon: const Icon(Icons.backspace_outlined, size: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Prominent in-place result banner (immediately visible!)
              if (_setupResult != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (_setupResult!.isValid
                            ? CubePalette.success(brightness)
                            : CubePalette.error(brightness))
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (_setupResult!.isValid
                              ? CubePalette.success(brightness)
                              : CubePalette.error(brightness))
                          .withValues(alpha: 0.65),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _setupResult!.isValid
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: _setupResult!.isValid
                                ? CubePalette.success(brightness)
                                : CubePalette.error(brightness),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _setupResult!.messagePl,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.t(
                          'Canonical: ${_setupResult!.canonicalSetup.isEmpty ? "(none)" : _setupResult!.canonicalSetup}  [alg]  ${_setupResult!.canonicalUndo.isEmpty ? "(none)" : _setupResult!.canonicalUndo}',
                          'Wzorzec: ${_setupResult!.canonicalSetup.isEmpty ? "(brak)" : _setupResult!.canonicalSetup}  [alg]  ${_setupResult!.canonicalUndo.isEmpty ? "(brak)" : _setupResult!.canonicalUndo}',
                        ),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              // Compact move keypad
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var r = 0; r < rows; r++) ...[
                    if (r > 0) const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var c = 0; c < cols; c++) ...[
                          if (c > 0) const SizedBox(width: 6),
                          Expanded(
                            child: SizedBox(
                              height: 42,
                              child: FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => setState(() {
                                  _moves.add(moveButtons[r * cols + c]);
                                  _setupResult = null;
                                }),
                                child: Text(
                                  moveButtons[r * cols + c],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              // Primary actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 44),
                      ),
                      onPressed: () => setState(() {
                        _moves.clear();
                        _setupResult = null;
                      }),
                      child: Text(AppStrings.t('Clear', 'Wyczyść')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _setupResult?.isValid == true
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 44),
                            ),
                            onPressed: _nextSetup,
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(AppStrings.t('Next letter', 'Następna litera')),
                          )
                        : FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 44),
                            ),
                            onPressed: _checkSetup,
                            icon: const Icon(Icons.check_rounded),
                            label: Text(
                              _moves.isEmpty
                                  ? AppStrings.t('Check (no setup)', 'Sprawdź (brak setupu)')
                                  : AppStrings.t('Check', 'Sprawdź'),
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
