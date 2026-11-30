class ConversationTurn {
  const ConversationTurn({
    required this.id,
    required this.speakerLabel,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
    required this.originalText,
    required this.timestamp,
    this.translatedText,
    this.translationError,
    this.isTranslating = false,
  });

  final String id;
  final String speakerLabel;
  final String sourceLanguageCode;
  final String targetLanguageCode;
  final String originalText;
  final String? translatedText;
  final String? translationError;
  final bool isTranslating;
  final DateTime timestamp;

  ConversationTurn copyWith({
    String? translatedText,
    String? translationError,
    bool clearTranslationError = false,
    bool? isTranslating,
  }) {
    return ConversationTurn(
      id: id,
      speakerLabel: speakerLabel,
      sourceLanguageCode: sourceLanguageCode,
      targetLanguageCode: targetLanguageCode,
      originalText: originalText,
      timestamp: timestamp,
      translatedText: translatedText ?? this.translatedText,
      translationError: clearTranslationError
          ? null
          : (translationError ?? this.translationError),
      isTranslating: isTranslating ?? this.isTranslating,
    );
  }
}
