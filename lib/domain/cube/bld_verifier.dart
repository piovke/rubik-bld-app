import '../l10n/app_strings.dart';
import 'cube_moves.dart';
import 'cube_state.dart';
import 'speffz.dart';

enum TracingScope {
  cornersOnly('Corners only', 'Same narożniki'),
  edgesOnly('Edges only', 'Same krawędzie'),
  full('Full cube + Parity', 'Cała kostka + Parity');

  const TracingScope(this._labelEn, this._labelPl);
  final String _labelEn;
  final String _labelPl;
  String get labelPl => AppStrings.t(_labelEn, _labelPl);
}

class SetupValidationResult {
  const SetupValidationResult({
    required this.isValid,
    required this.messagePl,
    required this.canonicalSetup,
    required this.canonicalUndo,
    this.disallowedMoves = const [],
  });

  final bool isValid;
  final String messagePl;
  final String canonicalSetup;
  final String canonicalUndo;
  final List<String> disallowedMoves;
}

class UndoValidationResult {
  const UndoValidationResult({
    required this.isValid,
    required this.messagePl,
    required this.expectedUndo,
  });

  final bool isValid;
  final String messagePl;
  final String expectedUndo;
}

class ReferenceCycle {
  const ReferenceCycle({
    required this.letters,
    required this.isCycleBreak,
    required this.isFlippedOrTwisted,
  });

  final List<String> letters;
  final bool isCycleBreak;
  final bool isFlippedOrTwisted;
}

class ReferenceMemo {
  const ReferenceMemo({
    required this.edgeLetters,
    required this.cornerLetters,
    required this.edgeCycles,
    required this.cornerCycles,
    required this.hasParity,
    required this.edgeBufferEmpty,
    required this.cornerBufferEmpty,
    required this.flippedEdges,
    required this.twistedCorners,
    required this.solvedEdges,
    required this.solvedCorners,
  });

  final List<String> edgeLetters;
  final List<String> cornerLetters;
  final List<ReferenceCycle> edgeCycles;
  final List<ReferenceCycle> cornerCycles;
  final bool hasParity;
  final bool edgeBufferEmpty;
  final bool cornerBufferEmpty;
  final List<String> flippedEdges;
  final List<String> twistedCorners;
  final List<String> solvedEdges;
  final List<String> solvedCorners;

  bool get hasEdgeCycleBreak => edgeCycles.any((c) => c.isCycleBreak);
  bool get hasCornerCycleBreak => cornerCycles.any((c) => c.isCycleBreak);
  bool get hasAnyCycleBreak => hasEdgeCycleBreak || hasCornerCycleBreak;
  bool get hasAnyFlippedOrTwisted =>
      flippedEdges.isNotEmpty || twistedCorners.isNotEmpty;

  static String formatPairs(List<String> letters) {
    if (letters.isEmpty) return '—';
    final buf = StringBuffer();
    for (var i = 0; i < letters.length; i += 2) {
      if (i > 0) buf.write(' ');
      buf.write(letters[i]);
      if (i + 1 < letters.length) buf.write(letters[i + 1]);
    }
    return buf.toString();
  }
}

class MemoVerificationResult {
  const MemoVerificationResult({
    required this.isSolved,
    required this.headlinePl,
    required this.diagnosticsPl,
    required this.referenceMemo,
    required this.residualState,
    this.unsolvedEdges = const [],
    this.unsolvedCorners = const [],
    this.hasParityError = false,
  });

  final bool isSolved;
  final String headlinePl;
  final List<String> diagnosticsPl;
  final ReferenceMemo referenceMemo;
  final CubeState residualState;
  final List<String> unsolvedEdges;
  final List<String> unsolvedCorners;
  final bool hasParityError;
}

/// Real Old Pochmann verification and diagnostics engine.
class BldVerifier {
  BldVerifier._();

