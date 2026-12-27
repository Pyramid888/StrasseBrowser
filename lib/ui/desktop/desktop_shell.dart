import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text, Actions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strasse_design_system/strasse_design_system.dart';
import 'package:window_manager/window_manager.dart';
import '../../core/theme.dart';
import '../../engine/browser_engine_controller.dart';
import '../../core/internal_routes.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../services/i18n.dart';
import '../../state/browser_notifier.dart';
import '../../state/providers.dart';
import '../mobile/toolbar_editor.dart';
import '../shared/actions.dart';
import '../shared/vault_access.dart';
import '../shared/banners.dart';
import '../shared/common.dart';
import '../shared/home_view.dart';
import '../shared/profile_icons.dart';
import '../shared/internal_page.dart';
import '../shared/panels.dart';
import '../shared/settings_view.dart';
import '../shared/shortcuts.dart';
import '../shared/feature_panels.dart';
import 'desktop_popovers.dart';
import 'safari_settings.dart';

final overlayOpenProvider = StateProvider<bool>((ref) => false);

/// Masque la fenêtre Gecko incrustée sous les surcouches Flutter (menus, boîtes de dialogue).
/// La vue native est une fenêtre Win32 : elle passerait sinon au-dessus des widgets Flutter.
class NativeOverlayObserver extends NavigatorObserver {
  final WidgetRef ref;
  int _count = 0;
  NativeOverlayObserver(this.ref);

  void _changed(Route<dynamic> r, int delta) {
    if (r is! PopupRoute) return;
    _count += delta;
    if (_count < 0) _count = 0;
    unawaited(_sync());
  }

  Future<void> _sync() async {
    final open = _count > 0;
    if (open == ref.read(overlayOpenProvider)) return;
    if (open) {
      final st = ref.read(browserProvider);
      final id = st.activeId;
      if (id != null && st.active != null && !st.active!.showHome) {
        await ref.read(browserProvider.notifier).captureThumbnail(id);
      }
    }
    ref.read(overlayOpenProvider.notifier).state = open;
    await ref.read(engineProvider).setViewVisible(!open);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _changed(route, 1);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _changed(route, -1);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _changed(route, -1);
}

class DesktopShell extends ConsumerStatefulWidget {
  const DesktopShell({super.key});
  @override
  ConsumerState<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends ConsumerState<DesktopShell> {
  String? _panel; // null | tabs | history | bookmarks | notes | collections
  String? _toast;
  Timer? _toastTimer;
  final GlobalKey<_AwesomeBarState> _bar = GlobalKey<_AwesomeBarState>();

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  Future<void> _showDesktopContextMenu(ContextMenuRequested event) async {
    final state = ref.read(browserProvider);
    final tab = state.tabById(event.tabId);
    if (tab == null || !mounted) return;
    final nb = ref.read(browserProvider.notifier);
    final secret = tab.isSecret;
    final entries = <({String label, IconData icon, Future<void> Function() action})>[];

    if (event.linkUrl != null && event.linkUrl!.isNotEmpty) {
      final link = event.linkUrl!;
      entries.add((
        label: 'Ouvrir le lien dans un nouvel onglet',
        icon: Icons.open_in_new_rounded,
        action: () async {
          nb.openTab(url: link, secret: secret);
        },
      ));
      if (!secret) {
        entries.add((
          label: 'Ouvrir le lien en Mode Secret',
          icon: Icons.visibility_off_outlined,
          action: () async {
            if (await ensureVaultAccess(context, ref)) nb.openTab(url: link, secret: true);
          },
        ));
      }
      entries.add((
        label: 'Copier l’adresse du lien',
        icon: Icons.copy_rounded,
        action: () async {
          await Clipboard.setData(ClipboardData(text: link));
          toast(ref, 'Lien copié');
        },
      ));
    }

    if (event.imageUrl != null && event.imageUrl!.isNotEmpty) {
      final imageUrl = event.imageUrl!;
      entries.add((
        label: 'Enregistrer l’image',
        icon: Icons.download_rounded,
        action: () async {
          await ref.read(downloadsProvider.notifier).enqueue(imageUrl);
          toast(ref, 'Téléchargement démarré');
        },
      ));
      entries.add((
        label: 'Rechercher cette image',
        icon: Icons.image_search_rounded,
        action: () async {
          final engine = ref.read(settingsProvider).str('visualEngine', 'tineye');
          nb.openTab(url: visualSearchUrl(engine, imageUrl), secret: secret);
        },
      ));
      entries.add((
        label: 'Ajouter l’image à une collection',
        icon: Icons.collections_bookmark_outlined,
        action: () async {
          await addToCollectionFlow(context, ref, 'image', '', imageUrl);
        },
      ));
      entries.add((
        label: 'Copier l’adresse de l’image',
        icon: Icons.copy_rounded,
        action: () async {
          await Clipboard.setData(ClipboardData(text: imageUrl));
          toast(ref, 'Adresse de l’image copiée');
        },
      ));
    }

    if (event.selectedText != null && event.selectedText!.trim().isNotEmpty) {
      final selected = event.selectedText!.trim();
      entries.add((
        label: 'Copier la sélection',
        icon: Icons.content_copy_rounded,
        action: () async {
          await Clipboard.setData(ClipboardData(text: selected));
          toast(ref, 'Texte copié');
        },
      ));
    }

    if (entries.isNotEmpty) entries.add((label: '', icon: Icons.remove, action: () async {}));
    if (tab.canGoBack) {
      entries.add((label: 'Précédent', icon: Icons.arrow_back_rounded, action: () async { nb.goBack(); }));
    }
    if (tab.canGoForward) {
      entries.add((label: 'Suivant', icon: Icons.arrow_forward_rounded, action: () async { nb.goForward(); }));
    }
    entries.add((label: 'Actualiser', icon: Icons.refresh_rounded, action: () async { nb.reloadOrStop(); }));
    if (!secret) {
      entries.add((
        label: 'Ajouter cette page aux favoris',
        icon: Icons.star_border_rounded,
        action: () async {
          await _runAction('addBookmark');
        },
      ));
    }
    final pageUrl = event.pageUrl ?? tab.url;
    if (pageUrl.isNotEmpty && pageUrl != 'about:blank') {
      entries.add((
        label: 'Copier l’adresse de la page',
        icon: Icons.link_rounded,
        action: () async {
          await Clipboard.setData(ClipboardData(text: pageUrl));
          toast(ref, 'Adresse de la page copiée');
        },
      ));
    }

    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final profileId = design?.profile.id ?? 'strasse';
    final retro = profileId == 'retro';
    final samsung = profileId == 'oneui';
    final safari = profileId == 'ios';
    final edge = profileId == 'fluent';
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(retro ? 2 : safari ? 13 : edge ? 8 : samsung ? 16 : 12),
      side: retro
          ? const BorderSide(color: Color(0xFF8DA8C0), width: 1)
          : BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.65)),
    );
    final menuColor = retro ? const Color(0xFFF3F7FB) : (design?.palette.surface ?? theme.colorScheme.surface);
    final windowPosition = await windowManager.getPosition();
    if (!mounted) return;
    final size = MediaQuery.of(context).size;
    final maxX = (size.width - 280).clamp(8.0, size.width).toDouble();
    final maxY = (size.height - 300).clamp(8.0, size.height).toDouble();
    final x = event.screenX == null ? 72.0 : (event.screenX! - windowPosition.dx).clamp(8.0, maxX).toDouble();
    final y = event.screenY == null ? 88.0 : (event.screenY! - windowPosition.dy).clamp(8.0, maxY).toDouble();
    final selected = await showMenu<int>(
      context: context,
      position: RelativeRect.fromLTRB(
        x,
        y,
        (size.width - x - 1).clamp(0.0, size.width).toDouble(),
        (size.height - y - 1).clamp(0.0, size.height).toDouble(),
      ),
      color: menuColor,
      elevation: retro ? 3 : 9,
      shape: shape,
      items: [
        for (var index = 0; index < entries.length; index++)
          if (entries[index].label.isEmpty)
            const PopupMenuDivider(height: 8)
          else
            PopupMenuItem<int>(
              value: index,
              height: 36,
              child: Row(
                children: [
                  Icon(entries[index].icon, size: 17, color: retro ? const Color(0xFF315574) : theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(child: Text(entries[index].label, style: TextStyle(fontSize: 12.5, color: retro ? const Color(0xFF203D58) : theme.colorScheme.onSurface))),
                ],
              ),
            ),
      ],
    );
    if (selected != null && selected >= 0 && selected < entries.length) {
      await entries[selected].action();
    }
  }

  void _openPanel(String p) {
    final s = ref.read(settingsProvider);
    if (!s.showSidebar) ref.read(settingsProvider.notifier).update((x) => x.copyWith(showSidebar: true));
    setState(() => _panel = _panel == p ? null : p);
  }

  void _toggleSidebar() {
    final s = ref.read(settingsProvider);
    ref.read(settingsProvider.notifier).update((x) => x.copyWith(showSidebar: !x.showSidebar));
    if (s.showSidebar) setState(() => _panel = null);
  }

  Future<void> _runAction(String id) async {
    final nb = ref.read(browserProvider.notifier);
    switch (id) {
      case 'sidebar':
        _toggleSidebar();
      case 'verticalTabs':
        ref.read(settingsProvider.notifier).put('verticalTabs', !ref.read(settingsProvider).b('verticalTabs', false));
      case 'secret':
        if (await ensureVaultAccess(context, ref)) {
          await nb.setSecretView(true);
        }
      case 'textSize':
        await nb.changeZoom(0.1);
      case 'bookmarks':
        _openPanel('bookmarks');
      case 'history':
        _openPanel('history');
      case 'notes':
        _openPanel('notes');
      case 'collections':
        _openPanel('collections');
      case 'downloads':
        final secure = ref.read(browserProvider).secretView;
        if (secure && !await ensureVaultAccess(context, ref)) return;
        await showDownloadsPopover(context, ref, secure: secure);
      case 'extensions':
        if (ref.read(browserProvider).secretView) {
          toast(ref, 'Les extensions sont désactivées dans StrasseVault.');
          return;
        }
        await showExtensionsPopover(context, ref);
      case 'profiles':
        await showProfilePopover(context, ref);
      case 'shield':
        await showShieldPopover(context);
      case 'menu':
        await showMainMenu(context, ref, onAction: _runAction);
      default:
        await Actions.run(context, ref, id);
    }
  }

