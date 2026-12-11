// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'call_screen.dart';
import 'lemonslice/ui/theme.dart';
import 'preview.dart';

/// Set in a debug run to see the in-call screen without a call. See `preview.dart`.
const _preview = kDebugMode ? String.fromEnvironment('LEMONSLICE_PREVIEW') : '';

/// Set to `call` in a debug run to open on the call screen, without tapping to it.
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
      theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF0A0A0A)),
      home: _preview.isNotEmpty ? const Preview(options: _preview) : const Home(),
    );
  }
}

/// One button that opens the call, as in the web example. Everything about the call is set
/// in `call_config.dart`.
class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  void initState() {
    super.initState();
    if (_startAt == 'call') WidgetsBinding.instance.addPostFrameCallback((_) => _openCall());
  }

  void _openCall() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => CallScreen(onClose: () => Navigator.of(context).pop()),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0A0A0A),
      child: Center(
        child: CupertinoButton(
          onPressed: _openCall,
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(999),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Text(
            'Video call',
            style: lsText.copyWith(fontWeight: FontWeight.w600, color: const Color(0xFF0A0A0A)),
          ),
        ),
      ),
    );
  }
}
