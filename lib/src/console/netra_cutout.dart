import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Notched iPhones have an inset of up to 50. Those with a Dynamic Island
/// start at 59.
const _islandMinInset = 59.0;
const _islandSize = Size(126, 37);

/// Space between the island and the end of the inset.
const _islandBottomGap = 11.0;

/// How far from the middle a camera hole may be.
const _centreTolerance = 6.0;

/// Where the front camera is, when a pill can wrap it: a Dynamic Island or one
/// centred camera hole. Null for a wide notch, a camera in the corner,
/// landscape and the web.
Rect? netraCutoutOf(MediaQueryData media) {
  if (kIsWeb || media.size.width >= media.size.height) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => _dynamicIsland(media),
    TargetPlatform.android => _cameraHole(media),
    _ => null,
  };
}

/// iOS does not tell apps where the island is, so this follows from the inset.
/// Check it on new iPhones.
Rect? _dynamicIsland(MediaQueryData media) {
  final inset = media.viewPadding.top;
  if (inset < _islandMinInset) return null;
  return Offset(
        (media.size.width - _islandSize.width) / 2,
        inset - _islandBottomGap - _islandSize.height,
      ) &
      _islandSize;
}

Rect? _cameraHole(MediaQueryData media) {
  final holes = [
    for (final feature in media.displayFeatures)
      if (feature.type == DisplayFeatureType.cutout &&
          feature.bounds.top < media.viewPadding.top)
        feature.bounds,
  ];
  if (holes.length != 1) return null;
  final hole = holes.single;
  if (hole.isEmpty ||
      (hole.center.dx - media.size.width / 2).abs() > _centreTolerance ||
      hole.width > media.size.width / 5) {
    return null;
  }
  // Android's bounds may reach up to the edge of the screen. The hole itself is
  // about as high as it is wide.
  return Rect.fromLTRB(
    hole.left,
    max(hole.top, hole.bottom - hole.width),
    hole.right,
    hole.bottom,
  );
}
