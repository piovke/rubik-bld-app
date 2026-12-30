import '../l10n/app_strings.dart';
import 'cube_moves.dart';
import 'cube_state.dart';

enum PieceType {
  edge('Edge', 'Edges', 'Krawędź', 'Krawędzie'),
  corner('Corner', 'Corners', 'Narożnik', 'Narożniki');

  const PieceType(
    this._singularEn,
    this._pluralEn,
    this._singularPl,
    this._pluralPl,
  );
  final String _singularEn;
  final String _pluralEn;
  final String _singularPl;
  final String _pluralPl;

  String get singularPl => AppStrings.t(_singularEn, _singularPl);
  String get pluralPl => AppStrings.t(_pluralEn, _pluralPl);
}

class SpeffzSticker {
  const SpeffzSticker({
    required this.letter,
    required this.type,
    required this.face,
    required this.pos,
    required this.normal,
    required this.pieceName,
    required this.homeColor,
    required this.mateColors,
    required this.pieceLetters,
    required this.isBuffer,
    required this.isTarget,
    required this.canonicalSetup,
  });

  final String letter;
  final PieceType type;
  final CubeFace face;
  final Vec3 pos;
  final Vec3 normal;
  final String pieceName;
  final CubeColor homeColor;

  /// For edges: [mateColor].
  /// For corners: [cwFirstColor, cwSecondColor] such that
  /// `cross(cwFirstNormal, cwSecondNormal) == -normal`, preserving exact
  /// physical Rubik's cube chirality when viewed straight-on!
  final List<CubeColor> mateColors;

  /// All Speffz letters on this physical piece (2 for edge, 3 for corner).
  final List<String> pieceLetters;

  final bool isBuffer;
  final bool isTarget;

  /// Canonical Old Pochmann setup moves bringing this sticker to target UL (D) / DFR (V).
  final String canonicalSetup;

  String get canonicalUndo =>
      canonicalSetup.isEmpty ? '' : CubeMoves.inverseSequence(canonicalSetup);

  StickerKey get key => StickerKey(pos, normal);

  String get statsId => '${type.name}:$letter';

  /// Unique ID representing the physical piece regardless of sticker orientation.
  String get pieceId {
    final sorted = List<String>.from(pieceLetters)..sort();
    return '${type.name}:${sorted.join()}';
  }
}

/// Complete immutable Speffz lettering definitions for Old Pochmann
/// (White = U, Green = F, Edge buffer = UR (B/M), Corner buffer = LBU (E/A/R)).
class Speffz {
  Speffz._();

  static const String edgeBufferLetter = 'B';
  static const String edgeTargetLetter = 'D';
  static const Set<String> edgeBufferLetters = {'B', 'M'};

  static const String cornerBufferLetter = 'E';
  static const String cornerTargetLetter = 'V';
  static const Set<String> cornerBufferLetters = {'A', 'E', 'R'};

  static const Set<String> allowedEdgeSetupBases = {'L', 'Lw', 'Dw', 'D'};
  static const Set<String> allowedCornerSetupBases = {'D', 'F', 'R'};

  static const List<String> allLetters = [
    'A', 'B', 'C', 'D',
    'E', 'F', 'G', 'H',
    'I', 'J', 'K', 'L',
    'M', 'N', 'O', 'P',
    'Q', 'R', 'S', 'T',
    'U', 'V', 'W', 'X',
  ];

  /// Letters grouped by Speffz face (4 per face).
  static const Map<CubeFace, List<String>> lettersByFace = {
    CubeFace.u: ['A', 'B', 'C', 'D'],
    CubeFace.l: ['E', 'F', 'G', 'H'],
    CubeFace.f: ['I', 'J', 'K', 'L'],
    CubeFace.r: ['M', 'N', 'O', 'P'],
    CubeFace.b: ['Q', 'R', 'S', 'T'],
    CubeFace.d: ['U', 'V', 'W', 'X'],
  };

  /// Edge physical positions (12 edges), each with 2 StickerKeys.
  static const List<(String, String, Vec3, CubeFace, CubeFace)> _edgeSpecs = [
    // (letter1, letter2, pos, face1, face2)
    ('A', 'Q', Vec3(0, 1, -1), CubeFace.u, CubeFace.b),
    ('B', 'M', Vec3(1, 1, 0), CubeFace.u, CubeFace.r), // BUFFER
    ('C', 'I', Vec3(0, 1, 1), CubeFace.u, CubeFace.f),
    ('D', 'E', Vec3(-1, 1, 0), CubeFace.u, CubeFace.l), // TARGET D
    ('F', 'L', Vec3(-1, 0, 1), CubeFace.l, CubeFace.f),
    ('G', 'X', Vec3(-1, -1, 0), CubeFace.l, CubeFace.d),
    ('H', 'R', Vec3(-1, 0, -1), CubeFace.l, CubeFace.b),
    ('J', 'P', Vec3(1, 0, 1), CubeFace.f, CubeFace.r),
    ('K', 'U', Vec3(0, -1, 1), CubeFace.f, CubeFace.d),
    ('N', 'T', Vec3(1, 0, -1), CubeFace.r, CubeFace.b),
    ('O', 'V', Vec3(1, -1, 0), CubeFace.r, CubeFace.d),
    ('S', 'W', Vec3(0, -1, -1), CubeFace.b, CubeFace.d),
  ];

