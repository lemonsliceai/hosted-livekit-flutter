// Flutter 3.47 moved Material and Cupertino into their own packages. These imports still work and
// keep the folder building on Flutter 3.38 and later.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';

import '../core/suggestions.dart';
import 'theme.dart';

const _pill = 44.0;
const _border = 1.0;

/// A scene pill's picture nearly fills the pill, with an even ring of space around it.
const _thumb = 32.0;
const _thumbInset = (_pill - _thumb) / 2 - _border;

/// The height of the row.
const double suggestionRowHeight = _pill;

/// One swipeable row of prompts. Tapping a pill sends its label as the visitor's line.
class SuggestionPills extends StatelessWidget {
  const SuggestionPills({super.key, required this.pills, required this.inset, required this.onSelect});

  final List<Suggestion> pills;

  /// The panel's side padding. The row is given the panel's full width and pads itself by this.
  final double inset;
  final ValueChanged<Suggestion> onSelect;

  @override
  Widget build(BuildContext context) {
    if (pills.isEmpty) return const SizedBox.shrink();
    final scaler = controlScaler(context);
    return Semantics(
      label: 'Suggestions',
      container: true,
      child: SizedBox(
        height: _pill,
        // Laid out across the panel's full width, so pills scroll out to its edges.
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: inset),
          itemCount: pills.length,
          separatorBuilder: (context, index) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final pill = pills[index];
            final image = pill.image;
            return Semantics(
              button: true,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                onPressed: () => onSelect(pill),
                pressedOpacity: 0.7,
                child: Container(
                  height: _pill,
                  padding: EdgeInsets.only(left: image != null ? _thumbInset : 16, right: 16),
                  decoration: BoxDecoration(
                    color: LsTheme.pill,
                    borderRadius: BorderRadius.circular(_pill / 2),
                    border: Border.all(color: LsTheme.pillBorder, width: _border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (image != null) ...[
                        ClipOval(
                          child: Image.network(image, width: _thumb, height: _thumb, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Text(
                        pill.label,
                        maxLines: 1,
                        textScaler: scaler,
                        style: lsText.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
