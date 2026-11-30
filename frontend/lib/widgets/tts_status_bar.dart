import 'package:flutter/material.dart';

import '../services/tts_service.dart';

class TtsStatusBar extends StatelessWidget {
  const TtsStatusBar({
    super.key,
    required this.ttsService,
    required this.onStop,
    required this.onDismissError,
  });

  final TtsService ttsService;
  final VoidCallback onStop;
  final VoidCallback onDismissError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ttsService.state;

    switch (state) {
      case TtsPlaybackState.idle:
      case TtsPlaybackState.stopped:
        return const SizedBox.shrink();

      case TtsPlaybackState.checking:
        return _banner(
          theme: theme,
          icon: const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          text: 'Checking voice availability...',
          trailing: null,
        );

      case TtsPlaybackState.playing:
        return _banner(
          theme: theme,
          icon: const Icon(Icons.volume_up_rounded, size: 18),
          text: 'Speaking...',
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
          trailing: IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Stop audio',
            onPressed: onStop,
            icon: const Icon(Icons.stop_circle_rounded, size: 20),
          ),
        );

      case TtsPlaybackState.paused:
        return _banner(
          theme: theme,
          icon: const Icon(Icons.pause_circle_outline, size: 18),
          text: 'Paused',
          trailing: null,
        );

      case TtsPlaybackState.error:
        return _banner(
          theme: theme,
          icon: Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
          text: ttsService.errorMessage ?? 'TTS error.',
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
          trailing: IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDismissError,
            icon: const Icon(Icons.close, size: 18),
          ),
        );
    }
  }

  Widget _banner({
    required ThemeData theme,
    required Widget icon,
    required String text,
    Widget? trailing,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 10),
              Expanded(
                child: Text(text, style: theme.textTheme.bodySmall),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      ),
    );
  }
}

