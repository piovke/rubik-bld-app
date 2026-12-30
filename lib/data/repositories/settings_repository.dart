import 'package:flutter/foundation.dart';

import '../../domain/l10n/app_strings.dart';
import '../../domain/models/app_settings.dart';
import '../services/local_storage_service.dart';

class SettingsRepository extends ChangeNotifier {
  SettingsRepository({required LocalStorageService storage})
      : _storage = storage {
    AppStrings.languageCode = _settings.languageCode;
  }

  final LocalStorageService _storage;
  static const _storageKey = 'settings_v1';

  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  AppSettings get settings => _settings;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await _storage.readJson(_storageKey);
    if (raw != null) {
      _settings = AppSettings.fromJson(raw);
      AppStrings.languageCode = _settings.languageCode;
      if (raw['v'] == null) {
        await _storage.writeJson(_storageKey, _settings.toJson());
      }
    } else {
      AppStrings.languageCode = _settings.languageCode;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _update(AppSettings next) async {
    _settings = next;
    AppStrings.languageCode = next.languageCode;
    notifyListeners();
    await _storage.writeJson(_storageKey, next.toJson());
  }

  Future<void> toggleDarkMode() =>
      _update(_settings.copyWith(isDarkMode: !_settings.isDarkMode));

  Future<void> setPreferredViewMode(CubeViewMode mode) =>
      _update(_settings.copyWith(preferredViewMode: mode));

  Future<void> setLanguage(String code) =>
      _update(_settings.copyWith(languageCode: code));

  Future<void> update(AppSettings Function(AppSettings current) updater) =>
      _update(updater(_settings));
}
