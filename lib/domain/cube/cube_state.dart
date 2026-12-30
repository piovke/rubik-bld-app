/// Pure 3D-coordinate representation of a 3x3x3 Rubik's Cube.
///
/// Axes (standard BLD orientation):
/// - +x = R (Red,    'R')
/// - -x = L (Orange, 'O')
/// - +y = U (White,  'W')
/// - -y = D (Yellow, 'Y')
/// - +z = F (Green,  'G')
/// - -z = B (Blue,   'B')
enum CubeColor {
  white('W', 'Biały'),
  yellow('Y', 'Żółty'),
  green('G', 'Zielony'),
  blue('B', 'Niebieski'),
  red('R', 'Czerwony'),
  orange('O', 'Pomarańczowy');

  const CubeColor(this.code, this.polishName);
  final String code;
  final String polishName;

  static CubeColor fromCode(String code) {
    return CubeColor.values.firstWhere((c) => c.code == code);
  }
}

enum CubeFace {
  u('U', 'Góra', Vec3(0, 1, 0), CubeColor.white),
  l('L', 'Lewo', Vec3(-1, 0, 0), CubeColor.orange),
  f('F', 'Przód', Vec3(0, 0, 1), CubeColor.green),
  r('R', 'Prawo', Vec3(1, 0, 0), CubeColor.red),
  b('B', 'Tył', Vec3(0, 0, -1), CubeColor.blue),
  d('D', 'Dół', Vec3(0, -1, 0), CubeColor.yellow);

  const CubeFace(this.code, this.polishName, this.normal, this.homeColor);
  final String code;
  final String polishName;
  final Vec3 normal;
  final CubeColor homeColor;

  static CubeFace fromNormal(Vec3 n) {
    return CubeFace.values.firstWhere((f) => f.normal == n);
  }

  static CubeFace fromCode(String code) {
    return CubeFace.values.firstWhere((f) => f.code == code);
  }
}

class Vec3 {
  const Vec3(this.x, this.y, this.z);

  final int x;
  final int y;
  final int z;

  int operator [](int axis) {
    if (axis == 0) return x;
    if (axis == 1) return y;
    return z;
  }

  Vec3 cross(Vec3 o) => Vec3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  Vec3 operator -() => Vec3(-x, -y, -z);

  bool get isZero => x == 0 && y == 0 && z == 0;

  @override
  bool operator ==(Object other) =>
      other is Vec3 && x == other.x && y == other.y && z == other.z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => '($x,$y,$z)';
}

class StickerKey {
  const StickerKey(this.pos, this.normal);

  final Vec3 pos;
  final Vec3 normal;

  @override
  bool operator ==(Object other) =>
      other is StickerKey && pos == other.pos && normal == other.normal;

  @override
  int get hashCode => Object.hash(pos, normal);

  @override
  String toString() => '[$pos|$normal]';
}

class CubeState {
  CubeState._(this._stickers);

  factory CubeState.solved() {
    final map = <StickerKey, CubeColor>{};
    for (final face in CubeFace.values) {
      final n = face.normal;
      for (var x = -1; x <= 1; x++) {
        for (var y = -1; y <= 1; y++) {
          for (var z = -1; z <= 1; z++) {
            if ((n.x != 0 && x == n.x) ||
                (n.y != 0 && y == n.y) ||
                (n.z != 0 && z == n.z)) {
              map[StickerKey(Vec3(x, y, z), n)] = face.homeColor;
            }
          }
        }
      }
    }
    return CubeState._(map);
  }

  final Map<StickerKey, CubeColor> _stickers;

  Map<StickerKey, CubeColor> get stickers => Map.unmodifiable(_stickers);

  CubeState clone() => CubeState._(Map<StickerKey, CubeColor>.from(_stickers));

  CubeColor colorAt(Vec3 pos, Vec3 normal) {
    final c = _stickers[StickerKey(pos, normal)];
    if (c == null) {
      throw ArgumentError('Invalid sticker key: $pos | $normal');
    }
    return c;
  }

  CubeColor colorAtKey(StickerKey key) => colorAt(key.pos, key.normal);

  void replaceStickers(Map<StickerKey, CubeColor> updated) {
    _stickers
      ..clear()
      ..addAll(updated);
  }

  bool isSolved() {
    for (final face in CubeFace.values) {
      final n = face.normal;
      for (var x = -1; x <= 1; x++) {
        for (var y = -1; y <= 1; y++) {
          for (var z = -1; z <= 1; z++) {
            if ((n.x != 0 && x == n.x) ||
                (n.y != 0 && y == n.y) ||
                (n.z != 0 && z == n.z)) {
              if (_stickers[StickerKey(Vec3(x, y, z), n)] != face.homeColor) {
                return false;
              }
            }
          }
        }
      }
    }
    return true;
  }

  bool isSolvedAnyOrientation() {
    for (final face in CubeFace.values) {
      final n = face.normal;
      final center = _stickers[StickerKey(n, n)];
      for (var x = -1; x <= 1; x++) {
        for (var y = -1; y <= 1; y++) {
          for (var z = -1; z <= 1; z++) {
            if ((n.x != 0 && x == n.x) ||
                (n.y != 0 && y == n.y) ||
                (n.z != 0 && z == n.z)) {
              if (_stickers[StickerKey(Vec3(x, y, z), n)] != center) {
                return false;
              }
            }
          }
        }
      }
    }
    return true;
  }

  bool _isPieceTypeSolved(int nonZeroCount) {
    for (final entry in _stickers.entries) {
      final p = entry.key.pos;
      final count = (p.x != 0 ? 1 : 0) + (p.y != 0 ? 1 : 0) + (p.z != 0 ? 1 : 0);
      if (count != nonZeroCount) continue;
      final home = CubeFace.fromNormal(entry.key.normal).homeColor;
      if (entry.value != home) return false;
    }
    return true;
  }

  bool areEdgesSolved() => _isPieceTypeSolved(2);

  bool areCornersSolved() => _isPieceTypeSolved(3);

  bool areCentersSolved() => _isPieceTypeSolved(1);

  bool equalsState(CubeState other) {
    if (_stickers.length != other._stickers.length) return false;
    for (final entry in _stickers.entries) {
      if (other._stickers[entry.key] != entry.value) return false;
    }
    return true;
  }

  /// Directly swap/cycle sticker colors on a mutable cube (used for generating
  /// isolated corner-only or edge-only practice states).
  void setColor(StickerKey key, CubeColor color) {
    _stickers[key] = color;
  }
}
