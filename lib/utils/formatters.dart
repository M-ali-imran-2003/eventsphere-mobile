import 'package:intl/intl.dart';

String formatEventDate(DateTime date) => DateFormat('EEE, d MMM yyyy • h:mm a').format(date);