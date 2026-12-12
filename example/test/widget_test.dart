// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lemonslice_call/lemonslice.dart';
import 'package:lemonslice_call/ui/floating_lines.dart';
import 'package:lemonslice_call/ui/sounds.dart';
import 'package:lemonslice_call_example/api.dart';
import 'package:lemonslice_call_example/main.dart';
import 'package:lemonslice_call_example/preview.dart';

void main() {
  // The tone players swallow a missing asset and a missing font falls back without a word, so check both here.
  group('bundled assets', () {
    setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

    test('the tones load from the package', () async {
      expect((await rootBundle.load(ringAsset)).lengthInBytes, greaterThan(0));
      expect((await rootBundle.load(hangupAsset)).lengthInBytes, greaterThan(0));
    });

    test('the italic font is registered under the package', () async {
      final fonts = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
      final families = [for (final font in fonts) (font as Map<String, dynamic>)['family']];
      expect(families, contains('packages/lemonslice_call/LsInterItalic'));
    });
  });

  testWidgets('the preview shows the live call screen', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Preview(options: 'transcript')));
    await tester.pumpAndSettle();

    expect(find.text('Do a victory dance.'), findsOneWidget);
    expect(find.text('Hug your pet cat.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'Hello');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsWidgets);

    // The handle steps from the transcript back down to the pills.
    await tester.tap(find.bySemanticsLabel('Hide transcript').first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Show transcript'), findsWidgets);

    // A tap on the video clears the controls away, and the next one brings them back.
    double controlsOpacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: find.bySemanticsLabel('Hang up'), matching: find.byType(AnimatedOpacity)).first,
        )
        .opacity;
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(controlsOpacity(), 0);
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(controlsOpacity(), 1);

    // A swipe up on the video opens the transcript again.
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Hide transcript'), findsWidgets);
  });

  // What GET /api/call-config sends: backend/call-config.ts as JSON.
  final sampleConfig = <String, dynamic>{
    'agentImageUrl': 'https://example.com/june.png',
    'models': [
      'roleplay',
      {'model': 'standard', 'description': 'Lifelike'},
      'voice',
      'nope',
    ],
    'suggestions': [
      {'label': 'Hug your pet cat.', 'chatMessage': 'Hug your pet cat. Snuggle him close.'},
      {'label': 'Wave', 'sticky': true, 'turns': 3},
      {'label': 'Beach', 'image': 'https://example.com/beach.jpg', 'roleplayPrompt': 'Walk to the sea.'},
      {'label': ''},
    ],
  };

  group('call config', () {
    test("reads backend/call-config.ts as the web package's shapes", () {
      final config = CallConfig.fromJson(sampleConfig);
      expect(config.agentImageUrl, 'https://example.com/june.png');
      expect(config.models.map((option) => option.model), [
        LemonSliceVideoModel.roleplay,
        LemonSliceVideoModel.standard,
        LemonSliceVideoModel.voice,
      ]);
      expect(config.models[1].description, 'Lifelike');
      expect(config.suggestions.map((pill) => pill.label), ['Hug your pet cat.', 'Wave', 'Beach']);
      expect(config.suggestions[0].message, 'Hug your pet cat. Snuggle him close.');
      expect(config.suggestions[1].message, 'Wave');
      expect(config.suggestions[1].sticky, isTrue);
      expect(config.suggestions[1].turns, 3);
      expect(config.suggestions[2].prompt, 'Walk to the sea.');
    });
  });

  testWidgets('Video call opens the call, and its close button comes back', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Home(loadConfig: () async => CallConfig.fromJson(sampleConfig))));
    await tester.pump();
    await tester.tap(find.text('Video call'));
    await tester.pumpAndSettle();
    expect(find.byType(LemonSliceCall), findsOneWidget);
    expect(find.text('Start call'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(LemonSliceCall), findsNothing);
    expect(find.text('Video call'), findsOneWidget);
  });

  testWidgets('without the backend, the home screen says so and tries again', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Home(
          loadConfig: () async {
            attempts++;
            throw Exception('Connection refused');
          },
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Could not reach the backend'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(attempts, 2);
  });

  testWidgets('a sent line floats above the closed panel, is replaced by the next, then leaves', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Preview(options: 'pills')));
    await tester.pumpAndSettle();
    final floating = find.byType(FloatingLines);
    Finder line(String text) => find.descendant(of: floating, matching: find.text(text));

    await tester.tap(find.text('Hug your pet cat.').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(line('Hug your pet cat.'), findsOneWidget);

    await tester.ensureVisible(find.text('Show me a dance move.').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show me a dance move.').first);
    // The switch starts on the first frame after the tap.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(line('Hug your pet cat.'), findsNothing);
    expect(line('Show me a dance move.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(line('Show me a dance move.'), findsNothing);
  });
}
