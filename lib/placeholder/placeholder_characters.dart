// ─────────────────────────────────────────────────────────────────────────────
// PLACEHOLDER. Not part of the LemonSlice call. Do not copy this into your app.
// Everything in this folder stands in for the app around the call.
// The real part is `call_screen.dart` and `lemonslice/`.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/widgets.dart';

import '../characters.dart';
import 'gray.dart';

const _columns = 2;

/// The line between portraits. There is none at the screen edges.
const _gap = 2.0;

/// The first screen: a grid of portraits from edge to edge and nothing else. Tapping one opens that
/// character's chat. Picking a character is real, in that the call that follows is with that character.
/// The screen itself stands in for however your app lists them.
class PlaceholderCharacters extends StatelessWidget {
  const PlaceholderCharacters({super.key, required this.characters, required this.onSelect});

  final List<Character> characters;
  final ValueChanged<Character> onSelect;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: Gray.background,
      child: GridView.builder(
        padding: EdgeInsets.only(top: insets.top, bottom: insets.bottom),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _columns,
          mainAxisSpacing: _gap,
          crossAxisSpacing: _gap,
          childAspectRatio: 3 / 4,
        ),
        itemCount: characters.length,
        itemBuilder: (context, index) {
          final character = characters[index];
          return Semantics(
            button: true,
            label: character.name,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onSelect(character),
              child: ColoredBox(
                color: Gray.surface,
                child: Image.network(character.imageUrl, fit: BoxFit.cover, alignment: Alignment.topCenter),
              ),
            ),
          );
        },
      ),
    );
  }
}
