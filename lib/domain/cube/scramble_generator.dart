import 'dart:math';

import '../l10n/app_strings.dart';
import 'bld_verifier.dart';
import 'cube_moves.dart';
import 'cube_state.dart';
import 'speffz.dart';

enum SpecialCaseFilter {
  random('Random', 'Losowy'),
  cycleBreak('Cycle break', 'Przełamanie cyklu'),
  flippedOrTwisted('Flipped/twisted piece', 'Obrócony klocek'),
  emptyBuffer('Empty/twisted buffer', 'Pusty/obrócony bufor'),
  parity('Always Parity', 'Zawsze Parity');

  const SpecialCaseFilter(this._labelEn, this._labelPl);
  final String _labelEn;
  final String _labelPl;
  String get labelPl => AppStrings.t(_labelEn, _labelPl);
}

class GeneratedScramble {
  const GeneratedScramble({
    required this.scrambleText,
    required this.cube,
    required this.reference,
  });

  final String scrambleText;
  final CubeState cube;
  final ReferenceMemo reference;
}

class ScrambleGenerator {
  ScrambleGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  static const _faces = ['U', 'D', 'L', 'R', 'F', 'B'];
  static const _mods = ['', "'", '2'];
  static const _opposite = {
    'U': 'D',
    'D': 'U',
    'L': 'R',
    'R': 'L',
    'F': 'B',
    'B': 'F',
  };

  String generateWcaText({int length = 20}) {
    final moves = <String>[];
    String? prev;
    String? prev2;
    for (var i = 0; i < length; i++) {
      final choices = _faces
          .where((f) =>
              f != prev &&
              !(prev2 != null && f == prev2 && prev == _opposite[f]))
          .toList();
      final f = choices[_rng.nextInt(choices.length)];
      final m = _mods[_rng.nextInt(_mods.length)];
      moves.add('$f$m');
      prev2 = prev;
      prev = f;
    }
    return moves.join(' ');
  }

  GeneratedScramble generate({
    TracingScope scope = TracingScope.full,
    SpecialCaseFilter filter = SpecialCaseFilter.random,
  }) {
    for (var attempt = 0; attempt < 250; attempt++) {
      final CubeState cube;
      final String text;
      if (scope == TracingScope.cornersOnly) {
        cube = _generateCornersOnly();
        text = '(Stan treningowy — same narożniki)';
      } else if (scope == TracingScope.edgesOnly) {
        cube = _generateEdgesOnly();
        text = '(Stan treningowy — same krawędzie)';
      } else {
        text = generateWcaText();
        cube = CubeState.solved();
        CubeMoves.applySequence(cube, text);
      }

      final ref = BldVerifier.traceReferenceMemo(cube);
      if (!cube.isSolved() && _matchesFilter(ref, scope, filter)) {
        return GeneratedScramble(
          scrambleText: text,
          cube: cube,
          reference: ref,
        );
      }
    }

    // Guaranteed fallback respecting requested scope.
    final CubeState fallbackCube;
    final String fallbackText;
    if (scope == TracingScope.cornersOnly) {
      fallbackCube = _generateCornersOnly();
      fallbackText = '(Stan treningowy — same narożniki)';
    } else if (scope == TracingScope.edgesOnly) {
      fallbackCube = _generateEdgesOnly();
      fallbackText = '(Stan treningowy — same krawędzie)';
    } else {
      fallbackText = generateWcaText();
      fallbackCube = CubeState.solved();
      CubeMoves.applySequence(fallbackCube, fallbackText);
    }
    return GeneratedScramble(
      scrambleText: fallbackText,
      cube: fallbackCube,
      reference: BldVerifier.traceReferenceMemo(fallbackCube),
    );
  }

