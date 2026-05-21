/// Parses typed money-ish fields (commas tolerated). No UX strings — callers validate ranges.
abstract final class SpendingMoneyInput {
  const SpendingMoneyInput._();

  static double? parseLoose(String raw) {
    final t = raw.trim().replaceAll(',', '');
    return double.tryParse(t);
  }
}
