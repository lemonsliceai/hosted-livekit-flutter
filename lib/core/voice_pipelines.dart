// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.

import 'package:flutter/foundation.dart' show mapEquals;

/// Voice pipelines a call can run on.
///
/// - realtime: one speech-to-speech model hears the visitor and speaks the reply.
/// - cascaded: speech to text, then an LLM, then text to speech.
///
/// The server's `createRoomHandler` only forwards model ids listed in [VoicePipelineModels], so a
/// model has to be added there (and in `server/voicePipelines.ts`) before it is offered.
sealed class VoicePipeline {
  const VoicePipeline();

  VoicePipelineType get type;

  /// The JSON sent to the start-call route as `voice_pipeline`.
  Map<String, Object> toJson();
}

/// Speech to speech.
final class RealtimePipeline extends VoicePipeline {
  const RealtimePipeline({required this.model, this.llm, this.settings = const {}});

  final String model;

  /// Live 3 only: the LLM that writes the replies, one of [VoicePipelineModels.llm]. Null is the
  /// agent's default, Gemma 4 31B.
  final String? llm;

  /// Voice settings such as `{'own_speech': 'quiet'}`. See "Voice settings" in the README.
  final Map<String, Object> settings;

  @override
  VoicePipelineType get type => VoicePipelineType.realtime;

  /// Another model drops [llm] and [settings]: each has its own.
  RealtimePipeline copyWith({String? model}) =>
      model == null || model == this.model ? this : RealtimePipeline(model: model);

  @override
  Map<String, Object> toJson() => {
    ...settings,
    'type': 'realtime',
    'model': model,
    if (llm != null) 'llm': {'model': llm!},
  };

  @override
  bool operator ==(Object other) =>
      other is RealtimePipeline &&
      other.model == model &&
      other.llm == llm &&
      mapEquals(other.settings, settings);

  @override
  int get hashCode => Object.hash(model, llm);
}

/// Speech to text, then an LLM, then text to speech.
final class CascadedPipeline extends VoicePipeline {
  const CascadedPipeline({
    required this.stt,
    required this.llm,
    required this.tts,
    this.ttsSettings = const {},
    this.fillerWords,
  });

  final String stt;
  final String llm;
  final String tts;

  /// Voice settings such as `{'speed': 1.1}`. See "Voice settings" in the README.
  final Map<String, Object> ttsSettings;

  /// False tells the agent not to say "um" and "uh". Null is the agent's default, true.
  final bool? fillerWords;

  @override
  VoicePipelineType get type => VoicePipelineType.cascaded;

  CascadedPipeline copyWith({String? stt, String? llm, String? tts}) => CascadedPipeline(
    stt: stt ?? this.stt,
    llm: llm ?? this.llm,
    tts: tts ?? this.tts,
    ttsSettings: ttsSettings,
    fillerWords: fillerWords,
  );

  @override
  Map<String, Object> toJson() => {
    'type': 'cascaded',
    'stt': {'model': stt},
    'llm': {'model': llm},
    'tts': {...ttsSettings, 'model': tts},
    'filler_words': ?fillerWords,
  };

  @override
  bool operator ==(Object other) =>
      other is CascadedPipeline &&
      other.stt == stt &&
      other.llm == llm &&
      other.tts == tts &&
      mapEquals(other.ttsSettings, ttsSettings) &&
      other.fillerWords == fillerWords;

  @override
  int get hashCode => Object.hash(stt, llm, tts, fillerWords);
}

enum VoicePipelineType {
  cascaded('Cascaded', 'Speech to text, LLM, text to speech'),
  realtime('Realtime', 'Speech to speech');

  const VoicePipelineType(this.label, this.description);

  final String label;
  final String description;
}

class VoicePipelineModel {
  const VoicePipelineModel(this.id, this.label, {this.description});

  final String id;
  final String label;
  final String? description;
}

