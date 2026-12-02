import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/alert_rules.dart';
import '../core/constants.dart';
import '../models/bus_arrival.dart';
import '../services/arrival_alert_service.dart';

/// "Remind me N min before": threshold chips and Start (spec F5).
class AlertSheet extends StatefulWidget {
  final String serviceNo;
  final String stopName;

  const AlertSheet({
    super.key,
    required this.serviceNo,
    required this.stopName,
  });

  /// The chosen threshold in minutes, or null when dismissed.
  static Future<int?> show(
    BuildContext context, {
    required String serviceNo,
    required String stopName,
  }) => showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => AlertSheet(serviceNo: serviceNo, stopName: stopName),
  );

  @override
  State<AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends State<AlertSheet> {
  int _minutes = kAlertDefaultThresholdMinutes;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Remind me about ${widget.serviceNo}',
              style: text.titleMedium,
            ),
            Text(widget.stopName, style: text.bodySmall),
            const SizedBox(height: 16),
            const Text('Remind me this long before it arrives:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in kAlertThresholdMinutes)
                  ChoiceChip(
                    label: Text('$m min'),
                    selected: m == _minutes,
                    onSelected: (_) => setState(() => _minutes = m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Times come from LTA and can change. The reminder says when '
              'its estimate is from.',
              style: text.bodySmall,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, _minutes),
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Start'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The alert service, when the app provides one (tests may not).
ArrivalAlertService? alertsOf(BuildContext context) {
  try {
    return Provider.of<ArrivalAlertService>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

/// 🔔 → choose a threshold → start the alert with the times already shown.
Future<void> startArrivalAlert(
  BuildContext context, {
  required String busStopCode,
  required String serviceNo,
  required String title,
  required List<BusArrival> current,
}) async {
  final alerts = alertsOf(context);
  if (alerts == null) return;
  final minutes = await AlertSheet.show(
    context,
    serviceNo: serviceNo,
    stopName: title,
  );
  if (minutes == null || !context.mounted) return;
  final now = DateTime.now();
  final request = AlertRequest(
    id: '${busStopCode}_${serviceNo}_${now.millisecondsSinceEpoch}',
    busStopCode: busStopCode,
    serviceNo: serviceNo,
    title: title,
    thresholdMin: minutes,
    startedAt: now,
  );
  final ok = await alerts.start(request);
  if (ok) await alerts.onFetch(request.id, current, now);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? 'Reminder set: $minutes min before $serviceNo arrives.'
            : alerts.lastError ?? "Couldn't start the reminder.",
      ),
    ),
  );
}
