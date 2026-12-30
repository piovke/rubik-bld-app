import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/cube/speffz.dart';
import '../theme/app_theme.dart';

/// Draws an isolated Rubik's cubelet (edge or corner) in the Speedcube 3D style:
/// matte-black rounded plastic shell with inset rounded glossy stickers and a
/// subtle top-left sheen, preserving 100% physically accurate chirality and
/// rotating cleanly by 0°, 90°, 180°, or 270° clockwise.
class SinglePieceWidget extends StatelessWidget {
  const SinglePieceWidget({
    super.key,
    required this.sticker,
    this.quarterTurns = 0,
    this.size = 180,
    this.showMainIndicator = false,
  });

  final SpeffzSticker sticker;
  final int quarterTurns;
  final double size;
  final bool showMainIndicator;

  @override
  Widget build(BuildContext context) {
    final adjText = sticker.type == PieceType.edge
        ? 'drugi kolor ${sticker.mateColors.first.polishName}'
        : 'boczne zgodnie z ruchem wskazówek zegara: ${sticker.mateColors.map((c) => c.polishName).join(', ')}';
    return Semantics(
      image: true,
      label:
          '${sticker.type.singularPl}, obrót ${quarterTurns * 90}°: główny kolor ${sticker.homeColor.polishName}, $adjText',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _SinglePiecePainter(
            sticker: sticker,
            quarterTurns: quarterTurns % 4,
            showMainIndicator: showMainIndicator,
          ),
        ),
      ),
    );
  }
}

class _SinglePiecePainter extends CustomPainter {
  const _SinglePiecePainter({
    required this.sticker,
    required this.quarterTurns,
    required this.showMainIndicator,
  });

  final SpeffzSticker sticker;
  final int quarterTurns;
  final bool showMainIndicator;

