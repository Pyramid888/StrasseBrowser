import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart' hide Text, Actions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strasse_design_system/strasse_design_system.dart';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models.dart';
import '../../state/browser_notifier.dart';
import '../../state/providers.dart';
import 'common.dart';
import 'actions.dart';
import 'strasse_glyph.dart';
import '../../services/i18n.dart';

class StrasseLogo extends StatelessWidget {
  final double size;

  const StrasseLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) => StrasseGlyph(
        icon: Icons.route_rounded,
        tint: Theme.of(context).colorScheme.primary,
        tileSize: size,
        size: size * 0.62,
      );
}

class NewsItem {
  final String title;
  final String link;
  const NewsItem(this.title, this.link);
}

final newsProvider = FutureProvider.autoDispose<List<NewsItem>>((ref) async {
  try {
    final r = await http.get(Uri.parse(kNewsFeedUrl)).timeout(const Duration(seconds: 6));
    if (r.statusCode != 200) return const [];
    final body = r.body;
    final items = <NewsItem>[];
    for (final chunk in body.split('<item>').skip(1)) {
      final t = RegExp(r'<title>(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?</title>', dotAll: true).firstMatch(chunk)?.group(1)?.trim();
      final l = RegExp(r'<link>(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?</link>', dotAll: true).firstMatch(chunk)?.group(1)?.trim();
      if (t != null && l != null && t.isNotEmpty) {
        items.add(NewsItem(t.replaceAll('&amp;', '&').replaceAll('&#039;', "'").replaceAll('&quot;', '"'), l));
      }
      if (items.length >= 6) break;
    }
    return items;
  } catch (_) {
    return const [];
  }
});

class _QuickTile {
  final String title;
  final String url;
  final int? bookmarkId;
  const _QuickTile(this.title, this.url, this.bookmarkId);
}

final _quickTilesProvider = FutureProvider.autoDispose<List<_QuickTile>>((ref) async {
  final root = await ref.watch(bookmarkRepoProvider).children(null);
  final favs = root.where((b) => !b.isFolder).take(8).map((b) => _QuickTile(b.title, b.url, b.id)).toList();
  if (favs.isNotEmpty) return favs;
  return kDefaultQuickLinks.map((q) => _QuickTile(q.title, q.url, null)).toList();
});

