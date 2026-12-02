import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants.dart';
import '../services/tile_config.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Where Is My Bus SG', style: text.titleLarge),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snap) => Text(
                    snap.hasData
                        ? 'Version ${snap.data!.version} '
                              '(${snap.data!.buildNumber})'
                        : '',
                    style: text.bodySmall,
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Free, no ads, no tracking.'),
              ],
            ),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.directions_bus),
            title: Text('Bus data: LTA DataMall'),
            subtitle: Text(
              'Contains information from LTA DataMall, made available under '
              'the Singapore Open Data Licence.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.map_outlined),
            title: Text('Map: OneMap'),
            subtitle: Text(TileConfig.attribution),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Not an LTA app'),
            subtitle: Text(
              'This app is made by an independent developer. It is not made '
              'or endorsed by the Land Transport Authority.',
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            onTap: () => _open(Uri.parse(kPrivacyUrl)),
          ),
          if (kAppStoreId.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('Rate the app'),
              onTap: () => InAppReview.instance.openStoreListing(
                appStoreId: kAppStoreId,
              ),
            ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Send feedback'),
            onTap: () => _open(
              Uri(
                scheme: 'mailto',
                path: kFeedbackEmail,
                queryParameters: {'subject': 'Where Is My Bus SG feedback'},
              ),
            ),
          ),
        ],
      ),
    );
  }
}
