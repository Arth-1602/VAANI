class ConversationTurn {
  const ConversationTurn({
    required this.id,
    required this.speakerLabel,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
    required this.originalText,
    required this.timestamp,
    this.translatedText,
  });

  final String id;
  final String speakerLabel;
  final String sourceLanguageCode;
  final String targetLanguageCode;
  final String originalText;
  final String? translatedText;
  final DateTime timestamp;
}
