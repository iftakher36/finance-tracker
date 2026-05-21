abstract final class MoneyFieldDisplay {
  const MoneyFieldDisplay._();

  static String forPrimaryInput(double value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);

  static String forCaption(double value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
}
