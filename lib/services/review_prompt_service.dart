import 'package:hive/hive.dart';
import 'package:in_app_review/in_app_review.dart';
import '../core/constants.dart';

/// The store's rating prompt, behind a small interface so tests can fake it.
abstract class ReviewRequester {
  Future<bool> isAvailable();
  Future<void> requestReview();
  Future<void> openStoreListing();
}

class InAppReviewRequester implements ReviewRequester {
  final String appStoreId;
  const InAppReviewRequester({required this.appStoreId});

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> requestReview() => InAppReview.instance.requestReview();

  @override
  Future<void> openStoreListing() =>
      InAppReview.instance.openStoreListing(appStoreId: appStoreId);
}

/// Where the prompt keeps its counts: the Hive `meta` box, or memory.
class ReviewStore {
  static const String daysKey = 'review_live_days';
  static const String askedKey = 'review_asked_versions';

  final Box<dynamic>? _box;
  final Map<String, List<String>> _memory = {};

  ReviewStore({Box<dynamic>? box}) : _box = box;

  List<String> read(String key) =>
      ((_box != null ? _box.get(key) : _memory[key]) as List?)
          ?.cast<String>()
          .toList() ??
      <String>[];

  Future<void> write(String key, List<String> value) async {
    if (_box != null) {
      await _box.put(key, value);
    } else {
      _memory[key] = value;
    }
  }
}

/// Asks for a rating on the 5th distinct day with live times, at most once
/// per app version, and never in a session that has seen an error.
class ReviewPromptService {
  final ReviewRequester _requester;
  final Future<String> Function() _version;
  final ReviewStore store;
  bool _hadError = false;

  ReviewPromptService({
    required ReviewRequester requester,
    required Future<String> Function() version,
    ReviewStore? store,
  }) : _requester = requester,
       _version = version,
       store = store ?? ReviewStore();

  void noteError() => _hadError = true;

  /// Call after live times were shown. Returns true when it asked.
  Future<bool> onLiveTimes(DateTime now) async {
    final today =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final days = store.read(ReviewStore.daysKey);
    if (!days.contains(today)) {
      days.add(today);
      // Only the count matters; keep the list short.
      while (days.length > kRatingPromptDay) {
        days.removeAt(0);
      }
      await store.write(ReviewStore.daysKey, days);
    }

    if (_hadError || days.length < kRatingPromptDay) return false;
    final version = await _version();
    final asked = store.read(ReviewStore.askedKey);
    if (asked.contains(version)) return false;
    if (!await _requester.isAvailable()) return false;

    await store.write(ReviewStore.askedKey, [...asked, version]);
    await _requester.requestReview();
    return true;
  }
}
