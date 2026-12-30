import 'package:flutter/material.dart';

import '../../../domain/cube/bld_verifier.dart';
import '../../../domain/l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Shared widget showing SOLVED/DNF verdict, diagnostics, and
/// expandable step-by-step reference memo.
class VerificationResultCard extends StatelessWidget {
  const VerificationResultCard({
    super.key,
    required this.result,
    required this.scope,
    this.memoSeconds,
    this.onNext,
    this.nextLabel,
  });

  final MemoVerificationResult result;
  final TracingScope scope;
  final double? memoSeconds;
  final VoidCallback? onNext;
  final String? nextLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ok = result.isSolved;
    final brightness = Theme.of(context).brightness;
    final accent =
        ok ? CubePalette.success(brightness) : CubePalette.error(brightness);
    final ref = result.referenceMemo;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Card(
      color: accent.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ok ? Icons.check_circle_rounded : Icons.error_rounded,
                  color: accent,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    result.headlinePl,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                if (memoSeconds != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${memoSeconds!.toStringAsFixed(1)} s'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            for (final d in result.diagnosticsPl) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(color: scheme.onSurface)),
                    Expanded(
                      child: Text(
                        d,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(
                AppStrings.t(
                  'Show step-by-step reference memo',
                  'Pokaż wzorcowe memo krok po kroku',
                ),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              children: [
                if (scope != TracingScope.cornersOnly)
                  _RefSection(
                    title: AppStrings.t(
                      'Edges (${ref.edgeLetters.length}): ${ReferenceMemo.formatPairs(ref.edgeLetters)}',
                      'Krawędzie (${ref.edgeLetters.length}): ${ReferenceMemo.formatPairs(ref.edgeLetters)}',
                    ),
                    cycles: ref.edgeCycles,
                    solved: ref.solvedEdges,
                    bufferEmpty: ref.edgeBufferEmpty,
                    orientedInPlace: ref.flippedEdges,
                    orientedLabel: AppStrings.t(
                      'Flipped in place',
                      'Obrócone w miejscu',
                    ),
                  ),
                if (scope != TracingScope.edgesOnly) ...[
                  const SizedBox(height: 8),
                  _RefSection(
                    title: AppStrings.t(
                      'Corners (${ref.cornerLetters.length}): ${ReferenceMemo.formatPairs(ref.cornerLetters)}',
                      'Narożniki (${ref.cornerLetters.length}): ${ReferenceMemo.formatPairs(ref.cornerLetters)}',
                    ),
                    cycles: ref.cornerCycles,
                    solved: ref.solvedCorners,
                    bufferEmpty: ref.cornerBufferEmpty,
                    orientedInPlace: ref.twistedCorners,
                    orientedLabel: AppStrings.t(
                      'Twisted in place',
                      'Skręcone w miejscu',
                    ),
                  ),
                ],
                if (scope == TracingScope.full) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppStrings.t(
                        'Parity: ${ref.hasParity ? "YES (both odd)" : "NO (both even)"}',
                        'Parity: ${ref.hasParity ? "TAK (obie nieparzyste)" : "NIE (obie parzyste)"}',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ],
            ),
            if (onNext != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onNext,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    nextLabel ?? AppStrings.t('Next state', 'Następny stan'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    );
  }
}

class _RefSection extends StatelessWidget {
  const _RefSection({
    required this.title,
    required this.cycles,
    required this.solved,
    required this.bufferEmpty,
    required this.orientedInPlace,
    required this.orientedLabel,
  });

  final String title;
  final List<ReferenceCycle> cycles;
  final List<String> solved;
  final bool bufferEmpty;
  final List<String> orientedInPlace;
  final String orientedLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (bufferEmpty)
            Text(
              AppStrings.t(
                'Buffer empty / oriented in place at start.',
                'Bufor pusty / obrócony w miejscu na starcie.',
              ),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          for (var i = 0; i < cycles.length; i++)
            Text(
              AppStrings.t(
                'Cycle ${i + 1}${cycles[i].isFlippedOrTwisted ? " (oriented)" : cycles[i].isCycleBreak ? " (new cycle)" : ""}: ${cycles[i].letters.join(' → ')}',
                'Cykl ${i + 1}${cycles[i].isFlippedOrTwisted ? " (obrócony)" : cycles[i].isCycleBreak ? " (nowy cykl)" : ""}: ${cycles[i].letters.join(' → ')}',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (solved.isNotEmpty)
            Text(
              AppStrings.t(
                'Already solved: ${solved.join(', ')}',
                'Już ułożone: ${solved.join(', ')}',
              ),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          if (orientedInPlace.isNotEmpty)
            Text(
              '$orientedLabel: ${orientedInPlace.join(', ')}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
