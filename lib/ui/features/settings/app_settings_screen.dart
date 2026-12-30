import 'package:flutter/material.dart';

import '../../../domain/l10n/app_strings.dart';
import '../../core/app_dependencies.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  Future<void> _confirmAndClearSolves() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t(
          'Clear solve & drill data?',
          'Wyczyścić dane ułożeń i statystyki?',
        )),
        content: Text(AppStrings.t(
          'This removes all solve history, streaks, accuracy stats, and adaptive weights. This cannot be undone.',
          'Usunie to całą historię ułożeń, serie, statystyki celności oraz wagi adaptacyjne. Tej operacji nie można cofnąć.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.t('Cancel', 'Anuluj')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.t('Clear', 'Wyczyść')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.deps.statsRepository.clearAll();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t(
          'Solve and drill data cleared.',
          'Dane ułożeń i statystyki wyczyszczone.',
        )),
      ),
    );
  }

  Future<void> _confirmAndClearWords() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t(
          'Clear letter-pair words?',
          'Wyczyścić słówka (pary liter)?',
        )),
        content: Text(AppStrings.t(
          'This clears all letter-pair words (including starter associations). You can add your own anytime.',
          'Usunie to wszystkie słówka w słowniku par liter (w tym domyślne skojarzenia). Możesz potem wpisać własne.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.t('Cancel', 'Anuluj')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.t('Clear', 'Wyczyść')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.deps.letterPairRepository.clearAll();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.t(
          'Letter-pair words cleared.',
          'Słówka zostały wyczyszczone.',
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.deps.settingsRepository,
      builder: (context, _) {
        final s = widget.deps.settingsRepository.settings;
        final stats = widget.deps.statsRepository;
        final solves = stats.totalSolves();
        final drills = stats.totalAttempts();
        final words = widget.deps.letterPairRepository.filledCount;

        return Scaffold(
          appBar: AppBar(
            title: Text(AppStrings.t('Settings', 'Ustawienia')),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Text(
                  AppStrings.t('Language', 'Język'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          AppStrings.t('App language', 'Język aplikacji'),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 'en', label: Text('English')),
                            ButtonSegment(value: 'pl', label: Text('Polski')),
                          ],
                          selected: {s.languageCode},
                          onSelectionChanged: (sel) => widget
                              .deps.settingsRepository
                              .setLanguage(sel.first),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppStrings.t('Data', 'Dane'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.delete_sweep_rounded,
                          color: scheme.error,
                        ),
                        title: Text(AppStrings.t(
                          'Clear solve & drill data',
                          'Wyczyść dane ułożeń i statystyki',
                        )),
                        subtitle: Text(AppStrings.t(
                          'Solves: $solves · Drills: $drills',
                          'Ułożenia: $solves · Próby: $drills',
                        )),
                        onTap: _confirmAndClearSolves,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.book_outlined,
                          color: scheme.error,
                        ),
                        title: Text(AppStrings.t(
                          'Clear letter-pair words',
                          'Wyczyść słówka (pary liter)',
                        )),
                        subtitle: Text('$words/552'),
                        onTap: _confirmAndClearWords,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
