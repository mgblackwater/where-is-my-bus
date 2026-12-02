import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/platform_features.dart';
import '../models/favourite.dart';
import '../services/favourites_service.dart';
import '../services/widget_service.dart';
import 'about_screen.dart';
import 'onboarding_screen.dart';

/// Settings: the Control Center bus, Siri & Shortcuts, the welcome screens
/// again, and About.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  WidgetService? _widgets(BuildContext context) {
    try {
      return Provider.of<WidgetService>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _chooseControlBus(BuildContext context) async {
    final favs = context.read<FavouritesService>().all;
    final widgets = _widgets(context);
    if (widgets == null) return;
    if (favs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save a bus first (tap ♡ at a stop).')),
      );
      return;
    }
    final chosen = await showDialog<Favourite>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Control Center bus'),
        children: [
          for (final f in favs)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, f),
              child: Text('${f.serviceNo} · ${f.displayName}'),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await widgets.setControlFavourite(chosen.key);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'The Next bus control opens ${chosen.serviceNo} at '
          '${chosen.displayName}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final features = PlatformFeatures.current;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (features.siri) ...[
            ListTile(
              leading: const Icon(Icons.toggle_on_outlined),
              title: const Text('Control Center bus'),
              subtitle: const Text(
                'The saved bus the "Next bus" control opens (iOS 18).',
              ),
              onTap: () => _chooseControlBus(context),
            ),
            ListTile(
              leading: const Icon(Icons.mic_none),
              title: const Text('Siri & Shortcuts'),
              subtitle: const Text(
                'Ask "When\'s my bus in Where Is My Bus?", or add it to a '
                'Shortcuts automation.',
              ),
              onTap: () => launchUrl(
                Uri.parse('shortcuts://'),
                mode: LaunchMode.externalApplication,
              ),
            ),
            const Divider(),
          ],
          ListTile(
            leading: const Icon(Icons.waving_hand_outlined),
            title: const Text('Show the welcome screens again'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (routeContext) =>
                    OnboardingScreen(onDone: () => Navigator.pop(routeContext)),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
