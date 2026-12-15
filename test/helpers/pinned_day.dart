import 'package:clock/clock.dart';

/// The day the screenshot tests show: Tuesday 15 December 2026, 10:00 on the
/// device. Breakfast's window has passed and lunch is next.
final pinnedNow = DateTime(2026, 12, 15, 10);

/// Runs [body] with `clock.now()` starting at [pinnedNow]. Time still moves
/// with `tester.pump`, so timers, the undo window and animations behave as
/// they do on a phone.
Future<T> atPinnedDay<T>(Future<T> Function() body) {
  final testClock = clock;
  final offset = pinnedNow.difference(testClock.now());
  return withClock(Clock(() => testClock.now().add(offset)), body);
}
