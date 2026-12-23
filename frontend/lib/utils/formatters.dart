class AppFormatters {
  const AppFormatters._();

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String monthKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  static String monthLabel(DateTime date) => '${_monthNames[date.month - 1]} ${date.year}';

  static String shortDate(DateTime date) =>
      '${_shortMonthNames[date.month - 1]} ${date.day}, ${date.year}';

  static String currency(double amount, {String symbol = '\$', bool showSign = false}) {
    final isNegative = amount < 0;
    final absVal = amount.abs();
    final parts = absVal.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final posFromEnd = intPart.length - i;
      buffer.write(intPart[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write(',');
      }
    }

    final prefix = isNegative
        ? '-'
        : showSign
            ? '+'
            : '';
    return '$prefix$symbol${buffer.toString()}.$decPart';
  }

  static String compactCurrency(double amount, {String symbol = '\$'}) {
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absVal >= 1000) {
      final k = absVal / 1000;
      return '$sign$symbol${k.toStringAsFixed(k >= 10 ? 0 : 1)}k';
    }
    return '$sign$symbol${absVal.toStringAsFixed(0)}';
  }
}
