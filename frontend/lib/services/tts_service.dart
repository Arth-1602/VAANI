import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/language_spec.dart';

enum TtsPlaybackState {
  idle,
  checking,
  playing,
  paused,
  stopped,
  error,
}

class VoiceAvailability {
  const VoiceAvailability({
    required this.languageCode,
    required this.isAvailable,
    this.localeId,
    this.unavailableReason,
  });

  final String languageCode;
  final bool isAvailable;
  final String? localeId;
  final String? unavailableReason;
}

/// Abstraction over platform TTS engine for testability.
abstract class TtsPlatform {
  Future<bool> isLanguageAvailable(String localeTag);
  Future<List<Map<String, String>>> getVoices();
  Future<void> setLanguage(String localeTag);
  Future<void> setSpeechRate(double rate);
  Future<void> setVolume(double volume);
  Future<void> setPitch(double pitch);
  Future<void> speak(String text);
  Future<void> stop();
  void setStartHandler(VoidCallback handler);
  void setCompletionHandler(VoidCallback handler);
  void setCancelHandler(VoidCallback handler);
  void setErrorHandler(void Function(dynamic message) handler);
  Future<void> dispose();
}

/// Production TTS platform backed by flutter_tts.
class FlutterTtsPlatform implements TtsPlatform {
  FlutterTtsPlatform() : _tts = FlutterTts();

  final FlutterTts _tts;

  @override
  Future<bool> isLanguageAvailable(String localeTag) async {
    final result = await _tts.isLanguageAvailable(localeTag);
    if (result is bool) return result;
    if (result is int) return result == 1;
    return false;
  }

  @override
  Future<List<Map<String, String>>> getVoices() async {
    final raw = await _tts.getVoices;
    if (raw == null) return const [];
    return raw.cast<Map<String, String>>();
  }

  @override
  Future<void> setLanguage(String localeTag) => _tts.setLanguage(localeTag);

  @override
  Future<void> setSpeechRate(double rate) => _tts.setSpeechRate(rate);

  @override
  Future<void> setVolume(double volume) => _tts.setVolume(volume);

  @override
  Future<void> setPitch(double pitch) => _tts.setPitch(pitch);

  @override
  Future<void> speak(String text) => _tts.speak(text);

  @override
  Future<void> stop() => _tts.stop();

  @override
  void setStartHandler(VoidCallback handler) {
    _tts.setStartHandler(handler);
  }

  @override
  void setCompletionHandler(VoidCallback handler) {
    _tts.setCompletionHandler(handler);
  }

  @override
  void setCancelHandler(VoidCallback handler) {
    _tts.setCancelHandler(handler);
  }

  @override
  void setErrorHandler(void Function(dynamic message) handler) {
    _tts.setErrorHandler(handler);
  }

  @override
  Future<void> dispose() => _tts.stop();
}

/// Preferred locale tags per supported language (ordered by preference).
const Map<String, List<String>> _preferredLocales = {
  'hi': ['hi-IN', 'hi_IN', 'hi'],
  'en': ['en-IN', 'en_IN', 'en-US', 'en_US', 'en-GB', 'en_GB'],
};

class TtsService extends ChangeNotifier {
  TtsService({TtsPlatform? platform})
      : _platform = platform ?? FlutterTtsPlatform() {
    _registerHandlers();
  }

  final TtsPlatform _platform;

  TtsPlaybackState _state = TtsPlaybackState.idle;
  String? _currentText;
  String? _currentLanguageCode;
  String? _errorMessage;

  /// Cache of voice availability per language code, populated lazily.
  final Map<String, VoiceAvailability> _voiceCache = {};

  TtsPlaybackState get state => _state;
  String? get currentText => _currentText;
  String? get currentLanguageCode => _currentLanguageCode;
  String? get errorMessage => _errorMessage;
  bool get isPlaying => _state == TtsPlaybackState.playing;
  bool get isBusy =>
      _state == TtsPlaybackState.checking || _state == TtsPlaybackState.playing;

  void _registerHandlers() {
    _platform.setStartHandler(() {
      _state = TtsPlaybackState.playing;
      _errorMessage = null;
      notifyListeners();
    });
    _platform.setCompletionHandler(() {
      _state = TtsPlaybackState.stopped;
      notifyListeners();
    });
    _platform.setCancelHandler(() {
      _state = TtsPlaybackState.stopped;
      notifyListeners();
    });
    _platform.setErrorHandler((dynamic message) {
      _state = TtsPlaybackState.error;
      _errorMessage = 'TTS playback error: $message';
      notifyListeners();
    });
  }

  /// Check whether the device TTS engine has a suitable voice for [language].
  Future<VoiceAvailability> checkVoiceAvailability(LanguageSpec language) async {
    if (_voiceCache.containsKey(language.code)) {
      return _voiceCache[language.code]!;
    }

    final candidates = _preferredLocales[language.code];
    if (candidates == null) {
      final result = VoiceAvailability(
        languageCode: language.code,
        isAvailable: false,
        unavailableReason:
            '${language.displayName} is not in the supported language list.',
      );
      _voiceCache[language.code] = result;
      return result;
    }

    for (final locale in candidates) {
      try {
        final available = await _platform.isLanguageAvailable(locale);
        if (available) {
          final result = VoiceAvailability(
            languageCode: language.code,
            isAvailable: true,
            localeId: locale,
          );
          _voiceCache[language.code] = result;
          return result;
        }
      } catch (_) {
        continue;
      }
    }

    final result = VoiceAvailability(
      languageCode: language.code,
      isAvailable: false,
      unavailableReason:
          '${language.displayName} TTS voice is not installed on this device. '
          'Open Android Settings → Accessibility → Text-to-speech to download it.',
    );
    _voiceCache[language.code] = result;
    return result;
  }

  /// Speak [text] in [language]. Stops any in-progress playback first.
  Future<void> speak({
    required String text,
    required LanguageSpec language,
    double speechRate = 1.0,
  }) async {
    if (isBusy) {
      await stop();
    }

    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      _setError('No text to speak.');
      return;
    }

    _state = TtsPlaybackState.checking;
    _currentText = cleaned;
    _currentLanguageCode = language.code;
    _errorMessage = null;
    notifyListeners();

    final availability = await checkVoiceAvailability(language);
    if (!availability.isAvailable) {
      _setError(
        availability.unavailableReason ??
            '${language.displayName} TTS voice is not available.',
      );
      return;
    }

    try {
      final clampedRate = speechRate.clamp(0.75, 1.5);
      await _platform.setLanguage(availability.localeId!);
      await _platform.setSpeechRate(clampedRate);
      await _platform.setVolume(1.0);
      await _platform.setPitch(1.0);
      await _platform.speak(cleaned);
      // State is updated to `playing` by the start handler.
    } catch (e) {
      _setError('Could not start TTS playback: $e');
    }
  }

  /// Stop current playback.
  Future<void> stop() async {
    try {
      await _platform.stop();
    } catch (_) {}
    _state = TtsPlaybackState.stopped;
    notifyListeners();
  }

  void resetError() {
    if (_state == TtsPlaybackState.error) {
      _state = TtsPlaybackState.idle;
      _errorMessage = null;
      notifyListeners();
    }
  }

  void _setError(String message) {
    _state = TtsPlaybackState.error;
    _errorMessage = message;
    notifyListeners();
  }

  @override
  Future<void> dispose() async {
    await _platform.dispose();
    super.dispose();
  }
}
