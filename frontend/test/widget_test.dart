import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:vaani/main.dart';
import 'package:vaani/models/language_spec.dart';
import 'package:vaani/services/api_client.dart';
import 'package:vaani/services/speech_recognition_service.dart';
import 'package:vaani/services/tts_service.dart';
import 'package:vaani/utils/constants.dart';

// ── Fake speech driver (for tests only) ───────────────────────────────────────

class _FakeSpeechDriver implements SpeechRecognitionDriver {
  MicPermissionResult permissionResult = MicPermissionResult.granted;
  bool serviceAvailable = true;
  List<DeviceLocale> locales = const [
    DeviceLocale(localeId: 'hi_IN', name: 'Hindi (India)'),
    DeviceLocale(localeId: 'en_IN', name: 'English (India)'),
  ];

  int listenCallCount = 0;
  String? lastLocaleId;
  void Function(String, bool)? _onResult;

  @override
  Future<MicPermissionResult> requestMicrophonePermission() async =>
      permissionResult;
  @override
  Future<bool> openSystemAppSettings() async => true;
  @override
  Future<bool> initialize({
    required void Function(String) onStatus,
    required void Function(String) onError,
  }) async =>
      serviceAvailable;
  @override
  Future<List<DeviceLocale>> getLocales() async => locales;
  @override
  Future<void> listen({
    required String localeId,
    required void Function(String, bool) onResult,
  }) async {
    listenCallCount += 1;
    lastLocaleId = localeId;
    _onResult = onResult;
  }

  void emitResult(String text, {bool isFinal = false}) =>
      _onResult?.call(text, isFinal);
  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

// ── Fake TTS platform (for tests only) ────────────────────────────────────────

class _FakeTtsPlatform implements TtsPlatform {
  final Map<String, bool> _languageAvailability;
  bool autoComplete;

  _FakeTtsPlatform({
    Map<String, bool>? languageAvailability,
    this.autoComplete = true,
  }) : _languageAvailability = languageAvailability ??
            {'hi-IN': true, 'en-IN': true, 'en-US': true};

  final List<String> spokenTexts = [];
  final List<String> spokenLanguages = [];
  bool stopped = false;
  String? lastLanguage;

  VoidCallback? _startHandler;
  VoidCallback? _completionHandler;
  VoidCallback? _cancelHandler;

  @override
  Future<bool> isLanguageAvailable(String localeTag) async =>
      _languageAvailability[localeTag] ?? false;
  @override
  Future<List<Map<String, String>>> getVoices() async => [];
  @override
  Future<void> setLanguage(String localeTag) async => lastLanguage = localeTag;
  @override
  Future<void> setSpeechRate(double rate) async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setPitch(double pitch) async {}
  @override
  Future<void> speak(String text) async {
    spokenTexts.add(text);
    if (lastLanguage != null) spokenLanguages.add(lastLanguage!);
    _startHandler?.call();
    if (autoComplete) {
      _completionHandler?.call();
    }
  }

  @override
  Future<void> stop() async {
    stopped = true;
    _cancelHandler?.call();
  }

