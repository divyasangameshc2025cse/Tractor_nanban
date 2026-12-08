import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _inrWhole = NumberFormat('#,##,##0', 'en_IN');
  static final NumberFormat _inrDecimal = NumberFormat('#,##,##0.##', 'en_IN');

  /// Format integer paise as Indian Rupees (e.g., ₹ 45,000 or ₹ 2,500.50).
  static String formatPaise(int paise, {bool showSymbol = true, bool compactZeroDecimal = true}) {
    final rupees = paise / 100.0;
    final isWhole = paise % 100 == 0;
    final formatted = (isWhole && compactZeroDecimal)
        ? _inrWhole.format(rupees.round())
        : _inrDecimal.format(rupees);
    return showSymbol ? '₹ $formatted' : formatted;
  }

  /// Format paise without space after symbol if needed (e.g. ₹45,000).
  static String formatPaiseTight(int paise) {
    final rupees = paise / 100.0;
    final isWhole = paise % 100 == 0;
    final formatted = isWhole ? _inrWhole.format(rupees.round()) : _inrDecimal.format(rupees);
    return '₹$formatted';
  }

  /// Convert rupees double/string input to integer paise safely.
  static int rupeesToPaise(double rupees) => (rupees * 100).round();

  /// Format duration in minutes as HH:MM (e.g., 150 -> "02:30").
  static String formatDurationHHMM(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
  }

  /// Format duration in minutes as decimal hours (e.g., 3150 -> "52.50").
  static String formatHoursDecimal(int totalMinutes) {
    final hours = totalMinutes / 60.0;
    return hours.toStringAsFixed(2);
  }

  /// Format DateTime as DD/MM/YYYY (default display format).
  static String formatDate(DateTime date, {String pattern = 'dd/MM/yyyy'}) {
    return DateFormat(pattern).format(date);
  }

  /// Format ISO-8601 date string as DD/MM/YYYY.
  static String formatIsoDate(String iso, {String pattern = 'dd/MM/yyyy'}) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat(pattern).format(parsed);
  }

  /// Format time according to 12h or 24h preference.
  static String formatTime(DateTime dateTime, {bool use24Hour = false}) {
    return DateFormat(use24Hour ? 'HH:mm' : 'hh:mm a').format(dateTime);
  }

  /// Format ISO-8601 date+time for display.
  static String formatDateTime(DateTime dateTime, {bool use24Hour = false}) {
    return '${formatDate(dateTime)} ${formatTime(dateTime, use24Hour: use24Hour)}';
  }
}

