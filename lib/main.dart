import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:window_manager/window_manager.dart';
import 'app.dart';
import 'services/strasse_account.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  try {
    await StrasseAccountService.initialize();
  } catch (_) {
    // Browsing remains available offline if account initialization is unavailable.
  }
  for (final a in args) {
    if (a.startsWith('--app=')) LaunchArgs.appUrl = a.substring(6).replaceAll('"', '');
    if (a.startsWith('pyramid://')) LaunchArgs.initialUri = Uri.tryParse(a);
  }
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    const options = WindowOptions(
      size: Size(1280, 820),
      minimumSize: Size(880, 560),
      center: true,
      title: 'StrasseBrowser',
      titleBarStyle: TitleBarStyle.hidden,
      backgroundColor: Colors.transparent,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
  runApp(const ProviderScope(child: StrasseBrowserApp()));
}