  Color _shade(Color c, double factor) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness * factor).clamp(0.06, 0.96))
        .toColor();
  }

  /// Insets a convex quad toward its centroid and rounds its corners softly.
  Path _roundedInsetQuad(List<Offset> pts, double insetFrac, double radius) {
    final cx = pts.fold<double>(0, (s, p) => s + p.dx) / pts.length;
    final cy = pts.fold<double>(0, (s, p) => s + p.dy) / pts.length;
    final c = Offset(cx, cy);
    final inset = pts
        .map((p) => Offset(
              p.dx + (c.dx - p.dx) * insetFrac,
              p.dy + (c.dy - p.dy) * insetFrac,
            ))
        .toList();

    final path = Path();
    for (var i = 0; i < inset.length; i++) {
      final prev = inset[(i - 1 + inset.length) % inset.length];
      final cur = inset[i];
      final next = inset[(i + 1) % inset.length];
      final v1 = prev - cur;
      final v2 = next - cur;
      final d1 = v1.distance;
      final d2 = v2.distance;
      final r = math.min(radius, math.min(d1, d2) * 0.32);
      final p1 = cur + v1 / (d1 == 0 ? 1 : d1) * r;
      final p2 = cur + v2 / (d2 == 0 ? 1 : d2) * r;
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(cur.dx, cur.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  void _paintFacet({
    required Canvas canvas,
    required List<Offset> shellQuad,
    required Color baseColor,
    required bool isMain,
    required double side,
    required double shadeFactor,
  }) {
    final shellPath = Path()..addPolygon(shellQuad, true);

    canvas.drawPath(
      shellPath,
      Paint()..color = isMain ? const Color(0xFF141821) : const Color(0xFF0D1017),
    );
    canvas.drawPath(
      shellPath,
      Paint()
        ..color = const Color(0xFF2B3447)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );

    final stickerPath = _roundedInsetQuad(
      shellQuad,
      isMain ? 0.13 : 0.16,
      side * (isMain ? 0.065 : 0.042),
    );
    final bounds = stickerPath.getBounds();
    final fillColor = _shade(baseColor, shadeFactor);
    canvas.drawPath(
      stickerPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_shade(fillColor, 1.08), _shade(fillColor, 0.88)],
        ).createShader(bounds),
    );
    canvas.drawPath(
      stickerPath,
      Paint()
        ..color = Colors.white.withValues(alpha: isMain ? 0.28 : 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    if (isMain) {
      canvas.save();
      canvas.clipPath(stickerPath);
      final sheen = Path()
        ..moveTo(bounds.left, bounds.top)
        ..lineTo(bounds.left + bounds.width * 0.72, bounds.top)
        ..lineTo(bounds.left, bounds.top + bounds.height * 0.56)
        ..close();
      canvas.drawPath(
        sheen,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.24),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(bounds),
      );
      canvas.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final cx = size.width / 2;
    final cy = size.height / 2;

    canvas.save();
    canvas.translate(cx, cy);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, side * 0.36),
        width: side * 0.66,
        height: side * 0.14,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    canvas.rotate(quarterTurns * math.pi / 2);

    final mainSize = side * 0.48;
    final half = mainSize / 2;
    final flapDepth = side * 0.20;
    final taper = mainSize * 0.14;

    if (sticker.type == PieceType.edge) {
      final shiftY = flapDepth * 0.48;
      final frontRect = Rect.fromLTWH(-half, -half + shiftY, mainSize, mainSize);
      final topFlap = [
        Offset(frontRect.left, frontRect.top),
        Offset(frontRect.right, frontRect.top),
        Offset(frontRect.right - taper, frontRect.top - flapDepth),
        Offset(frontRect.left + taper, frontRect.top - flapDepth),
      ];
      final frontQuad = [
        frontRect.topLeft,
        frontRect.topRight,
        frontRect.bottomRight,
        frontRect.bottomLeft,
      ];

      _paintFacet(
        canvas: canvas,
        shellQuad: topFlap,
        baseColor: CubePalette.stickerColor(sticker.mateColors[0]),
        isMain: false,
        side: side,
        shadeFactor: 0.90,
      );
      _paintFacet(
        canvas: canvas,
        shellQuad: frontQuad,
        baseColor: CubePalette.stickerColor(sticker.homeColor),
        isMain: true,
        side: side,
        shadeFactor: 1.0,
      );

      if (showMainIndicator) {
        _drawIndicator(canvas, frontRect.center, mainSize * 0.10);
      }
    } else {
      final shiftX = -flapDepth * 0.42;
      final shiftY = flapDepth * 0.42;
      final frontRect =
          Rect.fromLTWH(-half + shiftX, -half + shiftY, mainSize, mainSize);

      final dx = flapDepth * 0.85;
      final dy = -flapDepth * 0.72;

      final topFlap = [
        Offset(frontRect.left, frontRect.top),
        Offset(frontRect.right, frontRect.top),
        Offset(frontRect.right + dx, frontRect.top + dy),
        Offset(frontRect.left + dx, frontRect.top + dy),
      ];
      final rightFlap = [
        Offset(frontRect.right, frontRect.top),
        Offset(frontRect.right + dx, frontRect.top + dy),
        Offset(frontRect.right + dx, frontRect.bottom + dy),
        Offset(frontRect.right, frontRect.bottom),
      ];
      final frontQuad = [
        frontRect.topLeft,
        frontRect.topRight,
        frontRect.bottomRight,
        frontRect.bottomLeft,
      ];

      _paintFacet(
        canvas: canvas,
        shellQuad: topFlap,
        baseColor: CubePalette.stickerColor(sticker.mateColors[0]),
        isMain: false,
        side: side,
        shadeFactor: 0.94,
      );
      _paintFacet(
        canvas: canvas,
        shellQuad: rightFlap,
        baseColor: CubePalette.stickerColor(sticker.mateColors[1]),
        isMain: false,
        side: side,
        shadeFactor: 0.82,
      );
      _paintFacet(
        canvas: canvas,
        shellQuad: frontQuad,
        baseColor: CubePalette.stickerColor(sticker.homeColor),
        isMain: true,
        side: side,
        shadeFactor: 1.0,
      );

      if (showMainIndicator) {
        _drawIndicator(canvas, frontRect.center, mainSize * 0.10);
      }
    }

    canvas.restore();
  }

  void _drawIndicator(Canvas canvas, Offset center, double radius) {
    final fill = Paint()
      ..color =
          CubePalette.textOnSticker(sticker.homeColor).withValues(alpha: 0.65);
    canvas.drawCircle(center, radius, fill);
  }

  @override
  bool shouldRepaint(covariant _SinglePiecePainter oldDelegate) =>
      oldDelegate.sticker.letter != sticker.letter ||
      oldDelegate.sticker.type != sticker.type ||
      oldDelegate.quarterTurns != quarterTurns ||
      oldDelegate.showMainIndicator != showMainIndicator;
}
