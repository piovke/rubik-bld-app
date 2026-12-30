import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'local_storage_service.dart';

LocalStorageService createPlatformStorage(String fileName) =>
    FileLocalStorageService(fileName: fileName);

class FileLocalStorageService implements LocalStorageService {
  FileLocalStorageService({required this.fileName});

  final String fileName;
  Map<String, dynamic>? _cache;

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$fileName');
  }

  Future<Map<String, dynamic>> _loadAll() async {
    if (_cache != null) return _cache!;
    try {
      final file = await _getFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _cache = decoded;
          return _cache!;
        }
      }
    } catch (_) {
      // Fallback to empty cache in restricted test/sandbox environments.
    }
    _cache = {};
    return _cache!;
  }

  Future<void> _saveAll() async {
    try {
      final file = await _getFile();
      await file.writeAsString(jsonEncode(_cache ?? {}));
    } catch (_) {
      // Ignore write failures in environments without documents directory.
    }
  }

  @override
  Future<Map<String, dynamic>?> readJson(String key) async {
    final all = await _loadAll();
    final value = all[key];
    if (value is Map<String, dynamic>) return Map<String, dynamic>.from(value);
    return null;
  }

  @override
  Future<void> writeJson(String key, Map<String, dynamic> data) async {
    final all = await _loadAll();
    all[key] = data;
    await _saveAll();
  }
}
