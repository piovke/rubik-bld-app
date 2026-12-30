import 'package:bld_trainer/data/repositories/letter_pair_repository.dart';
import 'package:bld_trainer/data/repositories/settings_repository.dart';
import 'package:bld_trainer/data/repositories/stats_repository.dart';
import 'package:bld_trainer/data/services/local_storage_service.dart';
import 'package:bld_trainer/domain/cube/speffz.dart';
import 'package:bld_trainer/main.dart';
import 'package:bld_trainer/ui/core/app_dependencies.dart';
import 'package:bld_trainer/ui/core/widgets/single_piece_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<AppDependencies> _makeDeps() async {
  final storage = InMemoryLocalStorageService();
  final stats = StatsRepository(storage: storage);
  final pairs = LetterPairRepository(storage: storage);
  final settings = SettingsRepository(storage: storage);
  await Future.wait([stats.load(), pairs.load(), settings.load()]);
  return AppDependencies(
    statsRepository: stats,
    letterPairRepository: pairs,
    settingsRepository: settings,
  );
}

void main() {
  testWidgets('Home defaults to English, Settings works (EN/PL + clear data), no overflow on 393x851',
      (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final deps = await _makeDeps();
    await tester.pumpWidget(BldTrainerApp(deps: deps));
    await tester.pumpAndSettle();

    expect(find.text('BLD Trainer'), findsOneWidget);
    expect(find.text('Speffz Reflex'), findsOneWidget);
    expect(find.text('Setup Trainer'), findsOneWidget);
    expect(find.text('Cycle Tracing'), findsOneWidget);

    // Speffz Reflex defaults to Adaptive
    expect(deps.settingsRepository.settings.reflexSetFilter, equals('adaptive'));

    // Open Speffz Reflex settings directly from Home card button
    await tester.tap(find.byTooltip('Mode settings Speffz Reflex'));
    await tester.pumpAndSettle();
    expect(find.text('Settings: Speffz Reflex'), findsOneWidget);
    expect(find.text('Colors → Letter'), findsOneWidget);
    expect(find.text('Adaptive'), findsOneWidget);
    await tester.tap(find.text('Save & practice'));
    await tester.pumpAndSettle();
    expect(find.byType(SinglePieceWidget), findsOneWidget);

    // Switch to Cube -> Letter via AppBar settings sheet
    await tester.tap(find.byTooltip('Mode settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cube → Letter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('2D'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open Mental BLD and verify cube hides when blindfold button is pressed
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Solve'), findsOneWidget);
    expect(find.text('Solves: 0/0'), findsOneWidget);
    await tester.tap(find.text('Mental BLD'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Put on blindfold'), findsOneWidget);

    await tester.tap(find.text('Put on blindfold'));
    await tester.pump();
    expect(find.text('Blindfold on — cube hidden!'), findsOneWidget);
    expect(find.text('Remove blindfold & check'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open App Settings (to the right of theme icon): toggle PL -> EN, clear words
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Clear solve & drill data'), findsOneWidget);
    expect(find.text('Clear letter-pair words'), findsOneWidget);
    await tester.tap(find.text('Polski'));
    await tester.pumpAndSettle();
    expect(find.text('Ustawienia'), findsOneWidget);
    expect(find.text('Wyczyść słówka (pary liter)'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Clear letter-pair words'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(deps.letterPairRepository.filledCount, equals(0));
  });

  testWidgets('Setup Trainer, Tracing, 4-col Dictionary A–X, Cheatsheet work cleanly on 393x851',
      (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final deps = await _makeDeps();
    await tester.pumpWidget(BldTrainerApp(deps: deps));
    await tester.pumpAndSettle();

    // Setup Trainer
    await tester.tap(find.text('Setup Trainer'));
    await tester.pumpAndSettle();
    expect(find.text('Drill Undo'), findsNothing);
    await tester.tap(find.textContaining('Check'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Canonical:'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Tracing Trainer — switch to full cube + parity, verify single-screen 30/30/40 row on 393x851
    await tester.tap(find.text('Cycle Tracing'));
    await tester.pumpAndSettle();
    expect(find.text('Cycle Tracing'), findsOneWidget);
    await tester.tap(find.byTooltip('Mode settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Full cube + Parity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('2D'), findsNothing);
    expect(find.text('Clear'), findsOneWidget);
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Letter Pairs — 4-column A–X grid -> tap S -> SA–SX list!
    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Letter Pairs & Memory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dictionary AA–XX'));
    await tester.pumpAndSettle();
    expect(find.text('Choose first letter of the pair (A–X)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('S'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('S'));
    await tester.pumpAndSettle();
    expect(find.text('SA–SX'), findsOneWidget);
    expect(find.text('SA'), findsOneWidget);
    await tester.tap(find.text('SA–SX'));
    await tester.pumpAndSettle();
    expect(find.text('Choose first letter of the pair (A–X)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Cheatsheet (Old Pochmann — no J Perm)
    await tester.tap(find.byTooltip('Old Pochmann Cheatsheet'));
    await tester.pumpAndSettle();
    expect(find.text('Interactive Speffz Map'), findsOneWidget);
    expect(find.textContaining('J Perm'), findsNothing);
  });

  testWidgets('SinglePieceWidget renders edge and corner in all 4 rotations',
      (tester) async {
    for (var q = 0; q < 4; q++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                SinglePieceWidget(
                  sticker: Speffz.edge('R'),
                  quarterTurns: q,
                ),
                SinglePieceWidget(
                  sticker: Speffz.corner('M'),
                  quarterTurns: q,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(SinglePieceWidget), findsNWidgets(2));
    }
  });
}
