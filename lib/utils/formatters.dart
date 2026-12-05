import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

String formatEventDate(DateTime date) => DateFormat('EEE, d MMM yyyy • h:mm a').format(date);

/// For example "6:45 PM".
String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

/// 0 shows as "Free", otherwise for example "PKR 1,500".
String formatPrice(double price) {
  if (price == 0) return 'Free';
  final amount = NumberFormat('#,##0.##').format(price);
  return '${AppConstants.currencyLabel} $amount';
}