  /// Corner physical positions (8 corners), each with 3 StickerKeys.
  static const List<(String, String, String, Vec3, CubeFace, CubeFace, CubeFace)>
      _cornerSpecs = [
    // (l1, l2, l3, pos, f1, f2, f3)
    ('A', 'E', 'R', Vec3(-1, 1, -1), CubeFace.u, CubeFace.l, CubeFace.b), // BUF
    ('B', 'N', 'Q', Vec3(1, 1, -1), CubeFace.u, CubeFace.r, CubeFace.b),
    ('C', 'J', 'M', Vec3(1, 1, 1), CubeFace.u, CubeFace.f, CubeFace.r),
    ('D', 'F', 'I', Vec3(-1, 1, 1), CubeFace.u, CubeFace.l, CubeFace.f),
    ('G', 'L', 'U', Vec3(-1, -1, 1), CubeFace.l, CubeFace.f, CubeFace.d),
    ('H', 'S', 'X', Vec3(-1, -1, -1), CubeFace.l, CubeFace.b, CubeFace.d),
    ('K', 'P', 'V', Vec3(1, -1, 1), CubeFace.f, CubeFace.r, CubeFace.d), // TARGET V
    ('O', 'T', 'W', Vec3(1, -1, -1), CubeFace.r, CubeFace.b, CubeFace.d),
  ];

  static const Map<String, String> edgeCanonicalSetups = {
    'A': "Lw2 D' L2",
    'C': 'Lw2 D L2',
    'D': '',
    'E': "L Dw' L",
    'F': "Dw' L",
    'G': "L' Dw' L",
    'H': "Dw L'",
    'I': "Lw D' L2",
    'J': 'Dw2 L',
    'K': 'Lw D L2',
    'L': "L'",
    'N': 'Dw L',
    'O': "D' Lw D L2",
    'P': "Dw' L'",
    'Q': "Lw' D L2",
    'R': 'L',
    'S': "Lw' D' L2",
    'T': "Dw2 L'",
    'U': "D' L2",
    'V': 'D2 L2',
    'W': 'D L2',
    'X': 'L2',
  };

  static const Map<String, String> cornerCanonicalSetups = {
    'B': 'R2',
    'C': 'F2 D',
    'D': 'F2',
    'F': "F' D",
    'G': "F'",
    'H': "D' R",
    'I': "F R'",
    'J': "R'",
    'K': "F' R'",
    'L': "F2 R'",
    'M': 'F',
    'N': "R' F",
    'O': 'R2 F',
    'P': 'R F',
    'Q': "R D'",
    'S': "D F'",
    'T': 'R',
    'U': 'D',
    'V': '',
    'W': "D'",
    'X': 'D2',
  };

  static final Map<String, SpeffzSticker> _edgesByLetter = _buildEdges();
  static final Map<String, SpeffzSticker> _cornersByLetter = _buildCorners();
  static final Map<StickerKey, SpeffzSticker> _byKey = {
    for (final s in _edgesByLetter.values) s.key: s,
    for (final s in _cornersByLetter.values) s.key: s,
  };

  static List<SpeffzSticker> get edges =>
      allLetters.map((l) => _edgesByLetter[l]!).toList(growable: false);

  static List<SpeffzSticker> get corners =>
      allLetters.map((l) => _cornersByLetter[l]!).toList(growable: false);

  static List<SpeffzSticker> get nonBufferEdges =>
      edges.where((s) => !s.isBuffer).toList(growable: false);

  static List<SpeffzSticker> get nonBufferCorners =>
      corners.where((s) => !s.isBuffer).toList(growable: false);

  static SpeffzSticker edge(String letter) => _edgesByLetter[letter]!;

  static SpeffzSticker corner(String letter) => _cornersByLetter[letter]!;

  static SpeffzSticker byType(PieceType type, String letter) =>
      type == PieceType.edge ? edge(letter) : corner(letter);

  static SpeffzSticker? fromKey(StickerKey key) => _byKey[key];