  Map<ShortcutActivator, VoidCallback> _shortcuts(BrowserState st) {
    final nb = ref.read(browserProvider.notifier);
    final tab = st.active;
    final custom = ref.read(settingsProvider).x['shortcuts'];
    final cm = custom is Map ? Map<String, dynamic>.from(custom) : <String, dynamic>{};
    final actions = <String, VoidCallback>{
      'newTab': () => nb.openTab(),
      'privateTab': () => _runAction('secret'),
      'closeTab': () {
        if (tab != null) nb.closeTab(tab.id);
      },
      'reopenTab': nb.reopenClosedTab,
      'focusUrl': () => _bar.currentState?.focusAndSelect(),
      'reload': nb.reloadOrStop,
      'back': nb.goBack,
      'forward': nb.goForward,
      'find': () => _runAction('find'),
      'history': () => _openPanel('history'),
      'bookmarks': () => _openPanel('bookmarks'),
      'downloads': () => _runAction('downloads'),
      'bookmarkPage': () => _runAction('addBookmark'),
      'nextTab': () {
        final tabs = st.tabs;
        if (tabs.length < 2 || tab == null) return;
        nb.selectTab(tabs[(tabs.indexWhere((t) => t.id == tab.id) + 1) % tabs.length].id);
      },
      'zoomIn': () => nb.changeZoom(0.1),
      'zoomOut': () => nb.changeZoom(-0.1),
      'zoomReset': nb.resetZoom,
      'reader': () => _runAction('reader'),
      'devtools': () => _runAction('devtools'),
      'shredder': () => runShredder(context, ref),
      'pin': () => _runAction('pin'),
      'sidebar': _toggleSidebar,
    };
    final out = <ShortcutActivator, VoidCallback>{};
    for (final d in kShortcuts) {
      final act = parseCombo(shortcutFor(cm, d));
      final cb = actions[d.id];
      if (act != null && cb != null) out[act] = cb;
    }
    out[const SingleActivator(LogicalKeyboardKey.escape)] = () {
      if (ref.read(findProvider).open) nb.closeFind();
    };
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(browserProvider);
    final s = ref.watch(settingsProvider);
    final find = ref.watch(findProvider);
    final overlay = ref.watch(overlayOpenProvider);
    final tab = st.active;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final vertical = s.b(
      'verticalTabs',
      design?.viewport.navigationPlacement == NavigationPlacement.side,
    );
    final compact = s.b(
      'desktopCompactMode',
      design?.viewport.usesCompactChrome ?? false,
    );
    final safariDesktop = design?.profile.id == 'ios';
    final retroDesktop = design?.profile.id == 'retro';
    final safariCompactTabs = safariDesktop &&
        s.str('safariMacTabLayout', 'separate') == 'compact';
    final appMode = tab?.appMode ?? false;

    void ie8MenuAction(String action) {
      final nb = ref.read(browserProvider.notifier);
      switch (action) {
        case 'newTab':
          nb.openTab();
          break;
        case 'closeTab':
          if (tab != null) nb.closeTab(tab.id);
          break;
        case 'reopenTab':
          nb.reopenClosedTab();
          break;
        case 'find':
          _runAction('find');
          break;
        case 'reload':
          nb.reloadOrStop();
          break;
        case 'zoomIn':
          nb.changeZoom(0.1);
          break;
        case 'zoomOut':
          nb.changeZoom(-0.1);
          break;
        case 'history':
          _openPanel('history');
          break;
        case 'favorites':
          _openPanel('bookmarks');
          break;
        case 'downloads':
          _runAction('downloads');
          break;
        case 'extensions':
          _runAction('extensions');
          break;
        case 'internetOptions':
          unawaited(nb.loadUrl('strasse://settings'));
          break;
        case 'about':
          unawaited(nb.loadUrl('strasse://about'));
          break;
        case 'toggleFavorites':
          ref.read(settingsProvider.notifier).update(
                (value) => value.copyWith(showBookmarksBar: !s.showBookmarksBar),
              );
          break;
        case 'shortcuts':
          showPanel(
            context,
            tr('Raccourcis clavier'),
            const ShortcutsPanel(),
            width: 520,
            height: 640,
          );
          break;
        default:
          unawaited(_runAction(action));
          break;
      }
    }

    void safariMenuAction(String action) {
      final nb = ref.read(browserProvider.notifier);
      switch (action) {
        case 'newTab':
          nb.openTab();
          break;
        case 'newPrivateTab':
          _runAction('secret');
          break;
        case 'closeTab':
          if (tab != null) nb.closeTab(tab.id);
          break;
        case 'find':
          _runAction('find');
          break;
        case 'reload':
          nb.reloadOrStop();
          break;
        case 'zoomIn':
          nb.changeZoom(0.1);
          break;
        case 'zoomOut':
          nb.changeZoom(-0.1);
          break;
        case 'history':
          _openPanel('history');
          break;
        case 'bookmarks':
          _openPanel('bookmarks');
          break;
        case 'addBookmark':
          _runAction('addBookmark');
          break;
        case 'downloads':
          _runAction('downloads');
          break;
        case 'reopenTab':
          nb.reopenClosedTab();
          break;
        case 'nextTab':
          final tabs = ref.read(browserProvider).tabs;
          if (tabs.length > 1 && tab != null) {
            final index = tabs.indexWhere((item) => item.id == tab.id);
            nb.selectTab(tabs[(index + 1) % tabs.length].id);
          }
          break;
        case 'shortcuts':
          showPanel(
            context,
            tr('Raccourcis clavier'),
            const ShortcutsPanel(),
            width: 520,
            height: 640,
          );
          break;
        case 'toggleBookmarks':
          ref.read(settingsProvider.notifier).update(
                (value) => value.copyWith(showBookmarksBar: !s.showBookmarksBar),
              );
          break;
        case 'toggleSidebar':
          ref.read(settingsProvider.notifier).update(
                (value) => value.copyWith(showSidebar: !s.showSidebar),
              );
          break;
        case 'customizeToolbar':
          showPanel(
            context,
            tr('Personnaliser la barre d’outils'),
            const ToolbarEditorPage(desktop: true),
            width: 660,
            height: 660,
          );
          break;
        case 'settings':
          unawaited(
            showPanel(
              context,
              tr('Réglages de Safari'),
              SafariPreferencesWindow(onAction: safariMenuAction),
              width: 900,
              height: 680,
            ),
          );
          break;
        case 'hidden':
          showPanel(
            context,
            tr('Éléments masqués'),
            const HiddenElementsPanel(),
            width: 520,
            height: 560,
          );
          break;
        case 'about':
          unawaited(nb.loadUrl('strasse://about'));
          break;
        case 'quit':
          unawaited(windowManager.close());
          break;
        case 'minimize':
          unawaited(windowManager.minimize());
          break;
        default:
          unawaited(_runAction(action));
          break;
      }
    }

    ref.listen<ContextMenuRequested?>(contextMenuProvider, (previous, next) {
      if (next == null) return;
      ref.read(contextMenuProvider.notifier).state = null;
      _showDesktopContextMenu(next);
    });

    ref.listen<String?>(toastProvider, (prev, next) {
      if (next == null || next.isEmpty) return;
      _toastTimer?.cancel();
      setState(() => _toast = next);
      _toastTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _toast = null);
      });
      Future<void>.microtask(() => ref.read(toastProvider.notifier).state = null);
    });

    final safariGlass = safariDesktop &&
        !appMode &&
        design?.viewport.surfaceTreatment == SurfaceTreatment.liquid;

    Widget desktopPageArea() => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!appMode && s.showSidebar)
              _SidebarRail(current: _panel, onSelect: _openPanel),
            if (!appMode && s.showSidebar && _panel != null) ...[
              SizedBox(
                width: 310,
                child: _SidebarPanel(
                  panel: _panel!,
                  onClose: () => setState(() => _panel = null),
                ),
              ),
              VerticalDivider(width: 1, color: cs.outlineVariant),
            ],
            if (!appMode && vertical) ...[
              const _VerticalTabs(),
              VerticalDivider(width: 1, color: cs.outlineVariant),
            ],
            Expanded(
              child: Column(
                children: [
                  Expanded(child: _content(tab, overlay)),
                  if (find.open) const FindBar(),
                ],
              ),
            ),
          ],
        );

    Widget classicDesktopLayout() => Column(
          children: [
            if (appMode)
              _AppBarDesktop(tab: tab!)
            else ...[
              if (!safariDesktop && !retroDesktop)
                _ProfileDesktopTitleBar(profileId: design?.profile.id ?? 'strasse'),
              if (safariDesktop) ...[
                _SafariDesktopTitleBar(title: tab?.displayTitle ?? 'Safari'),
                _SafariDesktopMenuBar(onAction: safariMenuAction),
              ],
              if (retroDesktop) ...[
                _IE8TitleBar(title: tab?.displayTitle ?? 'Internet Explorer'),
                _IE8DesktopMenuBar(onAction: ie8MenuAction),
              ],
              if (!safariCompactTabs)
                _TabStrip(
                  vertical: vertical,
                  compact: compact,
                  safariDesktop: safariDesktop,
                  onTabList: () => showTabListPopover(context, ref),
                ),
              _NavBar(
                barKey: _bar,
                onAction: _runAction,
                compact: compact,
                safariCompactTabs: safariCompactTabs,
              ),
            ],
            const PageBannerView(),
            if (!appMode && s.showBookmarksBar) const _BookmarksBar(),
            Expanded(child: desktopPageArea()),
          ],
        );

    Widget liquidGlassDesktopLayout() => Stack(
          children: [
            Positioned.fill(child: desktopPageArea()),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SafariDesktopTitleBar(title: tab?.displayTitle ?? 'Safari'),
                    _SafariDesktopMenuBar(onAction: safariMenuAction),
                    if (!safariCompactTabs)
                      _TabStrip(
                        vertical: vertical,
                        compact: compact,
                        safariDesktop: true,
                        onTabList: () => showTabListPopover(context, ref),
                      ),
                    _NavBar(
                      barKey: _bar,
                      onAction: _runAction,
                      compact: compact,
                      safariCompactTabs: safariCompactTabs,
                    ),
                    const PageBannerView(),
                    if (s.showBookmarksBar) const _BookmarksBar(),
                  ],
                ),
              ),
            ),
          ],
        );

    return CallbackShortcuts(
      bindings: _shortcuts(st),
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Stack(children: [
            if (safariGlass)
              Positioned.fill(child: liquidGlassDesktopLayout())
            else
              classicDesktopLayout(),
            if (_toast != null)
              Positioned(
                top: 90,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Material(
                      elevation: 6,
                      color: cs.inverseSurface,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), child: Text(_toast!, style: TextStyle(color: cs.onInverseSurface))),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _content(TabState? tab, bool overlay) {
    if (tab == null) return const HomeView(desktop: true);
    final state = ref.watch(browserProvider);
    final partner = tab.splitWith == null ? null : state.tabById(tab.splitWith);

    if (partner != null && !tab.showHome && !partner.showHome && !tab.sleeping && !partner.sleeping) {
      return Row(
        children: [
          Expanded(child: _tabContent(tab, overlay)),
          VerticalDivider(width: 1, color: Theme.of(context).colorScheme.outlineVariant),
          Expanded(child: _tabContent(partner, overlay)),
        ],
      );
    }
    return _tabContent(tab, overlay);
  }

  Widget _tabContent(TabState tab, bool overlay) {
    if (tab.showHome) {
      return HomeView(desktop: true, key: ValueKey('home-${tab.id}'));
    }
    if (isStrasseInternalUrl(tab.url)) {
      return StrasseInternalPage(
        page: strasseInternalPage(tab.url)!,
        desktop: true,
        key: ValueKey('strasse-page-${tab.id}-${tab.url}'),
      );
    }
    if (tab.sleeping) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.bedtime_rounded, size: 52),
          const SizedBox(height: 10),
          const Text('Onglet en veille'),
          TextButton(
            onPressed: () => ref.read(browserProvider.notifier).selectTab(tab.id),
            child: const Text('Réactiver'),
          ),
        ]),
      );
    }
    if (overlay) {
      return Container(
        color: Theme.of(context).colorScheme.surface,
        child: tab.thumbnail == null
            ? null
            : Image.memory(tab.thumbnail!, fit: BoxFit.cover, alignment: Alignment.topLeft, gaplessPlayback: true),
      );
    }
    return KeyedSubtree(
      key: ValueKey('webview2-viewport-${tab.id}'),
      child: ref.read(engineProvider).buildView(tab.id),
    );
  }
}

