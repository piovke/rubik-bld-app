import 'package:flutter/material.dart';

import '../../../domain/cube/cube_moves.dart';
import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../../../domain/models/app_settings.dart';
import '../../core/app_dependencies.dart';
import '../../core/widgets/cube_viewer_switcher.dart';

class CheatsheetScreen extends StatefulWidget {
  const CheatsheetScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<CheatsheetScreen> createState() => _CheatsheetScreenState();
}

class _CheatsheetScreenState extends State<CheatsheetScreen> {
  final _solved = CubeState.solved();
  PieceType _mapType = PieceType.edge;
  late CubeViewMode _viewMode;

  @override
  void initState() {
    super.initState();
    _viewMode = widget.deps.settingsRepository.settings.preferredViewMode;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(
          'Old Pochmann Cheatsheet',
          'Ściągawka Old Pochmann',
        )),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(
                      'Interactive Speffz Map',
                      'Interaktywna mapa Speffz',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<PieceType>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: PieceType.edge,
                        label: Text(AppStrings.t('Edges', 'Krawędzie')),
                      ),
                      ButtonSegment(
                        value: PieceType.corner,
                        label: Text(AppStrings.t('Corners', 'Narożniki')),
                      ),
                    ],
                    selected: {_mapType},
                    onSelectionChanged: (s) => setState(() => _mapType = s.first),
                  ),
                  const SizedBox(height: 10),
                  CubeViewerSwitcher(
                    cube: _solved,
                    mode: _viewMode,
                    onModeChanged: (m) {
                      setState(() => _viewMode = m);
                      widget.deps.settingsRepository.setPreferredViewMode(m);
                    },
                    showSpeffzFor: _mapType,
                    dimPieceType: _mapType == PieceType.edge
                        ? PieceType.corner
                        : PieceType.edge,
                    height: 250,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _mapType == PieceType.edge
                        ? AppStrings.t(
                            'Buffer: UR (B/M) · Target: UL (D)',
                            'Bufor: UR (B/M) · Cel: UL (D)',
                          )
                        : AppStrings.t(
                            'Buffer: LBU (E/A/R) · Target: DFR (V)',
                            'Bufor: LBU (E/A/R) · Cel: DFR (V)',
                          ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _AlgCard(
            title: '1. Edge Swap (T-perm)',
            subtitle: AppStrings.t(
              'Swaps buffer UR (B) with target UL (D)',
              'Zamienia bufor UR (B) z celem UL (D)',
            ),
            alg: OldPochmannAlgs.edgeSwap,
          ),
          const SizedBox(height: 8),
          _AlgCard(
            title: AppStrings.t(
              '2. Corner Swap (modified Y-perm)',
              '2. Corner Swap (zmodyfikowany Y-perm)',
            ),
            subtitle: AppStrings.t(
              'Swaps buffer LBU (E) with target DFR (V)',
              'Zamienia bufor LBU (E) z celem DFR (V)',
            ),
            alg: OldPochmannAlgs.cornerSwap,
          ),
          const SizedBox(height: 8),
          _AlgCard(
            title: '3. Parity (Ra-perm)',
            subtitle: AppStrings.t(
              'Execute between edges and corners when both memos are odd',
              'Wykonaj między krawędziami a narożnikami, jeśli obie liczby liter są nieparzyste',
            ),
            alg: OldPochmannAlgs.parity,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(
                      'Budget counting rules (11 / 7)',
                      'Zasady liczenia budżetu (11 / 7)',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(AppStrings.t(
                    '• 1st cycle from buffer: each letter = +1 piece',
                    '• 1. cykl od bufora: każda litera = +1 klocek',
                  )),
                  Text(AppStrings.t(
                    '• New cycle (cycle break) of length k: solves k − 1 pieces',
                    '• Nowy cykl (cycle break) o długości k: załatwia k − 1 klocków',
                  )),
                  Text(AppStrings.t(
                    '• Flipped/twisted piece in place (2 letters): +1 piece',
                    '• Obrócony klocek w miejscu (2 litery): +1 klocek',
                  )),
                  Text(AppStrings.t(
                    '• Already solved piece (skipped): +1 piece',
                    '• Już ułożony klocek (pominięty): +1 klocek',
                  )),
                  Text(AppStrings.t(
                    '• Total at end: 11 edges and 7 corners',
                    '• Suma na koniec: 11 krawędzi oraz 7 narożników',
                  )),
                  Text(AppStrings.t(
                    '• Parity check: both memo lengths must be even or both odd!',
                    '• Kontrola parity: obie długości liter muszą być parzyste albo obie nieparzyste!',
                  )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ExpansionTile(
              title: Text(
                AppStrings.t(
                  'Setup table — Edges (L, Lw, Dw, D)',
                  'Tabela setupów — Krawędzie (L, Lw, Dw, D)',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              children: [
                for (final s in Speffz.nonBufferEdges)
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text(
                        s.letter,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                    title: Text(
                      '${s.canonicalSetup.isEmpty ? AppStrings.t("(none)", "(brak)") : s.canonicalSetup}  [E]  ${s.canonicalUndo.isEmpty ? AppStrings.t("(none)", "(brak)") : s.canonicalUndo}',
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 13),
                    ),
                    trailing: Text(s.pieceName),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              title: Text(
                AppStrings.t(
                  'Setup table — Corners (D, F, R)',
                  'Tabela setupów — Narożniki (D, F, R)',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              children: [
                for (final s in Speffz.nonBufferCorners)
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 14,
                      child: Text(
                        s.letter,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                    title: Text(
                      '${s.canonicalSetup.isEmpty ? AppStrings.t("(none)", "(brak)") : s.canonicalSetup}  [C]  ${s.canonicalUndo.isEmpty ? AppStrings.t("(none)", "(brak)") : s.canonicalUndo}',
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 13),
                    ),
                    trailing: Text(s.pieceName),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlgCard extends StatelessWidget {
  const _AlgCard({
    required this.title,
    required this.subtitle,
    required this.alg,
  });

  final String title;
  final String subtitle;
  final String alg;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            SelectableText(
              alg,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
