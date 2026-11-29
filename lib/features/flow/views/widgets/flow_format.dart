import 'package:intl/intl.dart';

String flowNumber(num? value) => value == null
    ? 'Chưa có dữ liệu'
    : NumberFormat('#,##0.0', 'vi').format(value);
String flowFetched(DateTime value) =>
    '${DateFormat('HH:mm dd/MM/yyyy').format(value.toLocal())} (giờ thiết bị)';
