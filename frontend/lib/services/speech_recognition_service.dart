import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/language_spec.dart';

enum SpeechRecognitionStatus {
  idle,
  initializing,
  listening,
  processing,
  success,
  error,
}

enum MicPermissionResult {
  granted,
  denied,
  permanentlyDenied,
}

class DeviceLocale {
  const DeviceLocale({required this.localeId, required this.name});

  final String localeId;
  final String name;
}

abstract class SpeechRecognitionDriver {
  Future<MicPermissionResult> requestMicrophonePermission();
  Future<bool> openSystemAppSettings();
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String errorMsg) onError,
  });
  Future<List<DeviceLocale>> getLocales();
  Future<void> listen({
    required String localeId,
    required void Function(String recognizedWords, bool finalResult) onResult,
  });
  Future<void> stop();
  Future<void> cancel();
}

class DeviceSpeechRecognitionDriver implements SpeechRecognitionDriver {
  DeviceSpeechRecognitionDriver({SpeechToText? speechToText})
      : _speech = speechToText ?? SpeechToText();

  final SpeechToText _speech;

  @override
  Future<MicPermissionResult> requestMicrophonePermission() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return MicPermissionResult.granted;

    status = await Permission.microphone.request();
    if (status.isGranted) return MicPermissionResult.granted;
    if (status.isPermanentlyDenied) {
      return MicPermissionResult.permanentlyDenied;
    }
    return MicPermissionResult.denied;
  }

  @override
  Future<bool> openSystemAppSettings() => openAppSettings();

  @override
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String errorMsg) onError,
  }) {
    return _speech.initialize(
      onStatus: onStatus,
      onError: (SpeechRecognitionError error) => onError(error.errorMsg),
    );
  }

  @override
  Future<List<DeviceLocale>> getLocales() async {
    final locales = await _speech.locales();
    return locales
        .map((l) => DeviceLocale(localeId: l.localeId, name: l.name))
        .toList();
  }

  @override
  Future<void> listen({
    required String localeId,
    required void Function(String recognizedWords, bool finalResult) onResult,
  }) {
    return _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        listenMode: ListenMode.confirmation,
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (SpeechRecognitionResult result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() => _speech.cancel();
}

class SpeechRecognitionService extends ChangeNotifier {
  SpeechRecognitionService({SpeechRecognitionDriver? driver})
      : _driver = driver ?? DeviceSpeechRecognitionDriver();

  final SpeechRecognitionDriver _driver;

  SpeechRecognitionStatus _status = SpeechRecognitionStatus.idle;
  String _partialText = '';
  String _recognizedText = '';
  String? _errorMessage;
  bool _isPermissionPermanentlyDenied = false;
  bool _isInitialized = false;
  List<DeviceLocale> _cachedLocales = const [];
  void Function(String recognizedText)? _onFinalSuccess;

  SpeechRecognitionStatus get status => _status;
  String get partialText => _partialText;
  String get recognizedText => _recognizedText;
  String? get errorMessage => _errorMessage;
  bool get isPermissionPermanentlyDenied => _isPermissionPermanentlyDenied;

  bool get isBusy =>
      _status == SpeechRecognitionStatus.initializing ||
      _status == SpeechRecognitionStatus.listening ||
      _status == SpeechRecognitionStatus.processing;

  Future<void> startListening({
    required LanguageSpec language,
    required void Function(String recognizedText) onRecognized,
  }) async {
    // Prevent duplicate recordings and overlapping recognition sessions.
    if (isBusy) return;

    _onFinalSuccess = onRecognized;
    _partialText = '';
    _recognizedText = '';
    _errorMessage = null;
    _isPermissionPermanentlyDenied = false;
    _status = SpeechRecognitionStatus.initializing;
    notifyListeners();

    final permission = await _driver.requestMicrophonePermission();
    if (permission == MicPermissionResult.denied) {
      _setError(
        'Microphone permission denied. Please allow microphone access to speak.',
      );
      return;
    }
    if (permission == MicPermissionResult.permanentlyDenied) {
      _isPermissionPermanentlyDenied = true;
      _setError(
        'Microphone permission is permanently denied. Open app settings to enable it.',
      );
      return;
    }

    if (!_isInitialized) {
      final available = await _driver.initialize(
        onStatus: _handlePlatformStatus,
        onError: _handlePlatformError,
      );
      if (!available) {
        _setError(
          'Speech recognition service is unavailable on this device.',
        );
        return;
      }
      _isInitialized = true;
      _cachedLocales = await _driver.getLocales();
    }

    final resolvedLocale = _resolveLocaleForLanguage(language, _cachedLocales);
    if (resolvedLocale == null) {
      _setError(
        '${language.displayName} speech recognition is not supported or its '
        'language pack is not installed on this device.',
      );
      return;
    }

    _status = SpeechRecognitionStatus.listening;
    notifyListeners();

    try {
      await _driver.listen(
        localeId: resolvedLocale,
        onResult: (words, isFinal) {
          _partialText = words;
          if (isFinal) {
            _finalizeTranscript(words);
          } else {
            notifyListeners();
          }
        },
      );
    } catch (e) {
      _setError('Could not start speech recognition. Please try again.');
    }
  }

  Future<void> stopListening() async {
    if (_status != SpeechRecognitionStatus.listening) return;

    _status = SpeechRecognitionStatus.processing;
    notifyListeners();

    try {
      await _driver.stop();
    } catch (_) {
      _setError('Failed to stop recording cleanly.');
      return;
    }

    // If the platform delivered partial text but has not yet finalized,
    // finalize on stop only if no error occurred and status is still processing.
    if (_status == SpeechRecognitionStatus.processing &&
        _partialText.trim().isNotEmpty) {
      _finalizeTranscript(_partialText);
    }
  }

  Future<void> cancelListening() async {
    if (!isBusy) return;
    await _driver.cancel();
    _status = SpeechRecognitionStatus.idle;
    _partialText = '';
    notifyListeners();
  }

  Future<bool> openSettings() => _driver.openSystemAppSettings();

  void resetState() {
    if (isBusy) return;
    _status = SpeechRecognitionStatus.idle;
    _partialText = '';
    _recognizedText = '';
    _errorMessage = null;
    _isPermissionPermanentlyDenied = false;
    notifyListeners();
  }

  void _handlePlatformStatus(String platformStatus) {
    if ((platformStatus == 'done' || platformStatus == 'notListening') &&
        _status == SpeechRecognitionStatus.listening) {
      _status = SpeechRecognitionStatus.processing;
      notifyListeners();
      if (_partialText.trim().isEmpty) {
        _setError('No speech detected or speech was unclear. Please try again.');
      } else {
        _finalizeTranscript(_partialText);
      }
    }
  }

  void _handlePlatformError(String errorMsg) {
    _setError(_mapPlatformError(errorMsg));
  }

  void _finalizeTranscript(String rawText) {
    if (_status == SpeechRecognitionStatus.success ||
        _status == SpeechRecognitionStatus.error) {
      return;
    }
    final cleaned = rawText.trim();
    if (cleaned.isEmpty) {
      _setError('No speech detected or speech was unclear. Please try again.');
      return;
    }
    _recognizedText = cleaned;
    _status = SpeechRecognitionStatus.success;
    _errorMessage = null;
    notifyListeners();
    _onFinalSuccess?.call(cleaned);
  }

  void _setError(String message) {
    _status = SpeechRecognitionStatus.error;
    _errorMessage = message;
    notifyListeners();
  }

  static String? _resolveLocaleForLanguage(
    LanguageSpec language,
    List<DeviceLocale> availableLocales,
  ) {
    if (availableLocales.isEmpty) {
      // Some devices return an empty list before first recognition; fall back
      // to standard BCP-47 locale IDs.
      return language.code == 'hi' ? 'hi-IN' : 'en-IN';
    }

    final preferred = language.code == 'hi'
        ? ['hi_IN', 'hi-IN', 'hi']
        : ['en_IN', 'en-IN', 'en_US', 'en-US', 'en_GB', 'en-GB', 'en'];

    for (final candidate in preferred) {
      for (final locale in availableLocales) {
        if (locale.localeId.toLowerCase() == candidate.toLowerCase()) {
          return locale.localeId;
        }
      }
    }

    for (final locale in availableLocales) {
      final normalized = locale.localeId.toLowerCase().replaceAll('-', '_');
      if (normalized.startsWith('${language.code.toLowerCase()}_') ||
          normalized == language.code.toLowerCase()) {
        return locale.localeId;
      }
    }

    return null;
  }

  static String _mapPlatformError(String errorMsg) {
    final normalized = errorMsg.toLowerCase();
    if (normalized.contains('network')) {
      return 'Network error during speech recognition. Check your connection or offline language pack.';
    }
    if (normalized.contains('no_match') || normalized.contains('timeout')) {
      return 'No speech detected or speech was unclear. Please try again.';
    }
    if (normalized.contains('permission')) {
      return 'Microphone permission is required for speech recognition.';
    }
    if (normalized.contains('busy')) {
      return 'Speech recognizer is busy. Please wait a moment and try again.';
    }
    if (normalized.contains('audio')) {
      return 'Audio recording error. Check if another app is using the microphone.';
    }
    return 'Speech recognition failed ($errorMsg).';
  }
}
