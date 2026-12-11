import 'dart:convert';

import 'package:http/http.dart' as http;

import 'lemonslice/lemonslice.dart';

// The app's link to the backend. Not a config file: the call is set up in `backend/call-config.ts`, the one
// config, as `call-config.ts` is in the web example. The backend uses all of it; the app loads its part from
// the backend at launch.

/// Where your backend lives. It serves the two routes from `server/`.
/// The simulator can reach your Mac on localhost. A real phone needs your Mac's LAN address or a deployed URL:
///
///   flutter run --dart-define=LEMONSLICE_URL=http://192.168.1.20:4001
const backendUrl = String.fromEnvironment('LEMONSLICE_URL', defaultValue: 'http://localhost:4001');

const startCallUrl = '$backendUrl/api/lemonslice/start-call';

/// The app's part of `backend/call-config.ts`.
class CallConfig {
  const CallConfig({
    required this.agentImageUrl,
    required this.models,
    required this.suggestions,
    required this.voicePipelinePicker,
    required this.voicePipelinePickerStart,
  });

  factory CallConfig.fromJson(Map<String, dynamic> json) {
    String text(Object? value, String fallback) =>
        value is String && value.trim().isNotEmpty ? value.trim() : fallback;
    return CallConfig(
      agentImageUrl: text(json['agentImageUrl'], ''),
      models: [for (final entry in json['models'] as List? ?? const []) ?_model(entry)],
      suggestions: [for (final entry in json['suggestions'] as List? ?? const []) ?Suggestion.fromJson(entry)],
      voicePipelinePicker: json['voicePipelinePicker'] == true,
      voicePipelinePickerStart: VoicePipelineSettings(
        pipeline: parseVoicePipeline(json['voicePipeline']) ?? defaultVoicePipeline,
        translateTo: text(json['translateTo'], 'off'),
        replyLanguage: text(json['replyLanguage'], 'auto'),
      ),
    );
  }

  /// AGENT_IMAGE_URL.
  final String agentImageUrl;

  /// MODELS: "roleplay", or { model, label?, description? }.
  final List<LemonSliceVideoModelOption> models;

  /// SUGGESTIONS.
  final List<Suggestion> suggestions;

  /// VOICE_PIPELINE_PICKER=1 in `backend/.env`: the Debug menu.
  final bool voicePipelinePicker;

  /// VOICE_PIPELINE, TRANSLATE_TO and REPLY_LANGUAGE: where the Debug menu starts.
  final VoicePipelineSettings voicePipelinePickerStart;

  static LemonSliceVideoModelOption? _model(Object? entry) {
    final map = entry is Map ? entry : {'model': entry};
    final model = LemonSliceVideoModel.values.where((item) => item.name == map['model']).firstOrNull;
    if (model == null) return null;
    String? text(Object? value) => value is String && value.trim().isNotEmpty ? value : null;
    return LemonSliceVideoModelOption(model, label: text(map['label']), description: text(map['description']));
  }
}

/// Fetches the app's part of `backend/call-config.ts`.
Future<CallConfig> loadCallConfig() async {
  final response = await http.get(Uri.parse('$backendUrl/api/call-config'));
  if (response.statusCode != 200) throw Exception('GET /api/call-config answered ${response.statusCode}');
  return CallConfig.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
}
