class LanguageSpec {
  const LanguageSpec({
    required this.code,
    required this.displayName,
    required this.nativeName,
  });

  final String code;
  final String displayName;
  final String nativeName;

  static const List<LanguageSpec> mvpLanguages = [
    LanguageSpec(code: 'hi', displayName: 'Hindi', nativeName: 'हिन्दी'),
    LanguageSpec(code: 'en', displayName: 'English', nativeName: 'English'),
  ];
}

