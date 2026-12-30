import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/l10n/app_strings.dart';
import '../theme/app_theme.dart';

class _ProjectedSticker {
  const _ProjectedSticker({
    required this.key,
    required this.polygon,
    required this.center,
    required this.depth,
    required this.color,
    required this.normalZ,
  });

  final StickerKey key;
  final List<Offset> polygon;
  final Offset center;
  final double depth;
  final CubeColor color;
  final double normalZ;
}

class _Pt3 {
  const _Pt3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}

/// Interactive rotatable 3D Rubik's Cube viewer rendered on a lightweight Canvas.
/// Drag to rotate for inspection (no layer turning). Supports highlighting,
/// Speffz letter overlays, visited markers ("znaczniki palców"), dimming of
/// non-relevant pieces, and sticker tap hit-testing.
class CubeViewer3D extends StatefulWidget {
  const CubeViewer3D({
    super.key,
    required this.cube,
    this.highlightedKey,
    this.secondaryHighlightedKeys = const {},
    this.stickerBadges = const {},
    this.visitedPieceIds = const {},
    this.showBufferMarkers = false,
    this.showSpeffzFor,
    this.dimPieceType,
    this.showQuickButtons = true,
    this.onStickerTap,
    this.height = 270,
    this.autoFocusKey,
  });

  final CubeState cube;
  final StickerKey? highlightedKey;
  final Set<StickerKey> secondaryHighlightedKeys;
  final Map<StickerKey, String> stickerBadges;
  final Set<String> visitedPieceIds;
  final bool showBufferMarkers;
  final PieceType? showSpeffzFor;
  final PieceType? dimPieceType;
  final bool showQuickButtons;
  final ValueChanged<StickerKey>? onStickerTap;
  final double height;
  final StickerKey? autoFocusKey;

  @override
  State<CubeViewer3D> createState() => _CubeViewer3DState();
}

/// Pan recognizer that immediately wins the gesture arena over parent
/// scrollable containers ([ListView], [TabBarView]) so vertical, horizontal,
/// and diagonal drags starting on the 3D cube always rotate the cube.
class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void rejectGesture(int pointer) {
    acceptGesture(pointer);
  }
}

class _CubeViewer3DState extends State<CubeViewer3D> {
  // Default view: White on top (U), Green on front (F), Red slightly visible on right (R).
  static const double _defaultYaw = -0.52;
  static const double _defaultPitch = 0.48;

  double _yaw = _defaultYaw;
  double _pitch = _defaultPitch;
  List<_ProjectedSticker> _lastProjected = const [];
  StickerKey? _lastAutoFocus;
  Offset? _pointerDownPos;
  double _totalPanDist = 0;

  @override
  void initState() {
    super.initState();
    _maybeFocus(widget.autoFocusKey);
  }

