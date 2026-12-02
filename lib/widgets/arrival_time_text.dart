import 'package:flutter/material.dart';
import '../core/arrival_trust.dart';
import '../models/bus_arrival.dart';

/// One arrival time, honest about where it came from (spec F2):
/// live times are bold and coloured, scheduled ones are lighter with a clock
/// and "sched", a stuck first bus reads "Arr?", stale times are grey.
class ArrivalTimeText extends StatelessWidget {
  final ArrivalInfo? arrival;

  /// Defaults to what the arrival itself says (live or scheduled).
  final ArrivalTrust? trust;
  final bool stale;

  const ArrivalTimeText({
    super.key,
    required this.arrival,
    this.trust,
    this.stale = false,
  });

  @override
  Widget build(BuildContext context) {
    final info = arrival;
    if (info == null) {
      return const Text('-', style: TextStyle(color: Colors.grey));
    }

    final t =
        trust ?? (info.isLive ? ArrivalTrust.live : ArrivalTrust.scheduled);
    final mins = info.minutesAway;
    final scheduled = t == ArrivalTrust.scheduled;
    final stuck = t == ArrivalTrust.stuck;

    final label = stuck
        ? 'Arr?'
        : scheduled
        ? '${info.displayText} sched'
        : info.displayText;

    final Color? color;
    if (stale) {
      color = Colors.grey;
    } else if (scheduled) {
      color = Colors.grey.shade600;
    } else if (stuck) {
      color = Colors.orange.shade800;
    } else if (mins <= 5) {
      color = Colors.green;
    } else if (mins <= 10) {
      color = Colors.orange;
    } else {
      color = null; // the theme's text colour, light or dark
    }

    final spoken = mins == 0 ? 'arriving' : '$mins minutes';
    final semantics = [
      stuck ? 'Arriving, but this bus may be delayed' : spoken,
      if (scheduled) 'scheduled',
      if (stale) 'old data',
      if (info.wheelchair) 'wheelchair accessible',
    ].join(', ');

    return Semantics(
      label: semantics,
      excludeSemantics: true,
      // Wrap, not Row: at the largest text sizes the parts move to a new
      // line instead of overflowing.
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (scheduled) ...[
            Icon(Icons.schedule, size: 13, color: color),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: !scheduled && !stale && mins <= 5
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
          if (info.wheelchair) ...[
            const SizedBox(width: 2),
            Icon(Icons.accessible, size: 14, color: Colors.blueGrey[400]),
          ],
        ],
      ),
    );
  }
}
