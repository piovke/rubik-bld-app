import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../../../domain/models/app_settings.dart';
import 'cube_viewer_3d.dart';

/// Pure 3D cube wrapper (2D toggle removed per user preference).
/// Automatically scales to fit inside bounded layouts without vertical overflow.
class CubeViewerSwitcher extends StatelessWidget {
  const CubeViewerSwitcher({
    super.key,
    required this.cube,
    this.mode = CubeViewMode.view3d,
    this.onModeChanged,
    this.highlightedKey,
    this.secondaryHighlightedKeys = const {},
    this.stickerBadges = const {},
    this.visitedPieceIds = const {},
    this.showBufferMarkers = false,
    this.showSpeffzFor,
    this.dimPieceType,
    this.onStickerTap,
    this.autoFocusKey,
    this.height = 250,
    this.hideLetterInSemantics = false,
  });

  final CubeState cube;
  final CubeViewMode mode;
  final ValueChanged<CubeViewMode>? onModeChanged;
  final StickerKey? highlightedKey;
  final Set<StickerKey> secondaryHighlightedKeys;
  final Map<StickerKey, String> stickerBadges;
  final Set<String> visitedPieceIds;
  final bool showBufferMarkers;
  final PieceType? showSpeffzFor;
  final PieceType? dimPieceType;
  final ValueChanged<StickerKey>? onStickerTap;
  final StickerKey? autoFocusKey;
  final double height;
  final bool hideLetterInSemantics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const chromeH = 44.0; // space for 3D quick angle chips
        final safeH = constraints.hasBoundedHeight
            ? (constraints.maxHeight - chromeH).clamp(60.0, height)
            : height;

        final viewer = CubeViewer3D(
          cube: cube,
          height: safeH,
          showQuickButtons: safeH >= 96,
          highlightedKey: highlightedKey,
          secondaryHighlightedKeys: secondaryHighlightedKeys,
          stickerBadges: stickerBadges,
          visitedPieceIds: visitedPieceIds,
          showBufferMarkers: showBufferMarkers,
          showSpeffzFor: showSpeffzFor,
          dimPieceType: dimPieceType,
          onStickerTap: onStickerTap,
          autoFocusKey: autoFocusKey,
        );

        if (constraints.hasBoundedHeight) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: constraints.maxWidth.isFinite ? constraints.maxWidth : 340,
              child: viewer,
            ),
          );
        }
        return viewer;
      },
    );
  }
}
