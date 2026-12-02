import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../screens/stop_detail_screen.dart';
import '../widgets/alert_sheet.dart';
import 'bus_stop_cache_service.dart';
import 'widget_service.dart';

/// `whereismybus://alert/<stop>/<service>` → (stop, service): Siri's
/// "Start a bus alert" opens the reminder sheet for that bus.
(String, String)? alertFromUri(Uri? uri) {
  if (uri == null || uri.scheme != 'whereismybus' || uri.host != 'alert') {
    return null;
  }
  final s = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  return s.length >= 2 ? (s[0], s[1]) : null;
}

/// `whereismybus://stop/<code>` → `<code>`; anything else → null.
String? stopCodeFromUri(Uri? uri) {
  if (uri == null || uri.scheme != 'whereismybus' || uri.host != 'stop') {
    return null;
  }
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  return segments.isEmpty ? null : segments.first;
}

/// Opens Stop Detail when a widget row (or a link) is tapped, whether the
/// app was running or was launched by the tap.
class DeepLinkListener extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const DeepLinkListener({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  @override
  State<DeepLinkListener> createState() => _DeepLinkListenerState();
}

class _DeepLinkListenerState extends State<DeepLinkListener> {
  StreamSubscription<Uri?>? _sub;
  StreamSubscription<String>? _reminderSub;

  @override
  void initState() {
    super.initState();
    final bridge = context.read<HomeWidgetBridge>();
    _sub = bridge.widgetClicked.listen(_open);
    bridge.initialUri().then(_open).catchError((Object _) {});
    // Tapped arrival reminders carry the same stop link.
    _reminderSub = alertsOf(
      context,
    )?.reminderTaps.listen((p) => _open(Uri.tryParse(p)));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _reminderSub?.cancel();
    super.dispose();
  }

  void _open(Uri? uri) {
    final alert = alertFromUri(uri);
    final code = alert?.$1 ?? stopCodeFromUri(uri);
    if (code == null || !mounted) return;
    final stop = context.read<BusStopCacheService>().getStop(code);
    widget.navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => StopDetailScreen(
          busStopCode: code,
          stopDescription: stop?.description ?? code,
          openAlertFor: alert?.$2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