// ======================================================================= barre d'onglets

class _IE8TitleBar extends StatelessWidget {
  final String title;

  const _IE8TitleBar({required this.title});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 34,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF527A9B), Color(0xFF29445E), Color(0xFF1E354B)]
              : const [Color(0xFF83BCE9), Color(0xFFC9E5F8), Color(0xFF78AFE0)],
        ),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.72)),
          bottom: BorderSide(color: dark ? const Color(0xFF172B3E) : const Color(0xFF477EAD)),
        ),
        boxShadow: [
          BoxShadow(color: Colors.white.withOpacity(dark ? 0.08 : 0.36), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          const Icon(Icons.public_rounded, size: 17, color: Color(0xFF164C79)),
          const SizedBox(width: 7),
          Expanded(
            child: DragToMoveArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onDoubleTap: () async {
                  if (await windowManager.isMaximized()) {
                    await windowManager.unmaximize();
                  } else {
                    await windowManager.maximize();
                  }
                },
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title.isEmpty ? 'Internet Explorer' : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: dark ? Colors.white : const Color(0xFF102E4B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      shadows: [
                        Shadow(color: Colors.white.withOpacity(dark ? 0.10 : 0.72), blurRadius: 2, offset: const Offset(0, 1)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const _AeroWindowButtons(),
        ],
      ),
    );
  }
}

class _IE8DesktopMenuBar extends StatelessWidget {
  final ValueChanged<String> onAction;

  const _IE8DesktopMenuBar({required this.onAction});

  static const _menus = <(String, List<(String, String)>)>[
    ('File', [
      ('New Tab', 'newTab'),
      ('Close Tab', 'closeTab'),
      ('Reopen Last Closed Tab', 'reopenTab'),
      ('Save As PDF…', 'pdf'),
    ]),
    ('Edit', [
      ('Find on This Page', 'find'),
    ]),
    ('View', [
      ('Zoom In', 'zoomIn'),
      ('Zoom Out', 'zoomOut'),
      ('Refresh', 'reload'),
      ('Show Favorites Bar', 'toggleFavorites'),
    ]),
    ('Favorites', [
      ('Add to Favorites', 'addBookmark'),
      ('Organize Favorites', 'favorites'),
      ('View Favorites', 'favorites'),
    ]),
    ('Tools', [
      ('Manage Add-ons', 'extensions'),
      ('Pop-up Blocker', 'shield'),
      ('Internet Options…', 'internetOptions'),
    ]),
    ('Help', [
      ('Keyboard Shortcuts', 'shortcuts'),
      ('About StrasseBrowser', 'about'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Container(
      height: 27,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF303A45), Color(0xFF202A35)]
              : const [Color(0xFFF9FCFF), Color(0xFFDCE8F4), Color(0xFFC3D5E6)],
        ),
        border: Border(
          top: BorderSide(color: dark ? Colors.white24 : Colors.white),
          bottom: BorderSide(
            color: dark ? Colors.black54 : const Color(0xFF8DA8C0),
          ),
        ),
      ),
      child: Row(
        children: [
          for (final menu in _menus)
            PopupMenuButton<String>(
              tooltip: '',
              padding: EdgeInsets.zero,
              onSelected: onAction,
              color: dark ? const Color(0xFF273441) : const Color(0xFFF3F7FB),
              itemBuilder: (context) => [
                for (final item in menu.$2)
                  PopupMenuItem<String>(
                    value: item.$2,
                    height: 27,
                    child: Text(
                      item.$1,
                      style: TextStyle(
                        fontSize: 12,
                        color: dark ? Colors.white : const Color(0xFF233F58),
                      ),
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  menu.$1,
                  style: TextStyle(
                    fontSize: 12,
                    color: dark ? Colors.white : const Color(0xFF1F3D58),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Text(
            'Internet Explorer',
            style: TextStyle(
              fontSize: 11,
              color: dark ? Colors.white70 : const Color(0xFF496A85),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _ProfileDesktopTitleBar extends StatelessWidget {
  final String profileId;
  const _ProfileDesktopTitleBar({required this.profileId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final palette = design?.palette;
    final isStrasse = profileId == 'strasse';
    final isOneUi = profileId == 'oneui';
    final isChrome = profileId == 'material';
    final isEdge = profileId == 'fluent';
    final title = isOneUi ? 'Samsung Internet' : isChrome ? 'Google Chrome' : isEdge ? 'Microsoft Edge' : 'StrasseBrowser';
    final bar = Container(
      width: double.infinity,
      height: isStrasse ? 40 : isOneUi ? 42 : 36,
      decoration: BoxDecoration(
        color: palette?.toolbar ?? theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: palette?.divider ?? theme.colorScheme.outlineVariant)),
      ),
      child: Row(children: [
        const SizedBox(width: 16),
        if (isStrasse)
          Container(
            width: 23, height: 23,
            decoration: BoxDecoration(color: palette?.selection, borderRadius: BorderRadius.circular(7)),
            child: Icon(Icons.route_outlined, size: 15, color: palette?.accent),
          )
        else
          Icon(BrowserProfileIcons.action(profileId, 'home', fallback: Icons.public_rounded),
            size: 16, color: palette?.textSecondary),
        const SizedBox(width: 9),
        Text(isStrasse ? 'STRASSE' : title, style: TextStyle(
          color: palette?.textSecondary ?? theme.colorScheme.onSurfaceVariant,
          fontSize: isStrasse ? 12 : 11.5,
          letterSpacing: isStrasse ? 1.6 : 0,
          fontWeight: FontWeight.w600,
        )),
        const SizedBox(width: 14),
        Expanded(
          child: DragToMoveArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onDoubleTap: () async {
                if (await windowManager.isMaximized()) {
                  await windowManager.unmaximize();
                } else {
                  await windowManager.maximize();
                }
              },
              child: const SizedBox.expand(),
            ),
          ),
        ),
        SizedBox(
          width: 138,
          height: double.infinity,
          child: Align(
            alignment: Alignment.centerRight,
            child: _WindowButtons(height: isStrasse ? 34 : isOneUi ? 36 : 32),
          ),
        ),
      ]),
    );
    if (!isEdge) return bar;
    return ClipRect(child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: bar,
    ));
  }
}

class _SafariDesktopTitleBar extends StatelessWidget {
  final String title;

  const _SafariDesktopTitleBar({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final glass = tokens?.viewport.surfaceTreatment == SurfaceTreatment.liquid;
    final palette = tokens?.palette;
    final titleBar = Container(
      height: glass ? 36 : 32,
      decoration: BoxDecoration(
        color: glass
            ? (palette?.toolbar ?? theme.colorScheme.surface).withOpacity(0.66)
            : (palette?.toolbarSecondary ?? theme.colorScheme.surfaceContainerLow),
        border: Border(
          bottom: BorderSide(
            color: (palette?.divider ?? theme.colorScheme.outlineVariant)
                .withOpacity(glass ? 0.36 : 0.72),
          ),
        ),
      ),
      child: Row(
        children: [
          const _SafariTrafficLights(),
          Expanded(
            child: DragToMoveArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onDoubleTap: () async {
                  if (await windowManager.isMaximized()) {
                    await windowManager.unmaximize();
                  } else {
                    await windowManager.maximize();
                  }
                },
                child: Center(
                  child: Text(
                    title.isEmpty ? 'Safari' : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette?.textSecondary ?? theme.colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 90),
        ],
      ),
    );
    return _safariGlassSurface(context, titleBar);
  }
}

class _SafariDesktopMenuBar extends StatelessWidget {
  final ValueChanged<String> onAction;

  const _SafariDesktopMenuBar({required this.onAction});

  static const _menus = <(String, List<(String, String)>)>[
    ('Safari', [
      ('About StrasseBrowser', 'about'),
      ('Settings…', 'settings'),
      ('Safari Extensions…', 'extensions'),
      ('Hide StrasseBrowser', 'minimize'),
      ('Quit StrasseBrowser', 'quit'),
    ]),
    ('File', [
      ('New Tab', 'newTab'),
      ('New Private Tab', 'newPrivateTab'),
      ('Close Tab', 'closeTab'),
      ('Downloads', 'downloads'),
    ]),
    ('Edit', [
      ('Find on Page', 'find'),
    ]),
    ('View', [
      ('Reload Page', 'reload'),
      ('Zoom In', 'zoomIn'),
      ('Zoom Out', 'zoomOut'),
      ('Show / Hide Sidebar', 'toggleSidebar'),
      ('Show / Hide Favorites Bar', 'toggleBookmarks'),
      ('Customize Toolbar…', 'customizeToolbar'),
    ]),
    ('History', [
      ('Show All History', 'history'),
      ('Reopen Last Closed Tab', 'reopenTab'),
    ]),
    ('Bookmarks', [
      ('Show Bookmarks', 'bookmarks'),
      ('Add Bookmark for This Page', 'addBookmark'),
    ]),
    ('Window', [
      ('Select Next Tab', 'nextTab'),
    ]),
    ('Help', [
      ('Keyboard Shortcuts', 'shortcuts'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final palette = tokens?.palette;
    final glass = tokens?.profile.id == 'ios' &&
        tokens?.viewport.surfaceTreatment == SurfaceTreatment.liquid;
    final menuBar = Container(
      height: 28,
      color: glass
          ? (palette?.toolbar ?? theme.colorScheme.surface).withOpacity(0.54)
          : (palette?.toolbar ?? theme.colorScheme.surface),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final menu in _menus)
            PopupMenuButton<String>(
              tooltip: '',
              padding: EdgeInsets.zero,
              onSelected: onAction,
              itemBuilder: (context) => [
                for (final item in menu.$2)
                  PopupMenuItem<String>(
                    value: item.$2,
                    height: 30,
                    child: Text(
                      item.$1,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  menu.$1,
                  style: TextStyle(
                    color: palette?.text ?? theme.colorScheme.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return _safariGlassSurface(context, menuBar);
  }
}


class _TabStrip extends ConsumerWidget {
  final bool vertical;
  final bool compact;
  final bool safariDesktop;
  final VoidCallback onTabList;
  const _TabStrip({
    required this.vertical,
    required this.compact,
    required this.safariDesktop,
    required this.onTabList,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(browserProvider);
    final nb = ref.read(browserProvider.notifier);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final glass = safariDesktop &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final bg = glass
        ? (palette?.toolbarSecondary ?? theme.colorScheme.surfaceContainerLow)
            .withOpacity(0.56)
        : (palette?.toolbarSecondary ?? theme.colorScheme.surfaceContainerLow);
    final stripHeight = viewport?.toolbarHeight ?? (compact ? 40.0 : 48.0);
    final tabHeight = (stripHeight * 0.72).clamp(28.0, 38.0);
    final tabRadius = viewport?.collectionRadius ??
        design?.profile.geometry.radiusMedium ??
        12;
    final tabStrip = Container(
      width: double.infinity,
      height: stripHeight,
      color: bg,
      padding: EdgeInsets.only(
        left: compact ? 7 : 10,
        top: (stripHeight - tabHeight) / 2,
        right: 4,
      ),
      child: Row(children: [
        if (!vertical)
          Flexible(
            child: LayoutBuilder(builder: (ctx, c) {
              final items = <Widget>[];
              String? lastGroup;
              var normalCount = 0;
              var fixed = 44.0;
              final entries = <Object>[];
              for (final t in st.tabs) {
                final g = st.groupOf(t);
                if (g != null && g.id != lastGroup) {
                  entries.add(g);
                  fixed += 74;
                }
                lastGroup = g?.id;
                if (g != null && g.collapsed) continue;
                entries.add(t);
                if (t.pinned) {
                  fixed += 40;
                } else {
                  normalCount++;
                }
              }
              final w = normalCount == 0 ? 200.0 : ((c.maxWidth - fixed) / normalCount).clamp(70.0, 240.0);
              for (final e in entries) {
                if (e is TabGroup) {
                  items.add(_GroupChip(group: e));
                } else if (e is TabState) {
                  items.add(_TabItem(
                    tab: e,
                    width: e.pinned ? 38 : w,
                    selected: e.id == st.activeId,
                    group: st.groupOf(e),
                    compact: compact,
                  ));
                }
              }
              items.add(_StripButton(icon: BrowserProfileIcons.action(design?.profile.id ?? 'strasse', 'newTab', fallback: Icons.add_rounded), tooltip: 'Nouvel onglet (Ctrl+T)', onTap: () => nb.openTab()));
              return Row(mainAxisSize: MainAxisSize.min, children: items);
            }),
          )
        else
          _StripButton(icon: BrowserProfileIcons.action(design?.profile.id ?? 'strasse', 'newTab', fallback: Icons.add_rounded), tooltip: 'Nouvel onglet (Ctrl+T)', onTap: () => nb.openTab()),
        _StripButton(icon: BrowserProfileIcons.action(design?.profile.id ?? 'strasse', 'tabs', fallback: Icons.keyboard_arrow_down_rounded), tooltip: 'Lister tous les onglets', onTap: onTabList),
        Expanded(
          child: DragToMoveArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onDoubleTap: () async => (await windowManager.isMaximized()) ? windowManager.unmaximize() : windowManager.maximize(),
              child: SizedBox(height: stripHeight),
            ),
          ),
        ),
        const SizedBox(width: 8),
      ]),
    );
    return _safariGlassSurface(context, tabStrip);
  }
}

class _StripButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _StripButton({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final size = tokens?.viewport.toolbarIconSize ?? 18;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens?.profile.spacing.xxs ?? 2,
      ),
      child: IconButton(
        tooltip: tooltip,
        iconSize: size,
        splashRadius: size * 0.9,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              tokens?.viewport.actionButtonRadius ?? 10,
            ),
          ),
        ),
        icon: Icon(icon),
        onPressed: onTap,
      ),
    );
  }
}

class _GroupChip extends ConsumerWidget {
  final TabGroup group;
  const _GroupChip({required this.group});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nb = ref.read(browserProvider.notifier);
    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final profile = design?.profile;
    return Padding(
      padding: EdgeInsets.only(
        right: viewport?.collectionGap ?? 3,
        bottom: profile?.spacing.xxs ?? 4,
      ),
      child: GestureDetector(
        onTap: () => nb.updateGroup(group.id, collapsed: !group.collapsed),
        onSecondaryTapDown: (d) async {
          final r = await showMenu<String>(
            context: context,
            position: RelativeRect.fromLTRB(d.globalPosition.dx, d.globalPosition.dy, d.globalPosition.dx + 1, d.globalPosition.dy + 1),
            items: [
              PopupMenuItem(value: 'ren', child: Text('Renommer')),
              PopupMenuItem(value: 'col', child: Text('Changer la couleur')),
              PopupMenuItem(value: 'ung', child: Text('Dissocier')),
              PopupMenuItem(value: 'cls', child: Text('Fermer le groupe')),
            ],
          );
          if (r == 'ren' && context.mounted) {
            final n = await promptText(context, 'Nom du groupe', initial: group.name);
            if (n != null && n.trim().isNotEmpty) nb.updateGroup(group.id, name: n.trim());
          } else if (r == 'col') {
            nb.updateGroup(group.id, color: kGroupColors[(kGroupColors.indexOf(group.color) + 1) % kGroupColors.length]);
          } else if (r == 'ung') {
            nb.ungroup(group.id);
          } else if (r == 'cls') {
            nb.closeGroup(group.id);
          }
        },
        child: Container(
          height: viewport?.collectionItemHeight != null
              ? (viewport!.collectionItemHeight * 0.42).clamp(22.0, 30.0)
              : 24,
          padding: EdgeInsets.symmetric(
            horizontal: profile?.spacing.md ?? 9,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color(group.color),
            borderRadius: BorderRadius.circular(
              viewport?.collectionRadius ?? profile?.geometry.radiusPill ?? 12,
            ),
          ),
          child: Text(
            group.collapsed ? '${group.name} ›' : group.name,
            style: TextStyle(
              color: Colors.white,
              fontSize: profile?.typography.captionSize ?? 11.5,
              fontWeight: profile?.typography.strong ?? FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _TabItem extends ConsumerStatefulWidget {
  final TabState tab;
  final double width;
  final bool selected;
  final bool compact;
  final TabGroup? group;
  const _TabItem({
    super.key,
    required this.tab,
    required this.width,
    required this.selected,
    required this.compact,
    this.group,
  });
  @override
  ConsumerState<_TabItem> createState() => _TabItemState();
}

class _TabItemState extends ConsumerState<_TabItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tab;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final geometry = design?.profile.geometry;
    final sel = widget.selected;
    final safariDesktop = design?.profile.id == 'ios';
    final safariCompact = safariDesktop && widget.compact;
    final retroDesktop = design?.profile.id == 'retro';
    final safariGlass = safariDesktop &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final color = sel
        ? (retroDesktop
            ? (dark ? const Color(0xFF3B5871) : const Color(0xFFEAF2FA))
            : safariGlass
                ? (palette?.surface ?? cs.surface).withOpacity(0.76)
                : (palette?.surface ?? cs.surface))
        : (_hover
            ? (retroDesktop
                ? const Color(0xFFDAE8F4)
                : (palette?.selection.withOpacity(dark ? 0.55 : 0.45) ??
                    cs.onSurface.withOpacity(0.045)))
            : Colors.transparent);
    final tabHeight = ((viewport?.toolbarHeight ?? 46) * 0.72)
        .clamp(28.0, 38.0);
    final tabRadius = viewport?.collectionRadius ?? geometry?.radiusMedium ?? 12;
    final labelSize = design?.profile.typography.labelSize ?? 12.5;
    final nb = ref.read(browserProvider.notifier);
    final accent = t.isSecret ? StrasseColors.secretAccent : (widget.group != null ? Color(widget.group!.color) : (sel ? cs.primary : null));
    final tile = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) {
          if (e.buttons == kMiddleMouseButton && !t.pinned) nb.closeTab(t.id);
        },
        child: GestureDetector(
          onTap: () => nb.selectTab(t.id),
          onSecondaryTapDown: (d) => showTabMenu(context, ref, t, position: d.globalPosition),
          child: Container(
            width: widget.width,
            height: tabHeight,
            margin: EdgeInsets.symmetric(horizontal: 2, vertical: widget.compact ? 1 : 0),
            padding: EdgeInsets.only(left: t.pinned ? 0 : 11, right: 5),
            decoration: BoxDecoration(
              color: color,
              borderRadius: retroDesktop
                  ? const BorderRadius.vertical(top: Radius.circular(3))
                  : (safariGlass || safariCompact)
                      ? BorderRadius.circular(9)
                      : safariDesktop
                          ? const BorderRadius.vertical(top: Radius.circular(7))
                          : BorderRadius.circular(tabRadius),
              border: retroDesktop
                  ? Border.all(
                      color: sel
                          ? const Color(0xFF7296B4)
                          : const Color(0xFFA8BDCF),
                      width: sel ? 1 : 0.7,
                    )
                  : (safariGlass || safariCompact)
                      ? Border.all(
                          color: (palette?.border ?? cs.outlineVariant)
                              .withOpacity(sel ? 0.68 : 0.24),
                          width: sel ? 0.8 : 0.55,
                        )
                      : safariDesktop
                          ? Border(
                              bottom: BorderSide(
                                color: sel
                                    ? (palette?.surface ?? cs.surface)
                                    : (palette?.divider ?? cs.outlineVariant),
                                width: sel ? 1.5 : 0.8,
                              ),
                            )
                          : Border.all(
                          color: accent != null
                              ? accent.withOpacity(sel ? 0.70 : 0.38)
                              : (sel ? cs.outlineVariant.withOpacity(0.72) : Colors.transparent),
                          width: sel ? 1.0 : 0.7,
                        ),
              boxShadow: retroDesktop && sel
                  ? [
                      const BoxShadow(
                        color: Color(0x99FFFFFF),
                        blurRadius: 0,
                        offset: Offset(0, 1),
                      ),
                      const BoxShadow(
                        color: Color(0x29000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : (safariGlass || safariCompact || !safariDesktop) && sel
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(dark ? 0.16 : 0.055),
                            blurRadius: viewport?.panelElevation != null ? viewport!.panelElevation * 2 : 5,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
            ),
            child: t.pinned
                ? Center(child: t.showHome ? const Icon(Icons.home_outlined, size: 16) : FaviconView(url: t.url, size: 16))
                : Row(children: [
                    t.isLoading && !t.showHome
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : (t.showHome ? Icon(t.isSecret ? Icons.visibility_off_rounded : Icons.home_outlined, size: 16) : FaviconView(url: t.url, size: 16)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: labelSize, fontWeight: sel ? (design?.profile.typography.strong ?? FontWeight.w600) : (design?.profile.typography.regular ?? FontWeight.w400), fontStyle: t.sleeping ? FontStyle.italic : FontStyle.normal))),
                    if (t.muted || t.audible || t.sleeping || t.containerId != null) TabBadges(tab: t, size: 13),
                    if (widget.width > 100 && (sel || _hover))
                      SizedBox(width: 24, height: 24, child: IconButton(padding: EdgeInsets.zero, iconSize: 14, splashRadius: 12, icon: const Icon(Icons.close_rounded), onPressed: () => nb.closeTab(t.id))),
                  ]),
          ),
        ),
      ),
    );
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) => d.data != t.id,
      onAcceptWithDetails: (d) => nb.moveTabBefore(d.data, t.id),
      builder: (ctx, cand, rej) => Draggable<String>(
        data: t.id,
        feedback: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(geometry?.radiusSmall ?? 8),
          child: Container(width: 160, height: tabHeight, padding: const EdgeInsets.symmetric(horizontal: 10), alignment: Alignment.centerLeft, child: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ),
        childWhenDragging: Opacity(opacity: 0.35, child: tile),
        child: Container(decoration: cand.isNotEmpty ? BoxDecoration(border: Border(left: BorderSide(color: cs.primary, width: 2))) : null, child: tile),
      ),
    );
  }
}

/// Onglets verticaux : colonne latérale lisible même avec beaucoup d'onglets.
class _VerticalTabs extends ConsumerWidget {
  const _VerticalTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(browserProvider);
    final nb = ref.read(browserProvider.notifier);
    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final rows = <Widget>[];
    String? last;
    for (final t in st.tabs) {
      final g = st.groupOf(t);
      if (g != null && g.id != last) {
        rows.add(InkWell(
          onTap: () => nb.updateGroup(g.id, collapsed: !g.collapsed),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 6, 2),
            child: Row(children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: Color(g.color), shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(child: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))),
              Icon(g.collapsed ? Icons.chevron_right_rounded : Icons.expand_more_rounded, size: 18),
            ]),
          ),
        ));
      }
      last = g?.id;
      if (g != null && g.collapsed) continue;
      final sel = t.id == st.activeId;
      rows.add(DragTarget<String>(
        onWillAcceptWithDetails: (d) => d.data != t.id,
        onAcceptWithDetails: (d) => nb.moveTabBefore(d.data, t.id),
        builder: (ctx, cand, rej) => Draggable<String>(
          data: t.id,
          feedback: Material(elevation: 6, child: Container(width: 200, padding: const EdgeInsets.all(10), child: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis))),
          child: GestureDetector(
            onSecondaryTapDown: (d) => showTabMenu(context, ref, t, position: d.globalPosition),
            child: Container(
              margin: EdgeInsets.fromLTRB(g != null ? 14 : 6, 1, 6, 1),
              decoration: BoxDecoration(
                color: sel ? cs.primary.withOpacity(0.16) : (cand.isNotEmpty ? cs.primary.withOpacity(0.08) : null),
                borderRadius: BorderRadius.circular(8),
                border: g != null ? Border(left: BorderSide(color: Color(g.color), width: 3)) : null,
              ),
              child: ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                leading: t.showHome ? const Icon(Icons.home_outlined, size: 18) : FaviconView(url: t.url, size: 18),
                title: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
                subtitle: (t.muted || t.audible || t.sleeping || t.pinned || t.containerId != null) ? TabBadges(tab: t, size: 12) : null,
                trailing: IconButton(iconSize: 14, splashRadius: 12, icon: const Icon(Icons.close_rounded), onPressed: () => nb.closeTab(t.id)),
                onTap: () => nb.selectTab(t.id),
              ),
            ),
          ),
        ),
      ));
    }
    final edgeAcrylic = design?.profile.id == 'fluent' &&
        viewport?.surfaceTreatment == SurfaceTreatment.acrylic;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: edgeAcrylic ? 20 : 0,
          sigmaY: edgeAcrylic ? 20 : 0,
        ),
        child: Container(
          width: 250,
          color: edgeAcrylic
              ? (palette?.surface ?? Theme.of(context).colorScheme.surface)
                  .withOpacity(0.82)
              : Theme.of(context).colorScheme.surface,
          child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 0),
          child: Row(children: [
            Expanded(child: Text('Onglets', style: Theme.of(context).textTheme.titleSmall)),
            IconButton(icon: const Icon(Icons.add_rounded, size: 20), tooltip: 'Nouvel onglet', onPressed: () => nb.openTab()),
          ]),
        ),
        Expanded(child: ListView(children: rows)),
          ]),
        ),
      ),
    );
  }
}

