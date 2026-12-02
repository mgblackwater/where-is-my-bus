import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/services/review_prompt_service.dart';

class _FakeReview implements ReviewRequester {
  int asks = 0;
  bool available = true;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> requestReview() async => asks++;

  @override
  Future<void> openStoreListing() async {}
}

void main() {
  late _FakeReview review;
  late String version;

  ReviewPromptService make() =>
      ReviewPromptService(requester: review, version: () async => version);

  setUp(() {
    review = _FakeReview();
    version = '2.0.0';
  });

  DateTime day(int d, [int hour = 8]) => DateTime(2026, 12, d, hour);

  test(
    'review prompt asks on 5th distinct day with live times, once per version, not after an error',
    () async {
      final s = make();
      // Several refreshes on the same day count once.
      for (var d = 1; d <= 4; d++) {
        expect(await s.onLiveTimes(day(d)), isFalse);
        expect(await s.onLiveTimes(day(d, 18)), isFalse);
      }
      expect(review.asks, 0);

      expect(await s.onLiveTimes(day(5)), isTrue);
      expect(review.asks, 1);

      // Once per version.
      expect(await s.onLiveTimes(day(6)), isFalse);
      expect(review.asks, 1);

      // A new version may ask again (it already has 5+ days).
      version = '2.1.0';
      final next = ReviewPromptService(
        requester: review,
        version: () async => version,
        store: s.store,
      );
      expect(await next.onLiveTimes(day(7)), isTrue);
      expect(review.asks, 2);
    },
  );

  test('never after an error in the same session', () async {
    final s = make();
    for (var d = 1; d <= 4; d++) {
      await s.onLiveTimes(day(d));
    }
    s.noteError();
    expect(await s.onLiveTimes(day(5)), isFalse);
    expect(review.asks, 0);

    // The next session (no error) may ask.
    final later = ReviewPromptService(
      requester: review,
      version: () async => version,
      store: s.store,
    );
    expect(await later.onLiveTimes(day(6)), isTrue);
  });

  test('does nothing when the store prompt is unavailable', () async {
    review.available = false;
    final s = make();
    for (var d = 1; d <= 5; d++) {
      expect(await s.onLiveTimes(day(d)), isFalse);
    }
    expect(review.asks, 0);
  });
}
