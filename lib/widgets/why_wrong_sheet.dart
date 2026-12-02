import 'package:flutter/material.dart';

/// "Why might this be wrong?" — a short, plain explanation (spec F2).
class WhyWrongSheet extends StatelessWidget {
  const WhyWrongSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const WhyWrongSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium;
    final title = Theme.of(context).textTheme.titleMedium;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Why might this be wrong?', style: title),
            const SizedBox(height: 12),
            Text(
              'Every bus app in Singapore uses the same LTA feed, so they '
              'all show the same times.',
              style: body,
            ),
            const SizedBox(height: 12),
            Text('Live', style: title),
            Text(
              'The time comes from the bus\'s GPS. It is usually right to '
              'within a minute or two.',
              style: body,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16),
                const SizedBox(width: 4),
                Text('Scheduled ("sched")', style: title),
              ],
            ),
            Text(
              'LTA has no live position for this bus, so the time comes from '
              'the timetable. The bus may be early, late, or not running.',
              style: body,
            ),
            const SizedBox(height: 12),
            Text('"Arr?"', style: title),
            Text(
              'The bus has said "Arr" for a while but has not moved. It may '
              'be delayed.',
              style: body,
            ),
            const SizedBox(height: 12),
            Text('Outages', style: title),
            Text(
              'LTA\'s feed has had outages, for example in January and June '
              '2026. When it is down, the app keeps the last times and shows '
              'how old they are.',
              style: body,
            ),
          ],
        ),
      ),
    );
  }
}