class _AppBarDesktop extends ConsumerWidget {
  final TabState tab;
  const _AppBarDesktop({required this.tab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final nb = ref.read(browserProvider.notifier);
    final profileId = design?.profile.id ?? 'strasse';
    final safariDesktop = profileId == 'ios';
    final retroDesktop = profileId == 'retro';
    return Container(
      height: retroDesktop ? 34 : (viewport?.toolbarHeight ?? 42),
      decoration: BoxDecoration(
        color: retroDesktop ? null : (palette?.toolbarSecondary ?? theme.colorScheme.surfaceContainerLow),
        gradient: retroDesktop
            ? const LinearGradient(colors: [Color(0xFF83BCE9), Color(0xFFC9E5F8), Color(0xFF78AFE0)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
            : null,
        border: retroDesktop ? const Border(bottom: BorderSide(color: Color(0xFF477EAD))) : null,
      ),
      child: Row(children: [
        if (safariDesktop)
          const _SafariTrafficLights()
        else if (retroDesktop)
          const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Icon(Icons.public_rounded, size: 17, color: Color(0xFF164C79)))
        else
          SizedBox(width: design?.profile.spacing.lg ?? 12),
        FaviconView(url: tab.url, size: viewport?.toolbarIconSize ?? 18),
        const SizedBox(width: 8),
        Expanded(
          child: DragToMoveArea(child: Align(alignment: Alignment.centerLeft, child: Text(tab.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)))),
        ),
        IconButton(iconSize: viewport?.toolbarIconSize ?? 18, icon: const Icon(Icons.refresh_rounded), onPressed: nb.reloadOrStop),
        if (retroDesktop)
          const _AeroWindowButtons()
        else if (!safariDesktop)
          const _WindowButtons(),
      ]),
    );
  }
}


class _SafariTrafficLights extends StatefulWidget {
  const _SafariTrafficLights();

