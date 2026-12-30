import 'package:flutter/material.dart';

import '../../../domain/l10n/app_strings.dart';
import '../app_dependencies.dart';

/// Shared bottom sheets for per-module settings, opened from both the Home
/// module cards (settings button) and each module's AppBar.
class ModuleSettingsSheets {
  ModuleSettingsSheets._();

  static Future<bool> showReflexSettings(
    BuildContext context,
    AppDependencies deps, {
    bool showStartButton = false,
  }) async {
    final result = await _showSheet(
      context,
      title: AppStrings.t('Settings: Speffz Reflex', 'Ustawienia: Speffz Reflex'),
      showStartButton: showStartButton,
      builder: (ctx, setSheetState) {
        final s = deps.settingsRepository.settings;
        return [
          _sectionTitle(ctx, AppStrings.t('Practice mode', 'Tryb ćwiczenia')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (key, label) in [
                ('colorsToLetter', AppStrings.t('Colors → Letter', 'Kolory → Litera')),
                ('cubeToLetter', AppStrings.t('Cube → Letter', 'Kostka → Litera')),
                ('letterToCube', AppStrings.t('Letter → Cube', 'Litera → Kostka')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: s.reflexMode == key,
                  onSelected: (_) async {
                    await deps.settingsRepository
                        .update((c) => c.copyWith(reflexMode: key));
                    setSheetState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          _sectionTitle(ctx, AppStrings.t('Piece type', 'Typ klocków')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (key, label) in [
                ('edges', AppStrings.t('Edges', 'Krawędzie')),
                ('corners', AppStrings.t('Corners', 'Narożniki')),
                ('mixed', AppStrings.t('Mixed', 'Mieszane')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: s.reflexPieceFilter == key,
                  onSelected: (_) async {
                    await deps.settingsRepository
                        .update((c) => c.copyWith(reflexPieceFilter: key));
                    setSheetState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          _sectionTitle(ctx, AppStrings.t('Sticker set', 'Zestaw naklejek')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (key, label) in [
                ('adaptive', AppStrings.t('Adaptive', 'Adaptacyjne')),
                ('all', AppStrings.t('All', 'Wszystkie')),
                ('hardBD', AppStrings.t('B & D faces', 'Ściany B i D')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: s.reflexSetFilter == key,
                  onSelected: (_) async {
                    await deps.settingsRepository
                        .update((c) => c.copyWith(reflexSetFilter: key));
                    setSheetState(() {});
                  },
                ),
            ],
          ),
        ];
      },
    );
    return result;
  }

  static Future<bool> showSetupSettings(
    BuildContext context,
    AppDependencies deps, {
    bool showStartButton = false,
  }) async {
    return _showSheet(
      context,
      title: AppStrings.t('Settings: Setup Trainer', 'Ustawienia: Trener Setupów'),
      showStartButton: showStartButton,
      builder: (ctx, setSheetState) {
        final s = deps.settingsRepository.settings;
        return [
          _sectionTitle(ctx, AppStrings.t('Piece type', 'Typ klocków')),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'edge',
                label: Text(AppStrings.t('Edges (L/Lw/Dw/D)', 'Krawędzie (L/Lw/Dw/D)')),
              ),
              ButtonSegment(
                value: 'corner',
                label: Text(AppStrings.t('Corners (D/F/R)', 'Narożniki (D/F/R)')),
              ),
            ],
            selected: {s.setupPieceType},
            onSelectionChanged: (sel) async {
              await deps.settingsRepository
                  .update((c) => c.copyWith(setupPieceType: sel.first));
              setSheetState(() {});
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppStrings.t('Show cube preview', 'Pokazuj podgląd kostki')),
            value: s.setupShowCube,
            onChanged: (v) async {
              await deps.settingsRepository
                  .update((c) => c.copyWith(setupShowCube: v));
              setSheetState(() {});
            },
          ),
        ];
      },
    );
  }

  static Future<bool> showTracingSettings(
    BuildContext context,
    AppDependencies deps, {
    bool showStartButton = false,
  }) async {
    return _showSheet(
      context,
      title: AppStrings.t('Settings: Cycle Tracing', 'Ustawienia: Śledzenie Cykli'),
      showStartButton: showStartButton,
      builder: (ctx, setSheetState) {
        final s = deps.settingsRepository.settings;
        return [
          _sectionTitle(ctx, AppStrings.t('Scope', 'Zakres')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (key, label) in [
                ('cornersOnly', AppStrings.t('Corners only', 'Same narożniki')),
                ('edgesOnly', AppStrings.t('Edges only', 'Same krawędzie')),
                ('full', AppStrings.t('Full cube + Parity', 'Cała kostka + Parity')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: s.tracingScope == key,
                  onSelected: (_) async {
                    await deps.settingsRepository
                        .update((c) => c.copyWith(tracingScope: key));
                    setSheetState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          _sectionTitle(
            ctx,
            AppStrings.t('Scramble type (special cases)', 'Typ mieszania (przypadki szczególne)'),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (key, label) in [
                ('random', AppStrings.t('Random', 'Losowe')),
                ('cycleBreak', AppStrings.t('Cycle break', 'Przełamanie cyklu')),
                ('flippedOrTwisted', AppStrings.t('Flipped/twisted piece', 'Obrócony klocek')),
                ('emptyBuffer', AppStrings.t('Empty buffer', 'Pusty bufor')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: s.tracingFilter == key,
                  onSelected: (_) async {
                    await deps.settingsRepository
                        .update((c) => c.copyWith(tracingFilter: key));
                    setSheetState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(AppStrings.t('Budget counter (11 / 7)', 'Licznik budżetu (11 / 7)')),
            value: s.showBudgetCounterDefault,
            onChanged: (v) async {
              await deps.settingsRepository
                  .update((c) => c.copyWith(showBudgetCounterDefault: v));
              setSheetState(() {});
            },
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(AppStrings.t(
              'Finger markers (tap cube to mark)',
              'Znaczniki palców (dotknięcie kostki)',
            )),
            value: s.tracingFingerMarkers,
            onChanged: (v) async {
              await deps.settingsRepository
                  .update((c) => c.copyWith(tracingFingerMarkers: v));
              setSheetState(() {});
            },
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(AppStrings.t(
              'Letter-pair dictionary hints',
              'Podpowiedzi słownika par',
            )),
            value: s.tracingDictHints,
            onChanged: (v) async {
              await deps.settingsRepository
                  .update((c) => c.copyWith(tracingDictHints: v));
              setSheetState(() {});
            },
          ),
        ];
      },
    );
  }

  static Future<bool> showMentalSettings(
    BuildContext context,
    AppDependencies deps, {
    bool showStartButton = false,
  }) async {
    return _showSheet(
      context,
      title: AppStrings.t('Settings: Mental BLD', 'Ustawienia: Mental BLD'),
      showStartButton: showStartButton,
      builder: (ctx, setSheetState) {
        final s = deps.settingsRepository.settings;
        return [
          _sectionTitle(ctx, AppStrings.t('Solve scope', 'Zakres ułożenia')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (key, label) in [
                ('cornersOnly', AppStrings.t('Corners only', 'Same narożniki')),
                ('edgesOnly', AppStrings.t('Edges only', 'Same krawędzie')),
                ('full', AppStrings.t('Full cube + Parity', 'Cała kostka + Parity')),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: s.mentalScope == key,
                  onSelected: (_) async {
                    await deps.settingsRepository
                        .update((c) => c.copyWith(mentalScope: key));
                    setSheetState(() {});
                  },
                ),
            ],
          ),
        ];
      },
    );
  }

  static Widget _sectionTitle(BuildContext ctx, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      );

  static Future<bool> _showSheet(
    BuildContext context, {
    required String title,
    required bool showStartButton,
    required List<Widget> Function(BuildContext, StateSetter) builder,
  }) async {
    final started = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                ...builder(ctx, setSheetState),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () =>
                        Navigator.of(ctx).pop(showStartButton),
                    child: Text(showStartButton
                        ? AppStrings.t('Save & practice', 'Zapisz i ćwicz')
                        : AppStrings.t('Done', 'Gotowe')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return started ?? false;
  }
}
