// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'call_screen.dart';
import 'characters.dart';
import 'placeholder/placeholder_characters.dart';
import 'placeholder/placeholder_chat.dart';
import 'placeholder/placeholder_slide.dart';
import 'preview.dart';

/// Set in a debug run to see the in-call screen without a call. See `preview.dart`.
const _preview = kDebugMode ? String.fromEnvironment('LEMONSLICE_PREVIEW') : '';

/// Set in a debug run to open the example on a later screen: `chat` or `call`, optionally
/// with a character, as in `chat:damian`. For working on a screen without tapping to it.
const _startAt = kDebugMode ? String.fromEnvironment('LEMONSLICE_START') : '';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LemonSlice Call',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: Colors.black),
      home: _preview.isNotEmpty ? const Preview(options: _preview) : const Example(),
    );
  }
}

/// A stand-in for an app the call lives in: pick a character, read their messages, call them.
/// Each screen slides over the one before it.
///
/// Two of the three screens are placeholders, and are named that way. They stand in for the
/// app around the call and are kept plain and gray. `CallScreen` is the real part.
class Example extends StatefulWidget {
  const Example({super.key});

  @override
  State<Example> createState() => _ExampleState();
}

class _ExampleState extends State<Example> {
  static final _start = _startAt.split(':');

  // The chat and the call keep showing this character while they slide away.
  late Character _character = characters.firstWhere(
    (item) => _start.length > 1 && item.id == _start[1],
    orElse: () => characters.first,
  );

  // A later start screen is opened the way a tap would open it, so it behaves the same.
  late bool _chatOpen = _start.first == 'chat' || _start.first == 'call';
  late bool _callOpen = _start.first == 'call';

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Placeholder: stands in for your app's own screens.
          PlaceholderCharacters(
            characters: characters,
            onSelect: (picked) => setState(() {
              _character = picked;
              _chatOpen = true;
            }),
          ),
          PlaceholderSlide(
            open: _chatOpen,
            from: SlideFrom.right,
            child: PlaceholderChat(
              character: _character,
              onBack: () => setState(() => _chatOpen = false),
              onCall: () => setState(() => _callOpen = true),
            ),
          ),

          // The real part: the LemonSlice call.
          PlaceholderSlide(
            open: _callOpen,
            from: SlideFrom.bottom,
            child: CallScreen(character: _character, onClose: () => setState(() => _callOpen = false)),
          ),
        ],
      ),
    );
  }
}
