/// Fixed numbers from the growth spec (dev/spec.md). Native code mirrors only
/// the ones it needs, with a comment pointing back here.
library;

/// Stop list, routes and services are refreshed when older than this.
const Duration kStopRefreshAge = Duration(days: 7);

/// Arrival times grey out with their age after this long without a fetch.
const Duration kStaleAfter = Duration(seconds: 90);

/// "Arr?" after this many refreshes with under [kStuckDistanceM] movement.
const int kStuckRefreshes = 3;
const double kStuckDistanceM = 50;

/// A stuck bus resets when its estimate moves out by more than this.
const Duration kStuckResetJump = Duration(minutes: 2);

/// A widget snapshot older than this is shown as stale ("Tap ↻").
const Duration kWidgetStaleAfter = Duration(minutes: 5);

/// The rating prompt may show on this day of use.
const int kRatingPromptDay = 5;

/// Favourite groups: "Going out" shows first before this hour,
/// "Coming back" from this hour on.
const int kGroupEveningFromHour = 12;

/// Longest custom name for a favourite.
const int kCustomNameMaxLength = 30;

/// Most search results shown.
const int kSearchMaxResults = 50;

/// Arrival alerts (Live Activity and reminders).
const int kMaxAlerts = 2;
const List<int> kAlertThresholdMinutes = [1, 2, 3, 5, 8];
const int kAlertDefaultThresholdMinutes = 3;
const Duration kAlertForegroundPoll = Duration(seconds: 20);
const Duration kLiveActivityStaleAfter = Duration(minutes: 3);
const Duration kAlertEndAfterDue = Duration(minutes: 5);
const Duration kAlertMaxDuration = Duration(minutes: 60);

/// Get-off alert.
const Duration kAlightFixInterval = Duration(seconds: 15);
const double kAlightWarnMetres = 300;
const double kAlightArrivedMetres = 50;
const Duration kAlightLostLocationAfter = Duration(minutes: 2);
const Duration kAlightMaxDuration = Duration(minutes: 90);

/// HUMAN: confirm the feedback address (placeholder until then).
const String kFeedbackEmail = 'feedback@example.com';

/// The App Store ID (public listing id6761615660), for "Rate the app".
const String kAppStoreId = '6761615660';

/// Apple's and Google's steps for adding a widget (onboarding card 3).
const String kAddWidgetHelpUrl = 'https://support.apple.com/en-us/118610';
const String kAddWidgetHelpUrlAndroid =
    'https://support.google.com/android/answer/9450271';

const String kPrivacyUrl =
    'https://mgblackwater.github.io/where-is-my-bus/privacy/';

/// Map tiles are cached this long.
const Duration kMapTileCacheAge = Duration(days: 30);
