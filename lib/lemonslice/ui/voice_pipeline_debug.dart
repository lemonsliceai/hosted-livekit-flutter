// Flutter 3.47 moved Material and Cupertino into their own packages. These imports still work and
// keep the folder building on Flutter 3.38 and later.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/voice_pipelines.dart';
import 'glass.dart';
import 'pickers.dart';
import 'theme.dart';

/// What the debug menu has picked: the pipeline, and the two languages.
class VoicePipelineSettings {
  const VoicePipelineSettings({required this.pipeline, this.translateTo = 'off', this.replyLanguage = 'auto'});

  final VoicePipeline pipeline;

  /// "off", or the BCP 47 tag her transcript is translated into.
  final String translateTo;

  /// "auto", or the BCP 47 tag she always replies in.
  final String replyLanguage;

  VoicePipelineSettings copyWith({VoicePipeline? pipeline, String? translateTo, String? replyLanguage}) =>
      VoicePipelineSettings(
        pipeline: pipeline ?? this.pipeline,
        translateTo: translateTo ?? this.translateTo,
        replyLanguage: replyLanguage ?? this.replyLanguage,
      );
}

const _dotColor = Color(0xFFFF9F0A);

List<PickerMenuRow<String>> _modelRows(List<VoicePipelineModel> models) => [
  for (final model in models) (value: model.id, label: model.label, description: model.description),
];

final List<PickerMenuRow<String>> _languageRows = [
  for (final language in subtitleLanguages)
    (value: language.tag, label: language.label, description: language.tag),
];

/// The Debug pill on the call setup: the pipeline type, and a tap opens the menu.
class VoicePipelineDebug extends StatelessWidget {
  const VoicePipelineDebug({super.key, required this.settings, required this.onChanged});

  final VoicePipelineSettings settings;
  final ValueChanged<VoicePipelineSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Debug, voice pipeline ${settings.pipeline.type.label}',
      excludeSemantics: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        pressedOpacity: 0.7,
        onPressed: () => showVoicePipelineSheet(context, settings: settings, onChanged: onChanged),
        child: Glass(
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            height: 36,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(color: _dotColor, shape: BoxShape.circle),
                  child: SizedBox.square(dimension: 7),
                ),
                Text(
                  'Debug · ${settings.pipeline.type.label}',
                  textScaler: controlScaler(context),
                  style: lsText.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The debug menu, in a sheet: cascaded or realtime, each model, and the two languages.
/// Every change is reported at once; the sheet stays open until it is swiped or tapped away.
Future<void> showVoicePipelineSheet(
  BuildContext context, {
  required VoicePipelineSettings settings,
  required ValueChanged<VoicePipelineSettings> onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1C1C1E),
    barrierColor: const Color(0x66000000),
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) => VoicePipelineSheet(settings: settings, onChanged: onChanged),
  );
}

/// What [showVoicePipelineSheet] shows. Public so the preview can show it directly.
class VoicePipelineSheet extends StatefulWidget {
  const VoicePipelineSheet({super.key, required this.settings, required this.onChanged});

  final VoicePipelineSettings settings;
  final ValueChanged<VoicePipelineSettings> onChanged;

  @override
  State<VoicePipelineSheet> createState() => _VoicePipelineSheetState();
}

class _VoicePipelineSheetState extends State<VoicePipelineSheet> {
  late VoicePipelineSettings _settings = widget.settings;

  void _set(VoicePipelineSettings next) {
    setState(() => _settings = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final pipeline = _settings.pipeline;
    return DefaultTextStyle(
      style: lsText,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CupertinoSlidingSegmentedControl<VoicePipelineType>(
                groupValue: pipeline.type,
                backgroundColor: const Color(0x3D767680),
                thumbColor: const Color(0xFF636366),
                onValueChanged: (type) {
                  if (type == null || type == pipeline.type) return;
                  _set(_settings.copyWith(pipeline: defaultPipeline(type)));
                },
                children: {
                  for (final type in VoicePipelineType.values)
                    type: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        type.label,
                        style: lsText.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ),
                },
              ),
              const SizedBox(height: 8),
              ...switch (pipeline) {
                RealtimePipeline() => [
                  _SettingRow(
                    label: 'Speech to speech',
                    value: pipeline.model,
                    rows: _modelRows(VoicePipelineModels.realtime),
                    onChanged: (model) => _set(_settings.copyWith(pipeline: pipeline.copyWith(model: model))),
                  ),
                ],
                CascadedPipeline() => [
                  _SettingRow(
                    label: 'STT',
                    value: pipeline.stt,
                    rows: _modelRows(VoicePipelineModels.stt),
                    onChanged: (model) => _set(_settings.copyWith(pipeline: pipeline.copyWith(stt: model))),
                  ),
                  _SettingRow(
                    label: 'LLM',
                    value: pipeline.llm,
                    rows: _modelRows(VoicePipelineModels.llm),
                    onChanged: (model) => _set(_settings.copyWith(pipeline: pipeline.copyWith(llm: model))),
                  ),
                  _SettingRow(
                    label: 'TTS',
                    value: pipeline.tts,
                    rows: _modelRows(VoicePipelineModels.tts),
                    onChanged: (model) => _set(_settings.copyWith(pipeline: pipeline.copyWith(tts: model))),
                  ),
                ],
              },
              _SettingRow(
                label: 'Reply language',
                value: _settings.replyLanguage,
                rows: [
                  (value: 'auto', label: 'Auto-detect', description: "Replies in the visitor's language"),
                  ..._languageRows,
                ],
                onChanged: (tag) => _set(_settings.copyWith(replyLanguage: tag)),
              ),
              _SettingRow(
                label: 'Translate transcript',
                value: _settings.translateTo,
                rows: [(value: 'off', label: 'Off', description: null), ..._languageRows],
                onChanged: (tag) => _set(_settings.copyWith(translateTo: tag)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One setting: its name on the left, the current choice on the right. A tap opens the choices.
class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.label, required this.value, required this.rows, required this.onChanged});

  final String label;
  final String value;
  final List<PickerMenuRow<String>> rows;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = rows.where((row) => row.value == value).firstOrNull?.label ?? value;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 2),
      style: pickerMenuStyle,
      menuChildren: pickerMenuItems(rows: rows, value: value, onChanged: onChanged),
      builder: (context, controller, _) => Semantics(
        button: true,
        label: label,
        value: current,
        excludeSemantics: true,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          pressedOpacity: 0.6,
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          child: SizedBox(
            height: 48,
            child: Row(
              spacing: 12,
              children: [
                Text(label, style: lsText),
                Expanded(
                  child: Text(
                    current,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: lsText.copyWith(color: LsTheme.fgMuted),
                  ),
                ),
                const Icon(CupertinoIcons.chevron_up_chevron_down, size: 13, color: LsTheme.fgMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
