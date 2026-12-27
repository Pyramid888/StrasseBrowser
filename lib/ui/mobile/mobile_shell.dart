import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart' hide Text;
import '../../core/internal_routes.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strasse_design_system/strasse_design_system.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme.dart';
import '../shared/profile_icons.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../engine/browser_engine_controller.dart';
import '../../state/browser_notifier.dart';
import '../../state/providers.dart';
import '../shared/actions.dart';
import '../shared/common.dart';
import '../shared/feature_panels.dart';
import '../shared/home_view.dart';
import '../shared/internal_page.dart';
import '../shared/banners.dart';
import 'mobile_actions.dart';
import '../../services/i18n.dart';

/// Interface mobile : barre d'adresse et barre d'outils en bas (ergonomie à une main).
class MobileShell extends ConsumerStatefulWidget {
  const MobileShell({super.key});
  @override
  ConsumerState<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<MobileShell> {
  bool _editing = false;
  bool _barsVisible = true;
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  List<Suggestion> _suggestions = const [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEdit() {
    final t = ref.read(browserProvider).active;
    setState(() {
      _editing = true;
      _suggestions = const [];
      _ctrl.text = (t == null || t.showHome) ? '' : t.url;
      _ctrl.selection = TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _stopEdit() {
    _focus.unfocus();
    setState(() => _editing = false);
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () async {
      final secret = ref.read(browserProvider).secretView;
      final res = await SuggestionService.query(ref, v, includeRemote: !secret);
      if (mounted && _editing) setState(() => _suggestions = res);
    });
  }

  Future<void> _submit(String v) async {
    _stopEdit();
    await ref.read(browserProvider.notifier).navigate(v);
  }

  Future<bool> _onBack() async {
    if (_editing) {
      _stopEdit();
      return true;
    }
    if (ref.read(findProvider).open) {
      await ref.read(browserProvider.notifier).closeFind();
      return true;
    }
    final nb = ref.read(browserProvider.notifier);
    if (nb.canGoBack) {
      await nb.goBack();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(browserProvider);
    final tab = st.active;
    final secret = st.secretView;
    final addressBarAtBottom = ref.watch(settingsProvider).b('mobileAddressBarBottom', true);
    final find = ref.watch(findProvider);
    final fullscreen = ref.watch(fullscreenProvider);
    final appMode = tab?.appMode ?? false;
    final settingsPage = tab != null &&
        strasseInternalPage(tab.url) == 'settings';

    ref.listen<ContextMenuRequested?>(contextMenuProvider, (prev, next) {
      if (next != null) {
        ref.read(contextMenuProvider.notifier).state = null;
        _showContextMenu(next);
      }
    });

    final theme = secret ? mobileTheme(Brightness.dark, secret: true) : Theme.of(context);
    return Theme(
      data: theme,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final handled = await _onBack();
          if (!handled) await SystemNavigator.pop();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              if (appMode && !fullscreen) _appBar(tab!),
              if (!fullscreen &&
                  !appMode &&
                  !addressBarAtBottom &&
                  (tab == null || !tab.showHome || _editing))
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: _addressBar(tab, secret, theme),
                ),
              Expanded(
                child: NotificationListener<UserScrollNotification>(
                  onNotification: (notification) {
                    if (_editing) return false;
                    if (notification.direction == ScrollDirection.reverse && _barsVisible) {
                      setState(() => _barsVisible = false);
                    } else if (notification.direction == ScrollDirection.forward && !_barsVisible) {
                      setState(() => _barsVisible = true);
                    }
                    return false;
                  },
                  child: Stack(children: [
                    Positioned.fill(child: _content(tab, st)),
                    if (_editing) Positioned.fill(child: _suggestionLayer(theme)),
                  ]),
                ),
              ),
              if (!fullscreen && !_editing)
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: _barsVisible ? const PageBannerView() : const SizedBox.shrink(),
                ),
              if (!fullscreen && !settingsPage && find.open && !_editing) const FindBar(),
              if (!fullscreen &&
                  !appMode &&
                  addressBarAtBottom &&
                  (tab == null || !tab.showHome || _editing))
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: _barsVisible ? _addressBar(tab, secret, theme) : const SizedBox.shrink(),
                ),
              if (!fullscreen && !settingsPage && !appMode && !_editing)
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: _barsVisible ? _bottomToolbar(secret, theme) : const SizedBox.shrink(),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _mobileTabStrip() {
    final st = ref.watch(browserProvider);
    final tabs = st.visibleTabs;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final nb = ref.read(browserProvider.notifier);
    final tabHeight = ((viewport?.toolbarHeight ?? 58) * 0.72).clamp(38.0, 52.0);
    final tabRadius = viewport?.collectionRadius ??
        design?.profile.geometry.radiusSmall ??
        8;
    return Container(
      height: tabHeight,
      decoration: BoxDecoration(
        color: palette?.toolbarSecondary ?? theme.colorScheme.surfaceContainerLow,
        border: Border(bottom: BorderSide(
          color: palette?.divider ?? theme.colorScheme.outlineVariant,
        )),
      ),
      child: Row(children: [
        Expanded(
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(8, 4, 2, 4),
            children: [
              for (final t in tabs)
                Container(
                  constraints: const BoxConstraints(maxWidth: 148, minWidth: 92),
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    color: t.id == st.activeId ? (palette?.surface ?? theme.colorScheme.surface) : Colors.transparent,
                    borderRadius: BorderRadius.circular(tabRadius),
                    border: Border.all(
                      color: t.id == st.activeId
                          ? (palette?.border ?? theme.colorScheme.outlineVariant)
                          : Colors.transparent,
                      width: design?.profile.geometry.borderHairline ?? 0.6,
                    ),
                  ),
                  child: Row(children: [
                    const SizedBox(width: 8),
                    if (t.showHome) const Icon(Icons.home_outlined, size: 14) else FaviconView(url: t.url, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => nb.selectTab(t.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: design?.profile.typography.labelSize ?? 11.5, color: palette?.text ?? theme.colorScheme.onSurface)),
                        ),
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => nb.closeTab(t.id),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        child: Icon(Icons.close_rounded, size: 13),
                      ),
                    ),
                  ]),
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Nouvel onglet',
          visualDensity: VisualDensity.compact,
          iconSize: 19,
          onPressed: () => nb.openTab(secret: st.secretView),
          icon: const Icon(Icons.add_rounded),
        ),
        const SizedBox(width: 3),
      ]),
    );
  }

  Widget _pane(TabState tab) {
    if (tab.showHome) return HomeView(desktop: false, onSearch: _startEdit, key: ValueKey('home-${tab.id}-${tab.isSecret}'));
    if (isStrasseInternalUrl(tab.url)) {
      return StrasseInternalPage(
        page: strasseInternalPage(tab.url)!,
        desktop: false,
        onSearch: _startEdit,
        key: ValueKey('strasse-page-${tab.id}-${tab.url}'),
      );
    }
    if (tab.sleeping) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.bedtime_rounded, size: 48),
          const SizedBox(height: 8),
          const Text('Onglet en veille'),
          TextButton(onPressed: () => ref.read(browserProvider.notifier).selectTab(tab.id), child: const Text('Réactiver')),
        ]),
      );
    }
    return KeyedSubtree(key: ValueKey('view-${tab.id}'), child: ref.read(engineProvider).buildView(tab.id));
  }

  Widget _content(TabState? tab, BrowserState st) {
    if (tab == null) return const HomeView(desktop: false);
    final partner = st.splitPartner;
    if (partner == null) return _pane(tab);
    final ordered = st.tabs.indexOf(tab) < st.tabs.indexOf(partner) ? [tab, partner] : [partner, tab];
    final cs = Theme.of(context).colorScheme;
    final horizontal = MediaQuery.of(context).size.width > 700;
    final panes = [
      for (final t in ordered)
        Expanded(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) {
              if (t.id != st.activeId) ref.read(browserProvider.notifier).selectTab(t.id);
            },
            child: Container(
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(border: Border.all(color: t.id == st.activeId ? cs.primary : Colors.transparent, width: 2)),
              child: ClipRect(child: _pane(t)),
            ),
          ),
        ),
    ];
    return horizontal ? Row(children: panes) : Column(children: panes);
  }

  Widget _appBar(TabState tab) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest,
      child: SizedBox(
        height: 44,
        child: Row(children: [
          IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => ref.read(browserProvider.notifier).closeTab(tab.id)),
          FaviconView(url: tab.url, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(tab.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: ref.read(browserProvider.notifier).reloadOrStop),
          IconButton(icon: const Icon(Icons.more_vert_rounded), onPressed: () => MobileActions.run(context, ref, 'menu')),
        ]),
      ),
    );
  }

  Widget _suggestionLayer(ThemeData theme) {
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: ListView(
        reverse: false,
        padding: const EdgeInsets.only(top: 8),
        children: [
          if (_suggestions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_ctrl.text.isEmpty ? 'Saisissez une adresse ou une recherche' : 'Recherche…', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            ),
          for (final s in _suggestions)
            SuggestionTile(
              s: s,
              onTap: () => _submit(s.kind == SuggestionKind.search ? s.text : s.url ?? s.text),
              onFill: () {
                _ctrl.text = s.text;
                _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
                _onChanged(s.text);
              },
            ),
        ],
      ),
    );
  }

  Widget _addressBar(TabState? tab, bool secret, ThemeData theme) {
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final profileId = design?.profile.id ?? 'strasse';
    final isSamsung = profileId == 'oneui';
    final isChrome = profileId == 'material';
    final isEdge = profileId == 'fluent';
    final isSafari = profileId == 'ios';
    final isRetro = profileId == 'retro';
    final safariGlass = isSafari &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final fill = secret
        ? StrasseColors.secretSurface
        : isSamsung
            ? (palette?.surface ?? cs.surface)
            : (palette?.surfaceSunken ?? cs.surfaceContainerHighest);
    final addressRadius = isRetro
        ? 4.0
        : isSafari
            ? (safariGlass ? 22.0 : 9.0)
            : viewport?.searchFieldRadius ?? 26;
    final addressHeight = viewport?.searchFieldHeight ?? 48;
    final blocked = tab?.blockedCount ?? 0;
    final bookmarked = ref.watch(isBookmarkedProvider(tab == null || tab.showHome ? '' : tab.url)).valueOrNull ?? false;
    final nb = ref.read(browserProvider.notifier);
    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (tab != null && tab.isLoading && !tab.showHome)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ClipRRect(borderRadius: BorderRadius.circular(2), child: LinearProgressIndicator(value: tab.progress > 0 && tab.progress < 1 ? tab.progress : null, minHeight: 2.5)),
          ),
        Container(
          height: addressHeight,
          decoration: BoxDecoration(
            color: fill,
            gradient: isRetro
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(0.92),
                      const Color(0xFFEAF2FA),
                      const Color(0xFFB7CDE2),
                    ],
                  )
                : isSamsung
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          fill,
                          fill.withOpacity(dark ? 0.88 : 0.96),
                        ],
                      )
                    : null,
            borderRadius: BorderRadius.circular(addressRadius),
            border: Border.all(
              color: isRetro
                  ? const Color(0xFF7396B4)
                  : safariGlass
                      ? Colors.white.withOpacity(0.45)
                      : palette?.border ??
                          cs.outlineVariant.withOpacity(0.65),
              width: isRetro ? 1 : (design?.profile.geometry.borderHairline ?? 0.6),
            ),
            boxShadow: isRetro
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.18),
                      blurRadius: 3,
                      offset: const Offset(0, 2),
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.75),
                      blurRadius: 0,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : (isEdge || safariGlass)
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(dark ? 0.17 : 0.06),
                          blurRadius: 14,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : viewport?.surfaceTreatment == SurfaceTreatment.solid
                        ? const []
                        : [
                            BoxShadow(
                              color: Colors.black.withOpacity(dark ? 0.15 : 0.055),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
          ),
          child: Row(children: [
            const SizedBox(width: 4),
            if (!_editing && isSamsung)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: bookmarked ? 'Remove bookmark' : 'Add bookmark',
                onPressed: tab == null || tab.showHome
                    ? null
                    : () => MobileActions.run(context, ref, 'addBookmark'),
                icon: Icon(
                  bookmarked ? Icons.star_rounded : Icons.star_border_rounded,
                  color: bookmarked ? const Color(0xFF3977D5) : cs.onSurfaceVariant,
                  size: 21,
                ),
              )
            else if (!_editing)
              Builder(builder: (context) {
                final state = ref.watch(browserProvider);
                final isolationEnabled = state.secretView || ref.watch(settingsProvider).b('isolationMode', false);
                final isHttp = tab != null && !tab.showHome && tab.url.startsWith('http://');
                final securityIcon = isSafari
                    ? (tab != null && !tab.showHome && tab.url.startsWith('https://')
                        ? Icons.lock_rounded
                        : Icons.lock_open_rounded)
                    : isChrome || isEdge
                        ? (tab != null && !tab.showHome && tab.url.startsWith('https://')
                            ? Icons.tune_rounded
                            : Icons.info_outline_rounded)
                        : isRetro
                            ? Icons.compass_calibration_rounded
                            : isolationEnabled
                                ? Icons.security_rounded
                                : isHttp
                                    ? Icons.gpp_bad_rounded
                                    : Icons.shield_outlined;
                return GestureDetector(
                  onLongPress: () => MobileActions.run(context, ref, 'shield'),
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: state.secretView
                        ? 'Mode Isolement obligatoire dans StrasseVault'
                        : isolationEnabled
                            ? 'Désactiver le Mode Isolement'
                            : 'Activer le Mode Isolement',
                    onPressed: () {
                      if (isSafari || isChrome || isEdge || isRetro) {
                        MobileActions.run(context, ref, 'shield');
                        return;
                      }
                      if (state.secretView) {
                        toast(ref, 'Le Mode Isolement reste actif dans StrasseVault.');
                        return;
                      }
                      ref.read(settingsProvider.notifier).put('isolationMode', !isolationEnabled);
                      toast(ref, isolationEnabled ? 'Mode Isolement désactivé' : 'Mode Isolement activé');
                    },
                    icon: Badge(
                      isLabelVisible: blocked > 0 && !isSafari && !isChrome && !isEdge && !isRetro,
                      label: Text('$blocked'),
                      backgroundColor: cs.primary,
                      child: Icon(
                        securityIcon,
                        size: 20,
                        color: isHttp && !isolationEnabled ? Colors.orange : (isolationEnabled ? cs.primary : cs.onSurfaceVariant),
                      ),
                    ),
                  ),
                );
              })
            else
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Icon(Icons.search_rounded, size: 20)),
            Expanded(
              child: _editing
                  ? TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      autocorrect: false,
                      enableSuggestions: !secret,
                      decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: "Rechercher ou saisir l'adresse"),
                      onChanged: _onChanged,
                      onSubmitted: _submit,
                    )
                  : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _startEdit,
                      child: Row(children: [
                        if (tab != null && !tab.showHome) Padding(padding: const EdgeInsets.only(right: 4), child: TabBadges(tab: tab, size: 15)),
                        Expanded(
                          child: Text(
                            tab == null || tab.showHome ? tr("Rechercher ou saisir l'adresse") : displayUrl(tab.url),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15.5, color: tab == null || tab.showHome ? cs.onSurfaceVariant : cs.onSurface),
                          ),
                        ),
                      ]),
                    ),
            ),
            if (_editing)
              IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.close_rounded, size: 20), onPressed: () => _ctrl.clear())
            else if (isSafari) ...[
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Page settings',
                icon: const Icon(Icons.text_fields_rounded, size: 21),
                onPressed: () => MobileActions.run(context, ref, 'menu'),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  tab != null && tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded,
                  size: 21,
                ),
                onPressed: tab == null || tab.showHome ? null : nb.reloadOrStop,
              ),
            ] else if (isSamsung) ...[
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Refresh',
                icon: Icon(
                  tab != null && tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded,
                  size: 21,
                ),
                onPressed: tab == null || tab.showHome ? null : nb.reloadOrStop,
              ),
            ] else if (isRetro) ...[
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Reader',
                icon: const Icon(Icons.chrome_reader_mode_outlined, size: 20),
                onPressed: tab == null || tab.showHome
                    ? null
                    : () => MobileActions.run(context, ref, 'reader'),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Reload',
                icon: const Icon(Icons.refresh_rounded, size: 21),
                onPressed: tab == null || tab.showHome ? null : nb.reloadOrStop,
              ),
            ] else ...[
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.qr_code_scanner_rounded, size: 21, color: cs.onSurfaceVariant),
                onPressed: () => MobileActions.run(context, ref, 'qr'),
              ),
              if (!isChrome)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(bookmarked ? Icons.star_rounded : Icons.star_border_rounded, size: 22, color: bookmarked ? Colors.amber : cs.onSurfaceVariant),
                  onPressed: tab == null || tab.showHome ? null : () => MobileActions.run(context, ref, 'addBookmark'),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(tab != null && tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded, size: 22, color: cs.onSurfaceVariant),
                onPressed: tab == null || tab.showHome ? null : nb.reloadOrStop,
              ),
            ],
            const SizedBox(width: 4),
          ]),
        ),
      ]),
    );
  }

  Widget _bottomToolbar(bool secret, ThemeData theme) {
    final settings = ref.watch(settingsProvider);
    final state = ref.watch(browserProvider);
    final design = theme.extension<StrasseDesignTheme>();
    final profileId = design?.profile.id ?? 'strasse';
    final isSafari = profileId == 'ios';
    final isRetro = profileId == 'retro';
    const defaultToolbarButtons = [
      'back',
      'forward',
      'home',
      'bookmarks',
      'tabs',
      'menu',
    ];
    final isDefaultToolbar =
        settings.toolbarButtons.join('|') == defaultToolbarButtons.join('|');
    final profileButtons = (isSafari || isRetro) && isDefaultToolbar
        ? const ['back', 'forward', 'share', 'bookmarks', 'tabs']
        : settings.toolbarButtons;
    final ids = profileButtons.where(kActions.containsKey).toList();
    final cs = theme.colorScheme;
    final viewport = design?.viewport;
    final palette = design?.palette;
    final geometry = design?.profile.geometry;
    final nb = ref.read(browserProvider.notifier);
    final tabs = state.visibleTabs;
    final updateAvailable = ref.watch(appUpdateProvider).valueOrNull?.updateAvailable == true;

    final dark = theme.brightness == Brightness.dark;
    final isSamsung = profileId == 'oneui';
    final isChrome = profileId == 'material';
    final isEdge = profileId == 'fluent';
    final isStrasse = profileId == 'strasse';
    final safariGlass = isSafari &&
        viewport?.surfaceTreatment == SurfaceTreatment.liquid;
    final toolbarHeight = viewport?.toolbarHeight ?? 60;
    final toolbarRadius = isRetro
        ? 4.0
        : isChrome
            ? 0.0
            : isSamsung
                ? 22.0
                : isEdge
                    ? 15.0
                    : isSafari
                        ? (safariGlass ? 22.0 : 10.0)
                        : viewport?.panelRadius ?? 16;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (tabs.length < 2 || velocity.abs() < 180) return;
        final current = tabs.indexWhere((tab) => tab.id == state.activeId);
        if (current < 0) return;
        final step = velocity < 0 ? 1 : -1;
        final next = (current + step + tabs.length) % tabs.length;
        nb.selectTab(tabs[next].id);
      },
      child: SizedBox(
        height: toolbarHeight + safeBottom,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isChrome ? 0 : 12,
            isChrome ? 0 : 4,
            isChrome ? 0 : 12,
            safeBottom,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(toolbarRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: isEdge ? 18 : safariGlass ? 20 : 0,
                sigmaY: isEdge ? 18 : safariGlass ? 20 : 0,
              ),
              child: Container(
                width: double.infinity,
                height: toolbarHeight - 4,
                decoration: BoxDecoration(
                  color: (palette?.toolbar ?? cs.surface).withOpacity(
                    isEdge ? 0.88 : safariGlass ? 0.74 : 1,
                  ),
                  gradient: isRetro
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFF9FCFF),
                            Color(0xFFB9CDE2),
                            Color(0xFF789BB9),
                          ],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(toolbarRadius),
                  border: Border.all(
                    color: isRetro
                        ? const Color(0xFF6D8EAC)
                        : (palette?.border ?? cs.outlineVariant)
                            .withOpacity(isSamsung || isChrome ? 0.55 : 0.75),
                  ),
                  boxShadow: isChrome || isStrasse || (isSafari && !safariGlass)
                      ? const []
                      : [
                          BoxShadow(
                            color: Colors.black.withOpacity(dark ? 0.24 : 0.10),
                            blurRadius: isRetro ? 5 : safariGlass ? 10 : 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              for (final id in ids)
                Expanded(
                  child: GestureDetector(
                    onLongPress: id == 'menu'
                        ? () => MobileActions.run(context, ref, 'settings')
                        : id == 'tabs'
                            ? () => nb.openTab(secret: state.secretView)
                            : null,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      splashRadius: 20,
                      onPressed: MobileActions.isEnabled(ref, id) ? () => MobileActions.run(context, ref, id) : null,
                      icon: id == 'tabs' && (isSafari || isRetro)
                          ? SizedBox(
                              width: 27,
                              height: 27,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 3,
                                    top: 2,
                                    child: Container(
                                      width: 16,
                                      height: 19,
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: secret
                                              ? StrasseColors.secretAccent
                                              : cs.onSurface,
                                          width: 1.6,
                                        ),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 3,
                                    bottom: 2,
                                    child: Container(
                                      width: 16,
                                      height: 19,
                                      decoration: BoxDecoration(
                                        color: palette?.toolbar ?? cs.surface,
                                        border: Border.all(
                                          color: secret
                                              ? StrasseColors.secretAccent
                                              : cs.onSurface,
                                          width: 1.6,
                                        ),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : id == 'tabs'
                              ? Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: secret
                                          ? StrasseColors.secretAccent
                                          : cs.onSurface,
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      geometry?.radiusSmall ?? 8,
                                    ),
                                  ),
                                  child: Text(
                                    '${state.visibleTabs.length}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: secret
                                          ? StrasseColors.secretAccent
                                          : cs.onSurface,
                                    ),
                                  ),
                                )
                              : (id == 'menu' && updateAvailable
                              ? Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      BrowserProfileIcons.action(profileId, id, fallback: kActions[id]!.icon),
                                      size: viewport?.toolbarIconSize ?? 25,
                                      color: MobileActions.isActive(ref, id) ? cs.primary : null,
                                    ),
                                    Positioned(
                                      top: -1,
                                      right: -2,
                                      child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE24B4B),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: cs.surface,
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Icon(
                                  BrowserProfileIcons.action(profileId, id, fallback: kActions[id]!.icon),
                                  size: id == 'back' || id == 'forward'
                                      ? (viewport?.toolbarIconSize ?? 22)
                                      : (viewport?.toolbarIconSize ?? 25),
                                  color: MobileActions.isActive(ref, id) ? cs.primary : null,
                                )),
                    ),
                  ),
                ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showContextMenu(ContextMenuRequested e) {
    final nb = ref.read(browserProvider.notifier);
    final secret = ref.read(browserProvider).secretView;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (e.linkUrl != null) ...[
            ListTile(
              leading: const Icon(Icons.open_in_new_rounded),
              title: const Text('Ouvrir dans un nouvel onglet'),
              onTap: () {
                Navigator.pop(ctx);
                nb.openTab(url: e.linkUrl, secret: secret);
              },
            ),
            if (!secret)
              ListTile(
                leading: const Icon(Icons.visibility_off_outlined),
                title: const Text('Ouvrir en Mode Secret'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await authenticateForSecret(context, ref);
                  if (ok) {
                    await nb.openTab(url: e.linkUrl, secret: true);
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text("Copier l'adresse du lien"),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: e.linkUrl!));
                toast(ref, 'Lien copié');
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Partager le lien'),
              onTap: () {
                Navigator.pop(ctx);
                Share.share(e.linkUrl!);
              },
            ),
          ],
          if (e.imageUrl != null) ...[
            ListTile(
              leading: const Icon(Icons.image_search_rounded),
              title: const Text('Rechercher cette image'),
              onTap: () {
                Navigator.pop(ctx);
                final eng = ref.read(settingsProvider).str('visualEngine', 'tineye');
                nb.openTab(url: visualSearchUrl(eng, e.imageUrl!), secret: secret);
              },
            ),
            ListTile(
              leading: const Icon(Icons.collections_bookmark_outlined),
              title: const Text('Ajouter à une collection'),
              onTap: () {
                Navigator.pop(ctx);
                addToCollectionFlow(context, ref, 'image', '', e.imageUrl!);
              },
            ),
          ],
          if (e.imageUrl != null)
            ListTile(
              leading: const Icon(Icons.download_rounded),
              title: const Text("Enregistrer l'image"),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(downloadsProvider.notifier).enqueue(e.imageUrl!);
                toast(ref, 'Téléchargement démarré');
              },
            ),
        ]),
      ),
    );
  }
}
