import 'package:flutter/material.dart';

import '../models/conversation_turn.dart';
import '../models/language_spec.dart';
import '../services/api_client.dart';
import '../services/speech_recognition_service.dart';
import '../services/tts_service.dart';
import '../services/vaani_app_state.dart';
import '../widgets/language_pair_bar.dart';
import '../widgets/push_to_talk_button.dart';
import '../widgets/translation_bubble.dart';
import '../widgets/tts_status_bar.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    super.key,
    required this.appState,
    this.speechService,
    this.ttsService,
    this.apiClient,
  });

  final VaaniAppState appState;
  final SpeechRecognitionService? speechService;
  final TtsService? ttsService;
  final ApiClient? apiClient;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  late final SpeechRecognitionService _speechService;
  late final TtsService _ttsService;
  late final ApiClient _apiClient;
  late final bool _ownsSpeechService;
  late final bool _ownsTtsService;

  bool _isPersonATurn = true;
  bool _isTranslating = false;
  String? _playingTurnId;

  @override
  void initState() {
    super.initState();
    _ownsSpeechService = widget.speechService == null;
    _speechService = widget.speechService ?? SpeechRecognitionService();
    _ownsTtsService = widget.ttsService == null;
    _ttsService = widget.ttsService ?? TtsService();
    _apiClient = widget.apiClient ??
        ApiClient(baseUrl: widget.appState.backendUrl);

    _ttsService.addListener(_onTtsStateChanged);
  }

  void _onTtsStateChanged() {
    if (!_ttsService.isPlaying && _playingTurnId != null && mounted) {
      setState(() => _playingTurnId = null);
    }
  }

  @override
  void dispose() {
    _ttsService.removeListener(_onTtsStateChanged);
    if (_ownsTtsService) _ttsService.dispose();
    if (_ownsSpeechService) _speechService.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _startSpeechRecognition() {
    // Do not start recording while translated audio is playing or translating.
    if (_ttsService.isBusy || _isTranslating) return;

    final sourceLang = _isPersonATurn
        ? widget.appState.personALanguage
        : widget.appState.personBLanguage;
    final targetLang = _isPersonATurn
        ? widget.appState.personBLanguage
        : widget.appState.personALanguage;
    final speakerLabel = _isPersonATurn ? 'Person A' : 'Person B';

    _speechService.startListening(
      language: sourceLang,
      onRecognized: (recognizedText) {
        final turnId = DateTime.now().microsecondsSinceEpoch.toString();
        widget.appState.addTurn(
          ConversationTurn(
            id: turnId,
            speakerLabel: speakerLabel,
            sourceLanguageCode: sourceLang.code,
            targetLanguageCode: targetLang.code,
            originalText: recognizedText,
            timestamp: DateTime.now(),
            isTranslating: true,
          ),
        );
        _translateAndSpeakTurn(
          turnId: turnId,
          text: recognizedText,
          sourceLang: sourceLang,
          targetLang: targetLang,
        );
      },
    );
  }

  void _stopSpeechRecognition() => _speechService.stopListening();

  Future<void> _translateAndSpeakTurn({
    required String turnId,
    required String text,
    required LanguageSpec sourceLang,
    required LanguageSpec targetLang,
  }) async {
    setState(() => _isTranslating = true);
    _apiClient.updateBaseUrl(widget.appState.backendUrl);

    try {
      final result = await _apiClient.translate(
        text: text,
        sourceLanguage: sourceLang.code,
        targetLanguage: targetLang.code,
      );

      if (!mounted) return;
      widget.appState.updateTurn(
        turnId,
        (current) => current.copyWith(
          translatedText: result.translatedText,
          clearTranslationError: true,
          isTranslating: false,
        ),
      );
      setState(() => _isTranslating = false);

      if (widget.appState.autoPlayAudio) {
        await _speakText(
          text: result.translatedText,
          language: targetLang,
          turnId: turnId,
        );
      }
    } on TranslationApiException catch (e) {
      if (!mounted) return;
      widget.appState.updateTurn(
        turnId,
        (current) => current.copyWith(
          translationError: e.message,
          isTranslating: false,
        ),
      );
      setState(() => _isTranslating = false);
    } catch (_) {
      if (!mounted) return;
      widget.appState.updateTurn(
        turnId,
        (current) => current.copyWith(
          translationError: 'Unexpected error while translating.',
          isTranslating: false,
        ),
      );
      setState(() => _isTranslating = false);
    }
  }

  Future<void> _retryTurnTranslation(ConversationTurn turn) async {
    if (_isTranslating || _speechService.isBusy) return;

    final sourceLang = LanguageSpec.mvpLanguages.firstWhere(
      (l) => l.code == turn.sourceLanguageCode,
      orElse: () => LanguageSpec.hindi,
    );
    final targetLang = LanguageSpec.mvpLanguages.firstWhere(
      (l) => l.code == turn.targetLanguageCode,
      orElse: () => LanguageSpec.english,
    );

    widget.appState.updateTurn(
      turn.id,
      (current) => current.copyWith(
        clearTranslationError: true,
        isTranslating: true,
      ),
    );

    await _translateAndSpeakTurn(
      turnId: turn.id,
      text: turn.originalText,
      sourceLang: sourceLang,
      targetLang: targetLang,
    );
  }

  Future<void> _speakText({
    required String text,
    required LanguageSpec language,
    required String? turnId,
  }) async {
    // Ensure STT is not active before playing TTS audio.
    if (_speechService.isBusy) {
      await _speechService.cancelListening();
    }
    if (!mounted) return;
    setState(() => _playingTurnId = turnId);
    await _ttsService.speak(
      text: text,
      language: language,
      speechRate: widget.appState.speechRate,
    );
  }

  Future<void> _replayTurn(ConversationTurn turn) async {
    if (_speechService.isBusy) return;

    if (_playingTurnId == turn.id && _ttsService.isPlaying) {
      await _ttsService.stop();
      return;
    }

    final translated = turn.translatedText?.trim() ?? '';
    if (translated.isEmpty) return;

    final lang = LanguageSpec.mvpLanguages.firstWhere(
      (l) => l.code == turn.targetLanguageCode,
      orElse: () => LanguageSpec.english,
    );

    await _speakText(text: translated, language: lang, turnId: turn.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.appState, _speechService, _ttsService]),
      builder: (context, _) {
        final activeLang = _isPersonATurn
            ? widget.appState.personALanguage
            : widget.appState.personBLanguage;
        final activeSpeaker = _isPersonATurn ? 'Person A' : 'Person B';
        final turns = widget.appState.turns;
        final speechStatus = _speechService.status;
        final isPipelineBusy =
            _speechService.isBusy || _isTranslating || _ttsService.isBusy;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Conversation'),
            actions: [
              IconButton(
                tooltip: 'Stop audio',
                onPressed: _ttsService.isBusy ? _ttsService.stop : null,
                icon: Icon(
                  _ttsService.isPlaying
                      ? Icons.stop_circle_rounded
                      : Icons.stop_circle_outlined,
                ),
              ),
              IconButton(
                tooltip: 'Clear conversation',
                onPressed: () {
                  widget.appState.clearConversation();
                  _speechService.resetState();
                  _ttsService.stop();
                  setState(() => _playingTurnId = null);
                  _showSnack('Conversation cleared');
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    children: [
                      LanguagePairBar(
                        personALanguage: widget.appState.personALanguage,
                        personBLanguage: widget.appState.personBLanguage,
                        onPersonAChanged: widget.appState.setPersonALanguage,
                        onPersonBChanged: widget.appState.setPersonBLanguage,
                        onSwap: isPipelineBusy
                            ? () {}
                            : widget.appState.swapLanguages,
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment<bool>(
                            value: true,
                            label: Text(
                              'Person A (${widget.appState.personALanguage.displayName})',
                            ),
                            icon: const Icon(Icons.person_outline),
                          ),
                          ButtonSegment<bool>(
                            value: false,
                            label: Text(
                              'Person B (${widget.appState.personBLanguage.displayName})',
                            ),
                            icon: const Icon(Icons.person_outline),
                          ),
                        ],
                        selected: {_isPersonATurn},
                        onSelectionChanged: isPipelineBusy
                            ? null
                            : (selection) {
                                setState(() {
                                  _isPersonATurn = selection.first;
                                });
                              },
                      ),
                    ],
                  ),
                ),
                TtsStatusBar(
                  ttsService: _ttsService,
                  onStop: _ttsService.stop,
                  onDismissError: _ttsService.resetError,
                ),
                _SpeechStatusBanner(
                  service: _speechService,
                  onOpenSettings: _speechService.openSettings,
                  onRetrySpeech: _startSpeechRecognition,
                  onDismiss: _speechService.resetState,
                ),
                Expanded(
                  child: turns.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 12,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.record_voice_over_outlined,
                                  size: 48,
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.7),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Ready for Two-Way Voice Translation',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Select who is speaking, then hold or tap the '
                                  'microphone button below. VAANI will recognize, '
                                  'translate, and speak the translation aloud.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: turns.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final turn = turns[index];
                            final isThisTurnPlaying =
                                _playingTurnId == turn.id &&
                                    _ttsService.isPlaying;
                            return TranslationBubble(
                              turn: turn,
                              isPersonA: turn.speakerLabel == 'Person A',
                              isPlayingAudio: isThisTurnPlaying,
                              onReplayAudio: () => _replayTurn(turn),
                              onRetryTranslation: () =>
                                  _retryTurnTranslation(turn),
                            );
                          },
                        ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: PushToTalkButton(
                    status: speechStatus,
                    activeSpeakerLabel: activeSpeaker,
                    activeLanguageName: activeLang.displayName,
                    isBlockedByPlayback: _ttsService.isBusy,
                    isTranslating: _isTranslating,
                    onPressStart: _startSpeechRecognition,
                    onPressEnd: _stopSpeechRecognition,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SpeechStatusBanner extends StatelessWidget {
  const _SpeechStatusBanner({
    required this.service,
    required this.onOpenSettings,
    required this.onRetrySpeech,
    required this.onDismiss,
  });

  final SpeechRecognitionService service;
  final Future<bool> Function() onOpenSettings;
  final VoidCallback onRetrySpeech;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = service.status;

    if (status == SpeechRecognitionStatus.idle) return const SizedBox.shrink();

    if (status == SpeechRecognitionStatus.listening) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Card(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.mic, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    service.partialText.isEmpty
                        ? 'Listening...'
                        : service.partialText,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (status == SpeechRecognitionStatus.initializing ||
        status == SpeechRecognitionStatus.processing) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Text(
                  status == SpeechRecognitionStatus.initializing
                      ? 'Initializing microphone & speech recognizer...'
                      : 'Processing speech...',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (status == SpeechRecognitionStatus.success) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.45),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  service.errorMessage ?? 'Speech recognition error.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
              if (service.isPermissionPermanentlyDenied)
                TextButton(
                  onPressed: onOpenSettings,
                  child: const Text('Settings'),
                )
              else ...[
                TextButton(
                  onPressed: onRetrySpeech,
                  child: const Text('Retry'),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