  static SetupValidationResult validateSetup(
    PieceType type,
    String letter,
    List<String> userMoves,
  ) {
    final sticker = Speffz.byType(type, letter);
    if (sticker.isBuffer) {
      return SetupValidationResult(
        isValid: false,
        messagePl: AppStrings.t(
          'Sticker $letter (${sticker.pieceName}) belongs to the buffer — never set up the buffer.',
          'Naklejka $letter (${sticker.pieceName}) należy do bufora — do bufora nigdy nie robimy setupu.',
        ),
        canonicalSetup: '',
        canonicalUndo: '',
      );
    }
    final allowed = type == PieceType.edge
        ? Speffz.allowedEdgeSetupBases
        : Speffz.allowedCornerSetupBases;
    final disallowed = <String>[];
    for (final m in userMoves) {
      if (!CubeMoves.isValidToken(m) ||
          !allowed.contains(CubeMoves.baseMove(m))) {
        disallowed.add(m);
      }
    }

    if (disallowed.isNotEmpty) {
      final allowedStr = allowed.join(', ');
      return SetupValidationResult(
        isValid: false,
        messagePl: AppStrings.t(
          'Disallowed moves: ${disallowed.join(', ')}. Allowed: $allowedStr.',
          'Niedozwolone ruchy: ${disallowed.join(', ')}. Dozwolone: $allowedStr.',
        ),
        canonicalSetup: sticker.canonicalSetup,
        canonicalUndo: sticker.canonicalUndo,
        disallowedMoves: disallowed,
      );
    }

    final swapAlg = type == PieceType.edge
        ? OldPochmannAlgs.edgeSwap
        : OldPochmannAlgs.cornerSwap;

    // Canonical effect of swapping buffer with target sticker.
    final expected = CubeState.solved();
    if (sticker.canonicalSetup.isNotEmpty) {
      CubeMoves.applySequence(expected, sticker.canonicalSetup);
    }
    CubeMoves.applySequence(expected, swapAlg);
    if (sticker.canonicalUndo.isNotEmpty) {
      CubeMoves.applySequence(expected, sticker.canonicalUndo);
    }

    // Actual effect of user setup + swap + inverse(user setup).
    final actual = CubeState.solved();
    CubeMoves.applyTokens(actual, userMoves);
    CubeMoves.applySequence(actual, swapAlg);
    CubeMoves.applyTokens(actual, CubeMoves.inverseTokens(userMoves));

    final ok = actual.equalsState(expected);
    if (ok) {
      final isExactCanonical =
          CubeMoves.formatSequence(userMoves) == sticker.canonicalSetup;
      return SetupValidationResult(
        isValid: true,
        messagePl: isExactCanonical
            ? AppStrings.t(
                'Perfect! Exact canonical setup.',
                'Idealnie! Dokładnie wzorcowy setup.',
              )
            : AppStrings.t(
                'Valid alternative setup! (Canonical: ${sticker.canonicalSetup.isEmpty ? "none" : sticker.canonicalSetup})',
                'Poprawny alternatywny setup! (Wzorcowy: ${sticker.canonicalSetup.isEmpty ? "brak" : sticker.canonicalSetup})',
              ),
        canonicalSetup: sticker.canonicalSetup,
        canonicalUndo: sticker.canonicalUndo,
      );
    }

    return SetupValidationResult(
      isValid: false,
      messagePl: AppStrings.t(
        'This setup does not bring sticker $letter (${sticker.pieceName}) to target ${type == PieceType.edge ? "UL (D)" : "DFR (V)"}.',
        'Ten setup nie sprowadza dokładnie naklejki $letter (${sticker.pieceName}) na cel ${type == PieceType.edge ? "UL (D)" : "DFR (V)"}.',
      ),
      canonicalSetup: sticker.canonicalSetup,
      canonicalUndo: sticker.canonicalUndo,
    );
  }

