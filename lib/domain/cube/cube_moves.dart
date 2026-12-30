import 'cube_state.dart';

/// Fixed Old Pochmann algorithms.
class OldPochmannAlgs {
  OldPochmannAlgs._();

  /// T-perm variant: swaps UR (buffer B) <-> UL (target D), plus corners UBR <-> UFR.
  static const String edgeSwap = "R U R' U' R' F R2 U' R' U' R U R' F'";

  /// Modified Y-perm: swaps LBU (buffer E) <-> DFR (target V), plus edges UL <-> UB.
  static const String cornerSwap = "R U' R' U' R U R' F' R U R' U' R' F R";

  /// Ra-perm parity: run between edges and corners when both memos are odd.
  static const String parity = "R U' R' U' R U R D R' U' R D' R' U2 R' U'";

  static const Map<String, String> macros = {
    '[E]': edgeSwap,
    '[C]': cornerSwap,
    '[P]': parity,
  };
}

class _MoveDef {
  const _MoveDef(this.axis, this.layers, this.rotateCw);

  final int axis;
  final Set<int> layers;
  final Vec3 Function(Vec3) rotateCw;
}

Vec3 _rotU(Vec3 v) => Vec3(-v.z, v.y, v.x);
Vec3 _rotD(Vec3 v) => Vec3(v.z, v.y, -v.x);
Vec3 _rotR(Vec3 v) => Vec3(v.x, v.z, -v.y);
Vec3 _rotL(Vec3 v) => Vec3(v.x, -v.z, v.y);
Vec3 _rotF(Vec3 v) => Vec3(v.y, -v.x, v.z);
Vec3 _rotB(Vec3 v) => Vec3(-v.y, v.x, v.z);

final Map<String, _MoveDef> _moveDefs = {
  'U': _MoveDef(1, {1}, _rotU),
  'Uw': _MoveDef(1, {0, 1}, _rotU),
  'D': _MoveDef(1, {-1}, _rotD),
  'Dw': _MoveDef(1, {-1, 0}, _rotD),
  'R': _MoveDef(0, {1}, _rotR),
  'Rw': _MoveDef(0, {0, 1}, _rotR),
  'L': _MoveDef(0, {-1}, _rotL),
  'Lw': _MoveDef(0, {-1, 0}, _rotL),
  'F': _MoveDef(2, {1}, _rotF),
  'Fw': _MoveDef(2, {0, 1}, _rotF),
  'B': _MoveDef(2, {-1}, _rotB),
  'Bw': _MoveDef(2, {-1, 0}, _rotB),
  'M': _MoveDef(0, {0}, _rotL),
  'E': _MoveDef(1, {0}, _rotD),
  'S': _MoveDef(2, {0}, _rotF),
  'x': _MoveDef(0, {-1, 0, 1}, _rotR),
  'y': _MoveDef(1, {-1, 0, 1}, _rotU),
  'z': _MoveDef(2, {-1, 0, 1}, _rotF),
};

class CubeMoves {
  CubeMoves._();

  static final Set<String> validBases = _moveDefs.keys.toSet();

  static String baseMove(String token) {
    if (token.endsWith('2') || token.endsWith("'")) {
      return token.substring(0, token.length - 1);
    }
    return token;
  }

  static bool isValidToken(String token) {
    return _moveDefs.containsKey(baseMove(token));
  }

  static String invertMove(String token) {
    final t = token.trim();
    if (t.endsWith('2')) return t;
    if (t.endsWith("'")) return t.substring(0, t.length - 1);
    return "$t'";
  }

  static List<String> tokenize(String seq) {
    final trimmed = seq.trim();
    if (trimmed.isEmpty) return const [];
    final out = <String>[];
    for (final raw in trimmed.split(RegExp(r'\s+'))) {
      final macro = OldPochmannAlgs.macros[raw];
      if (macro != null) {
        out.addAll(macro.split(RegExp(r'\s+')));
      } else {
        out.add(raw);
      }
    }
    return out;
  }

  static List<String> inverseTokens(List<String> tokens) {
    return tokens.reversed.map(invertMove).toList();
  }

  static String inverseSequence(String seq) {
    final tokens = seq.trim().isEmpty
        ? const <String>[]
        : seq.trim().split(RegExp(r'\s+'));
    return inverseTokens(tokens).join(' ');
  }

  static void applyMove(CubeState cube, String token) {
    final String base;
    final int turns;
    if (token.endsWith('2')) {
      base = token.substring(0, token.length - 1);
      turns = 2;
    } else if (token.endsWith("'")) {
      base = token.substring(0, token.length - 1);
      turns = 3;
    } else {
      base = token;
      turns = 1;
    }
    final def = _moveDefs[base];
    if (def == null) {
      throw ArgumentError('Nieznany ruch: $token');
    }

    var current = Map<StickerKey, CubeColor>.from(cube.stickers);
    for (var i = 0; i < turns; i++) {
      final next = <StickerKey, CubeColor>{};
      for (final entry in current.entries) {
        final key = entry.key;
        if (def.layers.contains(key.pos[def.axis])) {
          next[StickerKey(def.rotateCw(key.pos), def.rotateCw(key.normal))] =
              entry.value;
        } else {
          next[key] = entry.value;
        }
      }
      current = next;
    }
    cube.replaceStickers(current);
  }

  static int applySequence(CubeState cube, String seq) {
    final tokens = tokenize(seq);
    for (final tok in tokens) {
      applyMove(cube, tok);
    }
    return tokens.length;
  }

  static int applyTokens(CubeState cube, List<String> tokens) {
    for (final tok in tokens) {
      applyMove(cube, tok);
    }
    return tokens.length;
  }

  static String formatSequence(List<String> tokens) => tokens.join(' ');
}
