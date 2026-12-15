import 'package:intl/intl.dart';

class WmFormatters {
  static String formatCurrency(double amount, {String currency = 'USD'}) {
    final formatted = NumberFormat('#,##0.00', 'en_US').format(amount);
    return '$currency $formatted';
  }

  static String maskPanLast4(String last4) => '•••• •••• •••• $last4';

  static String formatCountdown(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final mins = (safe ~/ 60).toString();
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}