  static UndoValidationResult validateUndo(
    String setupSeq,
    List<String> userUndoMoves,
  ) {
    final setupTokens = CubeMoves.tokenize(setupSeq);
    final expectedTokens = CubeMoves.inverseTokens(setupTokens);
    final expectedStr = expectedTokens.join(' ');

    final cube = CubeState.solved();
    CubeMoves.applyTokens(cube, setupTokens);
    CubeMoves.applyTokens(cube, userUndoMoves);

    final sameStructure = userUndoMoves.length == expectedTokens.length &&
        List.generate(userUndoMoves.length, (i) {
          return _normalizeMove(userUndoMoves[i]) ==
              _normalizeMove(expectedTokens[i]);
        }).every((e) => e);

    if (cube.isSolved() && sameStructure) {
      return UndoValidationResult(
        isValid: true,
        messagePl: 'Świetnie! Dokładne cofnięcie setupu.',
        expectedUndo: expectedStr,
      );
    }
    if (cube.isSolved()) {
      return UndoValidationResult(
        isValid: true,
        messagePl:
            'Kostka wraca do stanu wyjściowego (wzorcowe undo: $expectedStr).',
        expectedUndo: expectedStr,
      );
    }
    return UndoValidationResult(
      isValid: false,
      messagePl:
          'Nieprawidłowe undo — kolejność lub kierunek ruchów nie cofa setupu.',
      expectedUndo: expectedStr,
    );
  }

  static String _normalizeMove(String m) {
    if (m.endsWith("2'")) return '${m.substring(0, m.length - 2)}2';
    return m;
  }

  /// Computes a clean canonical reference memo using Old Pochmann rules.
  static ReferenceMemo traceReferenceMemo(CubeState cube) {
    final edgeResult = _tracePieceType(cube, PieceType.edge);
    final cornerResult = _tracePieceType(cube, PieceType.corner);
    final hasParity =
        edgeResult.letters.length.isOdd && cornerResult.letters.length.isOdd;

    return ReferenceMemo(
      edgeLetters: edgeResult.letters,
      cornerLetters: cornerResult.letters,
      edgeCycles: edgeResult.cycles,
      cornerCycles: cornerResult.cycles,
      hasParity: hasParity,
      edgeBufferEmpty: edgeResult.bufferEmpty,
      cornerBufferEmpty: cornerResult.bufferEmpty,
      flippedEdges: edgeResult.inPlaceOriented,
      twistedCorners: cornerResult.inPlaceOriented,
      solvedEdges: edgeResult.alreadySolved,
      solvedCorners: cornerResult.alreadySolved,
    );
  }

  static (int, int) _setupMoveCost(SpeffzSticker s) {
    final tokens = CubeMoves.tokenize(s.canonicalSetup);
    final wideCount = tokens.where((t) => t.contains('w')).length;
    return (tokens.length, wideCount);
  }

