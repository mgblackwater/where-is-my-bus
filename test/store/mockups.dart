// Drawn mock-ups of the iOS Lock Screen, Live Activity and Home Screen
// widgets for the store screenshots. Their text comes from the same data
// and rules as the real ones (WidgetSnapshot, AlightState, the live/sched
// marks); only the iOS chrome around them is drawn.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:where_is_my_bus/core/widget_snapshot.dart';

/// The app icon, read once from assets/app_icon.png.
final Uint8List appIconBytes = File('assets/app_icon.png').readAsBytesSync();

const _wallpaper = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF0D47A1), Color(0xFF4A148C), Color(0xFF880E4F)],
);

class StatusBar extends StatelessWidget {
  final Color color;
  const StatusBar({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 18, 28, 0),
    child: Row(
      children: [
        Text(
          '8:12',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
        const Spacer(),
        Icon(Icons.signal_cellular_alt, color: color, size: 18),
        const SizedBox(width: 4),
        Icon(Icons.wifi, color: color, size: 18),
        const SizedBox(width: 4),
        Icon(Icons.battery_full, color: color, size: 20),
      ],
    ),
  );
}

class _Island extends StatelessWidget {
  final Widget? leading;
  final Widget? trailing;
  const _Island({this.leading, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 11),
    height: 37,
    width: leading == null ? 126 : 250,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: Colors.black,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(children: [?leading, const Spacer(), ?trailing]),
  );
}

class _Badge extends StatelessWidget {
  final String text;
  final double size;
  const _Badge(this.text, {this.size = 1});

  @override
  Widget build(BuildContext context) => Container(
    width: 52 * size,
    height: 36 * size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.blue,
      borderRadius: BorderRadius.circular(8 * size),
    ),
    child: FittedBox(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17 * size,
          ),
        ),
      ),
    ),
  );
}

/// The Lock Screen with the date and time, a Live Activity card, and
/// optionally a notification above it.
class LockScreenMock extends StatelessWidget {
  final String serviceNo;
  final String title;
  final String big;
  final String detail;
  final String islandRight;
  final String? notificationTitle;
  final String? notificationBody;

