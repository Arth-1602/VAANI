import 'package:flutter/material.dart';

import '../models/conversation_turn.dart';
import '../models/language_spec.dart';

class TranslationBubble extends StatelessWidget {
  const TranslationBubble({
    super.key,
    required this.turn,
    required this.isPersonA,
    required this.isPlayingAudio,
    required this.onReplayAudio,
    this.onRetryTranslation,
  });

  final ConversationTurn turn;
  final bool isPersonA;
  final bool isPlayingAudio;
  final VoidCallback onReplayAudio;
  final VoidCallback? onRetryTranslation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alignment = isPersonA ? Alignment.centerLeft : Alignment.centerRight;
    final hasTranslation =
        turn.translatedText != null && turn.translatedText!.trim().isNotEmpty;
    final targetLang = LanguageSpec.mvpLanguages.firstWhere(
      (l) => l.code == turn.targetLanguageCode,
      orElse: () => LanguageSpec.english,
    );

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Card(
          color: isPersonA
              ? Colors.white
              : theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${turn.speakerLabel} • '
                      '${turn.sourceLanguageCode.toUpperCase()} → '
                      '${turn.targetLanguageCode.toUpperCase()}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: hasTranslation
                          ? 'Replay ${targetLang.displayName} audio'
                          : 'Translation not available',
                      onPressed: hasTranslation ? onReplayAudio : null,
                      icon: Icon(
                        isPlayingAudio
                            ? Icons.stop_circle_rounded
                            : Icons.volume_up_rounded,
                        size: 20,
                        color: hasTranslation
                            ? (isPlayingAudio
                                ? theme.colorScheme.error
                                : theme.colorScheme.primary)
                            : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  turn.originalText,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Divider(height: 16),
                if (turn.isTranslating)
                  Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Translating to ${targetLang.displayName}...',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                else if (turn.translationError != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        turn.translationError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      if (onRetryTranslation != null) ...[
                        const SizedBox(height: 6),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: onRetryTranslation,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Retry Translation'),
                        ),
                      ],
                    ],
                  )
                else
                  Text(
                    hasTranslation ? turn.translatedText! : 'No translation',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
