import '../../data/repositories/letter_pair_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/services/local_storage_service.dart';

class AppDependencies {
  AppDependencies({
    required this.statsRepository,
    required this.letterPairRepository,
    required this.settingsRepository,
  });

  final StatsRepository statsRepository;
  final LetterPairRepository letterPairRepository;
  final SettingsRepository settingsRepository;

  static Future<AppDependencies> createDefault() async {
    final storage = LocalStorageService.createDefault();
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
}
