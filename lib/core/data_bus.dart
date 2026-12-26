import 'package:flutter/foundation.dart';

/// با هر تغییر داده مقدارش زیاد می‌شود تا زبانه‌های باز خود را تازه کنند
final ValueNotifier<int> dataRevision = ValueNotifier<int>(0);
void notifyDataChanged() => dataRevision.value++;