  @override
  State<_SafariTrafficLights> createState() => _SafariTrafficLightsState();
}

class _SafariTrafficLightsState extends State<_SafariTrafficLights>
    with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.isMaximized().then((value) {
      if (mounted) setState(() => _maximized = value);
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _maximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _maximized = false);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 12, right: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SafariTrafficLight(
              color: const Color(0xFFFF5F57),
              tooltip: 'Fermer la fenêtre',
              onTap: windowManager.close,
            ),
            const SizedBox(width: 8),
            _SafariTrafficLight(
              color: const Color(0xFFFFBD2E),
              tooltip: 'Réduire la fenêtre',
              onTap: windowManager.minimize,
            ),
            const SizedBox(width: 8),
            _SafariTrafficLight(
              color: const Color(0xFF28C840),
              tooltip: _maximized ? 'Restaurer la fenêtre' : 'Agrandir la fenêtre',
              onTap: () async {
                if (_maximized) {
                  await windowManager.unmaximize();
                } else {
                  await windowManager.maximize();
                }
              },
            ),
          ],
        ),
      );
}

class _SafariTrafficLight extends StatefulWidget {
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _SafariTrafficLight({
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_SafariTrafficLight> createState() => _SafariTrafficLightState();
}

class _SafariTrafficLightState extends State<_SafariTrafficLight> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: SizedBox(
              width: 18,
              height: 24,
              child: Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withOpacity(0.82),
                      width: 0.7,
                    ),
                    boxShadow: _hovered
                        ? [
                            BoxShadow(
                              color: widget.color.withOpacity(0.35),
                              blurRadius: 4,
                              spreadRadius: 0.5,
                            ),
                          ]
                        : null,
                  ),
                  child: _hovered
                      ? const Icon(Icons.close_rounded, size: 8, color: Color(0x66000000))
                      : null,
                ),
              ),
            ),
          ),
        ),
      );
}


