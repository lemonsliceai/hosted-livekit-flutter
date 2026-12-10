import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart';

import 'theme.dart';

/// The avatar: her portrait until the video arrives, then the video on top of it.
/// Full width, centered, with the canvas showing above and below.
class CallStage extends StatelessWidget {
  const CallStage({super.key, this.imageUrl, this.avatarTrack});

  final String? imageUrl;
  final VideoTrack? avatarTrack;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    final track = avatarTrack;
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
                  if (image != null)
                    Image.network(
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
                    ),
                  if (track != null) VideoTrackRenderer(track, fit: VideoViewFit.cover),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
