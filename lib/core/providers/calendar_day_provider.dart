import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final localClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Refreshes date-based totals at the next local midnight, even without writes.
final calendarDayProvider = Provider.autoDispose<DateTime>((ref) {
  final now = ref.watch(localClockProvider)().toLocal();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(tomorrow.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return DateTime(now.year, now.month, now.day);
});
