// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lemonslice_call/core/avatar_variant.dart';
import 'package:lemonslice_call/core/models.dart';
import 'package:lemonslice_call/core/room.dart';
import 'package:lemonslice_call/core/suggestions.dart';
import 'package:lemonslice_call/core/transcript.dart';
import 'package:lemonslice_call/core/voice_pipelines.dart';
import 'package:lemonslice_call/core/voices.dart';
import 'package:lemonslice_call/ui/call_stage.dart';
import 'package:lemonslice_call/ui/lemon_slice_call.dart';
import 'package:lemonslice_call/ui/transcript_thread.dart';

TranscriptMessage _line(
  String id,
  TranscriptRole role,
  String text, {
  TranscriptKind kind = TranscriptKind.transcription,
  bool isFinal = true,
}) => TranscriptMessage(id: id, role: role, text: text, isFinal: isFinal, kind: kind);

void main() {
  group('models', () {
    test('defaults to lite then standard', () {
      expect(resolveVideoModels(null).map((row) => row.value), [
        LemonSliceVideoModel.lite,
        LemonSliceVideoModel.standard,
      ]);
    });
    test('drops repeats, keeps order and labels', () {
      final rows = resolveVideoModels(const [
        LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay, label: ' Story '),
        LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
        LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
      ]);
      expect(rows.map((row) => row.label), ['Story', 'FaceTime']);
      expect(LemonSliceVideoModel.standard.apiId, 'cwm-1');
      expect(LemonSliceVideoModel.lite.apiId, 'cwm-1-lite');
      expect(LemonSliceVideoModel.roleplay.apiId, 'cwm-2');
    });
    test('empty list falls back to defaults', () {
      expect(resolveVideoModels(const []).length, 2);
    });
  });

  group('avatar variants', () {
    test('portrait for base models, bust for roleplay', () {
      const ratio = LemonSliceAspectRatio.twoByThree;
      expect(variantsForModels([LemonSliceVideoModel.roleplay], ratio), ['bust']);
      expect(variantsForModels([LemonSliceVideoModel.standard, LemonSliceVideoModel.roleplay], ratio), [
        'portrait',
        'bust',
      ]);
    });

    test('one crop for every video model at 9:16', () {
      const ratio = LemonSliceAspectRatio.nineBySixteen;
      expect(variantsForModels([LemonSliceVideoModel.standard, LemonSliceVideoModel.roleplay], ratio), [
        'companion-portrait-9x16',
      ]);
      expect(variantsForModels([LemonSliceVideoModel.voice], ratio), ['portrait']);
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

  group('moderation hooks', () {
    test('a hook gets the line and the session id', () {
      final seen = <String>[];
      runTranscriptHook((text, sessionId) => seen.add('$sessionId: $text'), 'hello', 's1');
      runTranscriptHook(null, 'ignored', 's1');
      expect(seen, ['s1: hello']);
    });
    test('a hook that throws, now or in its Future, does not break the caller', () async {
      runTranscriptHook((text, sessionId) => throw StateError('sync'), 'hello', null);
      runTranscriptHook((text, sessionId) async => throw StateError('async'), 'hello', null);
      // An error that escaped would fail this test as an unhandled async error.
      await Future<void>.delayed(Duration.zero);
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

  group('voice pipelines', () {
    test('the default is cascaded on the first model of each stage, as the server expects', () {
      expect(defaultVoicePipeline.toJson(), {
        'type': 'cascaded',
        'stt': {'model': 'assemblyai/assemblyai-stt-3-7-realtime-agent'},
        'llm': {'model': 'google/gemma-4-31b-it'},
        'tts': {'model': 'fishaudio/drama-3'},
      });
      expect(defaultPipeline(VoicePipelineType.realtime).toJson(), {
        'type': 'realtime',
        'model': 'fishaudio/live-3',
      });
    });

    test('Live 3 sends its LLM, and reads it back', () {
      const pipeline = RealtimePipeline(
        model: 'fishaudio/live-3',
        llm: 'qwen/qwen3.6-flash',
        settings: {'own_speech': 'quiet'},
      );
      final json = pipeline.toJson();
      expect(json, {
        'own_speech': 'quiet',
        'type': 'realtime',
        'model': 'fishaudio/live-3',
        'llm': {'model': 'qwen/qwen3.6-flash'},
      });
      expect(parseVoicePipeline(json), pipeline);
      expect(pipeline.copyWith(model: 'fishaudio/realtime-1-mini').toJson(), {
        'type': 'realtime',
        'model': 'fishaudio/realtime-1-mini',
      });
    });

    test('cascaded sends filler_words when set, keeps it on a new model, and reads it back', () {
      const pipeline = CascadedPipeline(
        stt: 'deepgram/flux-general-multi',
        llm: 'qwen/qwen3.6-flash',
        tts: 'fishaudio/s3-pro',
        ttsSettings: {'speed': 1.1},
        fillerWords: false,
      );
      final json = pipeline.toJson();
      expect(json, {
        'type': 'cascaded',
        'stt': {'model': 'deepgram/flux-general-multi'},
        'llm': {'model': 'qwen/qwen3.6-flash'},
        'tts': {'speed': 1.1, 'model': 'fishaudio/s3-pro'},
        'filler_words': false,
      });
      expect(parseVoicePipeline(json), pipeline);
      expect(pipeline.copyWith(llm: 'google/gemma-4-31b-it').fillerWords, isFalse);
    });

    test('voice only is sent as model none', () {
      expect(LemonSliceVideoModel.voice.apiId, 'none');
      expect(LemonSliceVideoModel.voice.voiceOnly, isTrue);
      expect(LemonSliceVideoModel.roleplay.voiceOnly, isFalse);
    });

    test('the start-call request carries the pipeline and languages, and leaves them out when unset', () async {
      final bodies = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'token': 't', 'room_url': 'wss://example'}), 200);
      });
      const request = RoomRequest(startCallUrl: 'http://localhost/api/lemonslice/start-call');
      await http.runWithClient(
        () => createRoom(
          request,
          const StartCallOptions(
            model: 'none',
            voicePipeline: RealtimePipeline(model: 'fishaudio/live-3'),
            subtitlesTranslateTo: 'ja',
            replyLanguage: 'auto',
          ),
        ),
        () => client,
      );
      await http.runWithClient(() => createRoom(request, const StartCallOptions(model: 'cwm-1')), () => client);
      expect(bodies[0]['model'], 'none');
      expect(bodies[0]['voice_pipeline'], {'type': 'realtime', 'model': 'fishaudio/live-3'});
      expect(bodies[0]['subtitles_translate_to'], 'ja');
      expect(bodies[0]['reply_language'], 'auto');
      expect(bodies[1].keys, isNot(contains('voice_pipeline')));
      expect(bodies[1].keys, isNot(contains('subtitles_translate_to')));
      expect(bodies[1].keys, isNot(contains('reply_language')));
      expect(bodies[0]['supports_vp9'], isFalse);
    });

    test('supportsVp9: null asks the device, and says no when it cannot ask', () async {
      final bodies = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'token': 't', 'room_url': 'wss://example'}), 200);
      });
      for (final supportsVp9 in [true, null]) {
        final request = RoomRequest(startCallUrl: 'http://localhost/start-call', supportsVp9: supportsVp9);
        await http.runWithClient(() => createRoom(request, const StartCallOptions()), () => client);
      }
      expect(bodies[0]['supports_vp9'], isTrue);
      // Tests have no WebRTC plugin, so asking the device fails and falls back to VP8.
      expect(bodies[1]['supports_vp9'], isFalse);
    });
  });

  testWidgets('voice only shows the agent image in a circle on the start screen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LemonSliceCall(
          startCallUrl: 'http://localhost:3001/api/lemonslice/start-call',
          avatarVariants: false,
          models: [LemonSliceVideoModelOption(LemonSliceVideoModel.voice)],
        ),
      ),
    );
    await tester.pump();
    expect(find.descendant(of: find.byType(CallStage), matching: find.byType(ClipOval)), findsOneWidget);
  });

  testWidgets('a 9:16 video sits 20 below center, and stays on a short screen', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    Future<Offset> videoCenter(Size screen, LemonSliceAspectRatio aspectRatio) async {
      tester.view.physicalSize = screen;
      await tester.pumpWidget(MaterialApp(home: CallStage(aspectRatio: aspectRatio)));
      return tester.getCenter(find.descendant(of: find.byType(AspectRatio), matching: find.byType(ClipRect)));
    }

    const phone = Size(402, 874);
    expect((await videoCenter(phone, LemonSliceAspectRatio.twoByThree)).dy, closeTo(437, 0.01));
    expect((await videoCenter(phone, LemonSliceAspectRatio.nineBySixteen)).dy, closeTo(457, 0.01));
    // 9:16 already fills this one, so there is no room to move.
    expect(
      (await videoCenter(const Size(360, 640), LemonSliceAspectRatio.nineBySixteen)).dy,
      closeTo(320, 0.01),
    );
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
            LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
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

  testWidgets('onConnected gets the session id once start-call answers', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final client = MockClient(
      (request) async =>
          http.Response(jsonEncode({'token': 't', 'room_url': 'wss://example', 'session_id': 'sess_1'}), 200),
    );
    final ids = <String?>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: LemonSliceCall(
            startCallUrl: 'http://localhost:3001/api/lemonslice/start-call',
            avatarVariants: false,
            models: const [LemonSliceVideoModelOption(LemonSliceVideoModel.standard)],
            onConnected: ids.add,
          ),
        ),
      );
      await tester.tap(find.text('Start call'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }, () => client);
    expect(ids, ['sess_1']);
    // Swap the call out before the next frame builds its LiveKit room against the fake server.
    await tester.pumpWidget(const SizedBox());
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
}