class QuickAccessGrid extends ConsumerWidget {
  final int columns;
  final bool large;
  final bool mobileStyle;
  const QuickAccessGrid({super.key, this.columns = 4, this.large = false, this.mobileStyle = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(_quickTilesProvider);
    final nb = ref.read(browserProvider.notifier);
    return tiles.when(
      loading: () => const SizedBox(height: 100),
      error: (_, __) => const SizedBox.shrink(),
      data: (list) => Wrap(
        alignment: WrapAlignment.center,
        spacing: large ? 22 : 8,
        runSpacing: 14,
        children: [
          for (final t in (mobileStyle ? list.take(5) : list))
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => nb.navigate(t.url),
              onLongPress: t.bookmarkId == null
                  ? null
                  : () async {
                      if (await confirmDialog(context, 'Retirer', 'Retirer « ${t.title} » de l\'accès rapide ?', action: 'Retirer')) {
                        await ref.read(bookmarkRepoProvider).delete(t.bookmarkId!);
                        ref.invalidate(_quickTilesProvider);
                      }
                    },
              child: SizedBox(
                width: mobileStyle ? 58 : (large ? 92 : 76),
                child: Column(children: [
                  Container(
                    width: mobileStyle ? 48 : (large ? 64 : 56),
                    height: mobileStyle ? 48 : (large ? 64 : 56),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: mobileStyle
                          ? Theme.of(context).colorScheme.surface
                          : (Theme.of(context).brightness == Brightness.dark
                              ? Colors.white10
                              : Colors.white),
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(
                        mobileStyle ? 17 : (large ? 18 : 28),
                      ),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant.withOpacity(
                              mobileStyle ? 0.75 : 0.0,
                            ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                            Theme.of(context).brightness == Brightness.dark ? 0.16 : 0.055,
                          ),
                          blurRadius: mobileStyle ? 12 : 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: FaviconView(url: t.url, size: mobileStyle ? 28 : (large ? 34 : 30)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.title,
                    maxLines: mobileStyle ? 2 : 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: mobileStyle ? Theme.of(context).colorScheme.onSurface : null,
                    ),
                  ),
                ]),
              ),
            ),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              final url = await promptText(context, 'Ajouter un site', hint: 'https://…');
              if (url == null || url.trim().isEmpty) return;
              final full = resolveInput(url, ref.read(settingsProvider).engine);
              await ref.read(bookmarkRepoProvider).add(title: hostOf(full).replaceFirst('www.', ''), url: full);
              ref.invalidate(_quickTilesProvider);
              ref.invalidate(allBookmarksProvider);
            },
            child: SizedBox(
              width: large ? 92 : 76,
              child: Column(children: [
                Container(
                  width: large ? 64 : 56,
                  height: large ? 64 : 56,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(large ? 18 : 28),
                  ),
                  child: Icon(Icons.add_rounded, color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(height: 6),
                const Text('Ajouter', style: TextStyle(fontSize: 12)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class PrivacyStatsCard extends ConsumerWidget {
  final bool glass;
  const PrivacyStatsCard({super.key, this.glass = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: glass
            ? Colors.white.withOpacity(0.46)
            : (Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: glass ? Border.all(color: Colors.white.withOpacity(0.62)) : null,
      ),
      child: stats.when(
        loading: () => const SizedBox(height: 120),
        error: (_, __) => const SizedBox(height: 120),
        data: (st) {
          final maxV = st.week.fold<int>(1, (a, b) => b > a ? b : a);
          const days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
          final now = DateTime.now();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.shield_rounded, color: cs.primary),
              const SizedBox(width: 8),
              Text('Protection', style: Theme.of(context).textTheme.titleSmall),
            ]),
            const SizedBox(height: 8),
            Text('${st.today} traqueurs bloqués aujourd\'hui', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            Text('${st.total} au total', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 14),
            SizedBox(
              height: 78,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        height: 8 + 52 * (st.week[i] / maxV),
                        decoration: BoxDecoration(
                          color: i == 6 ? cs.primary : cs.primary.withOpacity(0.45),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(days[now.subtract(Duration(days: 6 - i)).weekday - 1], style: const TextStyle(fontSize: 11)),
                    ]),
                  ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class NewsCard extends ConsumerWidget {
  const NewsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final news = ref.watch(newsProvider);
    final nb = ref.read(browserProvider.notifier);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.newspaper_rounded, size: 20),
          const SizedBox(width: 8),
          Text('Actualités', style: Theme.of(context).textTheme.titleSmall),
          const Spacer(),
          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.refresh_rounded, size: 18), onPressed: () => ref.invalidate(newsProvider)),
        ]),
        news.when(
          loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
          error: (_, __) => const SizedBox.shrink(),
          data: (items) => items.isEmpty
              ? const Padding(padding: EdgeInsets.all(12), child: Text('Actualités indisponibles hors connexion.'))
              : Column(children: [
                  for (final n in items)
                    InkWell(
                      onTap: () => nb.navigate(n.link),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Expanded(child: Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis)),
                        ]),
                      ),
                    ),
                ]),
        ),
      ]),
    );
  }
}

/// Page d'accueil (onglet vide). Variante mobile (accès rapide) et variante bureau (style Firefox).
class HomeView extends ConsumerWidget {
  final bool desktop;
  final VoidCallback? onSearch;
  const HomeView({super.key, required this.desktop, this.onSearch});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(browserProvider).active;
    final secret = tab?.isSecret ?? false;
    if (secret) return const _SecretHome();
    final profile = Theme.of(context).extension<StrasseDesignTheme>()?.profile.id;
    if (desktop && profile == 'ios') return const _SafariDesktopHome();
    return desktop ? _DesktopHome() : _MobileHome(onSearch: onSearch);
  }
}

class _SafariDesktopHome extends ConsumerWidget {
  const _SafariDesktopHome();

