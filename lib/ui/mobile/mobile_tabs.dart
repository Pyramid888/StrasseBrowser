import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strasse_design_system/strasse_design_system.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../services/i18n.dart';
import '../../state/browser_notifier.dart';
import '../../state/providers.dart';
import '../shared/actions.dart';
import '../shared/profile_icons.dart';
import '../shared/banners.dart';
import '../shared/common.dart';
import 'mobile_actions.dart';

/// Gestionnaire d'onglets visuel : cartes (miniature, favicon, titre), groupes colorés repliables,
/// onglets épinglés, mode liste réorganisable, bascule Standard / Secret.
class TabsManagerPage extends ConsumerStatefulWidget {
  const TabsManagerPage({super.key});
  @override
  ConsumerState<TabsManagerPage> createState() => _TabsManagerPageState();
}

class _TabsManagerPageState extends ConsumerState<TabsManagerPage> {
  late bool _secret = ref.read(browserProvider).secretView;


  Future<void> _switch(bool secret) async {
    if (secret == _secret) return;
    if (secret) {
      if (!ref.read(settingsProvider).secretIntroSeen) {
        await enterSecretMode(context, ref);
        if (!mounted) return;
        setState(() => _secret = ref.read(browserProvider).secretView);
        return;
      }
      final ok = await authenticateForSecret(context, ref);
      if (!ok) return;
    }
    setState(() => _secret = secret);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(browserProvider);
    final nb = ref.read(browserProvider.notifier);
    final tabs = st.tabs.where((t) => t.isSecret == _secret).toList();
    final theme = _secret ? mobileTheme(Brightness.dark, secret: true) : Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final profile = design?.profile;
    final currentSettings = ref.watch(settingsProvider);
    final defaultViewMode = switch (viewport?.collectionPresentation) {
      CollectionPresentation.verticalList => 1,
      CollectionPresentation.layeredStack => 2,
      _ => 0,
    };
    final viewMode = currentSettings.i('tabsViewMode', defaultViewMode).clamp(0, 2);
    final cs = theme.colorScheme;
    final spacing = profile?.spacing;
    final cardRadius = viewport?.collectionRadius ?? profile?.geometry.radiusLarge ?? 18;
    final collectionGap = viewport?.collectionGap ?? spacing?.lg ?? 14;

    Future<void> open(TabState t) async {
      await nb.selectTab(t.id);
      if (context.mounted) Navigator.pop(context);
    }

    Widget card(TabState t) => _TabCard(tab: t, selected: t.id == st.activeId, onTap: () => open(t), onClose: () => nb.closeTab(t.id), onLong: () => showTabMenu(context, ref, t));

    final slivers = <Widget>[];
    SliverGridDelegate grid() => SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: collectionGap,
          crossAxisSpacing: collectionGap,
          childAspectRatio: viewport?.collectionPresentation == CollectionPresentation.cards
              ? 0.72
              : 0.78,
        );
    void addGrid(List<TabState> l) {
      if (l.isEmpty) return;
      slivers.add(SliverPadding(
        padding: EdgeInsets.fromLTRB(spacing?.lg ?? 14, spacing?.sm ?? 6, spacing?.lg ?? 14, spacing?.sm ?? 6),
        sliver: SliverGrid(gridDelegate: grid(), delegate: SliverChildBuilderDelegate((_, i) => card(l[i]), childCount: l.length)),
      ));
    }

