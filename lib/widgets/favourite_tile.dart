import 'package:flutter/material.dart';
import '../core/arrival_trust.dart';
import '../models/bus_arrival.dart';
import '../models/favourite.dart';
import 'arrival_time_text.dart';
import 'load_indicator.dart';

String groupLabel(FavGroup group) => switch (group) {
  FavGroup.goingOut => 'Going out',
  FavGroup.comingBack => 'Coming back',
};

class FavouriteTile extends StatelessWidget {
  final Favourite favourite;
  final BusArrival? arrival;
  final bool isLoaded;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// In Edit mode: a drag handle shown instead of the times.
  final Widget? dragHandle;

  /// Live, scheduled or stuck for each bus; defaults to what LTA says.
  final ArrivalTrust Function(ArrivalInfo info)? trustOf;

  /// Grey the times out: they are older than 90 s.
  final bool stale;

  /// Shows the "Last bus soon" chip.
  final bool lastBusSoon;

  const FavouriteTile({
    super.key,
    required this.favourite,
    this.arrival,
    this.isLoaded = false,
    required this.onTap,
    this.onLongPress,
    this.dragHandle,
    this.trustOf,
    this.stale = false,
    this.lastBusSoon = false,
  });

  Widget _time(ArrivalInfo? info) => ArrivalTimeText(
    arrival: info,
    trust: info == null ? null : trustOf?.call(info),
    stale: stale,
  );

  /// At this text scale and above, times go under the name instead of
  /// beside it, so nothing is squeezed (Dynamic Type accessibility sizes).
  static const double largeTextScale = 1.5;

  List<ArrivalInfo?> get _buses => [
    arrival?.nextBus,
    if (arrival?.nextBus2 != null) arrival?.nextBus2,
    if (arrival?.nextBus3 != null) arrival?.nextBus3,
  ];

  Widget _badge() => Container(
    width: 48,
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(
      color: Colors.blue,
      borderRadius: BorderRadius.circular(10),
    ),
    alignment: Alignment.center,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        favourite.serviceNo,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    ),
  );

  Widget _info() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        favourite.displayName,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      if (favourite.displayName != favourite.stopDescription)
        Text(
          favourite.stopDescription,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      if (favourite.group != null)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            groupLabel(favourite.group!),
            style: TextStyle(fontSize: 11, color: Colors.blue[700]),
          ),
        ),
      if (lastBusSoon)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Last bus soon',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.orange[900],
              ),
            ),
          ),
        ),
      const SizedBox(height: 4),
      if (arrival?.nextBus != null) LoadIndicator(arrival: arrival!.nextBus!),
    ],
  );

  /// The times, "Not operating", or a spinner while loading.
  Widget _status({required bool stacked}) {
    if (arrival != null) {
      if (stacked) {
        return Wrap(
          spacing: 12,
          runSpacing: 2,
          children: [for (final b in _buses) _time(b)],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, b) in _buses.indexed) ...[
            if (i > 0) const SizedBox(height: 2),
            _time(b),
          ],
        ],
      );
    }
    if (isLoaded) {
      return Text(
        'Not operating',
        style: TextStyle(
          color: Colors.grey[500],
          fontSize: 12,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stacked =
        MediaQuery.textScalerOf(context).scale(10) / 10 >= largeTextScale;
    final handle = dragHandle;

    final Widget content;
    if (stacked) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _badge(),
              const SizedBox(width: 12),
              Expanded(child: _info()),
              ?handle,
            ],
          ),
          if (handle == null) ...[
            const SizedBox(height: 8),
            _status(stacked: true),
          ],
        ],
      );
    } else {
      content = Row(
        children: [
          _badge(),
          const SizedBox(width: 12),
          Expanded(child: _info()),
          const SizedBox(width: 8),
          handle ?? Flexible(child: _status(stacked: false)),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: handle == null ? onTap : null,
        onLongPress: handle == null ? onLongPress : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(padding: const EdgeInsets.all(12), child: content),
      ),
    );
  }
}
