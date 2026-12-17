import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart';

import '../core/models.dart';
import 'theme.dart';

/// How far a 9:16 video sits below center. Centered, its bottom edge lands right on top of the
/// Start call button and the message field.
const double _tallVideoDrop = 20;

/// The avatar: its portrait until the video arrives, then the video on top of it.
/// Full width, centered, with the canvas showing above and below.
///
/// With [voiceOnly] there is no video: the image sits in a circle in the middle of the screen.
class CallStage extends StatelessWidget {
  const CallStage({
    super.key,
    this.imageUrl,
    this.avatarTrack,
    this.voiceOnly = false,
    this.aspectRatio = LemonSliceAspectRatio.twoByThree,
  });

  final String? imageUrl;
  final VideoTrack? avatarTrack;
  final bool voiceOnly;

  /// Shape of the video.
  final LemonSliceAspectRatio aspectRatio;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    final track = avatarTrack;
    if (voiceOnly) {
      return IgnorePointer(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = (constraints.maxWidth * 0.6).clamp(0.0, 280.0);
              return Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: LsTheme.videoFallback,
                  boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 64, offset: Offset(0, 24))],
                ),
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: LsTheme.hairline),
                ),
                child: ClipOval(child: image == null ? null : _portrait(image)),
              );
            },
          ),
        ),
      );
    }
    final video = Center(
      child: AspectRatio(
        aspectRatio: aspectRatio.value,
        child: ClipRect(
          child: ColoredBox(
            color: LsTheme.videoFallback,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (image != null) _portrait(image),
                if (track != null) VideoTrackRenderer(track, fit: VideoViewFit.cover),
              ],
            ),
          ),
        ),
      ),
    );
    return IgnorePointer(
      child: aspectRatio != LemonSliceAspectRatio.nineBySixteen
          ? video
          : LayoutBuilder(
              builder: (context, constraints) {
                // Never more than the space below the video, so a short screen does not cut it off.
                final below = (constraints.maxHeight - constraints.maxWidth / aspectRatio.value) / 2;
                return Transform.translate(
                  offset: Offset(0, math.max(0, math.min(_tallVideoDrop, below))),
                  child: video,
                );
              },
            ),
    );
  }

  /// The agent's image, faded in once it loads.
  Widget _portrait(String image) => Image.network(
    image,
    key: ValueKey(image),
    fit: BoxFit.cover,
    excludeFromSemantics: true,
    frameBuilder: (context, child, frame, synchronous) => synchronous
        ? child
        : AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: child,
          ),
    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
  );
}
