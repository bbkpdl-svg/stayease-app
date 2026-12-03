/// One rule for "today" in the app and the API: the calendar date in the UK
/// (Europe/London), whatever timezone the phone or the server is set to.
/// The API uses the same rule in `backend/src/validate.js`.
library;

import 'package:flutter/foundation.dart' show visibleForTesting;

/// Where the current time comes from. Tests replace it to check the
/// midnight boundary; the app always uses the real clock.
@visibleForTesting
DateTime Function() clock = DateTime.now;

/// Today's UK date, as a plain date with no time.
DateTime ukToday() => ukDateAt(clock());

/// The UK calendar date at the instant [moment].
DateTime ukDateAt(DateTime moment) {
  final utc = moment.toUtc();
  final uk = isBritishSummerTime(utc) ? utc.add(const Duration(hours: 1)) : utc;
  return DateTime(uk.year, uk.month, uk.day);
}

/// British Summer Time runs from 01:00 UTC on the last Sunday of March
/// to 01:00 UTC on the last Sunday of October.
bool isBritishSummerTime(DateTime moment) {
  final utc = moment.toUtc();
  final start = _lastSundayAt1amUtc(utc.year, DateTime.march);
  final end = _lastSundayAt1amUtc(utc.year, DateTime.october);
  return !utc.isBefore(start) && utc.isBefore(end);
}

DateTime _lastSundayAt1amUtc(int year, int month) {
  final lastDay = DateTime.utc(year, month + 1, 0, 1); // day 0 = last day of [month]
  return lastDay.subtract(Duration(days: lastDay.weekday % DateTime.sunday));
}
