// Flutter 3.47 moved Material and Cupertino into their own packages. These imports still work and
// keep the folder building on Flutter 3.38 and later.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/voices.dart';
import 'glass.dart';
import 'theme.dart';
import 'voice_preview.dart';

/// How much of the screen the list of voices covers.
const _sheetFraction = 0.45;
const _playSize = 15.0;

/// The play icon is small. This is the square around it that takes the tap.
const _playTarget = 28.0;
const _menuBackground = Color(0xFF2C2C2E);

/// The button both pickers open from: the current choice and an up-down chevron, on glass.
class _PickerButton extends StatelessWidget {
  const _PickerButton({required this.label, required this.semanticsLabel, required this.onPressed});

  final String label;
  final String semanticsLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      value: label,
      excludeSemantics: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onPressed,
        pressedOpacity: 0.7,
        child: Glass(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: controlScaler(context),
                      style: lsText.copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_up_chevron_down, size: 13, color: LsTheme.fgMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice in a menu.
typedef PickerMenuRow<T> = ({T value, String label, String? description});

/// The look of every menu in the call setup: the video model menu and the debug menu.
const pickerMenuStyle = MenuStyle(
  backgroundColor: WidgetStatePropertyAll(_menuBackground),
  shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)))),
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
);

/// The rows of a menu, with a checkmark on [value] and an optional subtitle under each label.
List<Widget> pickerMenuItems<T>({
  required List<PickerMenuRow<T>> rows,
  required T value,
  required ValueChanged<T> onChanged,
}) => [
  for (final row in rows)
    MenuItemButton(
      onPressed: () => onChanged(row.value),
      style: const ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(LsTheme.fg),
        minimumSize: WidgetStatePropertyAll(Size(220, 44)),
      ),
      leadingIcon: SizedBox(
        width: 20,
        child: row.value == value ? const Icon(CupertinoIcons.checkmark, size: 15, color: LsTheme.fg) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(row.label, style: lsText),
          if (row.description != null)
            Text(row.description!, style: lsText.copyWith(color: LsTheme.fgMuted, fontSize: 13, height: 1.3)),
        ],
      ),
    ),
];

/// The video model menu: a button that opens a short list with a checkmark on the current model.
class ModelPicker extends StatelessWidget {
  const ModelPicker({super.key, required this.value, required this.options, required this.onChanged});

  final LemonSliceVideoModel value;

  /// From [resolveVideoModels].
  final List<VideoModelRow> options;
  final ValueChanged<LemonSliceVideoModel> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = options.firstWhere((option) => option.value == value, orElse: () => options.first);
    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: pickerMenuStyle,
      menuChildren: pickerMenuItems(
        rows: [
          for (final option in options)
            (value: option.value, label: option.label, description: option.description),
        ],
        value: value,
        onChanged: onChanged,
      ),
      builder: (context, controller, _) => _PickerButton(
        label: selected.label,
        semanticsLabel: 'Video model',
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// The voice button on the start screen. A menu cannot hold play buttons, so the voices open in a sheet.
class VoicePicker extends StatelessWidget {
  const VoicePicker({super.key, required this.value, this.suggestedVoiceId, required this.onChanged});

  /// The chosen Fish Audio voice ID. Empty for Suggested.
  final String value;

  /// The voice the server uses for Suggested. Names that row when it is a listed voice.
  final String? suggestedVoiceId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = voiceOptions(suggestedVoiceId);
    final selected = options.firstWhere((option) => option.value == value, orElse: () => options.first);
    return _PickerButton(
      label: selected.label,
      semanticsLabel: 'Voice',
      onPressed: () => showVoiceSheet(
        context,
        value: selected.value,
        suggestedVoiceId: suggestedVoiceId,
        onChanged: onChanged,
      ),
    );
  }
}

/// The list of voices, in a sheet over the lower part of the screen. Tapping a row picks that
/// voice and closes the sheet. The play button on a row plays a sample and leaves it open.
Future<void> showVoiceSheet(
  BuildContext context, {
  required String value,
  String? suggestedVoiceId,
  required ValueChanged<String> onChanged,
}) {
  final height = MediaQuery.sizeOf(context).height * _sheetFraction;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1C1C1E),
    barrierColor: const Color(0x66000000),
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints.tightFor(height: height),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) => VoiceSheet(value: value, suggestedVoiceId: suggestedVoiceId, onChanged: onChanged),
  );
}

/// What [showVoiceSheet] shows. Public so the preview can open it directly.
class VoiceSheet extends StatefulWidget {
  const VoiceSheet({super.key, required this.value, this.suggestedVoiceId, required this.onChanged});

  final String value;
  final String? suggestedVoiceId;
  final ValueChanged<String> onChanged;

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> {
  final _preview = VoicePreview();
  String _filterId = voiceFilters.first.id;

  @override
  void initState() {
    super.initState();
    _preview.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _preview.removeListener(_rebuild);
    // Swiping the sheet away, tapping outside it, or picking a row all end here.
    _preview.dispose();
    super.dispose();
  }

  void _choose(VoiceRow row) {
    widget.onChanged(row.value);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final filter = voiceFilters.firstWhere((item) => item.id == _filterId, orElse: () => voiceFilters.first);
    final rows = filterVoices(voiceOptions(widget.suggestedVoiceId), filter.group);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return DefaultTextStyle(
      style: lsText,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<String>(
                groupValue: _filterId,
                backgroundColor: const Color(0x3D767680),
                thumbColor: const Color(0xFF636366),
                onValueChanged: (next) {
                  if (next != null) setState(() => _filterId = next);
                },
                children: {
                  for (final item in voiceFilters)
                    item.id: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        item.label,
                        style: lsText.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ),
                },
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(bottom: bottom + 8),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                final clip = voicePreviewFor(row, widget.suggestedVoiceId);
                final playing = clip != null && _preview.playingId == clip.id;
                return SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      if (clip != null)
                        Semantics(
                          button: true,
                          label: '${playing ? 'Stop' : 'Play'} ${row.label} preview',
                          excludeSemantics: true,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            onPressed: () => _preview.toggle(clip.id, clip.url),
                            child: SizedBox.square(
                              dimension: _playTarget,
                              child: Icon(
                                playing ? CupertinoIcons.stop_fill : CupertinoIcons.play_fill,
                                size: _playSize,
                                color: LsTheme.fg,
                              ),
                            ),
                          ),
                        )
                      else
                        // Keeps the names in one column on a row that has no sample.
                        const SizedBox.square(dimension: _playTarget),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: row.value == widget.value,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            onPressed: () => _choose(row),
                            child: Row(
                              children: [
                                Text(row.label, maxLines: 1, style: lsText),
                                if (row.description != null) ...[
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      row.description!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: lsText.copyWith(color: LsTheme.fgMuted),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                if (row.value == widget.value)
                                  const Icon(CupertinoIcons.checkmark, size: 15, color: LsTheme.fg),
                                const SizedBox(width: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
