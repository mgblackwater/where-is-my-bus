import 'dart:async';

import 'package:flutter/material.dart';
import '../core/app_clock.dart';
import '../core/arrival_trust.dart';

/// "Updated 12 s ago", counting up once a second. When the data is older
/// than 90 s: "Couldn't refresh. Showing times from 2 min ago."
/// Only this line rebuilds each second, not the list.
class UpdatedAgo extends StatefulWidget {
  final DateTime? fetchedAt;
  final AppClock clock;

  const UpdatedAgo({super.key, required this.fetchedAt, required this.clock});

  @override
  State<UpdatedAgo> createState() => _UpdatedAgoState();
}

class _UpdatedAgoState extends State<UpdatedAgo> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.fetchedAt;
    if (at == null) return const SizedBox.shrink();
    final now = widget.clock.now();
    final stale = isStale(at, now);
    final age = now.difference(at);
    final text = stale
        ? "Couldn't refresh. Showing times from "
              '${age.inMinutes < 1 ? '1' : age.inMinutes} min ago.'
        : ageLabel(age);
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12,
        color: stale ? Colors.orange[800] : Colors.grey[600],
      ),
    );
  }
}