    if (viewMode == 0) {
      addGrid(tabs.where((t) => t.pinned).toList());
      for (final g in st.groups) {
        final members = tabs.where((t) => t.groupId == g.id && !t.pinned).toList();
        if (members.isEmpty) continue;
        slivers.add(SliverToBoxAdapter(
          child: InkWell(
            onTap: () => nb.updateGroup(g.id, collapsed: !g.collapsed),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(children: [
                Container(width: 12, height: 12, decoration: BoxDecoration(color: Color(g.color), shape: BoxShape.circle)),
                const SizedBox(width: 10),
                Expanded(child: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                Text('${members.length}'),
                Icon(g.collapsed ? Icons.expand_more_rounded : Icons.expand_less_rounded),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'ren') {
                      final n = await promptText(context, 'Nom du groupe', initial: g.name);
                      if (n != null && n.trim().isNotEmpty) nb.updateGroup(g.id, name: n.trim());
                    } else if (v == 'col') {
                      nb.updateGroup(g.id, color: kGroupColors[(kGroupColors.indexOf(g.color) + 1) % kGroupColors.length]);
                    } else if (v == 'ung') {
                      nb.ungroup(g.id);
                    } else {
                      nb.closeGroup(g.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'ren', child: Text('Renommer')),
                    PopupMenuItem(value: 'col', child: Text('Changer la couleur')),
                    PopupMenuItem(value: 'ung', child: Text('Dissocier')),
                    PopupMenuItem(value: 'cls', child: Text('Fermer le groupe')),
                  ],
                ),
              ]),
            ),
          ),
        ));
        if (!g.collapsed) addGrid(members);
      }
      addGrid(tabs.where((t) => !t.pinned && t.groupId == null).toList());
      slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 110)));
    }

    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Onglets'),
          actions: [
            IconButton(tooltip: 'Vue grille', color: viewMode == 0 ? cs.primary : null, icon: const Icon(Icons.grid_view_rounded), onPressed: () => ref.read(settingsProvider.notifier).put('tabsViewMode', 0)),
            IconButton(tooltip: 'Vue liste', color: viewMode == 1 ? cs.primary : null, icon: const Icon(Icons.view_list_rounded), onPressed: () => ref.read(settingsProvider.notifier).put('tabsViewMode', 1)),
            IconButton(tooltip: 'Vue pile', color: viewMode == 2 ? cs.primary : null, icon: const Icon(Icons.stacked_bar_chart_rounded), onPressed: () => ref.read(settingsProvider.notifier).put('tabsViewMode', 2)),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'closeAll') {
                  await nb.closeAll(secret: _secret);
                  if (mounted) Navigator.pop(context);
                } else if (v == 'reopen') {
                  await nb.reopenClosedTab();
                  if (mounted) Navigator.pop(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'reopen', child: Text('Rouvrir l\'onglet fermé')),
                PopupMenuItem(value: 'closeAll', child: Text('Fermer tous les onglets')),
              ],
            ),
          ],
        ),
        body: tabs.isEmpty
            ? Center(child: Text(_secret ? 'Aucun onglet secret' : 'Aucun onglet'))
            : (viewMode == 1
                ? ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 110),
                    itemCount: tabs.length,
                    onReorder: (a, b) {
                      if (b > a) b--;
                      final target = tabs[b];
                      nb.moveTab(tabs[a].id, st.tabs.indexWhere((x) => x.id == target.id));
                    },
                    itemBuilder: (_, i) {
                      final t = tabs[i];
                      final g = st.groupOf(t);
                      return ListTile(
                        key: ValueKey(t.id),
                        selected: t.id == st.activeId,
                        leading: t.showHome ? const Icon(Icons.home_outlined) : FaviconView(url: t.url, size: 24),
                        title: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Row(children: [
                          if (g != null) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.circle, size: 10, color: Color(g.color))),
                          Flexible(child: Text(t.showHome ? '' : displayHost(t.url), maxLines: 1, overflow: TextOverflow.ellipsis)),
                          const SizedBox(width: 6),
                          TabBadges(tab: t, size: 13),
                        ]),
                        onTap: () => open(t),
                        onLongPress: () => showTabMenu(context, ref, t),
                        trailing: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => nb.closeTab(t.id)),
                      );
                    },
                  )
                : (viewMode == 2
                    ? ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 110),
                        itemCount: tabs.length,
                        itemBuilder: (_, i) {
                          final depth = (tabs.length - i - 1).clamp(0, 6);
                          final item = tabs[i];
                          return Padding(
                            key: ValueKey('stack-${item.id}'),
                            padding: EdgeInsets.fromLTRB(depth * 2.0, 0, depth * 2.0, 9),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.001)
                                ..rotateX(depth * 0.004),
                              child: SizedBox(
                                height: 154,
                                child: _TabCard(
                                  tab: item,
                                  selected: item.id == st.activeId,
                                  onTap: () => open(item),
                                  onClose: () => nb.closeTab(item.id),
                                  onLong: () => showTabMenu(context, ref, item),
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    : CustomScrollView(slivers: slivers))),

        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: EdgeInsets.all(spacing?.xxs ?? 4),
            decoration: BoxDecoration(
              color: palette?.surfaceOverlay ?? cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(viewport?.panelRadius ?? 30),
              border: Border.all(color: palette?.border ?? cs.outlineVariant),
              boxShadow: viewport?.surfaceTreatment == SurfaceTreatment.solid
                  ? const []
                  : const [BoxShadow(color: Color(0x22000000), blurRadius: 10)],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _Segment(icon: Icons.tab_rounded, label: '${st.standardCount}', selected: !_secret, color: cs.primary, onTap: () => _switch(false)),
              _Segment(icon: Icons.visibility_off_rounded, label: '${st.secretCount}', selected: _secret, color: StrasseColors.secretAccent, onTap: () => _switch(true)),
            ]),
          ),
          const SizedBox(width: 12),
          FloatingActionButton(
            heroTag: 'newTabFab',
            backgroundColor: _secret ? StrasseColors.secretAccent : cs.primary,
            foregroundColor: Colors.white,
            onPressed: () async {
              await nb.openTab(secret: _secret);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Icon(Icons.add_rounded),
          ),
        ]),
      ),
    );
  }
}

String displayHost(String url) => Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? url;

class _Segment extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _Segment({required this.icon, required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(color: selected ? color.withOpacity(0.22) : Colors.transparent, borderRadius: BorderRadius.circular(26)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: selected ? color : null),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? color : null)),
          ]),
        ),
      );
}

