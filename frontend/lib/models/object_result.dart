class RegionalNameEntry {
  const RegionalNameEntry({
    required this.languageName,
    required this.name,
    required this.isVerified,
  });

  final String languageName;
  final String name;
  final bool isVerified;
}

class ObjectIdentificationResult {
  const ObjectIdentificationResult({
    this.commonName,
    this.regionalNames = const [],
    this.isCaptured = false,
    this.isConnected = false,
  });

  final String? commonName;
  final List<RegionalNameEntry> regionalNames;
  final bool isCaptured;
  final bool isConnected;
}

