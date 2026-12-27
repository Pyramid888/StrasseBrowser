import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/providers.dart';
import '../../state/browser_notifier.dart';
import '../../core/internal_routes.dart';
import 'home_view.dart';
import 'internal_pages_content.dart';
import 'settings_view.dart';

class StrasseInternalPage extends ConsumerWidget {
  final String page;
  final bool desktop;
  final VoidCallback? onSearch;

  const StrasseInternalPage({
    super.key,
    required this.page,
    required this.desktop,
    this.onSearch,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final normalized = kStrasseInternalPages.containsKey(page) ? page : 'home';
    switch (normalized) {
      case 'newtab':
      case 'home':
        return HomeView(desktop: desktop, onSearch: onSearch);
      case 'settings':
        return SettingsHubPage(
          onClose: () => ref.read(browserProvider.notifier).goBack(),
        );
      case 'update':
        return const StrasseUpdatePage();
      case 'about':
        return const StrasseAboutPage();
      case 'addons':
      case 'addson':
        return const StrasseStorePage();
      case 'account':
        return const StrasseAccountPage();
      case 'themes':
        return const StrasseThemesPage();
      default:
        return HomeView(desktop: desktop, onSearch: onSearch);
    }
  }
}