  /// Returns exact CW ordering (cwFirst, cwSecond) of two adjacent normals
  /// around [mainNormal] when looking straight at the main sticker.
  static (CubeFace, CubeFace) orderCornerNeighborsCw(
    CubeFace mainFace,
    CubeFace a,
    CubeFace b,
  ) {
    final negNormal = -mainFace.normal;
    if (a.normal.cross(b.normal) == negNormal) {
      return (a, b);
    }
    return (b, a);
  }

  static Map<String, SpeffzSticker> _buildEdges() {
    final map = <String, SpeffzSticker>{};
    for (final (l1, l2, pos, f1, f2) in _edgeSpecs) {
      final isBuf = edgeBufferLetters.contains(l1);
      map[l1] = SpeffzSticker(
        letter: l1,
        type: PieceType.edge,
        face: f1,
        pos: pos,
        normal: f1.normal,
        pieceName: '${f1.code}${f2.code}',
        homeColor: f1.homeColor,
        mateColors: [f2.homeColor],
        pieceLetters: [l1, l2],
        isBuffer: isBuf,
        isTarget: l1 == edgeTargetLetter,
        canonicalSetup: edgeCanonicalSetups[l1] ?? '',
      );
      map[l2] = SpeffzSticker(
        letter: l2,
        type: PieceType.edge,
        face: f2,
        pos: pos,
        normal: f2.normal,
        pieceName: '${f2.code}${f1.code}',
        homeColor: f2.homeColor,
        mateColors: [f1.homeColor],
        pieceLetters: [l1, l2],
        isBuffer: isBuf,
        isTarget: l2 == edgeTargetLetter,
        canonicalSetup: edgeCanonicalSetups[l2] ?? '',
      );
    }
    return map;
  }

  static Map<String, SpeffzSticker> _buildCorners() {
    final map = <String, SpeffzSticker>{};
    for (final (l1, l2, l3, pos, f1, f2, f3) in _cornerSpecs) {
      final isBuf = cornerBufferLetters.contains(l1);
      final entries = [(l1, f1, f2, f3), (l2, f2, f1, f3), (l3, f3, f1, f2)];
      for (final (letter, mainF, otherA, otherB) in entries) {
        final (cw1, cw2) = orderCornerNeighborsCw(mainF, otherA, otherB);
        map[letter] = SpeffzSticker(
          letter: letter,
          type: PieceType.corner,
          face: mainF,
          pos: pos,
          normal: mainF.normal,
          pieceName: '${mainF.code}${cw1.code}${cw2.code}',
          homeColor: mainF.homeColor,
          mateColors: [cw1.homeColor, cw2.homeColor],
          pieceLetters: [l1, l2, l3],
          isBuffer: isBuf,
          isTarget: letter == cornerTargetLetter,
          canonicalSetup: cornerCanonicalSetups[letter] ?? '',
        );
      }
    }
    return map;
  }

  /// Given the colors currently on a physical edge piece (color on main sticker,
  /// color on mate sticker), returns the Speffz letter where the main sticker belongs.
  static String edgeLetterFromColors(CubeColor main, CubeColor mate) {
    for (final s in edges) {
      if (s.homeColor == main && s.mateColors.first == mate) {
        return s.letter;
      }
    }
    throw ArgumentError('Nieprawidłowe kolory krawędzi: ${main.code}/${mate.code}');
  }

  /// Given the colors currently on a physical corner piece (main color + set of 2 mates),
  /// returns the Speffz letter where the main sticker belongs.
  static String cornerLetterFromColors(
    CubeColor main,
    CubeColor mateA,
    CubeColor mateB,
  ) {
    final pair = {mateA, mateB};
    for (final s in corners) {
      if (s.homeColor == main &&
          s.mateColors.toSet().containsAll(pair) &&
          pair.length == 2) {
        return s.letter;
      }
    }
    throw ArgumentError(
      'Nieprawidłowe kolory narożnika: ${main.code}/${mateA.code}/${mateB.code}',
    );
  }

  /// Reads the destination Speffz letter for a sticker currently on [cube].
  static String targetLetterAt(CubeState cube, SpeffzSticker slot) {
    if (slot.type == PieceType.edge) {
      final mateLetter = slot.pieceLetters.firstWhere((l) => l != slot.letter);
      final mateSlot = edge(mateLetter);
      return edgeLetterFromColors(
        cube.colorAtKey(slot.key),
        cube.colorAtKey(mateSlot.key),
      );
    } else {
      final mates = slot.pieceLetters.where((l) => l != slot.letter).toList();
      return cornerLetterFromColors(
        cube.colorAtKey(slot.key),
        cube.colorAtKey(corner(mates[0]).key),
        cube.colorAtKey(corner(mates[1]).key),
      );
    }
  }
}