class _AeroWindowButtons extends StatefulWidget {
  const _AeroWindowButtons();

  @override
  State<_AeroWindowButtons> createState() => _AeroWindowButtonsState();
}

class _AeroWindowButtonsState extends State<_AeroWindowButtons> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.isMaximized().then((value) {
      if (mounted) setState(() => _maximized = value);
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _maximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _maximized = false);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AeroCaptionButton(icon: Icons.remove_rounded, width: 34, onTap: windowManager.minimize),
            const SizedBox(width: 2),
            _AeroCaptionButton(
              icon: _maximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
              width: 34,
              onTap: () async {
                if (_maximized) {
                  await windowManager.unmaximize();
                } else {
                  await windowManager.maximize();
                }
              },
            ),
            const SizedBox(width: 3),
            _AeroCaptionButton(icon: Icons.close_rounded, width: 46, danger: true, onTap: windowManager.close),
          ],
        ),
      );
}

class _AeroCaptionButton extends StatefulWidget {
  final IconData icon;
  final double width;
  final bool danger;
  final VoidCallback onTap;

  const _AeroCaptionButton({
    required this.icon,
    required this.width,
    required this.onTap,
    this.danger = false,
  });

  @override
  State<_AeroCaptionButton> createState() => _AeroCaptionButtonState();
}

class _AeroCaptionButtonState extends State<_AeroCaptionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = widget.danger
        ? (_hovered
            ? const [Color(0xFFFF7C7C), Color(0xFFE52D2D), Color(0xFF9D1111)]
            : const [Color(0xFFF5B7B7), Color(0xFFCF5555), Color(0xFF8E2525)])
        : (_hovered
            ? const [Color(0xFFF4FCFF), Color(0xFF8CC7E9), Color(0xFF367EAF)]
            : const [Color(0xFFE7F4FC), Color(0xFF9CC7E0), Color(0xFF5C91B5)]);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: widget.width,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
            border: Border.all(color: widget.danger ? const Color(0xFF791919) : const Color(0xFF3F7195), width: 0.8),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(color: Colors.white.withOpacity(0.56), blurRadius: 1, offset: const Offset(0, 1)),
              BoxShadow(color: Colors.black.withOpacity(0.20), blurRadius: 2, offset: const Offset(0, 1)),
            ],
          ),
          child: Icon(widget.icon, size: widget.danger ? 12 : 11, color: widget.danger ? Colors.white : const Color(0xFF153D5A)),
        ),
      ),
    );
  }
}

class _WindowButtons extends StatefulWidget {
  final double height;
  const _WindowButtons({this.height = 42});
  @override
  State<_WindowButtons> createState() => _WindowButtonsState();
}

class _WindowButtonsState extends State<_WindowButtons> with WindowListener {
  bool _max = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.isMaximized().then((v) {
      if (mounted) setState(() => _max = v);
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _max = true);
  @override
  void onWindowUnmaximize() => setState(() => _max = false);

  @override
  Widget build(BuildContext context) {
    final profileId = Theme.of(context).extension<StrasseDesignTheme>()?.profile.id ?? 'strasse';
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _WinBtn(icon: Icons.remove_rounded, onTap: windowManager.minimize, profileId: profileId, height: widget.height),
      _WinBtn(icon: _max ? Icons.filter_none_rounded : Icons.crop_square_rounded, small: _max, onTap: () => _max ? windowManager.unmaximize() : windowManager.maximize(), profileId: profileId, height: widget.height),
      _WinBtn(icon: Icons.close_rounded, danger: true, onTap: windowManager.close, profileId: profileId, height: widget.height),
    ]);
  }
}

class _WinBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool danger;
  final bool small;
  final String profileId;
  final double height;
  const _WinBtn({required this.icon, required this.onTap, required this.profileId, this.height = 42, this.danger = false, this.small = false});
  @override
  State<_WinBtn> createState() => _WinBtnState();
}

class _WinBtnState extends State<_WinBtn> {
  bool _h = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final edge = widget.profileId == 'fluent';
    final samsung = widget.profileId == 'oneui';
    final strasse = widget.profileId == 'strasse';
    final hoveredColor = widget.danger
        ? (strasse ? const Color(0xFFD94A48) : const Color(0xFFE81123))
        : strasse
            ? (theme.extension<StrasseDesignTheme>()?.palette.selection ?? theme.colorScheme.primary.withOpacity(0.10))
            : edge
                ? theme.colorScheme.primary.withOpacity(0.12)
                : samsung
                    ? theme.colorScheme.primary.withOpacity(0.10)
                    : Colors.black.withOpacity(0.08);
    return MouseRegion(
      onEnter: (_) => setState(() => _h = true),
      onExit: (_) => setState(() => _h = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: 46,
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _h ? hoveredColor : Colors.transparent,
            borderRadius: BorderRadius.circular(edge ? 5 : samsung ? 12 : 0),
          ),
          child: Icon(widget.icon, size: widget.small ? 14 : 17, color: _h && widget.danger ? Colors.white : theme.colorScheme.onSurface),
        ),
      ),
    );
  }
}

