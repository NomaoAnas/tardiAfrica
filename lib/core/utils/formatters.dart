import 'package:intl/intl.dart';

/// Formats d'affichage partagés, pour qu'un poids ou un montant se lise de la
/// même façon sur tous les écrans.
class Formatters {
  Formatters._();

  static final _number = NumberFormat.decimalPattern('fr_FR');

  /// `3` → « 3 kg », `2.5` → « 2,5 kg ».
  static String kg(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.roundToDouble()) return '${rounded.toInt()} kg';
    return '${rounded.toString().replaceAll('.', ',')} kg';
  }

  /// `14000, 'FCFA'` → « 14 000 FCFA ».
  static String money(num amount, String currency) => '${_number.format(amount)} $currency';

  static String date(DateTime date) => DateFormat('d MMMM yyyy', 'fr_FR').format(date);

  static String dateTime(DateTime date) =>
      DateFormat("d MMM yyyy 'à' HH:mm", 'fr_FR').format(date);

  /// Horodatage relatif court : « à l'instant », « il y a 5 min », « hier »…
  static String relative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24 && now.day == date.day) return 'il y a ${diff.inHours} h';
    final yesterday = now.subtract(const Duration(days: 1));
    if (yesterday.year == date.year && yesterday.month == date.month && yesterday.day == date.day) {
      return 'hier';
    }
    if (diff.inDays < 7) return DateFormat('EEEE', 'fr_FR').format(date);
    return DateFormat('d MMM', 'fr_FR').format(date);
  }
}
