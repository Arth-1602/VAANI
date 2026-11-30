import 'package:flutter/material.dart';

import '../models/conversation_turn.dart';
import '../models/language_spec.dart';
import '../services/speech_recognition_service.dart';
import '../services/tts_service.dart';
import '../services/vaani_app_state.dart';
import '../widgets/language_pair_bar.dart';
import '../widgets/push_to_talk_button.dart';
import '../widgets/status_pill.dart';
import '../widgets/translation_bubble.dart';
import '../widgets/tts_status_bar.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    super.key,
    required this.appState,
    this.speechService,
    this.ttsService,
  });

  final VaaniAppState appState;
  final SpeechRecognitionService? speechService;
  final TtsService? ttsService;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  late final SpeechRecognitionService _speechService;
  late final TtsService _ttsService;
  late final bool _ownsSpeechService;
  late final bool _ownsTtsService;
  bool _isPersonATurn = true;

  /// Track which turn's audio is currently playing, if any.
  String? _playingTurnId;

  @override
  void initState() {
    super.initState();
    _ownsSpeechService = widget.speechService == null;
    _speechService = widget.speechService ?? SpeechRecognitionService();
    _ownsTtsService = widget.ttsService == null;
    _ttsService = widget.ttsService ?? TtsService();

    _ttsService.addListener(_onTtsStateChanged);
  }

  void _onTtsStateChanged() {
    // Clear playing turn badge when playback finishes/stops/errors.
    if (!_ttsService.isPlaying && _playingTurnId != null) {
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
    // Stop any TTS audio before recording.
    if (_ttsService.isPlaying) _ttsService.stop();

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
        widget.appState.addTurn(
          ConversationTurn(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            speakerLabel: speakerLabel,
            sourceLanguageCode: sourceLang.code,
            targetLanguageCode: targetLang.code,
            originalText: recognizedText,
            timestamp: DateTime.now(),
          ),
        );
        // TTS readout of recognized text in source language.
        // Translation integration will replace this with translated text
        // once the backend is fully wired into the Flutter client.
        if (widget.appState.autoPlayAudio) {
          _speakText(
            text: recognizedText,
            language: sourceLang,
            turnId: null,
          );
        }
      },
    );
  }

  void _stopSpeechRecognition() => _speechService.stopListening();

  Future<void> _speakText({
    required String text,
    required LanguageSpec language,
    required String? turnId,
  }) async {
    setState(() => _playingTurnId = turnId);
    await _ttsService.speak(
      text: text,
      language: language,
      speechRate: widget.appState.speechRate,
    );
  }

  Future<void> _replayTurn(ConversationTurn turn) async {
    // Stop speech recognition first.
    if (_speechService.status == SpeechRecognitionStatus.listening) {
      _speechService.cancelListening();
    }
    // If already playing this turn, stop instead.
    if (_playingTurnId == turn.id && _ttsService.isPlaying) {
      await _ttsService.stop();
      return;
    }

    final textToSpeak =
        (turn.translatedText != null && turn.translatedText!.trim().isNotEmpty)
            ? turn.translatedText!
            : turn.originalText;

    final lang = LanguageSpec.mvpLanguages.firstWhere(
      (l) => l.code == turn.targetLanguageCode,
      orElse: () => LanguageSpec.english,
    );

    await _speakText(text: textToSpeak, language: lang, turnId: turn.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, _speechService, _ttsService]),
      builder: (context, _) {
        final activeLang = _isPersonATurn
            ? widget.appState.personALanguage
            : widget.appState.personBLanguage;
        final activeSpeaker = _isPersonATurn ? 'Person A' : 'Person B';
        final turns = widget.appState.turns;
        final speechStatus = _speechService.status;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Conversation'),
            actions: [
              // Global stop-audio button
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: _ttsService.isPlaying
                    ? IconButton(
                        key: const ValueKey('stop'),
                        tooltip: 'Stop audio',
                        onPressed: _ttsService.stop,
                        icon: const Icon(Icons.stop_circle_rounded),
                      )
                    : IconButton(
                        key: const ValueKey('stop_off'),
                        tooltip: 'Stop audio',
                        onPressed: null,
                        icon: const Icon(Icons.stop_circle_outlined),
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
                // ── Language pair & speaker selector ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    children: [
                      LanguagePairBar(
                        personALanguage: widget.appState.personALanguage,
                        personBLanguage: widget.appState.personBLanguage,
                        onPersonAChanged: widget.appState.setPersonALanguage,
                        onPersonBChanged: widget.appState.setPersonBLanguage,
                        onSwap: widget.appState.swapLanguages,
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
                        onSelectionChanged: _speechService.isBusy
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

                // ── TTS status banner ──
                TtsStatusBar(
                  ttsService: _ttsService,
                  onStop: _ttsService.stop,
                  onDismissError: _ttsService.resetError,
                ),

                // ── Speech recognition status banner ──
                _SpeechStatusBanner(
                  service: _speechService,
                  onOpenSettings: _speechService.openSettings,
                  onDismiss: _speechService.resetState,
                ),

                // ── Conversation turns or empty state ──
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
                                  'Ready for Turn-Based Speech Recognition',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Select who is speaking, then hold or tap the '
                                  'microphone button below to speak a short sentence.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const StatusPill(
                                  label: 'Translation: Not connected',
                                  icon: Icons.link_off_rounded,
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
                            );
                          },
                        ),
                ),

                // ── Push-to-talk footer ──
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

// ── Speech status banner (unchanged from previous iteration) ──────────────────

class _SpeechStatusBanner extends StatelessWidget {
  const _SpeechStatusBanner({
    required this.service,
    required this.onOpenSettings,
    required this.onDismiss,
  });

  final SpeechRecognitionService service;
  final Future<bool> Function() onOpenSettings;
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
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Card(
          color: Colors.green.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline,
                    size: 18, color: Colors.green),
                const SizedBox(width: 10),
                const Expanded(child: Text('Speech recognized')),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Error state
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
              else
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
