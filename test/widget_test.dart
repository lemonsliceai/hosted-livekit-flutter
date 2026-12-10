// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hosted_livekit_flutter/lemonslice/core/avatar_variant.dart';
import 'package:hosted_livekit_flutter/lemonslice/core/models.dart';
import 'package:hosted_livekit_flutter/lemonslice/core/suggestions.dart';
import 'package:hosted_livekit_flutter/lemonslice/core/transcript.dart';
import 'package:hosted_livekit_flutter/lemonslice/core/voices.dart';
import 'package:hosted_livekit_flutter/lemonslice/ui/floating_lines.dart';
import 'package:hosted_livekit_flutter/lemonslice/ui/lemon_slice_call.dart';
import 'package:hosted_livekit_flutter/lemonslice/ui/transcript_thread.dart';
import 'package:hosted_livekit_flutter/preview.dart';

TranscriptMessage _line(
  String id,
  TranscriptRole role,
  String text, {
  TranscriptKind kind = TranscriptKind.transcription,
  bool isFinal = true,
}) => TranscriptMessage(id: id, role: role, text: text, isFinal: isFinal, kind: kind);

void main() {
  group('models', () {
    test('defaults to standard then premium', () {
      expect(resolveVideoModels(null).map((row) => row.value), [
        LemonSliceVideoModel.standard,
        LemonSliceVideoModel.premium,
      ]);
    });
    test('drops repeats, keeps order and labels', () {
      final rows = resolveVideoModels(const [
        LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay, label: ' Story '),
        LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
        LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
      ]);
      expect(rows.map((row) => row.label), ['Story', 'FaceTime']);
      expect(LemonSliceVideoModel.standard.apiId, 'cwm-1-lite');
    });
    test('empty list falls back to defaults', () {
      expect(resolveVideoModels(const []).length, 2);
    });
  });

  group('avatar variants', () {
    test('portrait for base models, bust for roleplay', () {
      expect(variantsForModels([LemonSliceVideoModel.roleplay]), ['bust']);
      expect(variantsForModels([LemonSliceVideoModel.roleplay, LemonSliceVideoModel.standard]), [
        'portrait',
        'bust',
      ]);
    });
    test('the crop route sits beside start-call', () {
      expect(
        siblingRoute('http://localhost:3001/api/lemonslice/start-call?character=ember', 'avatar-variant'),
        'http://localhost:3001/api/lemonslice/avatar-variant?character=ember',
      );
      expect(
        siblingRoute('https://x.dev/api/start-call/', 'avatar-variant'),
        'https://x.dev/api/avatar-variant',
      );
    });
  });

  group('voices', () {
    test('a listed suggested voice renames Suggested and drops its own row', () {
      final options = voiceOptions('9a9cf47702da476aa4629e2506d4a857');
      expect(options.first.label, 'Hannah (Suggested)');
      expect(options.where((row) => row.label == 'Hannah'), isEmpty);
      expect(
        voicePreviewFor(options.first, '9a9cf47702da476aa4629e2506d4a857')?.id,
        '9a9cf47702da476aa4629e2506d4a857',
      );
    });
    test('filters keep Suggested first, then A to Z', () {
      final male = filterVoices(voiceOptions(), VoiceGroup.male);
      expect(male.first.label, 'Suggested');
      expect(male[1].label, 'Caleb');
      expect(male.skip(1).every((row) => row.group == VoiceGroup.male), isTrue);
      expect(voicePreviewFor(voiceOptions().first), isNull);
    });
  });

  group('suggestions', () {
    test('turns and scene image hide pills', () {
      const pills = [
        Suggestion('A', turns: 2),
        Suggestion('B'),
        Suggestion('C', image: 'https://x/c.jpg'),
        Suggestion('  '),
      ];
      expect(visiblePills(pills, 0, null).map((pill) => pill.label), ['A', 'B', 'C']);
      expect(visiblePills(pills, 2, 'https://x/c.jpg').map((pill) => pill.label), ['B']);
    });
  });

  group('transcript', () {
    test('a final line is not replaced by an interim one', () {
      var messages = upsert(const [], _line('1', TranscriptRole.agent, 'Hello there'));
      messages = upsert(messages, _line('1', TranscriptRole.agent, 'Hel', isFinal: false));
      expect(messages.single.text, 'Hello there');
    });
    test('consecutive speech from one speaker is one turn', () {
      final turns = groupTurns([
        _line('1', TranscriptRole.agent, 'Hi.'),
        _line('2', TranscriptRole.agent, '  How are   you?'),
        _line('3', TranscriptRole.user, 'Good', kind: TranscriptKind.chat),
        _line('4', TranscriptRole.agent, 'Nice', kind: TranscriptKind.event),
      ]);
      expect(turns.map((turn) => turn.text), ['Hi. How are you?', 'Good', 'Nice']);
    });
    test('JSON chunks give their text', () {
      expect(messageText(' {"text":" hi "} '), 'hi');
      expect(messageText('{not json'), '{not json');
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

    // A tap on her video clears the controls away, and the next one brings them back.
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

  testWidgets('the start screen offers voice, model and Start call', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: LemonSliceCall(
          startCallUrl: 'http://localhost:3001/api/lemonslice/start-call',
          avatarVariants: false,
          models: [
            LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
            LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Start call'), findsOneWidget);
    expect(find.text('Voice'), findsOneWidget);
    expect(find.text('Roleplay'), findsOneWidget);

    await tester.tap(find.text('Suggested'));
    await tester.pumpAndSettle();
    expect(find.text('Blair'), findsOneWidget);
    await tester.tap(find.text('Male').first);
    await tester.pumpAndSettle();
    expect(find.text('Blair'), findsNothing);
    await tester.tap(find.text('Caleb'));
    await tester.pumpAndSettle();
    expect(find.text('Caleb'), findsOneWidget);
  });

  testWidgets('the transcript starts at the newest line and scrolls back through rebuilds', (tester) async {
    final controller = ScrollController();
    final messages = [
      for (var i = 0; i < 30; i++)
        _line(
          '$i',
          i.isEven ? TranscriptRole.agent : TranscriptRole.user,
          'Line $i',
          kind: TranscriptKind.chat,
        ),
    ];
    late StateSetter rebuild;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            height: 300,
            child: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return TranscriptThread(messages: messages, controller: controller);
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Line 29'), findsOneWidget);
    expect(controller.offset, 0);

    // Rebuilds during the drag, as the call screen does while the sheet or floating lines move.
    final gesture = await tester.startGesture(tester.getCenter(find.byType(TranscriptThread)));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 20));
      rebuild(() {});
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(150));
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

    await tester.ensureVisible(find.text('Give me a flower.').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Give me a flower.').first);
    // The switch starts on the first frame after the tap.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(line('Hug your pet cat.'), findsNothing);
    expect(line('Give me a flower.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(line('Give me a flower.'), findsNothing);
  });
}