/// The models each stage can run on. The first of each list is the default. Cascaded models are
/// LiveKit Inference models, except the Qwen LLMs, which the agent calls through OpenRouter on
/// its own OPENROUTER_API_KEY. Both STT models detect the visitor's language and follow a switch
/// mid-call.
abstract final class VoicePipelineModels {
  static const realtime = [
    VoicePipelineModel('fishaudio/live-3', 'Fish Live 3'),
    VoicePipelineModel('fishaudio/realtime-1-mini', 'Fish Realtime 1 Mini', description: 'Not on Roleplay'),
  ];
  static const stt = [
    VoicePipelineModel(
      'assemblyai/assemblyai-stt-3-7-realtime-agent',
      'AssemblyAI STT 3.7 Realtime Agent',
      description: 'Detects the language',
    ),
    VoicePipelineModel(
      'deepgram/flux-general-multi',
      'Deepgram Flux Multilingual',
      description: 'Detects the language',
    ),
  ];
  static const llm = [
    VoicePipelineModel('google/gemma-4-31b-it', 'Gemma 4 31B'),
    VoicePipelineModel('qwen/qwen3.6-flash', 'Qwen 3.6 Flash', description: 'Through OpenRouter'),
    VoicePipelineModel('qwen/qwen3.8-flash', 'Qwen 3.8 Flash', description: 'Through OpenRouter'),
  ];
  static const tts = [
    VoicePipelineModel('fishaudio/drama-3', 'Fish Drama 3'),
    VoicePipelineModel('fishaudio/s3-pro', 'Fish S3 Pro'),
    VoicePipelineModel('fishaudio/s2.1-pro', 'Fish S2.1 Pro'),
  ];
}

/// Languages offered in the debug menu, for the reply language and the transcript translation.
/// Any BCP 47 tag is accepted by the server.
const List<({String tag, String label})> subtitleLanguages = [
  (tag: 'ja', label: 'Japanese'),
  (tag: 'en', label: 'English'),
  (tag: 'zh-Hans', label: 'Simplified Chinese'),
  (tag: 'zh-Hant', label: 'Traditional Chinese'),
  (tag: 'ko', label: 'Korean'),
  (tag: 'es', label: 'Spanish'),
  (tag: 'pt', label: 'Portuguese'),
  (tag: 'id', label: 'Indonesian'),
  (tag: 'vi', label: 'Vietnamese'),
  (tag: 'th', label: 'Thai'),
  (tag: 'ru', label: 'Russian'),
  (tag: 'my', label: 'Burmese'),
  (tag: 'fil', label: 'Filipino'),
];

/// The default pipeline of a type: the first model of each stage.
VoicePipeline defaultPipeline(VoicePipelineType type) => switch (type) {
  VoicePipelineType.realtime => RealtimePipeline(model: VoicePipelineModels.realtime.first.id),
  VoicePipelineType.cascaded => CascadedPipeline(
    stt: VoicePipelineModels.stt.first.id,
    llm: VoicePipelineModels.llm.first.id,
    tts: VoicePipelineModels.tts.first.id,
  ),
};

/// What a call runs on when no pipeline is sent.
final VoicePipeline defaultVoicePipeline = defaultPipeline(VoicePipelineType.cascaded);

/// The server's `VoicePipeline` JSON, as `toJson` writes it. Null if it is not one.
VoicePipeline? parseVoicePipeline(Object? json) {
  if (json is! Map) return null;
  String? model(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;
  String? stage(Object? value) => value is Map ? model(value['model']) : null;
  Map<String, Object> settings(Map value) => {
    for (final MapEntry(:key, :value) in value.entries)
      if (key is String && !const {'type', 'model', 'llm'}.contains(key) && value != null) key: value as Object,
  };
  switch (json['type']) {
    case 'realtime':
      final id = model(json['model']);
      return id == null ? null : RealtimePipeline(model: id, llm: stage(json['llm']), settings: settings(json));
    case 'cascaded':
      final stt = stage(json['stt']), llm = stage(json['llm']), tts = stage(json['tts']);
      return stt == null || llm == null || tts == null
          ? null
          : CascadedPipeline(
              stt: stt,
              llm: llm,
              tts: tts,
              ttsSettings: settings(json['tts'] as Map),
              fillerWords: json['filler_words'] is bool ? json['filler_words'] as bool : null,
            );
  }
  return null;
}
