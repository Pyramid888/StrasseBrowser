import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strasse_design_system/strasse_design_system.dart';

import '../../core/utils.dart';
import '../../services/i18n.dart';
import '../../state/browser_notifier.dart';
import '../../state/providers.dart';
import '../shared/actions.dart';
import '../shared/common.dart';
import '../shared/strasse_glyph.dart';
import '../shared/profile_icons.dart';
import 'mobile_actions.dart';
import 'toolbar_editor.dart';

/// Menu contextuel mobile en panneau inférieur, avec grille d'actions personnalisable.
Future<void> showMenuPanel(BuildContext context, WidgetRef ref) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Fermer le menu'),
    barrierColor: Colors.black.withOpacity(0.34),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (routeContext, animation, secondaryAnimation) =>
        _MenuPanel(parentContext: context, parentRef: ref),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _MenuPanel extends ConsumerWidget {
  final BuildContext parentContext;
  final WidgetRef parentRef;
  const _MenuPanel({required this.parentContext, required this.parentRef});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final state = ref.watch(browserProvider);
    final tab = state.active;
    final secret = state.secretView;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final profile = design?.profile;
    final profileId = profile?.id ?? 'strasse';
    final isChrome = profileId == 'material';
    final isEdge = profileId == 'fluent';
    final isSamsung = profileId == 'oneui';
    final isSafari = profileId == 'ios';
    final isRetro = profileId == 'retro';
    final viewport = design?.viewport;
    final palette = design?.palette;
    const profileMenus = <String, List<String>>{
      'material': [
        'newTab', 'secret', 'history', 'downloads', 'bookmarks',
        'find', 'translate', 'reader', 'share', 'settings',
        'extensions', 'qr', 'print', 'desktop', 'passwords', 'fill',
        'permissions', 'devtools',
      ],
      'fluent': [
        'newTab', 'secret', 'bookmarks', 'history', 'downloads',
        'collections', 'extensions', 'profiles', 'share', 'settings',
        'reader', 'translate', 'tts', 'qr', 'drop', 'sync',
        'permissions', 'webApps',
      ],
      'oneui': [
        'newTab', 'secret', 'bookmarks', 'history', 'downloads',
        'reader', 'tts', 'qr', 'translate', 'share', 'settings',
        'extensions', 'sync', 'profiles', 'desktop', 'permissions',
      ],
      'ios': [
        'newTab', 'secret', 'bookmarks', 'history', 'downloads',
        'reader', 'find', 'textSize', 'translate', 'share',
        'print', 'settings', 'extensions', 'permissions',
      ],
      'retro': [
        'newTab', 'bookmarks', 'history', 'share', 'reader',
        'find', 'downloads', 'settings',
      ],
    };
    const legacyDefaultMenu = <String>[
      'newTab', 'secret', 'bookmarks', 'history', 'downloads',
      'extensions', 'find', 'desktop', 'dark', 'textSize', 'share',
      'reader', 'translate', 'tts', 'hide', 'pdf', 'print', 'split',
      'pin', 'mute', 'pip', 'videoSpeed', 'devtools', 'collections',
      'addCollection', 'passwords', 'savePassword', 'fill', 'autofill',
      'notes', 'drop', 'sync', 'profiles', 'permissions', 'installApp',
      'webApps', 'newContainer', 'reopen', 'visualSearch', 'shield',
      'shredder',
    ];
    bool matchesDefault(List<String> value, List<String> expected) =>
        value.length == expected.length &&
        value.asMap().entries.every(
          (entry) => entry.value == expected[entry.key],
        );
    final isDefaultMenu = matchesDefault(
          settings.menuItems,
          kDefaultMenuMobile,
        ) ||
        matchesDefault(settings.menuItems, legacyDefaultMenu);
    final selectedMenu = isDefaultMenu
        ? (profileMenus[profileId] ?? kDefaultMenuMobile)
        : settings.menuItems;
    final items = selectedMenu.where(kActions.containsKey).toList();
    final screen = MediaQuery.sizeOf(context);
    final width = (screen.width * 0.96).clamp(280.0, 540.0).toDouble();
    final height = (screen.height * 0.72).clamp(340.0, 690.0).toDouble();
    final panelColor = secret
        ? const Color(0xFF161A22)
        : isRetro
            ? const Color(0xFFE5EEF7)
            : (palette?.surfaceOverlay ?? colors.surfaceContainerHighest);
    final panelRadius = isRetro
        ? 4.0
        : isSafari
            ? (viewport?.surfaceTreatment == SurfaceTreatment.liquid ? 24.0 : 14.0)
            : isEdge
                ? 18.0
                : isChrome
                    ? 28.0
                    : isSamsung
                        ? 25.0
                        : viewport?.panelRadius ?? 28;
    final blurSigma = isRetro || isChrome || isSamsung
        ? 0.0
        : isEdge
            ? 18.0
            : viewport?.blurSigma ?? 18;
    final panelOpacity = isRetro || isChrome || isSamsung
        ? 1.0
        : isEdge
            ? 0.86
            : viewport?.overlayOpacity ?? 0.94;
    final spacing = profile?.spacing;
    final brandName = isChrome
        ? 'Google Chrome'
        : isEdge
            ? 'Microsoft Edge'
            : isSamsung
                ? 'Samsung Internet'
                : isSafari || isRetro
                    ? 'Safari'
                    : tr('StrasseBrowser');

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(spacing?.sm ?? 8, 24, spacing?.sm ?? 8, spacing?.sm ?? 8),
          child: SizedBox(
            width: width,
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(panelRadius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: panelColor.withOpacity(panelOpacity),
                    gradient: isRetro
                        ? const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFF9FCFF),
                              Color(0xFFE5EEF7),
                              Color(0xFFC5D7E8),
                            ],
                          )
                        : null,
                    border: Border.all(
                      color: isRetro
                          ? const Color(0xFF7F9DB9)
                          : palette?.border ??
                              (dark ? Colors.white.withOpacity(0.11) : const Color(0xFFE2E2E8)),
                    ),
                    borderRadius: BorderRadius.circular(panelRadius),
                    boxShadow: isRetro
                        ? const [
                            BoxShadow(
                              color: Color(0x55000000),
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : const [
                            BoxShadow(
                              color: Color(0x42000000),
                              blurRadius: 30,
                              offset: Offset(0, 10),
                            ),
                          ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(spacing?.lg ?? 14, spacing?.md ?? 12, spacing?.lg ?? 14, spacing?.sm ?? 8),
                    child: Column(
                      children: [
                        if (!isRetro)
                          Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: colors.onSurfaceVariant.withOpacity(0.42),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        SizedBox(height: spacing?.lg ?? 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    brandName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isRetro ? 14 : 15,
                                      fontWeight: FontWeight.w700,
                                      color: isRetro
                                          ? const Color(0xFF214A6D)
                                          : colors.onSurface,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 3),
                                    child: Text(
                                      tab != null && !tab.showHome
                                          ? displayUrl(tab.url)
                                          : isChrome
                                              ? 'Menu'
                                              : isEdge
                                                  ? 'Navigation et outils'
                                                  : isSamsung
                                                      ? 'Outils et navigation'
                                                      : isSafari
                                                          ? 'Page Menu'
                                                          : isRetro
                                                              ? 'Page'
                                                              : tr('Outils et navigation'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (tab != null && !tab.showHome)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                iconSize: 20,
                                tooltip: tr('Partager'),
                                icon: const Icon(Icons.share_outlined),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  MobileActions.run(parentContext, parentRef, 'share');
                                },
                              ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              iconSize: 20,
                              tooltip: tr('Fermer le menu'),
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                        SizedBox(height: spacing?.md ?? 8),
                        if (isChrome || isEdge || isSafari)
                          _MenuQuickActions(
                            actions: isChrome
                                ? const [
                                    ('Bookmark', Icons.star_outline_rounded, 'addBookmark'),
                                    ('Downloads', Icons.download_outlined, 'downloads'),
                                    ('History', Icons.history_rounded, 'history'),
                                    ('Find', Icons.search_rounded, 'find'),
                                  ]
                                : isEdge
                                    ? const [
                                        ('Favorites', Icons.star_outline_rounded, 'bookmarks'),
                                        ('History', Icons.history_rounded, 'history'),
                                        ('Downloads', Icons.download_outlined, 'downloads'),
                                        ('Share', Icons.share_outlined, 'share'),
                                      ]
                                    : const [
                                        ('Reader', Icons.chrome_reader_mode_outlined, 'reader'),
                                        ('Share', Icons.share_outlined, 'share'),
                                        ('Bookmark', Icons.bookmark_add_outlined, 'addBookmark'),
                                        ('Find', Icons.search_rounded, 'find'),
                                      ],
                            actionContext: parentContext,
                            actionRef: parentRef,
                          ),
                        Divider(height: 1, color: colors.onSurface.withOpacity(0.12)),
                        const SizedBox(height: 8),
                        Expanded(
                          child: GridView.builder(
                            padding: const EdgeInsets.only(bottom: 6),
                            itemCount: items.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: screen.width < 340 ? 3 : 4,
                              crossAxisSpacing: viewport?.collectionGap ?? 4,
                              mainAxisSpacing: viewport?.collectionGap ?? 4,
                              childAspectRatio: 1.10,
                            ),
                            itemBuilder: (context, index) {
                              final id = items[index];
                              return _MenuRow(
                                def: kActions[id]!,
                                actionContext: parentContext,
                                actionRef: parentRef,
                              );
                            },
                          ),
                        ),
                        Divider(height: 1, color: colors.onSurface.withOpacity(0.10)),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            icon: Icon(
                              isRetro ? Icons.settings_outlined : Icons.tune_rounded,
                              size: 17,
                            ),
                            label: Text(
                              isChrome
                                  ? 'Customize Chrome'
                                  : isEdge
                                      ? 'Customize'
                                      : isSamsung
                                          ? 'Customize menu'
                                          : isSafari
                                              ? 'Customize'
                                              : isRetro
                                                  ? 'Internet Options'
                                                  : tr('Personnaliser'),
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              Navigator.of(parentContext).push(
                                MaterialPageRoute<void>(builder: (_) => const ToolbarEditorPage()),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuQuickActions extends StatelessWidget {
  final List<(String, IconData, String)> actions;
  final BuildContext actionContext;
  final WidgetRef actionRef;

  const _MenuQuickActions({
    required this.actions,
    required this.actionContext,
    required this.actionRef,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profileId = theme.extension<StrasseDesignTheme>()?.profile.id ?? 'strasse';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          for (final action in actions)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  Navigator.of(context).pop();
                  await MobileActions.run(
                    actionContext,
                    actionRef,
                    action.$3,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.primary.withOpacity(0.09),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          BrowserProfileIcons.action(profileId, action.$3, fallback: action.$2),
                          color: colors.onSurface,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        action.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuRow extends ConsumerWidget {
  final ActionDef def;
  final BuildContext actionContext;
  final WidgetRef actionRef;
  const _MenuRow({required this.def, required this.actionContext, required this.actionRef});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = MobileActions.isEnabled(ref, def.id);
    final active = MobileActions.isActive(ref, def.id);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final design = theme.extension<StrasseDesignTheme>();
    final viewport = design?.viewport;
    final profile = design?.profile;
    final profileId = profile?.id ?? 'strasse';
    final isChrome = profile?.id == 'material';
    final isEdge = profile?.id == 'fluent';
    final isSamsung = profile?.id == 'oneui';
    final isRetro = profile?.id == 'retro';

    return Opacity(
      opacity: enabled ? 1 : 0.38,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(viewport?.actionButtonRadius ?? 15),
          onTap: enabled
              ? () async {
                  Navigator.of(context).pop();
                  await MobileActions.run(actionContext, actionRef, def.id);
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isRetro)
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFF9FCFF),
                          Color(0xFFDCE8F4),
                          Color(0xFFB7CDE2),
                        ],
                      ),
                      border: Border.all(color: const Color(0xFF7898B4)),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Icon(
                      BrowserProfileIcons.action(profileId, def.id, fallback: def.icon),
                      size: 20,
                      color: active
                          ? const Color(0xFF174F81)
                          : const Color(0xFF42637E),
                    ),
                  )
                else
                  Container(
                    width: viewport?.controlHeight ?? 43,
                    height: viewport?.controlHeight ?? 43,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active
                          ? colors.primary.withOpacity(0.14)
                          : isChrome || isSamsung
                              ? colors.primary.withOpacity(0.07)
                              : isEdge
                                  ? colors.surfaceContainerHigh.withOpacity(0.74)
                                  : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        viewport?.actionButtonRadius ?? 14,
                      ),
                      border: isEdge
                          ? Border.all(
                              color: colors.outlineVariant.withOpacity(0.36),
                            )
                          : null,
                    ),
                    child: Icon(
                      BrowserProfileIcons.action(profileId, def.id, fallback: def.icon),
                      size: 21,
                      color: active ? colors.primary : colors.secondary,
                    ),
                  ),
                const SizedBox(height: 5),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Text(
                    tr(def.label),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: profile?.typography.captionSize ?? 10.5, height: profile?.typography.lineHeight ?? 1.12, fontWeight: profile?.typography.medium ?? FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
