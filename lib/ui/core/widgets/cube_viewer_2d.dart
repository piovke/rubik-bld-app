import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../theme/app_theme.dart';

/// Clean unfolded 2D Rubik's Cube net (U above L F R B, D below F).
class CubeViewer2D extends StatelessWidget {
  const CubeViewer2D({
    super.key,
    required this.cube,
    this.highlightedKey,
    this.secondaryHighlightedKeys = const {},
    this.stickerBadges = const {},
    this.visitedPieceIds = const {},
    this.showSpeffzFor,
    this.dimPieceType,
    this.onStickerTap,
    this.height = 250,
    this.hideLetterInSemantics = false,
  });

  final CubeState cube;
  final StickerKey? highlightedKey;
  final Set<StickerKey> secondaryHighlightedKeys;
  final Map<StickerKey, String> stickerBadges;
  final Set<String> visitedPieceIds;
  final PieceType? showSpeffzFor;
  final PieceType? dimPieceType;
  final ValueChanged<StickerKey>? onStickerTap;
  final double height;
  final bool hideLetterInSemantics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
        final faceGap = 6.0;
        final stickerGap = 2.0;
        final byWidth = (maxW - faceGap * 3 - stickerGap * 8) / 12;
        final byHeight = (height - faceGap * 2 - 22) / 9;
        final cell = math.min(byWidth, byHeight).clamp(14.0, 28.0);
        final faceSize = cell * 3 + stickerGap * 2;
        final totalW = faceSize * 4 + faceGap * 3;
        final totalH = faceSize * 3 + faceGap * 2;

        Widget buildFace(CubeFace face) {
          return _FaceGrid(
            face: face,
            cube: cube,
            cellSize: cell,
            gap: stickerGap,
            highlightedKey: highlightedKey,
            secondaryHighlightedKeys: secondaryHighlightedKeys,
            stickerBadges: stickerBadges,
            visitedPieceIds: visitedPieceIds,
            showSpeffzFor: showSpeffzFor,
            dimPieceType: dimPieceType,
            onStickerTap: onStickerTap,
            hideLetterInSemantics: hideLetterInSemantics,
          );
        }

