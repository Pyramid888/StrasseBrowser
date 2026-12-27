import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import '../data/extra_repositories.dart';
import '../data/models.dart';
import '../data/repositories.dart';
import '../engine/browser_engine_controller.dart';
import '../services/downloads.dart';
import '../services/page_tools.dart';
import '../services/profiles.dart';
import '../services/sync.dart';
import '../services/updates.dart';
import '../services/i18n.dart';
import '../services/strasse_account.dart';
import '../services/translator.dart';
import '../services/tts.dart';
import 'services.dart';

final servicesProvider = Provider<AppServices>((ref) => AppServices.instance);
final engineProvider = Provider<BrowserEngineController>((ref) => ref.watch(servicesProvider).engine);
final bookmarkRepoProvider = Provider<BookmarkRepository>((ref) => ref.watch(servicesProvider).bookmarks);
final historyRepoProvider = Provider<HistoryRepository>((ref) => ref.watch(servicesProvider).history);
final statsRepoProvider = Provider<StatsRepository>((ref) => ref.watch(servicesProvider).stats);
final passwordRepoProvider = Provider<PasswordRepository>((ref) => ref.watch(servicesProvider).passwords);
final autofillRepoProvider = Provider<AutofillRepository>((ref) => ref.watch(servicesProvider).autofill);
final collectionRepoProvider = Provider<CollectionRepository>((ref) => ref.watch(servicesProvider).collections);
final noteRepoProvider = Provider<NoteRepository>((ref) => ref.watch(servicesProvider).notes);
final webAppRepoProvider = Provider<WebAppRepository>((ref) => ref.watch(servicesProvider).webApps);
final permRepoProvider = Provider<PermissionRepository>((ref) => ref.watch(servicesProvider).permissions);
final pageToolsProvider = Provider<PageTools>((ref) => ref.watch(servicesProvider).pageTools);
final ttsProvider = Provider<TtsService>((ref) => ref.watch(servicesProvider).tts);
final profileManagerProvider = Provider<ProfileManager>((ref) => ref.watch(servicesProvider).profiles);

class SettingsNotifier extends StateNotifier<BrowserSettings> {
  final AppServices s;
  final Ref ref;
  SettingsNotifier(this.s, this.ref) : super(_decodeSettings(s));

  EngineConfig _engineConfig() {
    final config = AppServices.buildConfig(state, s.adblock);
    return config;
  }

  static BrowserSettings _decodeSettings(AppServices services) {
    final stored = services.prefs.getString(services.key('settings'));
    return BrowserSettings.decode(stored == null ? null : services.cipher.decrypt(stored));
  }

  static Map<String, dynamic> sharedValues(BrowserSettings value) => {
        'uiTheme': value.str('uiTheme', 'strasse'),
        'safariLiquidGlass': value.b('safariLiquidGlass', false),
        'safariMacLiquidGlass': value.b('safariMacLiquidGlass', false),
        'safariMacTabLayout': value.str('safariMacTabLayout', 'separate'),
        'safariShowFavorites': value.b('safariShowFavorites', true),
        'safariShowFrequentlyVisited': value.b('safariShowFrequentlyVisited', true),
        'safariShowPrivacyReport': value.b('safariShowPrivacyReport', true),
        'themeMode': value.themeMode,
        'themePreset': value.str('themePreset', 'default'),
        'amoled': value.b('amoled', false),
        'uiLang': value.str('uiLang', 'system'),
        'searchEngine': value.searchEngine,
        'forceDark': value.forceDark,
        'desktopModeDefault': value.desktopModeDefault,
        'showBookmarksBar': value.showBookmarksBar,
        'textScale': value.textScale,
        'mobileAddressBarBottom': value.b('mobileAddressBarBottom', true),
        'desktopCompactMode': value.b('desktopCompactMode', false),
        'verticalTabs': value.b('verticalTabs', false),
        'restoreSession': value.b('restoreSession', true),
        'sleepMinutes': value.i('sleepMinutes', 20),
        'tabsViewMode': value.i('tabsViewMode', 0),
        'strasseStoreInstalled': value.list('strasseStoreInstalled', const <String>[]),
      };

  void update(BrowserSettings Function(BrowserSettings) f) {
    state = f(state);
    s.prefs.setString(s.key('settings'), s.cipher.encrypt(state.encode()));
    final updatedAt = DateTime.now().millisecondsSinceEpoch;
    s.prefs.setInt(s.key('shared_ui_settings_updated_at'), updatedAt);
    final currentAccount = StrasseAccountService.account;
    if (currentAccount != null) {
      unawaited(
        StrasseAccountService.writeSharedBrowserSettings(
          sharedValues(state),
          updatedAt: updatedAt,
        ).catchError((_) {}),
      );
    }
    unawaited(s.engine.applyConfig(_engineConfig()));
  }

