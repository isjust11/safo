class PremiumRequiredException implements Exception {
  const PremiumRequiredException([this.feature]);

  final String? feature;

  @override
  String toString() {
    if (feature != null) {
      return '$feature requires Safe Folio Premium';
    }
    return 'This feature requires Safe Folio Premium';
  }
}