  static _TraceResult _tracePieceType(CubeState cube, PieceType type) {
    final bufferLetter = type == PieceType.edge
        ? Speffz.edgeBufferLetter
        : Speffz.cornerBufferLetter;
    final bufferSet = type == PieceType.edge
        ? Speffz.edgeBufferLetters
        : Speffz.cornerBufferLetters;
    final allNonBuf =
        type == PieceType.edge ? Speffz.nonBufferEdges : Speffz.nonBufferCorners;

    final visitedPieces = <String>{};
    final alreadySolved = <String>[];
    final inPlaceOriented = <String>[];
    final letters = <String>[];
    final cycles = <ReferenceCycle>[];

    // Check which non-buffer pieces are already solved in home position & orientation.
    final seenCheck = <String>{};
    for (final s in allNonBuf) {
      if (!seenCheck.add(s.pieceId)) continue;
      final isHomeAndOriented = s.pieceLetters.every((l) {
        final slot = Speffz.byType(type, l);
        return cube.colorAtKey(slot.key) == slot.homeColor;
      });
      if (isHomeAndOriented) {
        visitedPieces.add(s.pieceId);
        alreadySolved.add(s.pieceName);
      }
    }

    // 1. First cycle starting from buffer.
    final firstCycle = <String>[];
    var currentTarget = Speffz.targetLetterAt(cube, Speffz.byType(type, bufferLetter));
    var bufferEmpty = bufferSet.contains(currentTarget);

    while (!bufferSet.contains(currentTarget)) {
      final slot = Speffz.byType(type, currentTarget);
      if (!visitedPieces.add(slot.pieceId)) break;
      firstCycle.add(currentTarget);
      letters.add(currentTarget);
      currentTarget = Speffz.targetLetterAt(cube, slot);
    }
    if (firstCycle.isNotEmpty) {
      cycles.add(ReferenceCycle(
        letters: firstCycle,
        isCycleBreak: false,
        isFlippedOrTwisted: false,
      ));
    }

    // 2. Cycle breaks and flipped/twisted pieces prioritized by easiest setup
    // (fewest setup moves -> fewest wide moves -> alphabetical).
    final cycleBreakCandidates = List<SpeffzSticker>.from(allNonBuf)
      ..sort((a, b) {
        final (am, aw) = _setupMoveCost(a);
        final (bm, bw) = _setupMoveCost(b);
        if (am != bm) return am.compareTo(bm);
        if (aw != bw) return aw.compareTo(bw);
        return a.letter.compareTo(b.letter);
      });
    for (final candidate in cycleBreakCandidates) {
      if (visitedPieces.contains(candidate.pieceId)) continue;
      final startPieceId = candidate.pieceId;
      final targetOfCandidate = Speffz.targetLetterAt(cube, candidate);
      final targetSlot = Speffz.byType(type, targetOfCandidate);

      final isFlippedOrTwisted = targetSlot.pieceId == startPieceId;
      if (isFlippedOrTwisted) {
        visitedPieces.add(startPieceId);
        inPlaceOriented.add(candidate.pieceLetters.join('/'));
        var bestStart = candidate.letter;
        var bestTarget = targetOfCandidate;
        var bestCost = (999, 999, 999, 999, 'Z');
        for (final l in candidate.pieceLetters) {
          final s = Speffz.byType(type, l);
          final t = Speffz.targetLetterAt(cube, s);
          final tSlot = Speffz.byType(type, t);
          final (m1, w1) = _setupMoveCost(s);
          final (m2, w2) = _setupMoveCost(tSlot);
          final cost = (m1 + m2, w1 + w2, m1, w1, l);
          final isBetter = cost.$1 != bestCost.$1
              ? cost.$1 < bestCost.$1
              : cost.$2 != bestCost.$2
                  ? cost.$2 < bestCost.$2
                  : cost.$3 != bestCost.$3
                      ? cost.$3 < bestCost.$3
                      : cost.$4 != bestCost.$4
                          ? cost.$4 < bestCost.$4
                          : cost.$5.compareTo(bestCost.$5) < 0;
          if (isBetter) {
            bestCost = cost;
            bestStart = l;
            bestTarget = t;
          }
        }
        final cyc = [bestStart, bestTarget];
        letters.addAll(cyc);
        cycles.add(ReferenceCycle(
          letters: cyc,
          isCycleBreak: true,
          isFlippedOrTwisted: true,
        ));
        continue;
      }

      final cyc = <String>[candidate.letter];
      letters.add(candidate.letter);
      visitedPieces.add(startPieceId);
      var next = targetOfCandidate;

      var guard = 0;
      while (guard++ < 30) {
        final nextSlot = Speffz.byType(type, next);
        cyc.add(next);
        letters.add(next);
        if (nextSlot.pieceId == startPieceId) {
          break;
        }
        visitedPieces.add(nextSlot.pieceId);
        next = Speffz.targetLetterAt(cube, nextSlot);
      }

      cycles.add(ReferenceCycle(
        letters: cyc,
        isCycleBreak: true,
        isFlippedOrTwisted: false,
      ));
    }

    return _TraceResult(
      letters: letters,
      cycles: cycles,
      bufferEmpty: bufferEmpty,
      inPlaceOriented: inPlaceOriented,
      alreadySolved: alreadySolved,
    );
  }

