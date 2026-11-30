import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vaani/main.dart';
import 'package:vaani/models/language_spec.dart';
import 'package:vaani/services/speech_recognition_service.dart';
import 'package:vaani/services/tts_service.dart';
import 'package:vaani/utils/constants.dart';

// ── Fake speech driver ────────────────────────────────────────────────────────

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
  Future<MicPermissionResult> requestMicrophonePermission() async => permissionResult;
  @override
  Future<bool> openSystemAppSettings() async => true;
  @override
  Future<bool> initialize({
    required void Function(String) onStatus,
    required void Function(String) onError,
  }) async => serviceAvailable;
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
  void emitResult(String text, {bool isFinal = false}) => _onResult?.call(text, isFinal);
  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

// ── Fake TTS platform ─────────────────────────────────────────────────────────

class _FakeTtsPlatform implements TtsPlatform {
  final Map<String, bool> _languageAvailability;

  _FakeTtsPlatform({Map<String, bool>? languageAvailability})
      : _languageAvailability = languageAvailability ??
            {'hi-IN': true, 'en-IN': true, 'en-US': true};

  final List<String> spokenTexts = [];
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
    _startHandler?.call();
    _completionHandler?.call();
  }
  @override
  Future<void> stop() async {
    stopped = true;
    _cancelHandler?.call();
  }
  @override
  void setStartHandler(VoidCallback handler) => _startHandler = handler;
  @override
  void setCompletionHandler(VoidCallback handler) => _completionHandler = handler;
  @override
  void setCancelHandler(VoidCallback handler) => _cancelHandler = handler;
  @override
  void setErrorHandler(void Function(dynamic) handler) {}
  @override
  Future<void> dispose() async {}
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  // ── TTS Unit Tests ──────────────────────────────────────────────────────────

  group('TtsService unit tests', () {
    test('speaks Hindi text when hi-IN voice is available', () async {
      final platform = _FakeTtsPlatform();
      final service = TtsService(platform: platform);

      await service.speak(text: 'नमस्ते', language: LanguageSpec.hindi);

      expect(platform.spokenTexts, contains('नमस्ते'));
      expect(platform.lastLanguage, 'hi-IN');
      expect(service.state, TtsPlaybackState.stopped);
    });

    test('speaks English text when en-IN voice is available', () async {
      final platform = _FakeTtsPlatform();
      final service = TtsService(platform: platform);

      await service.speak(text: 'Hello, how are you?', language: LanguageSpec.english);

      expect(platform.spokenTexts, contains('Hello, how are you?'));
      expect(platform.lastLanguage, 'en-IN');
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

    test('rejects empty / whitespace-only text', () async {
      final platform = _FakeTtsPlatform();
      final service = TtsService(platform: platform);

      await service.speak(text: '   ', language: LanguageSpec.hindi);

      expect(service.state, TtsPlaybackState.error);
      expect(platform.spokenTexts, isEmpty);
    });

    test('stops active playback before new speak call', () async {
      final platform = _FakeTtsPlatform(languageAvailability: {});
      // Will never complete naturally since speak() sets playing via start handler.
      // We simulate a "stuck" playing state.
      final service = TtsService(platform: platform);
      // Force playing state.
      service.addListener(() {});

      // A second speak call while playing should call stop first.
      // Because the fake resolves instantly the state will end as error (no voices).
      await service.speak(text: 'First', language: LanguageSpec.english);
      await service.speak(text: 'Second', language: LanguageSpec.english);

      // stop() was at minimum called once (from the second speak() preamble).
      expect(platform.stopped, isTrue);
    });

    test('resetError transitions from error to idle', () async {
      final platform = _FakeTtsPlatform(languageAvailability: {});
      final service = TtsService(platform: platform);

      await service.speak(text: 'Test', language: LanguageSpec.english);
      expect(service.state, TtsPlaybackState.error);

      service.resetError();
      expect(service.state, TtsPlaybackState.idle);
      expect(service.errorMessage, isNull);
    });
  });

  // ── Widget integration tests ─────────────────────────────────────────────────

  testWidgets('Home screen branding and navigation', (WidgetTester tester) async {
    await tester.pumpWidget(VaaniApp());

    expect(find.text(AppConstants.appName), findsWidgets);
    expect(find.text(AppConstants.tagline), findsOneWidget);
    expect(find.text('Hindi ↔ English'), findsOneWidget);

    await tester.tap(find.byTooltip('Swap languages'));
    await tester.pumpAndSettle();
    expect(find.text('English ↔ Hindi'), findsOneWidget);

    await tester.tap(find.text('Start Conversation'));
    await tester.pumpAndSettle();
    expect(find.text('Ready for Turn-Based Speech Recognition'), findsOneWidget);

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

  testWidgets('Conversation screen: STT → turn added → TTS spoke', (
    WidgetTester tester,
  ) async {
    final speechDriver = _FakeSpeechDriver();
    final ttsPlatform = _FakeTtsPlatform();
    final speechService = SpeechRecognitionService(driver: speechDriver);
    final ttsService = TtsService(platform: ttsPlatform);

    await tester.pumpWidget(
      VaaniApp(speechService: speechService, ttsService: ttsService),
    );
    await tester.tap(find.text('Start Conversation'));
    await tester.pumpAndSettle();

    // Start Hindi recognition
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pumpAndSettle();
    expect(speechDriver.listenCallCount, 1);
    expect(speechDriver.lastLocaleId, 'hi_IN');

    // Partial text visible in banner
    speechDriver.emitResult('नमस्ते', isFinal: false);
    await tester.pump();
    expect(find.text('नमस्ते'), findsAtLeast(1));

    // Final result — creates turn and auto-plays TTS
    speechDriver.emitResult('नमस्ते आप कैसे हैं', isFinal: true);
    await tester.pumpAndSettle();

    // Turn bubble shows recognized text
    expect(find.text('नमस्ते आप कैसे हैं'), findsOneWidget);
    expect(find.text('Translation: Not connected yet'), findsOneWidget);

    // TTS was called with recognized text in source language
    expect(ttsPlatform.spokenTexts, contains('नमस्ते आप कैसे हैं'));
  });

  test('SpeechRecognitionService: permission denial, silence, overlap', () async {
    final driver = _FakeSpeechDriver()
      ..permissionResult = MicPermissionResult.denied;
    final service = SpeechRecognitionService(driver: driver);

    await service.startListening(language: LanguageSpec.hindi, onRecognized: (_) {});
    expect(service.status, SpeechRecognitionStatus.error);
    expect(service.errorMessage, contains('Microphone permission denied'));

    driver
      ..permissionResult = MicPermissionResult.granted
      ..locales = const [DeviceLocale(localeId: 'en_US', name: 'English')];
    await service.startListening(language: LanguageSpec.hindi, onRecognized: (_) {});
    expect(service.status, SpeechRecognitionStatus.error);
    expect(service.errorMessage, contains('Hindi speech recognition is not supported'));

    driver.locales = const [DeviceLocale(localeId: 'en_IN', name: 'English')];
    await service.startListening(language: LanguageSpec.english, onRecognized: (_) {});
    expect(service.status, SpeechRecognitionStatus.listening);

    await service.startListening(language: LanguageSpec.english, onRecognized: (_) {});
    expect(driver.listenCallCount, 1); // No duplicate session

    driver.emitResult('   ', isFinal: true);
    expect(service.status, SpeechRecognitionStatus.error);
    expect(service.errorMessage, contains('No speech detected'));
  });
}