class _TabCard extends StatelessWidget {
  final TabState tab;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;
  final VoidCallback onLong;
  const _TabCard({required this.tab, required this.selected, required this.onTap, required this.onClose, required this.onLong});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final profileId = design?.profile.id ?? 'strasse';
    final isChrome = profileId == 'material';
    final isSamsung = profileId == 'oneui';
    final isEdge = profileId == 'fluent';
    final isSafari = profileId == 'ios';
    final isRetro = profileId == 'retro';
    final radius = isRetro
        ? 3.0
        : isChrome
            ? 26.0
            : isSamsung
                ? 23.0
                : isSafari
                    ? 14.0
                    : isEdge
                        ? 12.0
                        : (design?.viewport.collectionRadius ?? 18);
    final borderColor = selected
        ? (isRetro
            ? const Color(0xFF46779E)
            : isEdge
                ? const Color(0xFF0078D4)
                : cs.primary)
        : isRetro
            ? const Color(0xFF9CB3C7)
            : (design?.palette.border ?? cs.outlineVariant).withOpacity(
                isSafari ? 0.6 : 0.85,
              );
    final cardColor = isRetro
        ? const Color(0xFFE7F0F8)
        : isEdge
            ? (design?.palette.surface ?? cs.surface).withOpacity(0.94)
            : isSamsung
                ? (design?.palette.surface ?? cs.surface)
                : isChrome
                    ? (design?.palette.surfaceRaised ?? cs.surfaceContainerHigh)
                    : isSafari
                        ? (design?.palette.surface ?? cs.surface)
                        : cs.surfaceContainerHighest;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLong,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          gradient: isRetro
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF9FCFF),
                    Color(0xFFE7F0F8),
                    Color(0xFFC9D9E8),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: borderColor,
            width: isRetro ? 1.2 : selected ? 2 : 0.8,
          ),
          boxShadow: isRetro
              ? const [
                  BoxShadow(
                    color: Color(0x55FFFFFF),
                    blurRadius: 0,
                    offset: Offset(0, 1),
                  ),
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 3,
                    offset: Offset(0, 2),
                  ),
                ]
              : isSamsung || isChrome
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(
                          theme.brightness == Brightness.dark ? 0.22 : 0.065,
                        ),
                        blurRadius: isSamsung ? 14 : 18,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : isEdge
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(
                              theme.brightness == Brightness.dark ? 0.18 : 0.045,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              if (tab.thumbnail != null && !tab.showHome)
                Opacity(opacity: tab.sleeping ? 0.5 : 1, child: Image.memory(tab.thumbnail!, fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true))
              else
                Container(
                  decoration: BoxDecoration(
                    gradient: isRetro
                        ? const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFF4F9FE),
                              Color(0xFFC9DBEB),
                            ],
                          )
                        : isChrome
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  cs.surfaceContainerHighest,
                                  cs.surface,
                                ],
                              )
                            : null,
                    color: isRetro || isChrome ? null : cs.surface,
                  ),
                  child: Center(
                    child: Icon(
                      tab.showHome
                          ? (isRetro
                              ? Icons.explore_outlined
                              : isSafari
                                  ? Icons.compass_calibration_rounded
                                  : isSamsung
                                      ? Icons.language_rounded
                                      : isChrome
                                          ? Icons.search_rounded
                                          : isEdge
                                              ? Icons.public_rounded
                                              : Icons.grid_view_rounded)
                          : Icons.language_rounded,
                      size: 40,
                      color: isRetro
                          ? const Color(0xFF4A6F8F)
                          : isChrome
                              ? const Color(0xFF4285F4)
                              : cs.primary.withOpacity(0.6),
                    ),
                  ),
                ),
              if (tab.sleeping) const Center(child: Icon(Icons.bedtime_rounded, size: 34, color: Colors.white70)),
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: onClose,
                  child: CircleAvatar(
                    radius: isRetro ? 10 : 12,
                    backgroundColor: isRetro
                        ? const Color(0xFFDCE8F3)
                        : const Color(0xAA000000),
                    child: Icon(
                      BrowserProfileIcons.action(profileId, 'close', fallback: Icons.close_rounded),
                      size: isRetro ? 13 : 15,
                      color: isRetro
                          ? const Color(0xFF264D6D)
                          : Colors.white,
                    ),
                  ),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 8, 9, 4),
            child: Row(children: [
              tab.showHome
                  ? Icon(
                      isRetro
                          ? Icons.explore_outlined
                          : isSafari
                              ? Icons.compass_calibration_rounded
                              : isChrome
                                  ? Icons.search_rounded
                                  : isEdge
                                      ? Icons.public_rounded
                                      : Icons.home_outlined,
                      size: 18,
                      color: isRetro ? const Color(0xFF42637E) : null,
                    )
                  : FaviconView(url: tab.url, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  tab.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isRetro ? 11.5 : 12.5,
                    fontWeight: FontWeight.w600,
                    color: isRetro ? const Color(0xFF23425D) : null,
                  ),
                ),
              ),
            ]),
          ),
          Padding(padding: const EdgeInsets.only(left: 9, bottom: 6), child: Align(alignment: Alignment.centerLeft, child: TabBadges(tab: tab))),
        ]),
      ),
    );
  }
}
