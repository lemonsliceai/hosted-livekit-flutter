// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.

/// The video models a call can use.
enum LemonSliceVideoModel {
  standard('cwm-1', 'FaceTime'),
  lite('cwm-1-lite', 'FaceTime Lite'),
  roleplay('cwm-2', 'Roleplay'),

  /// Voice only: no avatar video, the agent's image in a circle. No webhooks are sent for these calls yet.
  voice('none', 'Voice only');

  const LemonSliceVideoModel(this.apiId, this.defaultLabel);

  /// No avatar video: the call is live once the agent's voice arrives.
  bool get voiceOnly => this == voice;

  /// What the model is called on the LemonSlice API.
  final String apiId;

  /// Shown in the menu unless an option gives its own label.
  final String defaultLabel;
}

/// Shape of the avatar video.
enum LemonSliceAspectRatio {
  twoByThree('2x3', 402 / 638),

  /// Fills more of a phone screen.
  nineBySixteen('9x16', 9 / 16);

  const LemonSliceAspectRatio(this.apiId, this.value);

  final String apiId;

  /// Width over height.
  final double value;
}

/// One entry in the video model menu.
class LemonSliceVideoModelOption {
  const LemonSliceVideoModelOption(this.model, {this.label, this.description});

  final LemonSliceVideoModel model;

  /// Shown in the menu. Defaults to FaceTime, FaceTime Lite, Roleplay, or Voice only.
  final String? label;

  /// Subtitle under the label. Keep it to a few words.
  final String? description;
}

/// A resolved menu row.
class VideoModelRow {
  const VideoModelRow({required this.value, required this.label, this.description});

  final LemonSliceVideoModel value;
  final String label;
  final String? description;
}

/// Shown when `models` is omitted. Roleplay and voice only have to be opted into.
const List<LemonSliceVideoModelOption> defaultVideoModels = [
  LemonSliceVideoModelOption(LemonSliceVideoModel.lite),
  LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
];

/// Menu rows in the order given. The first row is the default selection.
/// Repeats are dropped; an empty result falls back to the defaults.
List<VideoModelRow> resolveVideoModels(List<LemonSliceVideoModelOption>? models) {
  final rows = <VideoModelRow>[];
  for (final option in models ?? defaultVideoModels) {
    if (rows.any((row) => row.value == option.model)) continue;
    final label = option.label?.trim();
    final description = option.description?.trim();
    rows.add(
      VideoModelRow(
        value: option.model,
        label: label == null || label.isEmpty ? option.model.defaultLabel : label,
        description: description == null || description.isEmpty ? null : description,
      ),
    );
  }
  return rows.isNotEmpty ? rows : resolveVideoModels(null);
}
