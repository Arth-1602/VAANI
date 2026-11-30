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
  });

  final ConversationTurn turn;
  final bool isPersonA;
  final bool isPlayingAudio;
  final VoidCallback onReplayAudio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alignment = isPersonA ? Alignment.centerLeft : Alignment.centerRight;
    final hasTranslation =
        turn.translatedText != null && turn.translatedText!.trim().isNotEmpty;
    final targetLang = LanguageSpec.mvpLanguages
        .firstWhere((l) => l.code == turn.targetLanguageCode,
            orElse: () => LanguageSpec.english);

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
                // Header row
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
                          : 'No translation to replay',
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
                // Original recognized text
                Text(
                  turn.originalText,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Divider(height: 16),
                // Translated text
                Text(
                  hasTranslation
                      ? turn.translatedText!
                      : 'Translation: Not connected yet',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: hasTranslation
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                    fontStyle:
                        hasTranslation ? FontStyle.normal : FontStyle.italic,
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