// ======================================================================= barre de navigation + AwesomeBar
class _NavBar extends ConsumerWidget {
  final GlobalKey<_AwesomeBarState> barKey;
  final Future<void> Function(String) onAction;
  final bool compact;
  final bool safariCompactTabs;
  const _NavBar({
    required this.barKey,
    required this.onAction,
    required this.compact,
    this.safariCompactTabs = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(browserProvider);
    final s = ref.watch(settingsProvider);
    final nb = ref.read(browserProvider.notifier);
    final tab = st.active;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final exts = ref.watch(extensionsProvider).valueOrNull ?? const <ExtensionInfo>[];
    final pinned = st.secretView ? const <ExtensionInfo>[] : exts.where((e) => e.enabled && e.kind != ExtensionKind.builtin).take(4).toList();
    final dls = ref.watch(downloadsProvider);
    final dlActive = dls.any((d) => d.isActive);
    final prog = ref.read(downloadsProvider.notifier).globalProgress;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final retroDesktop = design?.profile.id == 'retro';
    final profileId = design?.profile.id ?? 'strasse';
    final strasseDesktop = profileId == 'strasse';
    final edgeDesktop = design?.profile.id == 'fluent';
    final ids = s
        .list('desktopToolbar', kDefaultToolbarDesktop)
        .where(kActions.containsKey)
        .where((id) => !{'ios', 'retro'}.contains(design?.profile.id) || id != 'menu')
        .toList();
    final page = tab != null && !tab.showHome;
    final updateAvailable = ref.watch(appUpdateProvider).valueOrNull?.updateAvailable == true;

    Widget nav(String id) {
      final def = kActions[id]!;
      VoidCallback? f = () => onAction(id);
      var icon = def.icon;
      var tip = tr(def.label);
      switch (id) {
        case 'back':
          icon = Icons.arrow_back_rounded;
          tip = tr('Précédent (Alt+←)');
          f = page ? nb.goBack : null;
        case 'forward':
          icon = Icons.arrow_forward_rounded;
          tip = tr('Suivant (Alt+→)');
          f = nb.canGoForward ? nb.goForward : null;
        case 'reload':
          icon = tab != null && tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded;
          tip = tab != null && tab.isLoading ? tr('Arrêter') : tr('Actualiser (Ctrl+R)');
          f = page ? nb.reloadOrStop : null;
        case 'home':
          icon = Icons.home_outlined;
          f = nb.goHome;
        case 'extensions':
          icon = Icons.extension_outlined;
          if (st.secretView) f = null;
        case 'profiles':
          icon = Icons.account_circle_outlined;
        case 'shield':
          final isolationEnabled = st.secretView || s.b('isolationMode', false);
          icon = isolationEnabled ? Icons.security_rounded : Icons.shield_outlined;
          tip = st.secretView
              ? tr('Mode Isolement obligatoire dans StrasseVault')
              : isolationEnabled
                  ? tr('Désactiver le Mode Isolement')
                  : tr('Activer le Mode Isolement');
          f = () {
            if (st.secretView) {
              toast(ref, 'Le Mode Isolement reste actif dans StrasseVault.');
            } else {
              ref.read(settingsProvider.notifier).put('isolationMode', !isolationEnabled);
              toast(
                ref,
                isolationEnabled
                    ? 'Mode Isolement désactivé. Les options moteur WebView2 seront réinitialisées au prochain démarrage.'
                    : 'Mode Isolement activé. Les protections de page sont immédiates ; les options moteur WebView2 seront complètes au prochain démarrage.',
              );
            }
          };
        case 'menu':
          icon = Icons.menu_rounded;
          tip = tr('Ouvrir le menu');
        default:
          if (!MobileLikeEnabled.enabled(ref, id)) f = null;
      }
      if (!(id == 'reload' && tab?.isLoading == true)) {
        icon = BrowserProfileIcons.action(profileId, id, fallback: icon);
      }
      final active = MobileLikeEnabled.active(ref, id);
      final highlighted = (id == 'shield' && (st.secretView || s.b('isolationMode', false))) || active;
      if (id == 'menu') {
        final actions = switch (design?.profile.id) {
          'oneui' => const <(String, String)>[
              ('New tab', 'newTab'),
              ('Secret mode', 'secret'),
              ('Bookmarks', 'bookmarks'),
              ('History', 'history'),
              ('Downloads', 'downloads'),
              ('Extensions', 'extensions'),
              ('Settings', 'settings'),
            ],
          'material' => const <(String, String)>[
              ('New tab', 'newTab'),
              ('New incognito tab', 'secret'),
              ('History', 'history'),
              ('Downloads', 'downloads'),
              ('Bookmarks', 'bookmarks'),
              ('Print', 'print'),
              ('Settings', 'settings'),
            ],
          'fluent' => const <(String, String)>[
              ('New tab', 'newTab'),
              ('New InPrivate tab', 'secret'),
              ('Collections', 'collections'),
              ('Favorites', 'bookmarks'),
              ('History', 'history'),
              ('Downloads', 'downloads'),
              ('Extensions', 'extensions'),
              ('Settings', 'settings'),
            ],
          _ => const <(String, String)>[
              ('New tab', 'newTab'),
              ('Bookmarks', 'bookmarks'),
              ('History', 'history'),
              ('Downloads', 'downloads'),
              ('Settings', 'settings'),
            ],
        };
        return PopupMenuButton<String>(
          tooltip: tip,
          onSelected: (action) => onAction(action),
          color: palette?.surfaceOverlay ?? cs.surface,
          itemBuilder: (context) => [
            for (final action in actions)
              PopupMenuItem<String>(
                value: action.$2,
                height: 36,
                child: Text(action.$1),
              ),
          ],
          icon: Icon(
            BrowserProfileIcons.action(profileId, 'menu', fallback: Icons.more_vert_rounded),
            color: highlighted ? cs.primary : null,
          ),
        );
      }
      final btn = IconButton(
        tooltip: tip,
        iconSize: viewport?.toolbarIconSize ?? (compact ? 18 : 20),
        splashRadius: 18,
        icon: Icon(icon, color: highlighted ? cs.primary : null),
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(viewport?.actionButtonRadius ?? 10),
          ),
          backgroundColor: highlighted ? (palette?.selection ?? cs.primary.withOpacity(0.13)) : null,
          minimumSize: Size(compact ? 32 : 36, compact ? 32 : 36),
        ),
        onPressed: f,
      );
      if (id == 'shield') {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () => onAction('shield'),
          child: btn,
        );
      }
      if (id == 'downloads') {
        return Stack(alignment: Alignment.center, children: [
          if (dlActive) SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 2.5, value: prog > 0 ? prog : null)),
          btn,
        ]);
      }
      if (id == 'menu' && updateAvailable) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            btn,
            Positioned(
              top: 5,
              right: 7,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: const Color(0xFFE24B4B),
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1.5),
                ),
              ),
            ),
          ],
        );
      }
      return btn;
    }

    final left = ids.where((i) => ['back', 'forward', 'reload', 'home'].contains(i)).toList();
    final right = ids.where((i) => !left.contains(i)).toList();
    final safariDesktop = design?.profile.id == 'ios';
    final glass = safariDesktop &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final fluentAcrylic = edgeDesktop &&
        viewport?.surfaceTreatment == SurfaceTreatment.acrylic;
    final navBar = Container(
      height: viewport?.toolbarHeight ?? (compact ? 42 : 50),
      decoration: retroDesktop
          ? const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFF8FBFE),
                  Color(0xFFDCE8F3),
                  Color(0xFFC0D3E5),
                ],
              ),
              border: Border(
                top: BorderSide(color: Colors.white),
                bottom: BorderSide(color: Color(0xFF8DA8C0)),
              ),
            )
          : strasseDesktop
              ? BoxDecoration(
                  color: palette?.toolbar ?? cs.surface,
                  border: Border(bottom: BorderSide(color: palette?.divider ?? cs.outlineVariant)),
                )
              : BoxDecoration(
              color: glass
                  ? (palette?.toolbar ?? cs.surface).withOpacity(0.52)
                  : fluentAcrylic
                      ? (palette?.toolbar ?? cs.surface).withOpacity(0.82)
                      : (palette?.toolbar ?? cs.surface),
              border: fluentAcrylic
                  ? Border(
                      bottom: BorderSide(
                        color: (palette?.border ?? cs.outlineVariant)
                            .withOpacity(0.38),
                      ),
                    )
                  : null,
            ),
      padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 8),
      child: Row(children: [
        for (final i in left) nav(i),
        SizedBox(width: compact ? 2 : 5),
        if (safariCompactTabs) ...[
          Flexible(
            flex: 5,
            child: SizedBox(
              height: (viewport?.toolbarHeight ?? 44) - 6,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                children: [
                  for (final item in st.tabs)
                    _TabItem(
                      key: ValueKey('safari-compact-${item.id}'),
                      tab: item,
                      width: item.pinned ? 38 : 142,
                      selected: item.id == st.activeId,
                      group: st.groupOf(item),
                      compact: true,
                    ),
                  _StripButton(
                    icon: Icons.add_rounded,
                    tooltip: 'New Tab (⌘T)',
                    onTap: () => nb.openTab(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 4,
            child: _AwesomeBar(key: barKey, compact: true),
          ),
        ] else
          Expanded(child: _AwesomeBar(key: barKey, compact: compact)),
        const SizedBox(width: 6),
        for (final e in pinned)
          Tooltip(
            message: e.name,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => openExtensionPopup(context, ref, e.id, e.name),
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: e.icon != null
                    ? Image.memory(e.icon!, width: 20, height: 20, errorBuilder: (_, __, ___) => const Icon(Icons.extension_rounded, size: 20))
                    : const Icon(Icons.extension_rounded, size: 20),
              ),
            ),
          ),
        for (final i in right) nav(i),
        IconButton(
          tooltip: tr('Personnaliser la barre d\'outils'),
          iconSize: 16,
          splashRadius: 14,
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => showPanel(context, tr('Personnaliser'), const ToolbarEditorPage(desktop: true), width: 660, height: 660),
        ),
      ]),
    );
    if (fluentAcrylic) {
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: navBar,
        ),
      );
    }
    return _safariGlassSurface(context, navBar);
  }
}

/// États actif / disponible partagés avec l'interface mobile (même registre d'actions).
class MobileLikeEnabled {
  static bool active(WidgetRef ref, String id) {
    final st = ref.watch(browserProvider);
    final s = ref.watch(settingsProvider);
    final t = st.active;
    return switch (id) {
      'sidebar' => s.showSidebar,
      'shield' => st.secretView || s.b('isolationMode', false),
      'verticalTabs' => s.b('verticalTabs', false),
      'dark' => (t?.darkMode ?? false) || s.forceDark,
      'desktop' => t?.desktopMode ?? false,
      'pin' => t?.pinned ?? false,
      'mute' => t?.muted ?? false,
      'translate' => t?.translated ?? false,
      'split' => t?.splitWith != null,
      _ => false,
    };
  }

  static bool enabled(WidgetRef ref, String id) {
    final t = ref.watch(browserProvider).active;
    final page = t != null && !t.showHome;
    const needsPage = {'find', 'desktop', 'dark', 'share', 'addBookmark', 'reader', 'tts', 'hide', 'translate', 'pdf', 'print', 'devtools', 'pip', 'videoSpeed',
        'addCollection', 'savePassword', 'fill', 'installApp', 'visualSearch'};
    return !needsPage.contains(id) || page;
  }
}

class _AwesomeBar extends ConsumerStatefulWidget {
  final bool compact;
  const _AwesomeBar({super.key, required this.compact});
  @override
  ConsumerState<_AwesomeBar> createState() => _AwesomeBarState();
}