  Future<void> applyShared(
    Map<String, dynamic> values, {
    required int updatedAt,
  }) async {
    var next = state;
    for (final entry in values.entries) {
      final value = entry.value;
      switch (entry.key) {
        case 'themeMode':
          if (value is num) next = next.copyWith(themeMode: value.toInt());
          break;
        case 'searchEngine':
          if (value is String) next = next.copyWith(searchEngine: value);
          break;
        case 'forceDark':
          if (value is bool) next = next.copyWith(forceDark: value);
          break;
        case 'desktopModeDefault':
          if (value is bool) next = next.copyWith(desktopModeDefault: value);
          break;
        case 'showBookmarksBar':
          if (value is bool) next = next.copyWith(showBookmarksBar: value);
          break;
        case 'textScale':
          if (value is num) next = next.copyWith(textScale: value.toDouble());
          break;
        default:
          next = next.with_(entry.key, value);
          break;
      }
    }

    state = next;
    s.prefs.setString(s.key('settings'), s.cipher.encrypt(state.encode()));
    s.prefs.setInt(s.key('shared_ui_settings_updated_at'), updatedAt);

    final language = values['uiLang'];
    if (language is String) {
      await I18n.load(
        I18n.resolve(
          language,
          WidgetsBinding.instance.platformDispatcher.locale.languageCode,
        ),
      );
    }
    await s.engine.applyConfig(_engineConfig());
  }

  /// Raccourci pour les réglages extensibles (clé/valeur).
  void put(String k, dynamic v) => update((x) => x.with_(k, v));

  Future<void> refreshEngine() => s.engine.applyConfig(_engineConfig());
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, BrowserSettings>((ref) => SettingsNotifier(ref.watch(servicesProvider), ref));

final downloadsProvider = StateNotifierProvider<DownloadsNotifier, List<DownloadItem>>((ref) => ref.watch(servicesProvider).downloads);

final translatorProvider = Provider<Translator>((ref) {
  final s = ref.watch(settingsProvider);
  return Translator(s.str('translateServer', ''), s.str('translateKey', ''));
});

final toastProvider = StateProvider<String?>((ref) => null);
final secretUnlockedProvider = StateProvider<bool>((ref) => false);
final vaultBookmarksProvider = FutureProvider.autoDispose.family<List<BookmarkItem>, int?>((ref, parent) {
  if (!ref.watch(secretUnlockedProvider)) return const <BookmarkItem>[];
  return ref.read(servicesProvider).secretBookmarks.children(parent);
});

final vaultDownloadsProvider = StateNotifierProvider<DownloadsNotifier, List<DownloadItem>>((ref) {
  ref.watch(secretUnlockedProvider);
  return ref.read(servicesProvider).vaultDownloads;
});

final contextMenuProvider = StateProvider<ContextMenuRequested?>((ref) => null);
final fullscreenProvider = StateProvider<bool>((ref) => false);

class PageBanner {
  final String kind; // translate | autofill
  final String tabId;
  final String data;
  const PageBanner(this.kind, this.tabId, [this.data = '']);
}

final bannerProvider = StateProvider<PageBanner?>((ref) => null);
final translateProgressProvider = StateProvider<double?>((ref) => null);

class FindState {
  final bool open;
  final String text;
  final int current;
  final int total;
  const FindState({this.open = false, this.text = '', this.current = 0, this.total = 0});
  FindState copyWith({bool? open, String? text, int? current, int? total}) =>
      FindState(open: open ?? this.open, text: text ?? this.text, current: current ?? this.current, total: total ?? this.total);
}

final findProvider = StateProvider<FindState>((ref) => const FindState());

final bookmarksProvider = FutureProvider.autoDispose.family<List<BookmarkItem>, int?>((ref, parent) {
  return ref.watch(bookmarkRepoProvider).children(parent);
});

final allBookmarksProvider = FutureProvider.autoDispose<List<BookmarkItem>>((ref) => ref.watch(bookmarkRepoProvider).all());

final isBookmarkedProvider = FutureProvider.autoDispose.family<bool, String>((ref, url) async {
  if (url.isEmpty) return false;
  return (await ref.watch(bookmarkRepoProvider).findByUrl(url)) != null;
});

final historyGroupedProvider = FutureProvider.autoDispose.family<Map<String, List<HistoryItem>>, String>((ref, q) {
  return ref.watch(historyRepoProvider).grouped(q);
});

final statsProvider = FutureProvider.autoDispose<BlockStats>((ref) => ref.watch(statsRepoProvider).load());
final extensionsProvider = FutureProvider.autoDispose<List<ExtensionInfo>>((ref) => ref.watch(engineProvider).extensions.list());

final passwordsProvider = FutureProvider.autoDispose<List<PasswordItem>>((ref) => ref.watch(passwordRepoProvider).all());
final autofillProvider = FutureProvider.autoDispose<List<AutofillItem>>((ref) => ref.watch(autofillRepoProvider).all());
final collectionsProvider = FutureProvider.autoDispose<List<CollectionInfo>>((ref) => ref.watch(collectionRepoProvider).collections());
final collectionItemsProvider =
    FutureProvider.autoDispose.family<List<CollectionItem>, int>((ref, id) => ref.watch(collectionRepoProvider).items(id));
final notesProvider = FutureProvider.autoDispose<List<NoteItem>>((ref) => ref.watch(noteRepoProvider).all());
final webAppsProvider = FutureProvider.autoDispose<List<WebAppItem>>((ref) => ref.watch(webAppRepoProvider).all());
final permissionsProvider = FutureProvider.autoDispose<List<SitePermission>>((ref) => ref.watch(permRepoProvider).all());

/// Éléments reçus via Drop (non enregistrés ailleurs).
final dropInboxProvider = StateProvider<List<DropItem>>((ref) => const []);
/// Onglets des autres appareils (via la synchronisation).
final remoteTabsProvider = StateProvider<List<Map<String, String>>>((ref) => const []);


final appUpdateProvider = FutureProvider<StrasseUpdateInfo>((ref) {
  return StrasseUpdateService.check();
});
