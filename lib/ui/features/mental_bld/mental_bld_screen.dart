import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/cube/bld_verifier.dart';
import '../../../domain/cube/scramble_generator.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../../../domain/models/app_settings.dart';
import '../../../domain/models/training_stats.dart';
import '../../core/app_dependencies.dart';
import '../../core/widgets/cube_viewer_switcher.dart';
import '../../core/widgets/module_settings_sheets.dart';
import '../../core/widgets/speffz_keyboard.dart';
import '../../core/widgets/verification_result_card.dart';

enum _MentalPhase { inspect, recall, result }

class MentalBldScreen extends StatefulWidget {
  const MentalBldScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<MentalBldScreen> createState() => _MentalBldScreenState();
}

class _MentalBldScreenState extends State<MentalBldScreen> {
  final _generator = ScrambleGenerator();

  TracingScope _scope = TracingScope.full;
  late CubeViewMode _viewMode;
  _MentalPhase _phase = _MentalPhase.inspect;

  late GeneratedScramble _current;
  final List<String> _edgeInput = [];
  final List<String> _cornerInput = [];
  bool _hasParity = false;
  PieceType _activeField = PieceType.edge;
  MemoVerificationResult? _result;

  Timer? _ticker;
  DateTime _phaseStart = DateTime.now();
  double _memoSeconds = 0;
  double _elapsed = 0;

  @override
  void initState() {
    super.initState();
    _syncFromSettings();
    _newAttempt();
  }

  void _syncFromSettings() {
    final s = widget.deps.settingsRepository.settings;
    _scope = TracingScope.values.firstWhere(
      (e) => e.name == s.mentalScope,
      orElse: () => TracingScope.full,
    );
    _viewMode = s.preferredViewMode;
  }

