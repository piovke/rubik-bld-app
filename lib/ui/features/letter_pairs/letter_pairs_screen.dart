import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../../../domain/models/letter_pair.dart';
import '../../core/app_dependencies.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/speffz_keyboard.dart';

enum _RecallPhase { setup, memorize, delay, recall, result }

class LetterPairsScreen extends StatefulWidget {
  const LetterPairsScreen({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<LetterPairsScreen> createState() => _LetterPairsScreenState();
}

class _LetterPairsScreenState extends State<LetterPairsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _rng = Random();
  final _searchCtrl = TextEditingController();

  // Dictionary state
  String _query = '';
  int _dictFilter = 0; // 0=all, 1=filled, 2=empty
  String? _selectedFirstLetter;

  // Flash Recall state
  _RecallPhase _phase = _RecallPhase.setup;
  int _pairCount = 6;
  int _delaySeconds = 0;
  bool _showHintsDuringMemo = true;
  List<String> _targetPairs = [];
  final List<String> _recallLetters = [];
  DateTime _memoStart = DateTime.now();
  double _memoElapsedSec = 0;
  int _delayRemaining = 0;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _startRecall() {
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWX';
    final pairs = <String>[];
    for (var i = 0; i < _pairCount; i++) {
      final a = letters[_rng.nextInt(letters.length)];
      var b = letters[_rng.nextInt(letters.length)];
      while (b == a) {
        b = letters[_rng.nextInt(letters.length)];
      }
      pairs.add('$a$b');
    }
    setState(() {
      _targetPairs = pairs;
      _recallLetters.clear();
      _memoStart = DateTime.now();
      _phase = _RecallPhase.memorize;
    });
  }

  void _hidePairs() {
    _memoElapsedSec =
        DateTime.now().difference(_memoStart).inMilliseconds / 1000.0;
    if (_delaySeconds == 0) {
      setState(() => _phase = _RecallPhase.recall);
    } else {
      setState(() {
        _delayRemaining = _delaySeconds;
        _phase = _RecallPhase.delay;
      });
      _delayTimer?.cancel();
      _delayTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        if (_delayRemaining <= 1) {
          t.cancel();
          setState(() => _phase = _RecallPhase.recall);
        } else {
          setState(() => _delayRemaining--);
        }
      });
    }
  }

  Future<void> _editPair(LetterPairEntry entry) async {
    final wordCtrl = TextEditingController(text: entry.word);
    final noteCtrl = TextEditingController(text: entry.note);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('Pair ${entry.pair}', 'Para ${entry.pair}')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: wordCtrl,
              decoration: InputDecoration(
                labelText: AppStrings.t('Association (word)', 'Skojarzenie (słowo)'),
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: AppStrings.t('Image note (optional)', 'Opis obrazu (opcjonalnie)'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.t('Cancel', 'Anuluj')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.t('Save', 'Zapisz')),
          ),
        ],
      ),
    );
    if (saved == true) {
      await widget.deps.letterPairRepository.saveEntry(
        entry.copyWith(word: wordCtrl.text.trim(), note: noteCtrl.text.trim()),
      );
      if (mounted) setState(() {});
    }
    wordCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('Letter Pairs & Memory', 'Pary Liter i Pamięć')),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            const Tab(text: 'Flash Recall'),
            Tab(text: AppStrings.t('Dictionary AA–XX', 'Słownik AA–XX')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecallTab(context),
          _buildDictionaryTab(context),
        ],
      ),
    );
  }

  Widget _buildRecallTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final targetLetters = _targetPairs.join('').split('');

    if (_phase == _RecallPhase.setup) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(
                      'Letter-pair memory training',
                      'Trening zapamiętywania par liter',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.t(
                      'Build a quick mental story, hide the sequence, optionally wait 15–30 s (simulating holding corners while solving edges), and recall every letter.',
                      'Zbuduj krótką historyjkę w głowie, ukryj ciąg, opcjonalnie odczekaj 15–30 s (symulacja pamiętania narożników podczas układania krawędzi) i odtwórz wszystkie litery.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.t(
                      'Pairs count: $_pairCount (${_pairCount * 2} letters)',
                      'Liczba par: $_pairCount (${_pairCount * 2} liter)',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: _pairCount.toDouble(),
                    min: 3,
                    max: 12,
                    divisions: 9,
                    label: '$_pairCount',
                    onChanged: (v) => setState(() => _pairCount = v.round()),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.t(
                      'Delay before recall:',
                      'Opóźnienie przed odtworzeniem:',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final s in [0, 15, 30])
                        ChoiceChip(
                          label: Text(s == 0
                              ? AppStrings.t('None (0 s)', 'Brak (0 s)')
                              : '$s s'),
                          selected: _delaySeconds == s,
                          onSelected: (_) => setState(() => _delaySeconds = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(AppStrings.t(
                      'Dictionary hints during memo',
                      'Podpowiedzi ze słownika podczas memo',
                    )),
                    value: _showHintsDuringMemo,
                    onChanged: (v) => setState(() => _showHintsDuringMemo = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _startRecall,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(AppStrings.t('Start', 'Rozpocznij')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (_phase == _RecallPhase.memorize) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Text(
                    AppStrings.t(
                      'Memorize $_pairCount letter pairs',
                      'Zapamiętaj $_pairCount ${_pairCount <= 4 ? "pary" : "par"} liter',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final pair in _targetPairs)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                pair,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'monospace',
                                      color: scheme.onPrimaryContainer,
                                    ),
                              ),
                              if (_showHintsDuringMemo)
                                Text(
                                  widget.deps.letterPairRepository
                                          .wordFor(pair) ??
                                      '—',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onPrimaryContainer
                                            .withValues(alpha: 0.8),
                                      ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _hidePairs,
                      icon: const Icon(Icons.visibility_off_rounded),
                      label: Text(AppStrings.t('Hide & recall', 'Ukryj i odtwórz')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (_phase == _RecallPhase.delay) {
      return Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.hourglass_top_rounded, size: 42),
                const SizedBox(height: 12),
                Text(
                  '$_delayRemaining s',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: scheme.primary,
                      ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    _delayTimer?.cancel();
                    setState(() => _phase = _RecallPhase.recall);
                  },
                  child: Text(AppStrings.t('Skip wait', 'Pomiń czekanie')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_phase == _RecallPhase.recall) {
      final buf = StringBuffer();
      for (var i = 0; i < _recallLetters.length; i += 2) {
        if (i > 0) buf.write(' ');
        buf.write(_recallLetters[i]);
        if (i + 1 < _recallLetters.length) buf.write(_recallLetters[i + 1]);
      }

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(
                      'Recall from memory (${_recallLetters.length}/${targetLetters.length} letters)',
                      'Odtwórz z pamięci (${_recallLetters.length}/${targetLetters.length} liter)',
                    ),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    buf.isEmpty ? '...' : buf.toString(),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SpeffzKeyboard(
            compact: true,
            onLetterTap: (l) {
              if (_recallLetters.length < targetLetters.length) {
                setState(() => _recallLetters.add(l));
              }
            },
            onBackspace: () {
              if (_recallLetters.isNotEmpty) {
                setState(() => _recallLetters.removeLast());
              }
            },
            onClear: () => setState(() => _recallLetters.clear()),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => setState(() => _phase = _RecallPhase.result),
              icon: const Icon(Icons.check_rounded),
              label: Text(AppStrings.t('Check memory', 'Sprawdź pamięć')),
            ),
          ),
        ],
      );
    }

    // Result
    var exactMatches = 0;
    for (var i = 0; i < targetLetters.length; i++) {
      if (i < _recallLetters.length && _recallLetters[i] == targetLetters[i]) {
        exactMatches++;
      }
    }
    final perfect = exactMatches == targetLetters.length;
    final accent = perfect ? const Color(0xFF16A34A) : const Color(0xFFF59E0B);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: accent.withValues(alpha: 0.14),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  perfect
                      ? AppStrings.t(
                          'Perfect! $exactMatches/${targetLetters.length}',
                          'Perfekcyjnie! $exactMatches/${targetLetters.length}',
                        )
                      : AppStrings.t(
                          'Score: $exactMatches/${targetLetters.length} letters matched',
                          'Wynik: $exactMatches/${targetLetters.length} trafionych liter',
                        ),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                ),
                Text(
                  AppStrings.t(
                    'Memo time: ${_memoElapsedSec.toStringAsFixed(1)} s',
                    'Czas memo: ${_memoElapsedSec.toStringAsFixed(1)} s',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.t('Original:', 'Oryginał:'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  _targetPairs.join(' '),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.t('Your recall:', 'Twoje odtworzenie:'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < targetLetters.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (i < _recallLetters.length &&
                                  _recallLetters[i] == targetLetters[i])
                              ? const Color(0xFF16A34A).withValues(alpha: 0.25)
                              : const Color(0xFFDC2626).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          i < _recallLetters.length ? _recallLetters[i] : '_',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            setState(() => _phase = _RecallPhase.setup),
                        child: Text(AppStrings.t('Settings', 'Ustawienia')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _startRecall,
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(AppStrings.t('Try again', 'Jeszcze raz')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDictionaryTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final repo = widget.deps.letterPairRepository;

    final showGrid = _query.trim().isEmpty && _selectedFirstLetter == null;
    final allFiltered = repo.allEntries(
      query: _query,
      onlyFilled: _dictFilter == 1,
      onlyEmpty: _dictFilter == 2,
    );
    final visibleEntries = (_query.trim().isEmpty && _selectedFirstLetter != null)
        ? allFiltered.where((e) => e.pair.startsWith(_selectedFirstLetter!)).toList()
        : allFiltered;

    return PopScope(
      canPop: _selectedFirstLetter == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedFirstLetter != null) {
          setState(() => _selectedFirstLetter = null);
        }
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: AppStrings.t(
                  'Search pair (e.g. QU) or word...',
                  'Szukaj pary (np. QU) lub słowa...',
                ),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: AppStrings.t('Clear search', 'Wyczyść wyszukiwanie'),
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          if (showGrid) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppStrings.t(
                    'Choose first letter of the pair (A–X)',
                    'Wybierz pierwszą literę pary (A–X)',
                  ),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.05,
                ),
                itemCount: Speffz.allLetters.length,
                itemBuilder: (ctx, idx) {
                  final letter = Speffz.allLetters[idx];
                  final face = CubeFace.values[idx ~/ 4];
                  final accent = CubePalette.faceAccent(face);
                  final group = repo
                      .allEntries()
                      .where(
                        (e) =>
                            e.pair.startsWith(letter) &&
                            e.pair[0] != e.pair[1],
                      )
                      .toList();
                  final filled = group.where((e) => e.isFilled).length;
                  return Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _selectedFirstLetter = letter),
                      child: Column(
                        children: [
                          Container(height: 4, color: accent),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  letter,
                                  style: Theme.of(ctx)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  '$filled/${group.length}',
                                  style: Theme.of(ctx)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Row(
                children: [
                  if (_selectedFirstLetter != null && _query.trim().isEmpty) ...[
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _selectedFirstLetter = null),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text('${_selectedFirstLetter}A–${_selectedFirstLetter}X'),
                    ),
                    const Spacer(),
                  ],
                  Flexible(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(AppStrings.t('All', 'Wszystkie')),
                            selected: _dictFilter == 0,
                            onSelected: (_) => setState(() => _dictFilter = 0),
                          ),
                          const SizedBox(width: 4),
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(AppStrings.t('Filled', 'Wypełnione')),
                            selected: _dictFilter == 1,
                            onSelected: (_) => setState(() => _dictFilter = 1),
                          ),
                          const SizedBox(width: 4),
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(AppStrings.t('Empty', 'Puste')),
                            selected: _dictFilter == 2,
                            onSelected: (_) => setState(() => _dictFilter = 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: visibleEntries.length,
                itemBuilder: (ctx, idx) {
                  final e = visibleEntries[idx];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        e.pair,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: Text(
                      e.isFilled
                          ? e.word
                          : AppStrings.t('(no word)', '(brak skojarzenia)'),
                      style: TextStyle(
                        fontWeight:
                            e.isFilled ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    subtitle: e.note.isNotEmpty ? Text(e.note) : null,
                    trailing: const Icon(Icons.edit_outlined, size: 18),
                    onTap: () => _editPair(e),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
