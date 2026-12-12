import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart';

import 'theme.dart';

/// The avatar: its portrait until the video arrives, then the video on top of it.
/// Full width, centered, with the canvas showing above and below.
///
/// With [voiceOnly] there is no video: the image sits in a circle in the middle of the screen.
class CallStage extends StatelessWidget {
  const CallStage({super.key, this.imageUrl, this.avatarTrack, this.voiceOnly = false});

  final String? imageUrl;
  final VideoTrack? avatarTrack;
  final bool voiceOnly;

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
    return IgnorePointer(
      child: Center(
        child: AspectRatio(
          aspectRatio: videoAspect,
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
