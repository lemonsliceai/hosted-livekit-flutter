import 'package:flutter/widgets.dart';

/// Colors and sizes for the call. The design is dark only: the avatar is the content,
/// and the controls float over it.
abstract final class LsTheme {
  /// Behind and around the video.
  static const canvas = Color(0xFF0A0A0A);

  /// Shown in the video frame before the portrait loads.
  static const videoFallback = Color(0xFF171717);

  static const fg = Color(0xFFFFFFFF);
  static const fgMuted = Color(0x80FFFFFF);

  /// Field labels that sit over the portrait.
  static const label = Color(0xBFFFFFFF);
  static const placeholder = Color(0x66FFFFFF);
  static const error = Color(0xFFFCA5A5);

  /// The edge of a floating surface.
  static const hairline = Color(0x26FFFFFF);

  /// Fill over the blur.
  static const surface = Color(0x4D626262);
  static const surfaceSolid = Color(0xFF262626);

  /// Round buttons in the call controls.
  static const control = Color(0x1AFFFFFF);
  static const controlOn = Color(0xFFFFFFFF);
  static const controlOnFg = Color(0xFF0A0A0A);
  static const hangup = Color(0xCCFF0000);

  /// The slashed microphone while muted.
  static const micOff = Color(0xFFFF453A);

  /// Start call and Send.
  static const primary = Color(0xFFFFFFFF);
  static const primaryFg = Color(0xFF000000);

  /// Suggestion pills and the message field.
  static const pill = Color(0x4D626262);
  static const pillBorder = Color(0x1AFFFFFF);
  static const handle = Color(0x80FFFFFF);

  static const bubbleOut = Color(0xFFFFFFFF);
  static const bubbleOutFg = Color(0xFF0A0A0A);
}

/// The one text size in the call. Weight and color carry the hierarchy.
const TextStyle lsText = TextStyle(
  fontSize: 16,
  height: 1.5,
  color: LsTheme.fg,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.w400,
);

/// How far the system's text size setting may enlarge text inside a control of fixed height:
/// pills, buttons and the message field. Past this the text would be cut off. The transcript
/// has no limit and grows with the setting.
const double controlTextScale = 1.3;

/// Caps text scaling for a control of fixed height.
TextScaler controlScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: controlTextScale);

/// Width over height of the video frame.
const double videoAspect = 402 / 638;

/// Gap between a floating surface and the screen edge.
const double edge = 12;

/// The widest a bar or sheet along the bottom grows. Only an iPad is wide enough to reach it.
const double maxWidth = 560;

/// How long the call's controls take to fade away or back.
const Duration fadeDuration = Duration(milliseconds: 220);

/// True while the phone's Reduce Motion setting is on.
bool reduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);
