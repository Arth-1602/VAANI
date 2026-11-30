import 'package:flutter/material.dart';

import '../services/speech_recognition_service.dart';

class PushToTalkButton extends StatelessWidget {
  const PushToTalkButton({
    super.key,
    required this.status,
    required this.activeSpeakerLabel,
    required this.activeLanguageName,
    required this.onPressStart,
    required this.onPressEnd,
    this.isBlockedByPlayback = false,
    this.isTranslating = false,
  });

  final SpeechRecognitionStatus status;
  final String activeSpeakerLabel;
  final String activeLanguageName;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;
  final bool isBlockedByPlayback;
  final bool isTranslating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isListening = status == SpeechRecognitionStatus.listening;
    final isBusy = status == SpeechRecognitionStatus.initializing ||
        status == SpeechRecognitionStatus.processing ||
        isTranslating ||
        isBlockedByPlayback;

    final Color buttonColor;
    final IconData icon;
    final String helperText;

    if (isListening) {
      buttonColor = theme.colorScheme.error;
      icon = Icons.stop_rounded;
      helperText =
          'Listening ($activeSpeakerLabel • $activeLanguageName)... Tap or release to stop';
    } else if (isBlockedByPlayback) {
      buttonColor = theme.colorScheme.outline;
      icon = Icons.volume_up_rounded;
      helperText = 'Playing translation... Tap Stop audio before speaking';
    } else if (isTranslating) {
      buttonColor = theme.colorScheme.secondary;
      icon = Icons.translate_rounded;
      helperText = 'Translating...';
    } else if (status == SpeechRecognitionStatus.initializing) {
      buttonColor = theme.colorScheme.secondary;
      icon = Icons.hourglass_top_rounded;
      helperText = 'Preparing microphone...';
    } else if (status == SpeechRecognitionStatus.processing) {
      buttonColor = theme.colorScheme.secondary;
      icon = Icons.sync_rounded;
      helperText = 'Processing speech...';
    } else {
      buttonColor = theme.colorScheme.primary;
      icon = Icons.mic_rounded;
      helperText =
          'Hold or tap to speak ($activeSpeakerLabel • $activeLanguageName)';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onLongPressStart: isBusy || isListening ? null : (_) => onPressStart(),
          onLongPressEnd: isListening ? (_) => onPressEnd() : null,
          onTap: isBusy
              ? null
              : () {
                  if (isListening) {
                    onPressEnd();
                  } else {
                    onPressStart();
                  }
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isBusy ? buttonColor.withValues(alpha: 0.65) : buttonColor,
              boxShadow: [
                BoxShadow(
                  color: buttonColor.withValues(alpha: isListening ? 0.35 : 0.2),
                  blurRadius: isListening ? 20 : 12,
                  spreadRadius: isListening ? 4 : 1,
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 40,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          helperText,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: isListening
                ? theme.colorScheme.error
                : theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