  const LockScreenMock({
    super.key,
    required this.serviceNo,
    required this.title,
    required this.big,
    required this.detail,
    required this.islandRight,
    this.notificationTitle,
    this.notificationBody,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: _wallpaper),
      child: Stack(
        children: [
          const StatusBar(),
          if (MediaQuery.sizeOf(context).width < 600) // iPads have no island
            Align(
              alignment: Alignment.topCenter,
              child: _Island(
                leading: Text(
                  serviceNo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: Text(
                  islandRight,
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 110,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  'Thursday 4 December',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  '8:12',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 96,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 120,
            child: Column(
              children: [
                if (notificationTitle != null)
                  _Card(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            appIconBytes,
                            width: 38,
                            height: 38,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    notificationTitle!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Text(
                                    'now',
                                    style: TextStyle(
                                      color: Colors.black54,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                notificationBody!,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                _Card(
                  child: Row(
                    children: [
                      _Badge(serviceNo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              detail,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        big,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 40,
            left: 50,
            right: 50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _RoundButton(Icons.flashlight_on),
                _RoundButton(Icons.photo_camera),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  const _RoundButton(this.icon);

  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: Colors.white, size: 24),
  );
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(22),
    ),
    child: child,
  );
}

/// One widget row, drawn like ios/BusWidget/BusWidget.swift RowView.
class _WidgetRow extends StatelessWidget {
  final WidgetRow row;
  final bool compact;
  const _WidgetRow(this.row, {this.compact = false});

  Widget _time(int? m, bool live) {
    if (m == null) {
      return const Text('–', style: TextStyle(color: Colors.black45));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!live) const Icon(Icons.schedule, size: 12, color: Colors.black54),
        Text(
          m == 0 ? 'Arr' : '$m min',
          style: TextStyle(
            fontSize: 15,
            fontWeight: live ? FontWeight.w600 : FontWeight.normal,
            color: live ? Colors.black : Colors.black54,
          ),
        ),
        if (!live)
          const Text(
            ' sched',
            style: TextStyle(fontSize: 11, color: Colors.black54),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _Badge(row.serviceNo, size: compact ? 0.8 : 0.9),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              row.title,
              style: const TextStyle(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                _time(row.minutes[0], row.live[0]),
                if (!compact) ...[
                  const SizedBox(width: 10),
                  _time(row.minutes[1], row.live[1]),
                ],
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

class _WidgetCard extends StatelessWidget {
  final WidgetSnapshot snapshot;
  final int rows;
  final bool compact;
  const _WidgetCard(this.snapshot, {required this.rows, this.compact = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in snapshot.rows.take(rows)) ...[
          _WidgetRow(r, compact: compact),
          const SizedBox(height: 8),
        ],
        const Spacer(),
        const Row(
          children: [
            Text(
              'as of 08:12',
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
            Spacer(),
            Icon(Icons.refresh, size: 16, color: Colors.black54),
          ],
        ),
      ],
    ),
  );
}

/// A Home Screen with a medium and a small widget, plus app icons.
class HomeScreenWidgetsMock extends StatelessWidget {
  final WidgetSnapshot snapshot;
  const HomeScreenWidgetsMock({super.key, required this.snapshot});

  @override
  Widget build(BuildContext context) {
    const iconColors = [
      Colors.green,
      Colors.orange,
      Colors.teal,
      Colors.red,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
      Colors.pink,
    ];
    return Container(
      decoration: const BoxDecoration(gradient: _wallpaper),
      child: Stack(
        children: [
          const StatusBar(),
          if (MediaQuery.sizeOf(context).width < 600)
            const Align(alignment: Alignment.topCenter, child: _Island()),
          // Phone-width layout, centred on an iPad.
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 80, 24, 0),
                child: Column(
                  children: [
                    SizedBox(
                      height: 170,
                      child: _WidgetCard(snapshot, rows: 2),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        SizedBox(
                          width: 164,
                          height: 164,
                          child: _WidgetCard(snapshot, rows: 1, compact: true),
                        ),
                        const SizedBox(width: 22),
                        Expanded(
                          child: GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            mainAxisSpacing: 22,
                            crossAxisSpacing: 22,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              for (final c in iconColors.take(4)) _AppIcon(c),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      mainAxisSpacing: 26,
                      crossAxisSpacing: 22,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (final c in iconColors.skip(4)) _AppIcon(c),
                        for (final c in iconColors.take(4)) _AppIcon(c),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  final Color color;
  const _AppIcon(this.color);

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
    ),
  );
}

/// The closing frame: the app icon and the three promises.
class PromiseMock extends StatelessWidget {
  const PromiseMock({super.key});

  @override
  Widget build(BuildContext context) => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 32),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: Image.memory(appIconBytes, width: 160, height: 160),
        ),
        const SizedBox(height: 28),
        const Text(
          'Where Is My Bus SG',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 32),
        for (final (icon, text) in const [
          (Icons.money_off, 'Free'),
          (Icons.block, 'No ads'),
          (Icons.person_off_outlined, 'No login'),
          (Icons.location_disabled, 'Your location stays on your phone'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(icon, color: Colors.blue[700], size: 30),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(text, style: const TextStyle(fontSize: 22)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 32),
        const Text(
          'Bus data: LTA DataMall · Not an LTA app',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- Android

const _androidWallpaper = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF1B3A5B), Color(0xFF2E6E8E), Color(0xFF7FB3C8)],
);

class _AndroidNotification extends StatelessWidget {
  final String app;
  final String title;
  final String body;
  final List<String> actions;
  const _AndroidNotification({
    required this.app,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF1F4F8),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.directions_bus,
              size: 16,
              color: Color(0xFF1976D2),
            ),
            const SizedBox(width: 6),
            Text(
              app,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const Text(
              ' · now',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        Text(body, style: const TextStyle(fontSize: 14, color: Colors.black87)),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                for (final a in actions)
                  Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: Text(
                      a,
                      style: const TextStyle(
                        color: Color(0xFF1976D2),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _QsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool on;
  const _QsTile(this.icon, this.label, {this.subtitle, this.on = false});

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: on ? const Color(0xFFD3E3FD) : const Color(0xFF2B3036),
      borderRadius: BorderRadius.circular(32),
    ),
    child: Row(
      children: [
        Icon(icon, color: on ? const Color(0xFF0B57D0) : Colors.white70),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: on ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: on ? Colors.black54 : Colors.white60,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The pulled-down shade: quick-settings tiles (with "Next bus") and the
/// app's notifications.
class AndroidShadeMock extends StatelessWidget {
  final String tileSubtitle;
  final List<(String, String, List<String>)> notifications;
  const AndroidShadeMock({
    super.key,
    required this.tileSubtitle,
    required this.notifications,
  });

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF1B1D21),
    padding: const EdgeInsets.fromLTRB(14, 44, 14, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '8:12',
          style: TextStyle(
            color: Colors.white,
            fontSize: 40,
            fontWeight: FontWeight.w400,
          ),
        ),
        const Text(
          'Thu, 4 Dec',
          style: TextStyle(color: Colors.white70, fontSize: 15),
        ),
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(
              child: _QsTile(Icons.wifi, 'Wi-Fi', subtitle: 'Home', on: true),
            ),
            SizedBox(width: 8),
            Expanded(child: _QsTile(Icons.bluetooth, 'Bluetooth')),
          ],
        ),
        const SizedBox(height: 8),
        // The app's tile, as wide as its subtitle needs.
        _QsTile(
          Icons.directions_bus,
          'Next bus',
          subtitle: tileSubtitle,
          on: true,
        ),
        const SizedBox(height: 20),
        for (final (title, body, actions) in notifications)
          _AndroidNotification(
            app: 'Where Is My Bus SG',
            title: title,
            body: body,
            actions: actions,
          ),
      ],
    ),
  );
}

/// A Material home screen with the app's 4×2 and 2×2 widgets.
class AndroidHomeWidgetsMock extends StatelessWidget {
  final WidgetSnapshot snapshot;
  const AndroidHomeWidgetsMock({super.key, required this.snapshot});

  @override
  Widget build(BuildContext context) {
    const colours = [
      Colors.green,
      Colors.orange,
      Colors.teal,
      Colors.red,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
      Colors.pink,
    ];
    return Container(
      decoration: const BoxDecoration(gradient: _androidWallpaper),
      padding: const EdgeInsets.fromLTRB(18, 64, 18, 0),
      child: Column(
        children: [
          SizedBox(height: 168, child: _WidgetCard(snapshot, rows: 2)),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: _WidgetCard(snapshot, rows: 1, compact: true),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 18,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [for (final c in colours.take(4)) _RoundIcon(c)],
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            margin: const EdgeInsets.only(bottom: 28),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: Colors.black54),
                SizedBox(width: 10),
                Text('Search', style: TextStyle(color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final Color color;
  const _RoundIcon(this.color);

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.85),
      shape: BoxShape.circle,
    ),
  );
}

/// Play's 1024 × 500 feature graphic.
class FeatureGraphicMock extends StatelessWidget {
  const FeatureGraphicMock({super.key});

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF1E88E5)]),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 64),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(48),
          child: Image.memory(appIconBytes, width: 220, height: 220),
        ),
        const SizedBox(width: 48),
        const Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Where Is My Bus SG',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Live or scheduled: know which.',
                style: TextStyle(color: Colors.white, fontSize: 32),
              ),
              SizedBox(height: 20),
              Text(
                'Widgets · Alerts · No ads',
                style: TextStyle(color: Color(0xFFBBDEFB), fontSize: 26),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
