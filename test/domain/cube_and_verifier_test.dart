import 'package:bld_trainer/domain/cube/bld_verifier.dart';
import 'package:bld_trainer/domain/cube/cube_moves.dart';
import 'package:bld_trainer/domain/cube/cube_state.dart';
import 'package:bld_trainer/domain/cube/scramble_generator.dart';
import 'package:bld_trainer/domain/cube/speffz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CubeState & Old Pochmann examples', () {
    test('Old Pochmann Example 1 (even parity) solves completely', () {
      final cube = CubeState.solved();
      CubeMoves.applySequence(
        cube,
        "B2 R2 B2 L U2 R' B2 R2 B2 R' U' B' F L' B D R B2 D B' D' U",
      );
      final res = BldVerifier.verifyMemo(
        scrambled: cube,
        edgeLetters: 'QUSRNXIVPRDE'.split(''),
        cornerLetters: 'MWQXMDUI VP'.replaceAll(' ', '').split(''),
        hasParity: false,
        scope: TracingScope.full,
      );
      expect(res.isSolved, isTrue, reason: res.diagnosticsPl.join('; '));
    });

    test('Old Pochmann Example 2 (odd parity) solves completely', () {
      final cube = CubeState.solved();
      CubeMoves.applySequence(
        cube,
        "U' L2 D' U R2 B' D' U' L2 B2 R' U' B' F' L U2 F R2 U'",
      );
      final res = BldVerifier.verifyMemo(
        scrambled: cube,
        edgeLetters: 'KDIEXOWJHLQNX'.split(''),
        cornerLetters: 'OUSCVNQIF'.split(''),
        hasParity: true,
        scope: TracingScope.full,
      );
      expect(res.isSolved, isTrue, reason: res.diagnosticsPl.join('; '));
    });

    test('Canonical tracer solves 30 random WCA scrambles', () {
      final gen = ScrambleGenerator();
      for (var i = 0; i < 30; i++) {
        final g = gen.generate(scope: TracingScope.full);
        final res = BldVerifier.verifyMemo(
          scrambled: g.cube,
          edgeLetters: g.reference.edgeLetters,
          cornerLetters: g.reference.cornerLetters,
          hasParity: g.reference.hasParity,
          scope: TracingScope.full,
        );
        expect(
          res.isSolved,
          isTrue,
          reason: 'Scramble ${g.scrambleText}: ${res.diagnosticsPl.join("; ")}',
        );
      }
    });
  });

  group('Speffz setup validation', () {
    test('All 22 canonical edge setups pass validateSetup', () {
      for (final s in Speffz.nonBufferEdges) {
        final moves = s.canonicalSetup.isEmpty
            ? <String>[]
            : s.canonicalSetup.split(' ');
        final res = BldVerifier.validateSetup(PieceType.edge, s.letter, moves);
        expect(
          res.isValid,
          isTrue,
          reason: 'Edge ${s.letter} (${s.canonicalSetup}): ${res.messagePl}',
        );
      }
    });

    test('All 21 canonical corner setups pass validateSetup', () {
      for (final s in Speffz.nonBufferCorners) {
        final moves = s.canonicalSetup.isEmpty
            ? <String>[]
            : s.canonicalSetup.split(' ');
        final res = BldVerifier.validateSetup(PieceType.corner, s.letter, moves);
        expect(
          res.isValid,
          isTrue,
          reason: 'Corner ${s.letter} (${s.canonicalSetup}): ${res.messagePl}',
        );
      }
    });

    test('Disallowed moves are rejected', () {
      final eRes = BldVerifier.validateSetup(PieceType.edge, 'L', ['U', "L'"]);
      expect(eRes.isValid, isFalse);
      expect(eRes.disallowedMoves, contains('U'));

      final cRes = BldVerifier.validateSetup(PieceType.corner, 'B', ['L2']);
      expect(cRes.isValid, isFalse);
      expect(cRes.disallowedMoves, contains('L2'));
    });

    test('Undo validator accepts exact inverse and rejects wrong order', () {
      final ok = BldVerifier.validateUndo(
        "D' Lw D L2",
        ['L2', "D'", "Lw'", 'D'],
      );
      expect(ok.isValid, isTrue);

      final bad = BldVerifier.validateUndo(
        "D' Lw D L2",
        ['D', "Lw'", "D'", 'L2'],
      );
      expect(bad.isValid, isFalse);
    });
  });

  group('Speffz corner chirality & edge color uniqueness', () {
    test('Every corner sticker satisfies exact CW cross-product chirality', () {
      for (final s in Speffz.corners) {
        final n1 = CubeFace.values
            .firstWhere((f) => f.homeColor == s.mateColors[0])
            .normal;
        final n2 = CubeFace.values
            .firstWhere((f) => f.homeColor == s.mateColors[1])
            .normal;
        expect(
          n1.cross(n2),
          equals(-s.normal),
          reason: 'Corner ${s.letter} chirality mismatch',
        );
      }
    });

    test('Edge lookup distinguishes flipped color pairs (OB=H vs BO=R)', () {
      expect(
        Speffz.edgeLetterFromColors(CubeColor.orange, CubeColor.blue),
        equals('H'),
      );
      expect(
        Speffz.edgeLetterFromColors(CubeColor.blue, CubeColor.orange),
        equals('R'),
      );
    });
  });

  group('DNF diagnostics & special-case generators', () {
    test('Detects missing parity accurately', () {
      final cube = CubeState.solved();
      CubeMoves.applySequence(
        cube,
        "U' L2 D' U R2 B' D' U' L2 B2 R' U' B' F' L U2 F R2 U'",
      );
      final res = BldVerifier.verifyMemo(
        scrambled: cube,
        edgeLetters: 'KDIEXOWJHLQNX'.split(''),
        cornerLetters: 'OUSCVNQIF'.split(''),
        hasParity: false,
        scope: TracingScope.full,
      );
      expect(res.isSolved, isFalse);
      expect(res.hasParityError, isTrue);
    });

    test('Detects flipped edge from H vs R mistake', () {
      final cube = CubeState.solved();
      CubeMoves.applySequence(
        cube,
        "F D' B L2 U2 L B' R2 F2 R B2 R' D U' B2 R2 L2 B' L' R'",
      );
      final res = BldVerifier.verifyMemo(
        scrambled: cube,
        edgeLetters: 'JNOSAFGHDIUQ'.split(''),
        cornerLetters: 'PBCXTMUL'.split(''),
        hasParity: false,
        scope: TracingScope.full,
      );
      expect(res.isSolved, isFalse);
      expect(res.unsolvedEdges.join(' '), contains('H/R'));
    });

    test('Isolated corners-only generator keeps edges solved', () {
      final gen = ScrambleGenerator();
      for (var i = 0; i < 10; i++) {
        final g = gen.generate(scope: TracingScope.cornersOnly);
        expect(g.cube.areEdgesSolved(), isTrue);
        final res = BldVerifier.verifyMemo(
          scrambled: g.cube,
          edgeLetters: const [],
          cornerLetters: g.reference.cornerLetters,
          hasParity: false,
          scope: TracingScope.cornersOnly,
        );
        expect(res.isSolved, isTrue);
      }
    });

    test('Isolated edges-only generator keeps corners solved', () {
      final gen = ScrambleGenerator();
      for (var i = 0; i < 10; i++) {
        final g = gen.generate(scope: TracingScope.edgesOnly);
        expect(g.cube.areCornersSolved(), isTrue);
        final res = BldVerifier.verifyMemo(
          scrambled: g.cube,
          edgeLetters: g.reference.edgeLetters,
          cornerLetters: const [],
          hasParity: false,
          scope: TracingScope.edgesOnly,
        );
        expect(res.isSolved, isTrue);
      }
    });

    test('Special-case filters match requested property', () {
      final gen = ScrambleGenerator();
      expect(
        gen.generate(filter: SpecialCaseFilter.cycleBreak).reference.hasAnyCycleBreak,
        isTrue,
      );
      expect(
        gen.generate(filter: SpecialCaseFilter.parity).reference.hasParity,
        isTrue,
      );
      expect(
        gen
            .generate(filter: SpecialCaseFilter.flippedOrTwisted)
            .reference
            .hasAnyFlippedOrTwisted,
        isTrue,
      );
    });

    test('Cycle break prioritizes fewest setup moves (D over A)', () {
      // Executing D -> L -> A -> D leaves buffer UR solved and creates an
      // isolated 3-cycle containing A (3 setup moves), L (1 move), and D (0 moves).
      final cube = CubeState.solved();
      for (final l in const ['D', 'L', 'A', 'D']) {
        final s = Speffz.edge(l);
        if (s.canonicalSetup.isNotEmpty) {
          CubeMoves.applySequence(cube, s.canonicalSetup);
        }
        CubeMoves.applySequence(cube, OldPochmannAlgs.edgeSwap);
        if (s.canonicalUndo.isNotEmpty) {
          CubeMoves.applySequence(cube, s.canonicalUndo);
        }
      }

      final ref = BldVerifier.traceReferenceMemo(cube);
      expect(ref.edgeBufferEmpty, isTrue);
      expect(ref.edgeCycles, hasLength(1));
      expect(ref.edgeCycles.first.isCycleBreak, isTrue);
      expect(ref.edgeCycles.first.letters.first, equals('D'));
      expect(ref.edgeCycles.first.letters.last, equals('D'));

      final res = BldVerifier.verifyMemo(
        scrambled: cube,
        edgeLetters: ref.edgeLetters,
        cornerLetters: const [],
        hasParity: false,
        scope: TracingScope.edgesOnly,
      );
      expect(res.isSolved, isTrue);
    });

    test('Twisted UFR corner picks MJ / JM (2 setup moves) over JC / MC (3 setup moves)', () {
      for (final (applySeq, expectedMemo) in const [
        (['J', 'M'], ['M', 'J']),
        (['M', 'J'], ['J', 'M']),
      ]) {
        final cube = CubeState.solved();
        for (final l in applySeq) {
          final s = Speffz.corner(l);
          if (s.canonicalSetup.isNotEmpty) {
            CubeMoves.applySequence(cube, s.canonicalSetup);
          }
          CubeMoves.applySequence(cube, OldPochmannAlgs.cornerSwap);
          if (s.canonicalUndo.isNotEmpty) {
            CubeMoves.applySequence(cube, s.canonicalUndo);
          }
        }

        final ref = BldVerifier.traceReferenceMemo(cube);
        expect(ref.cornerLetters, equals(expectedMemo));

        final res = BldVerifier.verifyMemo(
          scrambled: cube,
          edgeLetters: const [],
          cornerLetters: ref.cornerLetters,
          hasParity: false,
          scope: TracingScope.cornersOnly,
        );
        expect(res.isSolved, isTrue, reason: res.diagnosticsPl.join('; '));
      }
    });
  });
}
