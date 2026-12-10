// ─────────────────────────────────────────────────────────────────────────────
// PLACEHOLDER. Not part of the LemonSlice call. Do not copy this into your app.
// Everything in this folder stands in for the app around the call.
// The real part is `call_screen.dart` and `lemonslice/`.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/widgets.dart';

/// The few grays the placeholder screens are drawn in. They are kept plain on purpose: no
/// color and no styling, so nobody takes them for finished design. White is kept for the
/// one control that leads to the real part, the call.
abstract final class Gray {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF1C1C1E);
  static const surfaceRaised = Color(0xFF2C2C2E);
  static const text = Color(0xFFD1D1D6);
  static const muted = Color(0xFF636366);

  /// The control that opens the call.
  static const real = Color(0xFFFFFFFF);
}
