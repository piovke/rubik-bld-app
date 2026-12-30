import 'dart:math';

import 'package:bld_trainer/data/repositories/letter_pair_repository.dart';
import 'package:bld_trainer/data/repositories/settings_repository.dart';
import 'package:bld_trainer/data/repositories/stats_repository.dart';
import 'package:bld_trainer/data/services/local_storage_service.dart';
import 'package:bld_trainer/domain/models/app_settings.dart';
import 'package:bld_trainer/domain/models/letter_pair.dart';
import 'package:bld_trainer/domain/models/training_stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('StatsRepository persists stats and prioritizes weak stickers', () async {
    final storage = InMemoryLocalStorageService();
    final repo = StatsRepository(storage: storage);
    await repo.load();

    await repo.recordDrill(id: 'edge:A', isCorrect: true, reactionMs: 400);
    await repo.recordDrill(id: 'edge:H', isCorrect: false, reactionMs: 4000);
    await repo.recordDrill(id: 'edge:H', isCorrect: false, reactionMs: 4200);

    expect(repo.statFor('edge:H').adaptiveWeight,
        greaterThan(repo.statFor('edge:A').adaptiveWeight));

    final weakest = repo.weakestStickers(limit: 1);
    expect(weakest.first.id, equals('edge:H'));

    await repo.recordSolve(const SolveRecord(
      module: 'mental_bld',
      scope: 'full',
      isSolved: true,
      memoSeconds: 55.2,
      timestampIso: '2026-12-28T01:00:00',
      letterCount: 20,
    ));

    final repo2 = StatsRepository(storage: storage);
    await repo2.load();
    expect(repo2.solvedCount(module: 'mental_bld'), equals(1));
    expect(repo2.averageMemoSeconds(module: 'mental_bld'), closeTo(55.2, 0.01));
    expect(repo2.pickAdaptive(['edge:A', 'edge:H'], Random(42)), isNotEmpty);
  });

  test('LetterPairRepository seeds Polish dictionary and saves edits', () async {
    final storage = InMemoryLocalStorageService();
    final repo = LetterPairRepository(storage: storage);
    await repo.load();

    expect(repo.filledCount, greaterThan(450));
    expect(repo.wordFor('QU'), isNotNull);

    await repo.saveEntry(
      const LetterPairEntry(pair: 'QU', word: 'Kwadrat', note: 'Wielki sześcian'),
    );

    final repo2 = LetterPairRepository(storage: storage);
    await repo2.load();
    expect(repo2.wordFor('QU'), equals('Kwadrat'));
  });

  test('SettingsRepository defaults to English & adaptive, migrates v1, and switches language', () async {
    final storage = InMemoryLocalStorageService();
    final repo = SettingsRepository(storage: storage);
    await repo.load();

    expect(repo.settings.isDarkMode, isTrue);
    expect(repo.settings.preferredViewMode, equals(CubeViewMode.view3d));
    expect(repo.settings.languageCode, equals('en'));
    expect(repo.settings.reflexSetFilter, equals('adaptive'));

    await repo.toggleDarkMode();
    await repo.setPreferredViewMode(CubeViewMode.view2d);
    await repo.setLanguage('pl');

    final repo2 = SettingsRepository(storage: storage);
    await repo2.load();
    expect(repo2.settings.isDarkMode, isFalse);
    expect(repo2.settings.preferredViewMode, equals(CubeViewMode.view2d));
    expect(repo2.settings.languageCode, equals('pl'));

    // Legacy v1 payload migrates reflexSetFilter to adaptive and defaults language to en
    final legacyStorage = InMemoryLocalStorageService();
    await legacyStorage.writeJson('settings_v1', {
      'isDarkMode': true,
      'reflexSetFilter': 'all',
    });
    final repo3 = SettingsRepository(storage: legacyStorage);
    await repo3.load();
    expect(repo3.settings.languageCode, equals('en'));
    expect(repo3.settings.reflexSetFilter, equals('adaptive'));
    expect(repo3.settings.settingsVersion, equals(2));
  });

  test('StatsRepository.clearAll and LetterPairRepository.clearAll persist', () async {
    final storage = InMemoryLocalStorageService();
    final stats = StatsRepository(storage: storage);
    final pairs = LetterPairRepository(storage: storage);
    await Future.wait([stats.load(), pairs.load()]);

    await stats.recordDrill(id: 'edge:A', isCorrect: true, reactionMs: 500);
    await stats.recordSolve(const SolveRecord(
      module: 'tracing',
      scope: 'full',
      isSolved: true,
      memoSeconds: 20,
      timestampIso: '2026-12-30T19:00:00',
      letterCount: 18,
    ));
    expect(stats.totalAttempts(), equals(1));
    expect(stats.totalSolves(), equals(1));

    await stats.clearAll();
    final stats2 = StatsRepository(storage: storage);
    await stats2.load();
    expect(stats2.totalAttempts(), equals(0));
    expect(stats2.totalSolves(), equals(0));
    expect(stats2.currentStreak, equals(0));
    expect(stats2.bestStreak, equals(0));

    expect(pairs.filledCount, greaterThan(450));
    await pairs.clearAll();
    final pairs2 = LetterPairRepository(storage: storage);
    await pairs2.load();
    expect(pairs2.filledCount, equals(0));
  });
}