class _AwesomeBarState extends ConsumerState<_AwesomeBar> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;
  List<Suggestion> _sugg = const [];
  Timer? _debounce;
  int _highlight = -1;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeEntry();
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void focusAndSelect() {
    _focus.requestFocus();
    _ctrl.selection = TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
  }

  String _shownUrl() {
    final t = ref.read(browserProvider).active;
    return (t == null || t.showHome) ? '' : t.url;
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      _ctrl.selection = TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
    } else {
      Future<void>.delayed(const Duration(milliseconds: 180), () {
        if (!mounted || _focus.hasFocus) return;
        _closeDropdown();
        _ctrl.text = _shownUrl();
      });
    }
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 160), () async {
      final secret = ref.read(browserProvider).secretView;
      final res = await SuggestionService.query(ref, v, includeRemote: !secret);
      if (!mounted || !_focus.hasFocus) return;
      _sugg = res;
      _highlight = -1;
      if (res.isEmpty) {
        _closeDropdown();
      } else {
        await _openDropdown();
        _entry?.markNeedsBuild();
      }
    });
  }

  Future<void> _openDropdown() async {
    if (_entry != null) return;
    final st = ref.read(browserProvider);
    final id = st.activeId;
    if (id != null && st.active != null && !st.active!.showHome) {
      await ref.read(browserProvider.notifier).captureThumbnail(id);
    }
    if (!mounted || !_focus.hasFocus) return;
    ref.read(overlayOpenProvider.notifier).state = true;
    await ref.read(engineProvider).setViewVisible(false);
    final box = context.findRenderObject() as RenderBox;
    _entry = OverlayEntry(builder: (ctx) {
      final overlayTheme = Theme.of(ctx);
      final cs = overlayTheme.colorScheme;
      final overlayDesign = overlayTheme.extension<StrasseDesignTheme>();
      final viewport = overlayDesign?.viewport;
      final palette = overlayDesign?.palette;
      return Positioned(
        width: box.size.width,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          offset: Offset(0, box.size.height + 4),
          child: Material(
            elevation: viewport?.panelElevation ?? 10,
            borderRadius: BorderRadius.circular(viewport?.menuRadius ?? 12),
            color: palette?.surfaceOverlay ?? cs.surface,
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: _sugg.length,
                itemBuilder: (_, i) {
                  final s = _sugg[i];
                  return Container(
                    color: i == _highlight ? cs.primary.withOpacity(0.12) : null,
                    child: SuggestionTile(s: s, onTap: () => _go(s.kind == SuggestionKind.search ? s.text : (s.url ?? s.text))),
                  );
                },
              ),
            ),
          ),
        ),
      );
    });
    if (mounted) Overlay.of(context).insert(_entry!);
  }

  void _removeEntry() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  void _closeDropdown() {
    if (_entry == null) return;
    _removeEntry();
    ref.read(overlayOpenProvider.notifier).state = false;
    ref.read(engineProvider).setViewVisible(true);
  }

  Future<void> _go(String input) async {
    _closeDropdown();
    _focus.unfocus();
    await ref.read(browserProvider.notifier).navigate(input);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(browserProvider);
    final tab = st.active;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final safariDesktop = design?.profile.id == 'ios';
    final retroDesktop = design?.profile.id == 'retro';
    final safariGlass = safariDesktop &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final blocked = tab?.blockedCount ?? 0;
    final home = tab == null || tab.showHome;
    final secure = !home && tab.url.startsWith('https://');
    final bookmarked = ref.watch(isBookmarkedProvider(home ? '' : tab.url)).valueOrNull ?? false;

    ref.listen<String>(browserProvider.select((s) => '${s.active?.id}|${s.active?.showHome}|${s.active?.url}'), (_, __) {
      if (!_focus.hasFocus) _ctrl.text = _shownUrl();
    });

    return CompositedTransformTarget(
      link: _link,
      child: Container(
        height: viewport?.searchFieldHeight ?? (widget.compact ? 32 : 40),
        decoration: BoxDecoration(
          color: retroDesktop
              ? const Color(0xFFEAF2FA)
              : safariGlass
                  ? (palette?.surface ?? cs.surface).withOpacity(0.70)
                  : (palette?.surfaceSunken ?? cs.surfaceContainerHighest),
          gradient: retroDesktop
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF9FCFF),
                    Color(0xFFEAF2FA),
                    Color(0xFFC9D9E8),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(
            retroDesktop ? 3 : safariDesktop ? (safariGlass ? 24 : 8) : (viewport?.searchFieldRadius ?? 21),
          ),
          border: Border.all(
            color: retroDesktop
                ? const Color(0xFF7898B4)
                : _focus.hasFocus
                    ? cs.primary
                    : (safariGlass
                        ? Colors.white.withOpacity(0.42)
                        : cs.outlineVariant.withOpacity(0.55)),
            width: _focus.hasFocus ? 1.5 : 0.8,
          ),
          boxShadow: retroDesktop
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 2,
                    offset: const Offset(0, 2),
                  ),
                ]
              : safariGlass
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(dark ? 0.16 : 0.07),
                        blurRadius: 16,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
        ),
        child: Row(children: [
          const SizedBox(width: 4),
          if (!safariDesktop)
            Tooltip(
              message: 'Protection renforcée contre le pistage',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => showShieldPopover(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(children: [
                    Icon(Icons.shield_rounded, size: 17, color: cs.primary),
                    if (blocked > 0) Padding(padding: const EdgeInsets.only(left: 4), child: Text('$blocked', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.primary))),
                  ]),
                ),
              ),
            ),
          if (safariDesktop && !home)
            Tooltip(
              message: secure ? 'Secure Connection' : 'Not Secure',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Icon(
                  secure ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 15,
                  color: secure ? cs.onSurfaceVariant : Colors.orange,
                ),
              ),
            )
          else if (!safariDesktop && !home)
            Icon(secure ? Icons.lock_rounded : Icons.lock_open_rounded, size: 15, color: secure ? cs.onSurfaceVariant : Colors.orange),
          const SizedBox(width: 6),
          Expanded(
            child: Focus(
              onKeyEvent: (node, e) {
                if (e is KeyDownEvent && _entry != null) {
                  if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
                    setState(() => _highlight = (_highlight + 1) % _sugg.length);
                    _entry?.markNeedsBuild();
                    return KeyEventResult.handled;
                  }
                  if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
                    setState(() => _highlight = (_highlight - 1) < 0 ? _sugg.length - 1 : _highlight - 1);
                    _entry?.markNeedsBuild();
                    return KeyEventResult.handled;
                  }
                  if (e.logicalKey == LogicalKeyboardKey.escape) {
                    _closeDropdown();
                    _focus.unfocus();
                    return KeyEventResult.handled;
                  }
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                style: const TextStyle(fontSize: 13.5),
                autocorrect: false,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: 'Rechercher ou saisir une adresse',
                  contentPadding: EdgeInsets.symmetric(vertical: widget.compact ? 6 : 9),
                ),
                onChanged: _onChanged,
                onSubmitted: (v) {
                  if (_highlight >= 0 && _highlight < _sugg.length) {
                    final s = _sugg[_highlight];
                    _go(s.kind == SuggestionKind.search ? s.text : (s.url ?? s.text));
                  } else {
                    _go(v);
                  }
                },
              ),
            ),
          ),
          if (!safariDesktop)
            IconButton(
              tooltip: bookmarked ? 'Modifier le marque-page' : 'Ajouter aux marque-pages (Ctrl+D)',
              iconSize: 19,
              splashRadius: 16,
              visualDensity: VisualDensity.compact,
              icon: Icon(bookmarked ? Icons.star_rounded : Icons.star_border_rounded, color: bookmarked ? Colors.amber : null),
              onPressed: home
                  ? null
                  : () async {
                      final added = await ref.read(bookmarkRepoProvider).toggle(tab.title, tab.url);
                      ref.invalidate(isBookmarkedProvider);
                      ref.invalidate(bookmarksProvider);
                      ref.invalidate(allBookmarksProvider);
                      toast(ref, added ? 'Marque-page ajouté' : 'Marque-page supprimé');
                    },
            ),
        ]),
      ),
    );
  }
}

// ======================================================================= barre de favoris
class _BookmarksBar extends ConsumerWidget {
  const _BookmarksBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(bookmarksProvider(null));
    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final glass = design?.profile.id == 'ios' &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final bookmarksBar = Container(
      height: ((viewport?.listRowHeight ?? 42) * 0.76).clamp(26.0, 40.0),
      color: glass
          ? (palette?.toolbarSecondary ?? theme.colorScheme.surface)
              .withOpacity(0.48)
          : (palette?.toolbarSecondary ?? theme.colorScheme.surface),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: items.when(
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
        data: (list) => list.isEmpty
            ? const Align(alignment: Alignment.centerLeft, child: Text('Les marque-pages ajoutés apparaîtront ici.', style: TextStyle(fontSize: 12)))
            : ListView(scrollDirection: Axis.horizontal, children: [
                for (final b in list)
                  Builder(builder: (ctx) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        if (b.isFolder) {
                          final pos = (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero);
                          showBookmarkFolderPopover(context, ref, b, pos);
                        } else {
                          ref.read(browserProvider.notifier).navigate(b.url);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(children: [
                          b.isFolder ? const Icon(Icons.folder_rounded, size: 16, color: Colors.amber) : FaviconView(url: b.url, size: 15),
                          const SizedBox(width: 6),
                          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                        ]),
                      ),
                    );
                  }),
              ]),
      ),
    );
    return _safariGlassSurface(context, bookmarksBar);
  }
}


Widget _safariGlassSurface(BuildContext context, Widget child) {
  final design = Theme.of(context).extension<StrasseDesignTheme>();
  final viewport = design?.viewport;
  final isSafariGlass = design?.profile.id == 'ios' &&
      viewport?.surfaceTreatment == SurfaceTreatment.liquid;
  if (!isSafariGlass || viewport == null || viewport.blurSigma <= 0) {
    return child;
  }
  return ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(
        sigmaX: viewport.blurSigma,
        sigmaY: viewport.blurSigma,
      ),
      child: child,
    ),
  );
}

// ======================================================================= panneau latéral
class _SidebarRail extends ConsumerWidget {
  final String? current;
  final void Function(String) onSelect;
  const _SidebarRail({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final profileId = theme.extension<StrasseDesignTheme>()?.profile.id ?? 'strasse';
    Widget btn(String id, IconData icon, String tip) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: IconButton(
            tooltip: tip,
            icon: Icon(BrowserProfileIcons.action(profileId, id, fallback: icon), size: 20),
            style: IconButton.styleFrom(backgroundColor: current == id ? cs.primary.withOpacity(0.18) : null),
            onPressed: () => onSelect(id),
          ),
        );
    return Container(
      width: 46,
      color: Theme.of(context).colorScheme.surface,
      child: Column(children: [
        const SizedBox(height: 6),
        btn('tabs', Icons.tab_rounded, 'Onglets'),
        btn('history', Icons.history_rounded, 'Historique (Ctrl+H)'),
        btn('bookmarks', Icons.star_outline_rounded, 'Marque-pages (Ctrl+B)'),
        btn('collections', Icons.collections_bookmark_outlined, 'Collections'),
        btn('notes', Icons.sticky_note_2_outlined, 'Notes rapides'),
        const Spacer(),
        IconButton(
          tooltip: 'Paramètres',
          icon: const Icon(Icons.settings_outlined, size: 20),
          onPressed: () => ref.read(browserProvider.notifier).loadUrl('strasse://settings'),
        ),
        const SizedBox(height: 6),
      ]),
    );
  }
}

class _SidebarPanel extends ConsumerWidget {
  final String panel;
  final VoidCallback onClose;
  const _SidebarPanel({required this.panel, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nb = ref.read(browserProvider.notifier);
    final st = ref.watch(browserProvider);
    final title = switch (panel) { 'history' => 'Historique', 'bookmarks' => 'Marque-pages', 'notes' => 'Notes rapides', 'collections' => 'Collections', _ => 'Onglets' };
    Widget body;
    switch (panel) {
      case 'history':
        body = HistoryPanel(onOpen: nb.navigate);
      case 'bookmarks':
        body = BookmarksPanel(onOpen: nb.navigate);
      case 'notes':
        body = const NotesPanel();
      case 'collections':
        body = CollectionsPanel(onOpen: nb.navigate);
      default:
        body = ListView(children: [
          for (final t in st.tabs)
            ListTile(
              dense: true,
              selected: t.id == st.activeId,
              leading: t.showHome ? const Icon(Icons.home_outlined, size: 20) : FaviconView(url: t.url, size: 20),
              title: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: IconButton(icon: const Icon(Icons.close_rounded, size: 16), onPressed: () => nb.closeTab(t.id)),
              onTap: () => nb.selectTab(t.id),
            ),
        ]);
    }
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 6, 0),
          child: Row(children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: onClose),
          ]),
        ),
        Expanded(child: body),
      ]),
    );
  }
}
