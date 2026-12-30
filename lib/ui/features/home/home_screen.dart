import 'package:flutter/material.dart';

import '../../../domain/l10n/app_strings.dart';
import '../../core/app_dependencies.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/module_settings_sheets.dart';
import '../cheatsheet/cheatsheet_screen.dart';
import '../letter_pairs/letter_pairs_screen.dart';
import '../mental_bld/mental_bld_screen.dart';
import '../settings/app_settings_screen.dart';
import '../setup_trainer/setup_trainer_screen.dart';
import '../speffz_reflex/speffz_reflex_screen.dart';
import '../tracing_trainer/tracing_trainer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stats = widget.deps.statsRepository;
    final settingsRepo = widget.deps.settingsRepository;
    final isDark = settingsRepo.settings.isDarkMode;

    final reflexAcc = (stats.overallAccuracy() * 100).round();
    final reflexAttempts = stats.totalAttempts();
    final tracingSolved = stats.solvedCount(module: 'tracing');
    final tracingTotal = stats.totalSolves(module: 'tracing');
    final mentalSolved = stats.solvedCount(module: 'mental_bld');
    final mentalTotal = stats.totalSolves(module: 'mental_bld');
    final filledPairs = widget.deps.letterPairRepository.filledCount;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'BLD Trainer',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            Text(
              'Old Pochmann · Speffz · W/G',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.t(
              'Old Pochmann Cheatsheet',
              'Ściągawka Old Pochmann',
            ),
            icon: const Icon(Icons.menu_book_rounded),
            onPressed: () => _open(CheatsheetScreen(deps: widget.deps)),
          ),
          IconButton(
            tooltip: isDark
                ? AppStrings.t('Light mode', 'Tryb jasny')
                : AppStrings.t('Dark mode', 'Tryb ciemny'),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => settingsRepo.toggleDarkMode(),
          ),
          IconButton(
            tooltip: AppStrings.t('Settings', 'Ustawienia'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => _open(AppSettingsScreen(deps: widget.deps)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _ModuleCard(
              step: '1',
              title: 'Speffz Reflex',
              subtitle: AppStrings.t(
                'Rotatable 3D piece, 3D cube → letter, and letter → cube',
                'Obracany klocek 3D, kostka 3D → litera oraz litera → kostka',
              ),
              icon: Icons.bolt_rounded,
              color: const Color(0xFF38BDF8),
              badge: reflexAttempts > 0 ? '$reflexAcc%' : 'Start',
              progress: reflexAttempts > 0 ? stats.overallAccuracy() : 0,
              onTap: () => _open(SpeffzReflexScreen(deps: widget.deps)),
              onSettingsTap: () async {
                final start = await ModuleSettingsSheets.showReflexSettings(
                  context,
                  widget.deps,
                  showStartButton: true,
                );
                if (mounted) setState(() {});
                if (start && mounted) {
                  _open(SpeffzReflexScreen(deps: widget.deps));
                }
              },
            ),
            const SizedBox(height: 10),
            _ModuleCard(
              step: '2',
              title: AppStrings.t('Setup Trainer', 'Trener Setupów'),
              subtitle: AppStrings.t(
                'Build allowed setups (L/Lw/Dw/D and D/F/R) with 3D cube preview',
                'Układaj dozwolone setupy (L/Lw/Dw/D i D/F/R) z podglądem kostki 3D',
              ),
              icon: Icons.swap_horiz_rounded,
              color: const Color(0xFFA78BFA),
              badge: stats.totalAttempts(prefix: 'setup_') > 0
                  ? '${(stats.overallAccuracy(prefix: 'setup_') * 100).round()}%'
                  : AppStrings.t('43 setups', '43 setupy'),
              progress: stats.overallAccuracy(prefix: 'setup_'),
              onTap: () => _open(SetupTrainerScreen(deps: widget.deps)),
              onSettingsTap: () async {
                final start = await ModuleSettingsSheets.showSetupSettings(
                  context,
                  widget.deps,
                  showStartButton: true,
                );
                if (mounted) setState(() {});
                if (start && mounted) {
                  _open(SetupTrainerScreen(deps: widget.deps));
                }
              },
            ),
            const SizedBox(height: 10),
            _ModuleCard(
              step: '3',
              title: AppStrings.t(
                'Cycle Tracing',
                'Śledzenie Cykli (Tracing)',
              ),
              subtitle: AppStrings.t(
                'Clean 3D cube, 11/7 counter, finger markers, cycle breaks & DNF diagnosis',
                'Czysta kostka 3D, licznik 11/7, znaczniki palców, przełamania i diagnoza DNF',
              ),
              icon: Icons.route_rounded,
              color: const Color(0xFF34D399),
              badge: tracingTotal > 0
                  ? '$tracingSolved/$tracingTotal'
                  : AppStrings.t('Cycles', 'Cykle'),
              progress: tracingTotal > 0 ? tracingSolved / tracingTotal : 0,
              onTap: () => _open(TracingTrainerScreen(deps: widget.deps)),
              onSettingsTap: () async {
                final start = await ModuleSettingsSheets.showTracingSettings(
                  context,
                  widget.deps,
                  showStartButton: true,
                );
                if (mounted) setState(() {});
                if (start && mounted) {
                  _open(TracingTrainerScreen(deps: widget.deps));
                }
              },
            ),
            const SizedBox(height: 10),
            _ModuleCard(
              step: '4',
              title: AppStrings.t(
                'Letter Pairs & Memory',
                'Pary Liter i Pamięć',
              ),
              subtitle: AppStrings.t(
                'A–X dictionary (SA–SX) + Flash Recall with 0 / 15 / 30 s delay',
                'Polski słownik A–X (SA–SX) + Flash Recall z opóźnieniem 0 / 15 / 30 s',
              ),
              icon: Icons.psychology_rounded,
              color: const Color(0xFFFBBF24),
              badge: '$filledPairs/552',
              progress: (filledPairs / 552).clamp(0.0, 1.0),
              onTap: () => _open(LetterPairsScreen(deps: widget.deps)),
            ),
            const SizedBox(height: 10),
            _ModuleCard(
              step: '5',
              title: 'Mental BLD',
              subtitle: AppStrings.t(
                'Memorize the cube → "Put on blindfold" (cube hides) → recall full memo & parity',
                'Zapamiętaj kostkę → „Załóż opaskę” (kostka znika) → odtwórz całe memo i parity',
              ),
              extraInfo: AppStrings.t(
                'Solves: $mentalSolved/$mentalTotal',
                'Ułożenia: $mentalSolved/$mentalTotal',
              ),
              icon: Icons.visibility_off_rounded,
              color: const Color(0xFFF87171),
              badge: 'Solve',
              progress: mentalTotal > 0 ? mentalSolved / mentalTotal : 0,
              onTap: () => _open(MentalBldScreen(deps: widget.deps)),
              onSettingsTap: () async {
                final start = await ModuleSettingsSheets.showMentalSettings(
                  context,
                  widget.deps,
                  showStartButton: true,
                );
                if (mounted) setState(() {});
                if (start && mounted) {
                  _open(MentalBldScreen(deps: widget.deps));
                }
              },
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _open(CheatsheetScreen(deps: widget.deps)),
              icon: const Icon(Icons.menu_book_rounded),
              label: Text(AppStrings.t(
                'Cheatsheet: 3 algorithms, setups & Speffz map',
                'Ściągawka: 3 algorytmy, setupy i mapa Speffz',
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.step,
    required this.title,
    required this.subtitle,
    this.extraInfo,
    required this.icon,
    required this.color,
    required this.badge,
    required this.progress,
    required this.onTap,
    this.onSettingsTap,
  });

  final String step;
  final String title;
  final String subtitle;
  final String? extraInfo;
  final IconData icon;
  final Color color;
  final String badge;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback? onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final readable =
        CubePalette.readableAccent(color, Theme.of(context).brightness);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, color: readable, size: 24),
                    Positioned(
                      right: 4,
                      top: 3,
                      child: Text(
                        step,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: readable,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badge,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: readable,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    if (extraInfo != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        extraInfo!,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: readable,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 4,
                        semanticsLabel: AppStrings.t(
                          'Progress $title',
                          'Postęp $title',
                        ),
                        semanticsValue:
                            '${(progress.clamp(0.0, 1.0) * 100).round()}%',
                        backgroundColor: scheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation(readable),
                      ),
                    ),
                  ],
                ),
              ),
              if (onSettingsTap != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: AppStrings.t(
                    'Mode settings $title',
                    'Ustawienia trybu $title',
                  ),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  onPressed: onSettingsTap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