        return SizedBox(
          height: totalH + 8,
          child: Center(
            child: SizedBox(
              width: totalW,
              height: totalH,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      SizedBox(width: faceSize + faceGap),
                      buildFace(CubeFace.u),
                      SizedBox(width: (faceSize + faceGap) * 2 - faceGap),
                    ],
                  ),
                  SizedBox(height: faceGap),
                  Row(
                    children: [
                      buildFace(CubeFace.l),
                      SizedBox(width: faceGap),
                      buildFace(CubeFace.f),
                      SizedBox(width: faceGap),
                      buildFace(CubeFace.r),
                      SizedBox(width: faceGap),
                      buildFace(CubeFace.b),
                    ],
                  ),
                  SizedBox(height: faceGap),
                  Row(
                    children: [
                      SizedBox(width: faceSize + faceGap),
                      buildFace(CubeFace.d),
                      SizedBox(width: (faceSize + faceGap) * 2 - faceGap),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FaceGrid extends StatelessWidget {
  const _FaceGrid({
    required this.face,
    required this.cube,
    required this.cellSize,
    required this.gap,
    required this.highlightedKey,
    required this.secondaryHighlightedKeys,
    required this.stickerBadges,
    required this.visitedPieceIds,
    required this.showSpeffzFor,
    required this.dimPieceType,
    required this.onStickerTap,
    required this.hideLetterInSemantics,
  });

  final CubeFace face;
  final CubeState cube;
  final double cellSize;
  final double gap;
  final StickerKey? highlightedKey;
  final Set<StickerKey> secondaryHighlightedKeys;
  final Map<StickerKey, String> stickerBadges;
  final Set<String> visitedPieceIds;
  final PieceType? showSpeffzFor;
  final PieceType? dimPieceType;
  final ValueChanged<StickerKey>? onStickerTap;
  final bool hideLetterInSemantics;

  StickerKey _keyAt(int row, int col) {
    final Vec3 pos = switch (face) {
      CubeFace.u => Vec3(col - 1, 1, row - 1),
      CubeFace.l => Vec3(-1, 1 - row, col - 1),
      CubeFace.f => Vec3(col - 1, 1 - row, 1),
      CubeFace.r => Vec3(1, 1 - row, 1 - col),
      CubeFace.b => Vec3(1 - col, 1 - row, -1),
      CubeFace.d => Vec3(col - 1, -1, 1 - row),
    };
    return StickerKey(pos, face.normal);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < 3; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) SizedBox(width: gap),
                _buildCell(r, c),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCell(int row, int col) {
    final key = _keyAt(row, col);
    final color = cube.colorAtKey(key);
    final speffz = Speffz.fromKey(key);
    final isPrimary = highlightedKey == key;
    final isSecondary = secondaryHighlightedKeys.contains(key);
    final isDimmed =
        dimPieceType != null && speffz != null && speffz.type == dimPieceType;
    final isVisited = speffz != null && visitedPieceIds.contains(speffz.pieceId);
    final badge = stickerBadges[key];
    final label = badge ??
        ((showSpeffzFor != null &&
                speffz != null &&
                speffz.type == showSpeffzFor)
            ? speffz.letter
            : (row == 1 && col == 1 ? face.code : null));

    final bg = isDimmed
        ? CubePalette.stickerColor(color).withValues(alpha: 0.22)
        : CubePalette.stickerColor(color);

    final pieceDesc = speffz == null
        ? 'środek'
        : hideLetterInSemantics
            ? speffz.type.singularPl.toLowerCase()
            : 'litera ${speffz.letter}';
    final semanticLabel =
        'Ściana ${face.code}, $pieceDesc, kolor ${color.polishName}'
        '${badge != null ? ", znacznik $badge" : ""}'
        '${isPrimary ? ", podświetlony" : ""}'
        '${isSecondary ? ", zaznaczony" : ""}'
        '${isVisited ? ", odwiedzony" : ""}';

    final cellBox = Container(
      width: cellSize,
      height: cellSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isPrimary
              ? const Color(0xFF0F172A)
              : isSecondary
                  ? const Color(0xFF0F172A)
                  : const Color(0xFF0F172A).withValues(alpha: 0.55),
          width: isPrimary
              ? 2.8
              : isSecondary
                  ? 2.2
                  : 0.8,
        ),
        boxShadow: isPrimary
            ? const [BoxShadow(color: Color(0xFF00E5FF), spreadRadius: 1.5)]
            : isSecondary
                ? const [BoxShadow(color: Color(0xFFE879F9), spreadRadius: 1.2)]
                : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isVisited && !isPrimary)
            Container(
              width: cellSize * 0.42,
              height: cellSize * 0.42,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: cellSize * 0.22,
                  height: cellSize * 0.22,
                  decoration: const BoxDecoration(
                    color: Color(0xFF38BDF8),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          if (label != null)
            badge != null
                ? Container(
                    width: cellSize * 0.72,
                    height: cellSize * 0.72,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFDE047),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: (cellSize * 0.50).clamp(8.0, 13.0),
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: (row == 1 && col == 1 && showSpeffzFor != null)
                          ? (cellSize * 0.36).clamp(7.0, 10.0)
                          : (cellSize * 0.52).clamp(8.0, 14.0),
                      fontWeight: (row == 1 && col == 1)
                          ? FontWeight.w700
                          : FontWeight.w900,
                      color: (row == 1 && col == 1 && showSpeffzFor != null)
                          ? CubePalette.textOnSticker(color).withValues(alpha: 0.48)
                          : CubePalette.textOnSticker(color),
                    ),
                  ),
        ],
      ),
    );

    if (onStickerTap == null) {
      return Semantics(label: semanticLabel, excludeSemantics: true, child: cellBox);
    }
    return Semantics(
      button: true,
      selected: isPrimary || isSecondary || isVisited,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onStickerTap!(key),
        child: cellBox,
      ),
    );
  }
}
