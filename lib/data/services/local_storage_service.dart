import 'local_storage_stub.dart'
    if (dart.library.io) 'local_storage_io.dart';

abstract class LocalStorageService {
  Future<Map<String, dynamic>?> readJson(String key);
  Future<void> writeJson(String key, Map<String, dynamic> data);

  static LocalStorageService createDefault({
    String fileName = 'bld_trainer_data.json',
  }) =>
      createPlatformStorage(fileName);
}

class InMemoryLocalStorageService implements LocalStorageService {
  final Map<String, Map<String, dynamic>> _store = {};

  @override
  Future<Map<String, dynamic>?> readJson(String key) async {
    final val = _store[key];
    return val == null ? null : Map<String, dynamic>.from(val);
  }

  @override
  Future<void> writeJson(String key, Map<String, dynamic> data) async {
    _store[key] = Map<String, dynamic>.from(data);
  }
}
