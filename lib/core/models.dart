// Avoid editing. Mirrors core/models.ts in the Expo and web packages.

/// The video models a call can use.
enum LemonSliceVideoModel {
  standard('cwm-1-lite', 'FaceTime Lite'),
  premium('cwm-1', 'FaceTime'),
  roleplay('roleplay', 'Roleplay'),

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

/// One entry in the video model menu.
class LemonSliceVideoModelOption {
  const LemonSliceVideoModelOption(this.model, {this.label, this.description});

  final LemonSliceVideoModel model;

  /// Shown in the menu. Defaults to FaceTime Lite, FaceTime, Roleplay, or Voice only.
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
  LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
  LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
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
