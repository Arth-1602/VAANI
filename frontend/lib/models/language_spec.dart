class LanguageSpec {
  const LanguageSpec({
    required this.code,
    required this.displayName,
    required this.nativeName,
  });

  final String code;
  final String displayName;
  final String nativeName;

  static const LanguageSpec hindi = LanguageSpec(
    code: 'hi',
    displayName: 'Hindi',
    nativeName: 'हिन्दी',
  );

  static const LanguageSpec english = LanguageSpec(
    code: 'en',
    displayName: 'English',
    nativeName: 'English',
  );

  static const List<LanguageSpec> mvpLanguages = [
    hindi,
    english,
  ];

  static const List<LanguageSpec> upcomingLanguages = [
    LanguageSpec(code: 'ta', displayName: 'Tamil', nativeName: 'தமிழ்'),
    LanguageSpec(code: 'te', displayName: 'Telugu', nativeName: 'తెలుగు'),
    LanguageSpec(code: 'bn', displayName: 'Bengali', nativeName: 'বাংলা'),
    LanguageSpec(code: 'mr', displayName: 'Marathi', nativeName: 'मराठी'),
  ];
}
