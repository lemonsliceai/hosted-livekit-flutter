// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lemonslice_call/ui/theme.dart';

import 'api.dart';
import 'call_screen.dart';
import 'preview.dart';

/// Set in a debug run to see the in-call screen without a call. See `preview.dart`.
const _preview = kDebugMode ? String.fromEnvironment('LEMONSLICE_PREVIEW') : '';

/// Set to `call` in a debug run to open on the call screen once the config loads, without tapping to it.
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

/// One button that opens the call, as in the web example. The call is set up in
/// `backend/call-config.ts`; the app loads its part from the backend first.
class Home extends StatefulWidget {
  const Home({super.key, this.loadConfig = loadCallConfig});

  final Future<CallConfig> Function() loadConfig;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  CallConfig? _config;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load(openWhenLoaded: _startAt == 'call');
  }

  Future<void> _load({bool openWhenLoaded = false}) async {
    setState(() => _error = null);
    try {
      final config = await widget.loadConfig();
      if (!mounted) return;
      setState(() => _config = config);
      if (openWhenLoaded) _openCall();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _openCall() {
    final config = _config;
    if (config == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => CallScreen(config: config, onClose: () => Navigator.of(context).pop()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final failed = _error != null;
    return ColoredBox(
      color: const Color(0xFF0A0A0A),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              // Before the config arrives there is nothing to open; after a failure a tap tries again.
              onPressed: failed ? _load : (_config == null ? null : _openCall),
              color: const Color(0xFFFFFFFF),
              disabledColor: const Color(0x80FFFFFF),
              borderRadius: BorderRadius.circular(999),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                failed ? 'Try again' : 'Video call',
                style: lsText.copyWith(fontWeight: FontWeight.w600, color: const Color(0xFF0A0A0A)),
              ),
            ),
            if (failed)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 16, 32, 0),
                child: Text(
                  'Could not reach the backend at $backendUrl.\nStart it with: cd example/backend && npm run dev',
                  textAlign: TextAlign.center,
                  style: lsText.copyWith(color: LsTheme.fgMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