  Future<void> _openSettings() async {
    final prevScope = _scope;
    await ModuleSettingsSheets.showMentalSettings(context, widget.deps);
    if (!mounted) return;
    _syncFromSettings();
    if (_scope != prevScope) {
      _newAttempt();
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _phaseStart = DateTime.now();
    _elapsed = 0;
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      setState(() {
        _elapsed =
            DateTime.now().difference(_phaseStart).inMilliseconds / 1000.0;
      });
    });
  }

  void _newAttempt() {
    final g = _generator.generate(scope: _scope);
    setState(() {
      _current = g;
      _edgeInput.clear();
      _cornerInput.clear();
      _hasParity = false;
      _result = null;
      _phase = _MentalPhase.inspect;
      _activeField =
          _scope == TracingScope.cornersOnly ? PieceType.corner : PieceType.edge;
      _memoSeconds = 0;
    });
    _startTicker();
  }

  void _putOnBlindfold() {
    _memoSeconds = _elapsed;
    setState(() => _phase = _MentalPhase.recall);
    _startTicker();
  }

  Future<void> _verify() async {
    _ticker?.cancel();
    final res = BldVerifier.verifyMemo(
      scrambled: _current.cube,
      edgeLetters: _edgeInput,
      cornerLetters: _cornerInput,
      hasParity: _hasParity,
      scope: _scope,
    );

    await widget.deps.statsRepository.recordSolve(
      SolveRecord(
        module: 'mental_bld',
        scope: _scope.name,
        isSolved: res.isSolved,
        memoSeconds: _memoSeconds,
        timestampIso: DateTime.now().toIso8601String(),
        letterCount: _edgeInput.length + _cornerInput.length,
      ),
    );

    if (!mounted) return;
    setState(() {
      _result = res;
      _phase = _MentalPhase.result;
    });
  }

  String _formatTime(double sec) {
    final m = sec ~/ 60;
    final s = sec - m * 60;
    return m == 0
        ? '${s.toStringAsFixed(1)} s'
        : '$m:${s.toStringAsFixed(1).padLeft(4, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final activeList =
        _activeField == PieceType.edge ? _edgeInput : _cornerInput;
    final disabledBuf = _activeField == PieceType.edge
        ? Speffz.edgeBufferLetters
        : Speffz.cornerBufferLetters;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mental BLD', style: TextStyle(fontSize: 18)),
            Text(
              _phase == _MentalPhase.inspect
                  ? 'Memo: ${_formatTime(_elapsed)}'
                  : _phase == _MentalPhase.recall
                      ? AppStrings.t(
                          'Recall: ${_formatTime(_elapsed)}',
                          'Odtw.: ${_formatTime(_elapsed)}',
                        )
                      : 'Memo: ${_formatTime(_memoSeconds)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
        child: _phase == _MentalPhase.inspect
            ? Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Column(
                  children: [
                    Expanded(
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final viewerH =
                                  (constraints.maxHeight -
                                          (_scope == TracingScope.full
                                              ? 124
                                              : 86))
                                      .clamp(170.0, 340.0);
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    AppStrings.t(
                                      'Memorize in your head (${_scope.labelPl})',
                                      'Zapamiętaj w głowie (${_scope.labelPl})',
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: Center(
                                      child: CubeViewerSwitcher(
                                        cube: _current.cube,
                                        mode: _viewMode,
                                        onModeChanged: (m) {
                                          setState(() => _viewMode = m);
                                          widget.deps.settingsRepository
                                              .setPreferredViewMode(m);
                                        },
                                        dimPieceType:
                                            _scope == TracingScope.cornersOnly
                                                ? PieceType.edge
                                                : _scope ==
                                                        TracingScope.edgesOnly
                                                    ? PieceType.corner
                                                    : null,
                                        height: viewerH,
                                      ),
                                    ),
                                  ),
                                  if (_scope == TracingScope.full) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _current.scrambleText,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            fontFamily: 'monospace',
                                            color: scheme.onSurfaceVariant,
                                          ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _putOnBlindfold,
                        icon: const Icon(Icons.visibility_off_rounded),
                        label: Text(
                          AppStrings.t('Put on blindfold', 'Załóż opaskę'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (_phase == _MentalPhase.recall) ...[
              Card(
                color: scheme.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.visibility_off_rounded, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.t(
                                'Blindfold on — cube hidden!',
                                'Opaska założona — kostka ukryta!',
                              ),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              AppStrings.t(
                                'Memo time: ${_formatTime(_memoSeconds)}. Recall the sequence from memory.',
                                'Czas memo: ${_formatTime(_memoSeconds)}. Odtwórz sekwencję z pamięci.',
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_scope != TracingScope.cornersOnly) ...[
                _BlindInputCard(
                  label: AppStrings.t(
                    'Edges (${_edgeInput.length})',
                    'Krawędzie (${_edgeInput.length})',
                  ),
                  text: ReferenceMemo.formatPairs(_edgeInput),
                  active: _activeField == PieceType.edge,
                  onTap: () => setState(() => _activeField = PieceType.edge),
                ),
                const SizedBox(height: 8),
              ],
              if (_scope == TracingScope.full) ...[
                SwitchListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  tileColor: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: const Text(
                    'Parity (Ra-perm)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: _hasParity,
                  onChanged: (v) => setState(() => _hasParity = v),
                ),
                const SizedBox(height: 8),
              ],
              if (_scope != TracingScope.edgesOnly) ...[
                _BlindInputCard(
                  label: AppStrings.t(
                    'Corners (${_cornerInput.length})',
                    'Narożniki (${_cornerInput.length})',
                  ),
                  text: ReferenceMemo.formatPairs(_cornerInput),
                  active: _activeField == PieceType.corner,
                  onTap: () => setState(() => _activeField = PieceType.corner),
                ),
                const SizedBox(height: 10),
              ],
              SpeffzKeyboard(
                compact: true,
                disabledLetters: disabledBuf,
                onLetterTap: (l) => setState(() => activeList.add(l)),
                onBackspace: () {
                  if (activeList.isNotEmpty) {
                    setState(() => activeList.removeLast());
                  }
                },
                onClear: () => setState(() => activeList.clear()),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _verify,
                  icon: const Icon(Icons.visibility_rounded),
                  label: Text(AppStrings.t(
                    'Remove blindfold & check',
                    'Zdejmij opaskę i sprawdź',
                  )),
                ),
              ),
            ] else if (_result != null) ...[
              VerificationResultCard(
                result: _result!,
                scope: _scope,
                memoSeconds: _memoSeconds,
                onNext: _newAttempt,
                nextLabel: AppStrings.t('Next BLD attempt', 'Następna próba BLD'),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _result!.isSolved
                            ? AppStrings.t(
                                'Solved cube after execution:',
                                'Ułożona kostka po wykonaniu:',
                              )
                            : AppStrings.t(
                                'Cube state after your memo (residual error):',
                                'Stan kostki po Twoim memo (residuum błędu):',
                              ),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      CubeViewerSwitcher(
                        cube: _result!.residualState,
                        mode: _viewMode,
                        onModeChanged: (m) {
                          setState(() => _viewMode = m);
                          widget.deps.settingsRepository.setPreferredViewMode(m);
                        },
                        height: 220,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BlindInputCard extends StatelessWidget {
  const _BlindInputCard({
    required this.label,
    required this.text,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
      color: active
          ? scheme.primaryContainer.withValues(alpha: 0.45)
          : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? scheme.primary : scheme.outlineVariant,
              width: active ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: active ? scheme.primary : scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