  /// Verifies any equivalent user memo by executing Old Pochmann on [scrambled].
  static MemoVerificationResult verifyMemo({
    required CubeState scrambled,
    required List<String> edgeLetters,
    required List<String> cornerLetters,
    required bool hasParity,
    required TracingScope scope,
  }) {
    final reference = traceReferenceMemo(scrambled);
    final cube = scrambled.clone();

    final execEdges =
        scope == TracingScope.cornersOnly ? const <String>[] : edgeLetters;
    final execCorners =
        scope == TracingScope.edgesOnly ? const <String>[] : cornerLetters;
    final execParity = scope == TracingScope.full && hasParity;

    for (final l in execEdges) {
      if (Speffz.edgeBufferLetters.contains(l)) continue;
      final setup = Speffz.edge(l).canonicalSetup;
      final undo = Speffz.edge(l).canonicalUndo;
      if (setup.isNotEmpty) CubeMoves.applySequence(cube, setup);
      CubeMoves.applySequence(cube, OldPochmannAlgs.edgeSwap);
      if (undo.isNotEmpty) CubeMoves.applySequence(cube, undo);
    }

    if (execParity) {
      CubeMoves.applySequence(cube, OldPochmannAlgs.parity);
    }

    for (final l in execCorners) {
      if (Speffz.cornerBufferLetters.contains(l)) continue;
      final setup = Speffz.corner(l).canonicalSetup;
      final undo = Speffz.corner(l).canonicalUndo;
      if (setup.isNotEmpty) CubeMoves.applySequence(cube, setup);
      CubeMoves.applySequence(cube, OldPochmannAlgs.cornerSwap);
      if (undo.isNotEmpty) CubeMoves.applySequence(cube, undo);
    }

    if (edgeLetters.any(Speffz.edgeBufferLetters.contains)) {
      return MemoVerificationResult(
        isSolved: false,
        headlinePl: AppStrings.t(
          'DNF — edge buffer letter entered (B or M)',
          'DNF — wpisano literę bufora krawędzi (B lub M)',
        ),
        diagnosticsPl: [
          AppStrings.t(
            'Edge memo contains a buffer letter (B or M) — never shoot to the buffer.',
            'W memo krawędzi znalazła się litera bufora (B lub M) — bufora nigdy nie wpisujemy.',
          ),
        ],
        referenceMemo: reference,
        residualState: cube,
      );
    }
    if (cornerLetters.any(Speffz.cornerBufferLetters.contains)) {
      return MemoVerificationResult(
        isSolved: false,
        headlinePl: AppStrings.t(
          'DNF — corner buffer letter entered (A, E, or R)',
          'DNF — wpisano literę bufora narożników (A, E lub R)',
        ),
        diagnosticsPl: [
          AppStrings.t(
            'Corner memo contains a buffer letter (A, E, or R) — never shoot to the buffer.',
            'W memo narożników znalazła się litera bufora (A, E lub R) — bufora nigdy nie wpisujemy.',
          ),
        ],
        referenceMemo: reference,
        residualState: cube,
      );
    }

    final bool solved = switch (scope) {
      TracingScope.full => cube.isSolved(),
      TracingScope.edgesOnly => cube.areEdgesSolved(),
      TracingScope.cornersOnly => cube.areCornersSolved(),
    };

    if (solved) {
      return MemoVerificationResult(
        isSolved: true,
        headlinePl: AppStrings.t(
          'SOLVED! Correct memo!',
          'SOLVED! Poprawne memo!',
        ),
        diagnosticsPl: [
          AppStrings.t(
            'All pieces are solved and properly oriented.',
            'Wszystkie elementy są ułożone i dobrze zorientowane.',
          ),
        ],
        referenceMemo: reference,
        residualState: cube,
      );
    }

    // Diagnose the residual cube state like taking off the blindfold.
    final diagnostics = <String>[];
    final unsolvedEdges = <String>[];
    final flippedEdges = <String>[];
    final unsolvedCorners = <String>[];
    final twistedCorners = <String>[];

    if (scope != TracingScope.cornersOnly) {
      final seen = <String>{};
      for (final s in Speffz.edges) {
        if (!seen.add(s.pieceId)) continue;
        final c1 = cube.colorAtKey(s.key);
        final mateL = s.pieceLetters.firstWhere((l) => l != s.letter);
        final mateSlot = Speffz.edge(mateL);
        final c2 = cube.colorAtKey(mateSlot.key);
        if (c1 == s.homeColor && c2 == mateSlot.homeColor) continue;
        final label = '${s.pieceName} (${s.pieceLetters.join('/')})';
        if (c1 == mateSlot.homeColor && c2 == s.homeColor) {
          flippedEdges.add(label);
        } else {
          unsolvedEdges.add(label);
        }
      }
    }

    if (scope != TracingScope.edgesOnly) {
      final seen = <String>{};
      for (final s in Speffz.corners) {
        if (!seen.add(s.pieceId)) continue;
        final colors =
            s.pieceLetters.map((l) => cube.colorAtKey(Speffz.corner(l).key)).toList();
        final homeColors =
            s.pieceLetters.map((l) => Speffz.corner(l).homeColor).toList();
        var exact = true;
        for (var i = 0; i < 3; i++) {
          if (colors[i] != homeColors[i]) exact = false;
        }
        if (exact) continue;
        final label = '${s.pieceName} (${s.pieceLetters.join('/')})';
        if (colors.toSet().containsAll(homeColors)) {
          twistedCorners.add(label);
        } else {
          unsolvedCorners.add(label);
        }
      }
    }

    final hasParityError = scope == TracingScope.full &&
        (hasParity != reference.hasParity ||
            (edgeLetters.length.isOdd != cornerLetters.length.isOdd));

    if (hasParityError) {
      if (hasParity != reference.hasParity) {
        diagnostics.add(reference.hasParity
            ? AppStrings.t(
                'Missing Parity ([P]) — should be YES.',
                'Brakowało algorytmu Parity ([P]) — powinno być TAK.',
              )
            : AppStrings.t(
                'Unnecessary Parity ([P]) — should be NO.',
                'Wykonano niepotrzebne Parity ([P]) — powinno być NIE.',
              ));
      }
      if (edgeLetters.length.isOdd != cornerLetters.length.isOdd) {
        diagnostics.add(AppStrings.t(
          'Parity mismatch: edges (${edgeLetters.length}) vs corners (${cornerLetters.length}). Both must be even or both odd.',
          'Niezgodna parzystość: krawędzie (${edgeLetters.length}) vs narożniki (${cornerLetters.length}). Oba ciągi muszą być parzyste albo oba nieparzyste.',
        ));
      }
    }

    if (flippedEdges.isNotEmpty) {
      diagnostics.add(AppStrings.t(
        'Flipped edges: ${flippedEdges.join(', ')}. (Common cause: swapped sticker orientation.)',
        'Obrócone w miejscu krawędzie: ${flippedEdges.join(', ')}. (Częsta przyczyna: pomylona naklejka, np. OB = H vs BO = R.)',
      ));
    }
    if (twistedCorners.isNotEmpty) {
      diagnostics.add(AppStrings.t(
        'Twisted corners: ${twistedCorners.join(', ')}.',
        'Obrócone w miejscu narożniki: ${twistedCorners.join(', ')}.',
      ));
    }
    if (unsolvedEdges.isNotEmpty) {
      diagnostics.add(AppStrings.t(
        'Unsolved edges: ${unsolvedEdges.join(', ')}.',
        'Nieułożone krawędzie: ${unsolvedEdges.join(', ')}.',
      ));
    }
    if (unsolvedCorners.isNotEmpty) {
      diagnostics.add(AppStrings.t(
        'Unsolved corners: ${unsolvedCorners.join(', ')}.',
        'Nieułożone narożniki: ${unsolvedCorners.join(', ')}.',
      ));
    }
    if (diagnostics.isEmpty) {
      diagnostics.add(AppStrings.t(
        'Check letter order, cycle breaks, and parity.',
        'Sprawdź kolejność liter, przełamania cykli oraz parzystość.',
      ));
    }

    return MemoVerificationResult(
      isSolved: false,
      headlinePl: AppStrings.t(
        'DNF — check diagnosis below',
        'DNF — sprawdź diagnozę poniżej',
      ),
      diagnosticsPl: diagnostics,
      referenceMemo: reference,
      residualState: cube,
      unsolvedEdges: [...unsolvedEdges, ...flippedEdges],
      unsolvedCorners: [...unsolvedCorners, ...twistedCorners],
      hasParityError: hasParityError,
    );
  }
}

class _TraceResult {
  const _TraceResult({
    required this.letters,
    required this.cycles,
    required this.bufferEmpty,
    required this.inPlaceOriented,
    required this.alreadySolved,
  });

  final List<String> letters;
  final List<ReferenceCycle> cycles;
  final bool bufferEmpty;
  final List<String> inPlaceOriented;
  final List<String> alreadySolved;
}
