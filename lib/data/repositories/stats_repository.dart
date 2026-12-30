import 'dart:math';

import '../../domain/models/training_stats.dart';
import '../services/local_storage_service.dart';

class StatsRepository {
  StatsRepository({required LocalStorageService storage}) : _storage = storage;

  final LocalStorageService _storage;
  static const _storageKey = 'stats_v1';

  final Map<String, StickerStat> _stickerStats = {};
  final List<SolveRecord> _solveHistory = [];
  int _currentStreak = 0;
  int _bestStreak = 0;
  bool _loaded = false;
  Future<void>? _loadFuture;

  Map<String, StickerStat> get stickerStats => Map.unmodifiable(_stickerStats);
  List<SolveRecord> get solveHistory => List.unmodifiable(_solveHistory);
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  Future<void> load() {
    if (_loaded) return Future.value();
    return _loadFuture ??= _doLoad();
  }

  Future<void> _doLoad() async {
    final raw = await _storage.readJson(_storageKey);
    if (raw != null) {
      _stickerStats.clear();
      _solveHistory.clear();
      final stickers = raw['stickers'];
      if (stickers is Map<String, dynamic>) {
        for (final entry in stickers.entries) {
          if (entry.value is Map<String, dynamic>) {
            _stickerStats[entry.key] =
                StickerStat.fromJson(entry.value as Map<String, dynamic>);
          }
        }
      }
      final history = raw['history'];
      if (history is List) {
        for (final item in history) {
          if (item is Map<String, dynamic>) {
            _solveHistory.add(SolveRecord.fromJson(item));
          }
        }
      }
      _currentStreak = (raw['currentStreak'] as num?)?.toInt() ?? 0;
      _bestStreak = (raw['bestStreak'] as num?)?.toInt() ?? 0;
    }
    _loaded = true;
  }

  Future<void> _persist() async {
    await _storage.writeJson(_storageKey, {
      'stickers': {for (final e in _stickerStats.entries) e.key: e.value.toJson()},
      'history': _solveHistory.map((e) => e.toJson()).toList(),
      'currentStreak': _currentStreak,
      'bestStreak': _bestStreak,
    });
  }

  StickerStat statFor(String id) => _stickerStats[id] ?? StickerStat(id: id);

  Future<void> recordDrill({
    required String id,
    required bool isCorrect,
    required int reactionMs,
  }) async {
    await load();
    final updated = statFor(id).record(
      isCorrect: isCorrect,
      reactionMs: reactionMs,
    );
    _stickerStats[id] = updated;
    if (isCorrect) {
      _currentStreak++;
      if (_currentStreak > _bestStreak) _bestStreak = _currentStreak;
    } else {
      _currentStreak = 0;
    }
    await _persist();
  }

  Future<void> recordSolve(SolveRecord record) async {
    await load();
    _solveHistory.insert(0, record);
    if (_solveHistory.length > 200) {
      _solveHistory.removeRange(200, _solveHistory.length);
    }
    if (record.isSolved) {
      _currentStreak++;
      if (_currentStreak > _bestStreak) _bestStreak = _currentStreak;
    } else {
      _currentStreak = 0;
    }
    await _persist();
  }

  /// Picks an item ID weighted by adaptive difficulty (errors & slow response).
  String pickAdaptive(List<String> candidateIds, Random rng) {
    if (candidateIds.isEmpty) {
      throw ArgumentError('candidateIds cannot be empty');
    }
    final weights =
        candidateIds.map((id) => statFor(id).adaptiveWeight).toList();
    final total = weights.fold<double>(0, (a, b) => a + b);
    var r = rng.nextDouble() * total;
    for (var i = 0; i < candidateIds.length; i++) {
      r -= weights[i];
      if (r <= 0) return candidateIds[i];
    }
    return candidateIds.last;
  }

  List<StickerStat> weakestStickers({int limit = 6, String? prefix}) {
    final list = _stickerStats.values
        .where((s) =>
            s.attempts > 0 && (prefix == null || s.id.startsWith(prefix)))
        .toList();
    list.sort((a, b) => b.adaptiveWeight.compareTo(a.adaptiveWeight));
    return list.take(limit).toList();
  }

  double overallAccuracy({String? prefix}) {
    final relevant = _stickerStats.values
        .where((s) => prefix == null || s.id.startsWith(prefix));
    var attempts = 0;
    var correct = 0;
    for (final s in relevant) {
      attempts += s.attempts;
      correct += s.correct;
    }
    return attempts == 0 ? 0 : correct / attempts;
  }

  int totalAttempts({String? prefix}) {
    return _stickerStats.values
        .where((s) => prefix == null || s.id.startsWith(prefix))
        .fold(0, (sum, s) => sum + s.attempts);
  }

  int solvedCount({String? module}) {
    return _solveHistory
        .where((r) => r.isSolved && (module == null || r.module == module))
        .length;
  }

  int totalSolves({String? module}) {
    return _solveHistory
        .where((r) => module == null || r.module == module)
        .length;
  }

  double averageMemoSeconds({String? module}) {
    final items = _solveHistory
        .where((r) => r.isSolved && (module == null || r.module == module))
        .toList();
    if (items.isEmpty) return 0;
    return items.fold<double>(0, (s, r) => s + r.memoSeconds) / items.length;
  }

  Future<void> clearAll() async {
    await load();
    _stickerStats.clear();
    _solveHistory.clear();
    _currentStreak = 0;
    _bestStreak = 0;
    await _persist();
  }
}