  @override
  void didUpdateWidget(covariant CubeViewer3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoFocusKey != oldWidget.autoFocusKey &&
        widget.autoFocusKey != null) {
      _maybeFocus(widget.autoFocusKey);
    }
  }

  void _maybeFocus(StickerKey? key) {
    if (key == null || key == _lastAutoFocus) return;
    _lastAutoFocus = key;
    final face = CubeFace.fromNormal(key.normal);
    switch (face) {
      case CubeFace.f:
        _yaw = -0.35;
        _pitch = 0.35;
      case CubeFace.u:
        _yaw = -0.38;
        _pitch = 0.95;
      case CubeFace.r:
        _yaw = -1.15;
        _pitch = 0.38;
      case CubeFace.l:
        _yaw = 1.15;
        _pitch = 0.38;
      case CubeFace.b:
        _yaw = 2.65;
        _pitch = 0.38;
      case CubeFace.d:
        _yaw = -0.38;
        _pitch = -0.95;
    }
  }

  void _setAngle(double yaw, double pitch) {
    setState(() {
      _yaw = yaw;
      _pitch = pitch;
    });
  }

  void _handleTapLocal(Offset p) {
    final cb = widget.onStickerTap;
    if (cb == null) return;
    // Check closest-first (reverse draw order).
    for (var i = _lastProjected.length - 1; i >= 0; i--) {
      final item = _lastProjected[i];
      if (_pointInPolygon(p, item.polygon)) {
        cb(item.key);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: AppStrings.t(
            'Interactive 3D cube model. Drag to rotate the view.',
            'Interaktywny model kostki 3D. Przeciągnij, aby obrócić widok.',
          ),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                _pointerDownPos = e.localPosition;
                _totalPanDist = 0;
              },
              onPointerUp: (e) {
                if (_totalPanDist < 10.0 && _pointerDownPos != null) {
                  _handleTapLocal(e.localPosition);
                }
                _pointerDownPos = null;
              },
              onPointerCancel: (_) {
                _pointerDownPos = null;
              },
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  _EagerPanGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                          _EagerPanGestureRecognizer>(
                    () => _EagerPanGestureRecognizer(),
                    (_EagerPanGestureRecognizer instance) {
                      instance
                        ..dragStartBehavior = DragStartBehavior.down
                        ..onUpdate = (details) {
                          _totalPanDist += details.delta.distance;
                          setState(() {
                            _yaw += details.delta.dx * 0.011;
                            _pitch = (_pitch + details.delta.dy * 0.011)
                                .clamp(-1.45, 1.45);
                          });
                        };
                    },
                  ),
                },
                child: CustomPaint(
                  painter: _Cube3DPainter(
                    cube: widget.cube,
                    yaw: _yaw,
                    pitch: _pitch,
                    highlightedKey: widget.highlightedKey,
                    secondaryHighlightedKeys: widget.secondaryHighlightedKeys,
                    stickerBadges: widget.stickerBadges,
                    visitedPieceIds: widget.visitedPieceIds,
                    showBufferMarkers: widget.showBufferMarkers,
                    showSpeffzFor: widget.showSpeffzFor,
                    dimPieceType: widget.dimPieceType,
                    onProjected: (list) => _lastProjected = list,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.showQuickButtons)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                _AngleChip(
                  label: 'Reset U/F',
                  icon: Icons.refresh_rounded,
                  onTap: () => _setAngle(_defaultYaw, _defaultPitch),
                ),
                _AngleChip(
                  label: AppStrings.t('Back B/L', 'Tył B/L'),
                  icon: Icons.flip_camera_android_rounded,
                  onTap: () => _setAngle(2.55, 0.42),
                ),
                _AngleChip(
                  label: AppStrings.t('Bottom D', 'Dół D'),
                  icon: Icons.arrow_downward_rounded,
                  onTap: () => _setAngle(-0.42, -0.92),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AngleChip extends StatelessWidget {
  const _AngleChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ActionChip(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      labelPadding: const EdgeInsets.only(left: 2, right: 6),
      avatar: Icon(icon, size: 15, color: scheme.onSurfaceVariant),
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onPressed: onTap,
    );
  }
}

class _Cube3DPainter extends CustomPainter {
  _Cube3DPainter({
    required this.cube,
    required this.yaw,
    required this.pitch,
    required this.highlightedKey,
    required this.secondaryHighlightedKeys,
    required this.stickerBadges,
    required this.visitedPieceIds,
    required this.showBufferMarkers,
    required this.showSpeffzFor,
    required this.dimPieceType,
    required this.onProjected,
  });

  final CubeState cube;
  final double yaw;
  final double pitch;
  final StickerKey? highlightedKey;
  final Set<StickerKey> secondaryHighlightedKeys;
  final Map<StickerKey, String> stickerBadges;
  final Set<String> visitedPieceIds;
  final bool showBufferMarkers;
  final PieceType? showSpeffzFor;
  final PieceType? dimPieceType;
  final ValueChanged<List<_ProjectedSticker>> onProjected;

  _Pt3 _rotate(_Pt3 p) {
    final cy = math.cos(yaw);
    final sy = math.sin(yaw);
    final cp = math.cos(pitch);
    final sp = math.sin(pitch);

    final x1 = p.x * cy + p.z * sy;
    final z1 = -p.x * sy + p.z * cy;
    final y1 = p.y;

    final y2 = y1 * cp - z1 * sp;
    final z2 = y1 * sp + z1 * cp;
    return _Pt3(x1, y2, z2);
  }

  Offset _project(_Pt3 p, Size size, double scaleBase) {
    const dist = 6.2;
    final s = scaleBase * (dist / (dist - p.z));
    return Offset(size.width / 2 + p.x * s, size.height / 2 - p.y * s);
  }

  List<_Pt3> _stickerCorners3D(StickerKey key) {
    const half = 0.44;
    final cx = key.pos.x.toDouble();
    final cy = key.pos.y.toDouble();
    final cz = key.pos.z.toDouble();
    final n = key.normal;

    if (n.x != 0) {
      final px = n.x * 1.5;
      return [
        _Pt3(px, cy - half, cz - half),
        _Pt3(px, cy + half, cz - half),
        _Pt3(px, cy + half, cz + half),
        _Pt3(px, cy - half, cz + half),
      ];
    } else if (n.y != 0) {
      final py = n.y * 1.5;
      return [
        _Pt3(cx - half, py, cz - half),
        _Pt3(cx + half, py, cz - half),
        _Pt3(cx + half, py, cz + half),
        _Pt3(cx - half, py, cz + half),
      ];
    } else {
      final pz = n.z * 1.5;
      return [
        _Pt3(cx - half, cy - half, pz),
        _Pt3(cx + half, cy - half, pz),
        _Pt3(cx + half, cy + half, pz),
        _Pt3(cx - half, cy + half, pz),
      ];
    }
  }

  List<_Pt3> _faceBack3D(CubeFace face) {
    const h = 1.5;
    return switch (face) {
      CubeFace.r => const [
          _Pt3(h, -h, -h),
          _Pt3(h, h, -h),
          _Pt3(h, h, h),
          _Pt3(h, -h, h),
        ],
      CubeFace.l => const [
          _Pt3(-h, -h, -h),
          _Pt3(-h, h, -h),
          _Pt3(-h, h, h),
          _Pt3(-h, -h, h),
        ],
      CubeFace.u => const [
          _Pt3(-h, h, -h),
          _Pt3(h, h, -h),
          _Pt3(h, h, h),
          _Pt3(-h, h, h),
        ],
      CubeFace.d => const [
          _Pt3(-h, -h, -h),
          _Pt3(h, -h, -h),
          _Pt3(h, -h, h),
          _Pt3(-h, -h, h),
        ],
      CubeFace.f => const [
          _Pt3(-h, -h, h),
          _Pt3(h, -h, h),
          _Pt3(h, h, h),
          _Pt3(-h, h, h),
        ],
      CubeFace.b => const [
          _Pt3(-h, -h, -h),
          _Pt3(h, -h, -h),
          _Pt3(h, h, -h),
          _Pt3(-h, h, -h),
        ],
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scaleBase = math.min(size.width, size.height) * 0.195;

    // Draw dark plastic backing faces first.
    final bodyPaint = Paint()..color = const Color(0xFF0A0F1A);
    final bodyBorder = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;

    final visibleFaces = <(CubeFace, double, List<Offset>)>[];
    for (final face in CubeFace.values) {
      final rn = _rotate(_Pt3(
        face.normal.x.toDouble(),
        face.normal.y.toDouble(),
        face.normal.z.toDouble(),
      ));
      if (rn.z <= 0.01) continue;
      final pts3 = _faceBack3D(face).map(_rotate).toList();
      final poly = pts3.map((p) => _project(p, size, scaleBase)).toList();
      final avgZ = pts3.fold<double>(0, (s, p) => s + p.z) / 4;
      visibleFaces.add((face, avgZ, poly));
    }
    visibleFaces.sort((a, b) => a.$2.compareTo(b.$2));
    for (final (_, _, poly) in visibleFaces) {
      final path = Path()..addPolygon(poly, true);
      canvas.drawPath(path, bodyPaint);
      canvas.drawPath(path, bodyBorder);
    }

    // Draw visible stickers sorted by depth.
    final projected = <_ProjectedSticker>[];
    for (final entry in cube.stickers.entries) {
      final key = entry.key;
      final rn = _rotate(_Pt3(
        key.normal.x.toDouble(),
        key.normal.y.toDouble(),
        key.normal.z.toDouble(),
      ));
      if (rn.z <= 0.02) continue;

      final pts3 = _stickerCorners3D(key).map(_rotate).toList();
      final poly = pts3.map((p) => _project(p, size, scaleBase)).toList();
      final avgZ = pts3.fold<double>(0, (s, p) => s + p.z) / 4;
      final center = Offset(
        poly.fold<double>(0, (s, o) => s + o.dx) / 4,
        poly.fold<double>(0, (s, o) => s + o.dy) / 4,
      );
      projected.add(_ProjectedSticker(
        key: key,
        polygon: poly,
        center: center,
        depth: avgZ,
        color: entry.value,
        normalZ: rn.z,
      ));
    }
    projected.sort((a, b) => a.depth.compareTo(b.depth));
    onProjected(projected);

    for (final s in projected) {
      final speffz = Speffz.fromKey(s.key);
      final isDimmed = dimPieceType != null &&
          speffz != null &&
          speffz.type == dimPieceType;
      final isPrimary = highlightedKey == s.key;
      final isSecondary = secondaryHighlightedKeys.contains(s.key);
      final isVisited =
          speffz != null && visitedPieceIds.contains(speffz.pieceId);

      // Subtle lighting factor from normalZ.
      final baseColor = CubePalette.stickerColor(s.color);
      final shade = (0.86 + 0.14 * s.normalZ.clamp(0.0, 1.0));
      var drawColor = Color.fromARGB(
        255,
        (baseColor.r * 255 * shade).round().clamp(0, 255),
        (baseColor.g * 255 * shade).round().clamp(0, 255),
        (baseColor.b * 255 * shade).round().clamp(0, 255),
      );
      if (isDimmed) {
        drawColor = Color.lerp(drawColor, const Color(0xFF141B2D), 0.78)!;
      }

      final path = Path()..addPolygon(s.polygon, true);
      canvas.drawPath(path, Paint()..color = drawColor);

      // Compute letter/badge overlay first so bullseye dot doesn't clutter text.
      final badge = stickerBadges[s.key];
      final letterOverlay = badge ??
          ((showSpeffzFor != null &&
                  speffz != null &&
                  speffz.type == showSpeffzFor)
              ? speffz.letter
              : null);
      final perspScale = 0.45 + 0.55 * s.normalZ.clamp(0.0, 1.0);

      if (isPrimary) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF00E5FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.0
            ..strokeJoin = StrokeJoin.round,
        );
        if (letterOverlay == null) {
          canvas.drawCircle(
            s.center,
            scaleBase * 0.16 * perspScale,
            Paint()..color = const Color(0xFF00E5FF),
          );
          canvas.drawCircle(
            s.center,
            scaleBase * 0.08 * perspScale,
            Paint()..color = const Color(0xFF0F172A),
          );
        }
      } else if (isSecondary) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFE879F9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..strokeJoin = StrokeJoin.round,
        );
      }

      // Visited "finger marker" dot.
      if (isVisited && !isPrimary && letterOverlay == null) {
        canvas.drawCircle(
          s.center,
          scaleBase * 0.14 * perspScale,
          Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.78),
        );
        canvas.drawCircle(
          s.center,
          scaleBase * 0.085 * perspScale,
          Paint()..color = const Color(0xFF38BDF8),
        );
      } else if (showBufferMarkers &&
          speffz != null &&
          speffz.isBuffer &&
          !isVisited &&
          !isPrimary &&
          letterOverlay == null) {
        final r = scaleBase * 0.13 * perspScale;
        canvas.drawCircle(
          s.center,
          r,
          Paint()
            ..color = const Color(0xFF0F172A).withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.6,
        );
        canvas.drawCircle(
          s.center,
          r,
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      if (letterOverlay != null && s.normalZ >= 0.16) {
        final tp = TextPainter(
          text: TextSpan(
            text: letterOverlay,
            style: TextStyle(
              color: badge != null
                  ? const Color(0xFF0F172A)
                  : CubePalette.textOnSticker(s.color),
              fontSize: (scaleBase * 0.40 * perspScale).clamp(8.5, 16.5),
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        if (badge != null) {
          canvas.drawCircle(
            s.center,
            scaleBase * 0.24 * perspScale,
            Paint()..color = const Color(0xFFFDE047),
          );
        }
        tp.paint(canvas, s.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Cube3DPainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.cube != cube ||
      oldDelegate.highlightedKey != highlightedKey ||
      oldDelegate.secondaryHighlightedKeys != secondaryHighlightedKeys ||
      oldDelegate.stickerBadges != stickerBadges ||
      oldDelegate.visitedPieceIds != visitedPieceIds ||
      oldDelegate.showBufferMarkers != showBufferMarkers ||
      oldDelegate.showSpeffzFor != showSpeffzFor ||
      oldDelegate.dimPieceType != dimPieceType;
}

bool _pointInPolygon(Offset point, List<Offset> polygon) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final xi = polygon[i].dx;
    final yi = polygon[i].dy;
    final xj = polygon[j].dx;
    final yj = polygon[j].dy;

    final intersect = ((yi > point.dy) != (yj > point.dy)) &&
        (point.dx < (xj - xi) * (point.dy - yi) / ((yj - yi) == 0 ? 1e-9 : (yj - yi)) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}
