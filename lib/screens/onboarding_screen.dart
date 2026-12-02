import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../core/platform_features.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';

/// Shows onboarding once, then [child] (Home).
class OnboardingGate extends StatefulWidget {
  final Widget child;
  const OnboardingGate({super.key, required this.child});

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsService>();
    if (settings.onboardingDone) return widget.child;
    return OnboardingScreen(onDone: () => setState(() {}));
  }
}

/// One screen with four cards (spec F6).
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _busy = false;

  Future<void> _finish({required bool useLocation}) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (useLocation) {
      await context.read<LocationService>().requestPermission();
    }
    if (!mounted) return;
    await context.read<SettingsService>().finishOnboarding(
      useLocation: useLocation,
    );
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final features = PlatformFeatures.current;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                children: [
                  Text(
                    'Where Is My Bus SG',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  const _Card(
                    icon: Icons.search,
                    title: 'Find your stop',
                    body:
                        'See stops near you, or search by stop name, code, '
                        'road or bus number.',
                  ),
                  const _Card(
                    icon: Icons.favorite_border,
                    title: 'Save your buses',
                    body: 'Tap ♡ next to a bus at any stop to keep it on Home.',
                  ),
                  if (features.widget)
                    _Card(
                      icon: Icons.widgets_outlined,
                      title: 'Add the widget',
                      body:
                          'Add the widget to your Home Screen or Lock Screen '
                          'to see your next bus without opening the app.',
                      action: TextButton(
                        onPressed: () => launchUrl(
                          Uri.parse(
                            defaultTargetPlatform == TargetPlatform.android
                                ? kAddWidgetHelpUrlAndroid
                                : kAddWidgetHelpUrl,
                          ),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text('How to add a widget'),
                      ),
                    ),
                  const _Card(
                    icon: Icons.schedule,
                    title: 'Live or scheduled',
                    body:
                        'Times marked "sched" come from the timetable, not '
                        "the bus's GPS. They may be less accurate.",
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _finish(useLocation: true),
                    icon: const Icon(Icons.my_location),
                    label: const Text('Use my location'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _finish(useLocation: false),
                    child: const Text('Search instead'),
                  ),
                  Text(
                    'Your location stays on your phone.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  const _Card({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(body),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