  @override
  void setStartHandler(VoidCallback handler) => _startHandler = handler;
  @override
  void setCompletionHandler(VoidCallback handler) =>
      _completionHandler = handler;
  @override
  void setCancelHandler(VoidCallback handler) => _cancelHandler = handler;
  @override
  void setErrorHandler(void Function(dynamic) handler) {}
  @override
  Future<void> dispose() async {}
}

void main() {
  group('TtsService unit tests', () {
    test('speaks Hindi text when hi-IN voice is available', () async {
      final platform = _FakeTtsPlatform();
      final service = TtsService(platform: platform);

      await service.speak(text: 'नमस्ते', language: LanguageSpec.hindi);

      expect(platform.spokenTexts, contains('नमस्ते'));
      expect(platform.lastLanguage, 'hi-IN');
      expect(service.state, TtsPlaybackState.stopped);
    });

    test('enters error state when Hindi voice is unavailable', () async {
      final platform = _FakeTtsPlatform(
        languageAvailability: {'hi-IN': false, 'hi_IN': false, 'hi': false},
      );
      final service = TtsService(platform: platform);

      await service.speak(text: 'नमस्ते', language: LanguageSpec.hindi);

      expect(service.state, TtsPlaybackState.error);
      expect(service.errorMessage, contains('Hindi'));
      expect(platform.spokenTexts, isEmpty);
    });

    test('stops active playback before new speak call', () async {
      final platform = _FakeTtsPlatform(autoComplete: false);
      final service = TtsService(platform: platform);

      await service.speak(text: 'First', language: LanguageSpec.english);
      expect(service.isPlaying, isTrue);

      await service.speak(text: 'Second', language: LanguageSpec.english);
      expect(platform.stopped, isTrue);
      expect(platform.spokenTexts, ['First', 'Second']);
    });
  });

  testWidgets('Home screen branding, backend health check, and navigation', (
    WidgetTester tester,
  ) async {
    final mockHealthHttp = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'app_name': 'VAANI Backend',
          'version': '0.1.0',
          'environment': 'development',
          'supported_languages': ['hi', 'en'],
        }),
        200,
      );
    });

    await tester.pumpWidget(
      VaaniApp(apiClient: ApiClient(client: mockHealthHttp)),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appName), findsWidgets);
    expect(find.text(AppConstants.tagline), findsOneWidget);
    expect(find.text('Hindi ↔ English'), findsOneWidget);
    expect(find.text('Backend: Connected'), findsOneWidget);

    await tester.tap(find.byTooltip('Swap languages'));
    await tester.pumpAndSettle();
    expect(find.text('English ↔ Hindi'), findsOneWidget);

    await tester.tap(find.text('Start Conversation'));
    await tester.pumpAndSettle();
    expect(find.text('Ready for Two-Way Voice Translation'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Identify Object'));
    await tester.pumpAndSettle();
    expect(find.text('Camera Preview'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('About VAANI'), 200);
    expect(find.text('About VAANI'), findsOneWidget);
  });

  testWidgets(
    'Mock test: 3 alternating Hindi-English conversation turns end-to-end',
    (WidgetTester tester) async {
      final speechDriver = _FakeSpeechDriver();
      final ttsPlatform = _FakeTtsPlatform();
      final mockHttp = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final src = body['source_language'] as String;
        final text = body['text'] as String;
        if (src == 'hi' && text == 'नमस्ते') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'original_text': text,
                'translated_text': 'Hello',
                'source_language': 'hi',
                'target_language': 'en',
                'provider': 'mock',
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (src == 'en' && text == 'How are you?') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'original_text': text,
                'translated_text': 'आप कैसे हैं?',
                'source_language': 'en',
                'target_language': 'hi',
                'provider': 'mock',
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'original_text': text,
              'translated_text': 'I am fine',
              'source_language': 'hi',
              'target_language': 'en',
              'provider': 'mock',
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final app = VaaniApp(
        speechService: SpeechRecognitionService(driver: speechDriver),
        ttsService: TtsService(platform: ttsPlatform),
        apiClient: ApiClient(client: mockHttp),
      );

      await tester.pumpWidget(app);
      await tester.tap(find.text('Start Conversation'));
      await tester.pumpAndSettle();

      // Turn 1: Person A (Hindi -> English)
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      expect(speechDriver.lastLocaleId, 'hi_IN');
      speechDriver.emitResult('नमस्ते', isFinal: true);
      await tester.pumpAndSettle();
      expect(find.text('नमस्ते'), findsOneWidget);
      expect(find.text('Hello'), findsOneWidget);

      // Turn 2: Switch to Person B (English -> Hindi)
      await tester.tap(find.text('Person B (English)'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      expect(speechDriver.lastLocaleId, 'en_IN');
      speechDriver.emitResult('How are you?', isFinal: true);
      await tester.pumpAndSettle();
      expect(find.text('How are you?'), findsOneWidget);
      expect(find.text('आप कैसे हैं?'), findsOneWidget);

      // Turn 3: Switch back to Person A (Hindi -> English)
      await tester.tap(find.text('Person A (Hindi)'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      speechDriver.emitResult('मैं ठीक हूँ', isFinal: true);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('I am fine'), 200);
      expect(find.text('मैं ठीक हूँ'), findsOneWidget);
      expect(find.text('I am fine'), findsOneWidget);

      // Verify TTS spoke target languages in order: en-IN, hi-IN, en-IN
      expect(ttsPlatform.spokenTexts, ['Hello', 'आप कैसे हैं?', 'I am fine']);
      expect(ttsPlatform.spokenLanguages, ['en-IN', 'hi-IN', 'en-IN']);
    },
  );

  testWidgets(
    'Mock test: blocks recording while TTS plays and retries failed translation',
    (WidgetTester tester) async {
      final speechDriver = _FakeSpeechDriver();
      final ttsPlatform = _FakeTtsPlatform(autoComplete: false);
      int attempts = 0;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/health') {
          return http.Response(jsonEncode({'status': 'ok'}), 200);
        }
        attempts += 1;
        if (attempts == 1) {
          return http.Response(
            jsonEncode({'detail': 'BHASHINI credentials missing'}),
            503,
          );
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'original_text': 'नमस्ते',
              'translated_text': 'Hello',
              'source_language': 'hi',
              'target_language': 'en',
              'provider': 'mock',
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final app = VaaniApp(
        speechService: SpeechRecognitionService(driver: speechDriver),
        ttsService: TtsService(platform: ttsPlatform),
        apiClient: ApiClient(client: mockHttp),
      );

      await tester.pumpWidget(app);
      await tester.tap(find.text('Start Conversation'));
      await tester.pumpAndSettle();

      // Speak -> translation fails with 503
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();
      speechDriver.emitResult('नमस्ते', isFinal: true);
      await tester.pumpAndSettle();

      expect(find.text('BHASHINI credentials missing'), findsOneWidget);
      expect(find.text('Retry Translation'), findsOneWidget);

      // Retry -> succeeds and starts TTS playback (autoComplete: false)
      await tester.tap(find.text('Retry Translation'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(
        find.text('Playing translation... Tap Stop audio before speaking'),
        findsOneWidget,
      );

      // Tapping playback-blocked button must NOT start a new recording
      final callsBeforeTap = speechDriver.listenCallCount;
      await tester.tap(find.byIcon(Icons.volume_up_rounded).last);
      await tester.pump();
      expect(speechDriver.listenCallCount, callsBeforeTap);
    },
  );
}