  bool _matchesFilter(
    ReferenceMemo ref,
    TracingScope scope,
    SpecialCaseFilter filter,
  ) {
    return switch (filter) {
      SpecialCaseFilter.random => true,
      SpecialCaseFilter.cycleBreak => switch (scope) {
          TracingScope.edgesOnly => ref.hasEdgeCycleBreak,
          TracingScope.cornersOnly => ref.hasCornerCycleBreak,
          TracingScope.full => ref.hasAnyCycleBreak,
        },
      SpecialCaseFilter.flippedOrTwisted => switch (scope) {
          TracingScope.edgesOnly => ref.flippedEdges.isNotEmpty,
          TracingScope.cornersOnly => ref.twistedCorners.isNotEmpty,
          TracingScope.full => ref.hasAnyFlippedOrTwisted,
        },
      SpecialCaseFilter.emptyBuffer => switch (scope) {
          TracingScope.edgesOnly => ref.edgeBufferEmpty,
          TracingScope.cornersOnly => ref.cornerBufferEmpty,
          TracingScope.full => ref.edgeBufferEmpty || ref.cornerBufferEmpty,
        },
      SpecialCaseFilter.parity =>
        scope != TracingScope.full || ref.hasParity,
    };
  }

  /// Generates a valid even-permutation corners-only scramble (all edges solved).
  CubeState _generateCornersOnly() {
    final cube = CubeState.solved();
    final count = 4 + _rng.nextInt(3) * 2; // 4, 6, or 8 even swaps
    final targets = Speffz.nonBufferCorners.map((c) => c.letter).toList();
    for (var i = 0; i < count; i++) {
      final letter = targets[_rng.nextInt(targets.length)];
      final s = Speffz.corner(letter);
      if (s.canonicalSetup.isNotEmpty) {
        CubeMoves.applySequence(cube, s.canonicalSetup);
      }
      CubeMoves.applySequence(cube, OldPochmannAlgs.cornerSwap);
      if (s.canonicalUndo.isNotEmpty) {
        CubeMoves.applySequence(cube, s.canonicalUndo);
      }
    }
    // Also randomly twist 0-2 corners cleanly by shooting a corner twice.
    if (_rng.nextBool()) {
      final base = targets[_rng.nextInt(targets.length)];
      final piece = Speffz.corner(base).pieceLetters;
      final a = Speffz.corner(piece[0]);
      final b = Speffz.corner(piece[1]);
      for (final s in [a, b]) {
        if (s.canonicalSetup.isNotEmpty) {
          CubeMoves.applySequence(cube, s.canonicalSetup);
        }
        CubeMoves.applySequence(cube, OldPochmannAlgs.cornerSwap);
        if (s.canonicalUndo.isNotEmpty) {
          CubeMoves.applySequence(cube, s.canonicalUndo);
        }
      }
    }
    return cube;
  }

  /// Generates a valid even-permutation edges-only scramble (all corners solved).
  CubeState _generateEdgesOnly() {
    final cube = CubeState.solved();
    final count = 6 + _rng.nextInt(4) * 2; // 6, 8, 10, or 12 even swaps
    final targets = Speffz.nonBufferEdges.map((e) => e.letter).toList();
    for (var i = 0; i < count; i++) {
      final letter = targets[_rng.nextInt(targets.length)];
      final s = Speffz.edge(letter);
      if (s.canonicalSetup.isNotEmpty) {
        CubeMoves.applySequence(cube, s.canonicalSetup);
      }
      CubeMoves.applySequence(cube, OldPochmannAlgs.edgeSwap);
      if (s.canonicalUndo.isNotEmpty) {
        CubeMoves.applySequence(cube, s.canonicalUndo);
      }
    }
    // Optional in-place flip.
    if (_rng.nextBool()) {
      final base = targets[_rng.nextInt(targets.length)];
      final piece = Speffz.edge(base).pieceLetters;
      for (final l in piece) {
        final s = Speffz.edge(l);
        if (s.canonicalSetup.isNotEmpty) {
          CubeMoves.applySequence(cube, s.canonicalSetup);
        }
        CubeMoves.applySequence(cube, OldPochmannAlgs.edgeSwap);
        if (s.canonicalUndo.isNotEmpty) {
          CubeMoves.applySequence(cube, s.canonicalUndo);
        }
      }
    }
    return cube;
  }
}
