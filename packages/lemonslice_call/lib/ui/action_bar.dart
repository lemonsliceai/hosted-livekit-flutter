// Flutter 3.47 moved Material and Cupertino into their own packages. These imports still work and
// keep the folder building on Flutter 3.38 and later.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';

import '../core/models.dart';
import 'glass.dart';
import 'pickers.dart';
import 'theme.dart';

/// What the wide button is offering: start, start again after a failure, or wait for the crop.
enum ActionState { start, retry, preparing }

const _labelShadow = [Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 1))];

/// The bar along the bottom before a call: the voice, the video model menu, then Start call.
class ActionBar extends StatelessWidget {
  const ActionBar({
    super.key,
    required this.state,
    required this.voiceId,
    this.suggestedVoiceId,
    required this.model,
    required this.modelOptions,
    this.errorMessage,
    required this.onVoiceChanged,
    required this.onModelChanged,
    required this.onStart,
  });

  final ActionState state;

  /// The chosen Fish Audio voice ID. Empty for Suggested.
  final String voiceId;

  /// The voice the server uses for Suggested.
  final String? suggestedVoiceId;
  final LemonSliceVideoModel model;

  /// From [resolveVideoModels]. The menu is hidden when there is only one.
  final List<VideoModelRow> modelOptions;
  final String? errorMessage;
  final ValueChanged<String> onVoiceChanged;
  final ValueChanged<LemonSliceVideoModel> onModelChanged;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final labelStyle = lsText.copyWith(
      color: LsTheme.label,
      fontWeight: FontWeight.w500,
      shadows: _labelShadow,
    );
    final scaler = controlScaler(context);
    final error = errorMessage;

    return _Bar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          // Voice and video model share a row. Voice takes the whole row when there is one model.
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text('Voice', style: labelStyle, textScaler: scaler),
                    VoicePicker(value: voiceId, suggestedVoiceId: suggestedVoiceId, onChanged: onVoiceChanged),
                  ],
                ),
              ),
              if (modelOptions.length > 1)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      Text('Video model', style: labelStyle, textScaler: scaler),
                      ModelPicker(value: model, options: modelOptions, onChanged: onModelChanged),
                    ],
                  ),
                ),
            ],
          ),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: lsText.copyWith(color: LsTheme.error),
              ),
            ),
          if (state == ActionState.preparing)
            const StatusPill(label: 'Preparing avatar…')
          else
            Semantics(
              button: true,
              excludeSemantics: true,
              label: state == ActionState.retry ? 'Try again' : 'Start call',
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                onPressed: onStart,
                pressedOpacity: 0.85,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(color: LsTheme.primary, borderRadius: BorderRadius.circular(24)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      const Icon(CupertinoIcons.video_camera_solid, size: 26, color: LsTheme.primaryFg),
                      Text(
                        state == ActionState.retry ? 'Try again' : 'Start call',
                        textScaler: scaler,
                        style: lsText.copyWith(color: LsTheme.primaryFg, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The same bar while the call rings: one pill that cannot be pressed.
class CallingBar extends StatelessWidget {
  const CallingBar({super.key});

  @override
  Widget build(BuildContext context) => const _Bar(ignorePointer: true, child: StatusPill(label: 'Calling...'));
}

/// Pinned to the bottom of a full-screen `Stack`.
class _Bar extends StatelessWidget {
  const _Bar({required this.child, this.ignorePointer = false});

  final Widget child;
  final bool ignorePointer;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: ignorePointer,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Glass(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: Text(
              label,
              textScaler: controlScaler(context),
              style: lsText.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
