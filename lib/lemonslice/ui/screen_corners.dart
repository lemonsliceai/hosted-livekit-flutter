import 'package:flutter/widgets.dart';

/// The corner radius of each iPhone display, by screen size in points (portrait).
///
/// iOS has no public way to ask for this, so it is a table. Where two phones share a size
/// but not a radius, the value sits between them. When Apple ships a new screen size, add a
/// row: until then that phone gets the fallback, which looks fine, just not matched.
const Map<String, double> _displayRadius = {
  '375x812': 41, // X, XS, 11 Pro (39) and 12 mini, 13 mini (44)
  '414x896': 40, // XS Max, 11 Pro Max (39) and XR, 11 (41.5)
  '390x844': 47, // 12, 12 Pro, 13, 13 Pro, 14, 16e
  '428x926': 53, // 12 Pro Max, 13 Pro Max, 14 Plus
  '393x852': 55, // 14 Pro, 15, 15 Pro, 16
  '430x932': 55, // 14 Pro Max, 15 Plus, 15 Pro Max, 16 Plus
  '402x874': 62, // 16 Pro, 17, 17 Pro
  '440x956': 62, // 16 Pro Max, 17 Pro Max
  '420x912': 62, // Air
};

/// The radius that makes a corner run parallel to the screen's own corner, for something
/// that sits [inset] points in from the screen edges. Never less than [fallback], which is
/// also what an unknown screen gets.
double screenMatchedRadius(BuildContext context, double inset, double fallback) {
  final size = View.of(context).physicalSize / View.of(context).devicePixelRatio;
  final short = size.shortestSide.round();
  final long = size.longestSide.round();
  final display = _displayRadius['${short}x$long'];
  if (display == null) return fallback;
  return display - inset > fallback ? display - inset : fallback;
}