  List<HistoryItem> _frequentlyVisited(
    Map<String, List<HistoryItem>> groups,
  ) {
    final counts = <String, int>{};
    final latestByHost = <String, HistoryItem>{};
    for (final item in groups.values.expand((items) => items)) {
      final host = hostOf(item.url);
      if (host.isEmpty) continue;
      counts.update(host, (count) => count + 1, ifAbsent: () => 1);
      latestByHost.putIfAbsent(host, () => item);
    }
    final hosts = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return hosts.take(8).map((host) => latestByHost[host]!).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final design = theme.extension<StrasseDesignTheme>();
    final palette = design?.palette;
    final settings = ref.watch(settingsProvider);
    final favourites = ref.watch(bookmarksProvider(null));
    final history = ref.watch(historyGroupedProvider(''));
    final stats = ref.watch(statsProvider);
    final nb = ref.read(browserProvider.notifier);
    final background = palette?.canvas ?? theme.colorScheme.surface;

    return ColoredBox(
      color: background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final inset = constraints.maxWidth < 760 ? 28.0 : 64.0;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                padding: EdgeInsets.fromLTRB(inset, 38, inset, 56),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Start Page',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.25,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Customize Start Page',
                        icon: const Icon(Icons.tune_rounded, size: 19),
                        onPressed: () => showPanel(
                          context,
                          'Customize Start Page',
                          const _SafariStartPageOptions(),
                          width: 430,
                          height: 360,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (settings.b('safariShowFavorites', true)) ...[
                    _SafariStartPageHeading(
                      title: 'Favorites',
                      trailing: TextButton(
                        onPressed: () => Actions.run(context, ref, 'bookmarks'),
                        child: const Text('Show All'),
                      ),
                    ),
                    const SizedBox(height: 13),
                    favourites.when(
                      loading: () => const SizedBox(height: 106),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (items) {
                        final sites = items.where((item) => !item.isFolder).take(16).toList();
                        if (sites.isEmpty) {
                          return const _SafariStartPageEmpty(
                            message: 'Your Favorites will appear here.',
                          );
                        }
                        return Wrap(
                          spacing: 15,
                          runSpacing: 16,
                          children: [
                            for (final item in sites)
                              _SafariStartPageTile(
                                title: item.title,
                                url: item.url,
                                onTap: () => nb.navigate(item.url),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                  if (settings.b('safariShowFrequentlyVisited', true)) ...[
                    const SizedBox(height: 34),
                    _SafariStartPageHeading(
                      title: 'Frequently Visited',
                      trailing: TextButton(
                        onPressed: () => Actions.run(context, ref, 'history'),
                        child: const Text('Show All'),
                      ),
                    ),
                    const SizedBox(height: 13),
                    history.when(
                      loading: () => const SizedBox(height: 100),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (groups) {
                        final sites = _frequentlyVisited(groups);
                        if (sites.isEmpty) {
                          return const _SafariStartPageEmpty(
                            message: 'Websites you visit often will appear here.',
                          );
                        }
                        return Wrap(
                          spacing: 15,
                          runSpacing: 16,
                          children: [
                            for (final item in sites)
                              _SafariStartPageTile(
                                title: hostOf(item.url),
                                url: item.url,
                                onTap: () => nb.navigate(item.url),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                  if (settings.b('safariShowPrivacyReport', true)) ...[
                    const SizedBox(height: 34),
                    const _SafariStartPageHeading(title: 'Privacy Report'),
                    const SizedBox(height: 13),
                    stats.when(
                      loading: () => const SizedBox(height: 76),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (value) => _SafariPrivacyReportCard(
                        today: value.today,
                        total: value.total,
                        onTap: () => Actions.run(context, ref, 'shield'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SafariStartPageHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SafariStartPageHeading({
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

class _SafariStartPageTile extends StatefulWidget {
  final String title;
  final String url;
  final VoidCallback onTap;

  const _SafariStartPageTile({
    required this.title,
    required this.url,
    required this.onTap,
  });

  @override
  State<_SafariStartPageTile> createState() => _SafariStartPageTileState();
}

class _SafariStartPageTileState extends State<_SafariStartPageTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<StrasseDesignTheme>()?.palette;
    return SizedBox(
      width: 112,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: palette?.surface ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: _hovered
                        ? theme.colorScheme.primary.withOpacity(0.55)
                        : (palette?.border ?? theme.colorScheme.outlineVariant)
                            .withOpacity(0.55),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(
                        theme.brightness == Brightness.dark ? 0.18 : 0.055,
                      ),
                      blurRadius: _hovered ? 14 : 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: FaviconView(url: widget.url, size: 38),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette?.text ?? theme.colorScheme.onSurface,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafariStartPageEmpty extends StatelessWidget {
  final String message;

  const _SafariStartPageEmpty({required this.message});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
}

class _SafariPrivacyReportCard extends StatelessWidget {
  final int today;
  final int total;
  final VoidCallback onTap;

  const _SafariPrivacyReportCard({
    required this.today,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<StrasseDesignTheme>()?.palette;
    return Material(
      color: palette?.surface ?? theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: (palette?.border ?? theme.colorScheme.outlineVariant)
                  .withOpacity(0.6),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.shield_outlined,
                size: 27,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$today trackers blocked today',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$total trackers blocked in total',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafariStartPageOptions extends ConsumerWidget {
  const _SafariStartPageOptions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      children: [
        SwitchListTile(
          title: const Text('Favorites'),
          value: settings.b('safariShowFavorites', true),
          onChanged: (value) => notifier.put('safariShowFavorites', value),
        ),
        SwitchListTile(
          title: const Text('Frequently Visited'),
          value: settings.b('safariShowFrequentlyVisited', true),
          onChanged: (value) =>
              notifier.put('safariShowFrequentlyVisited', value),
        ),
        SwitchListTile(
          title: const Text('Privacy Report'),
          value: settings.b('safariShowPrivacyReport', true),
          onChanged: (value) => notifier.put('safariShowPrivacyReport', value),
        ),
      ],
    );
  }
}

class _MobileHome extends ConsumerWidget {
  final VoidCallback? onSearch;
  const _MobileHome({this.onSearch});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final palette = design?.palette;
    final profile = design?.profile;
    final background = palette?.canvas ?? colors.surfaceContainerLow;
    final surface = palette?.surface ?? colors.surface;
    final searchRadius = viewport?.searchFieldRadius ?? 22;
    final searchHeight = viewport?.searchFieldHeight ?? 56;
    final spacing = profile?.spacing;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [surface, background],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -105,
            right: -85,
            child: IgnorePointer(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colors.primary.withOpacity(0.11),
                      colors.primary.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            left: -120,
            child: IgnorePointer(
              child: Container(
                width: 270,
                height: 270,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colors.secondary.withOpacity(0.08),
                      colors.secondary.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ListView(
            padding: EdgeInsets.fromLTRB(viewport?.contentInset ?? 20, spacing?.md ?? 10, viewport?.contentInset ?? 20, spacing?.xxl ?? 28),
            children: [
              Row(
                children: [
                  const Spacer(),
                  _HomeRoundButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Paramètres',
                    onTap: () => Actions.run(context, ref, 'settings'),
                  ),
                  const SizedBox(width: 8),
                  _HomeRoundButton(
                    icon: Icons.account_circle_outlined,
                    tooltip: 'Connexion et synchronisation',
                    onTap: () => Actions.run(context, ref, 'sync'),
                  ),
                ],
              ),
              SizedBox(height: spacing?.section ?? 32),
              Material(
                color: palette?.surfaceSunken ?? colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(searchRadius),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: onSearch,
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: colors.outlineVariant.withOpacity(0.7)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, color: colors.primary, size: 23),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            tr('Rechercher ou entrer une URL'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: spacing?.lg ?? 28),
              const QuickAccessGrid(mobileStyle: true),
              const SizedBox(height: 28),
              ClipRRect(
                borderRadius: BorderRadius.circular(viewport?.cardRadius ?? 22),
                child: const PrivacyStatsCard(glass: false),
              ),
              SizedBox(height: spacing?.md ?? 16),
              const NewsCard(),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _HomeRoundButton({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: colors.outlineVariant.withOpacity(0.65)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 43,
            height: 43,
            child: Icon(icon, size: 21, color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}

class _SecretHome extends StatelessWidget {
  const _SecretHome();
  @override
  Widget build(BuildContext context) => Container(
        color: StrasseColors.secretBg,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: const [
          Icon(Icons.visibility_off_rounded, size: 64, color: StrasseColors.secretAccent),
          SizedBox(height: 16),
          Text('Mode Secret', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          SizedBox(height: 10),
          Text(
            "Les cookies, l'historique et les données de site de ces onglets sont isolés et effacés dès leur fermeture.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ]),
      );
}

class _DesktopHome extends ConsumerStatefulWidget {
  @override
  ConsumerState<_DesktopHome> createState() => _DesktopHomeState();
}

class _DesktopHomeState extends ConsumerState<_DesktopHome> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final engine = ref.watch(settingsProvider).engine;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [const Color(0xFF30243D), const Color(0xFF19171F)]
              : [const Color(0xFFEDE6F4), const Color(0xFFFAF8FC)],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(children: [
              const StrasseLogo(size: 72),
              const SizedBox(height: 18),
              Material(
                elevation: 3,
                borderRadius: BorderRadius.circular(24),
                color: dark ? StrasseColors.desktopFieldDark : Colors.white,
                child: TextField(
                  controller: _c,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Rechercher avec ${engine.name} ou saisir une adresse',
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: dark ? Colors.white.withOpacity(0.08) : const Color(0xFFE4DDEB),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: dark ? Colors.white.withOpacity(0.08) : const Color(0xFFE4DDEB),
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onSubmitted: (v) => ref.read(browserProvider.notifier).navigate(v),
                ),
              ),
              const SizedBox(height: 34),
              const QuickAccessGrid(large: true),
              const SizedBox(height: 34),
              const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: PrivacyStatsCard()),
                SizedBox(width: 16),
                Expanded(child: NewsCard()),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
