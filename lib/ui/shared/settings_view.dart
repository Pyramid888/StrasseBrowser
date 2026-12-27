import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart' hide Text, Actions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:strasse_design_system/strasse_design_system.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/theme.dart';
import '../../services/i18n.dart';
import '../../services/translator.dart';
import 'actions.dart';
import 'feature_panels.dart';
import 'shortcuts.dart';
import '../../data/models.dart';
import '../../data/strasse_vault.dart';
import '../../state/browser_notifier.dart';
import '../../state/providers.dart';
import 'common.dart';
import 'strasse_glyph.dart';
import 'profile_icons.dart';
import 'vault_access.dart';
import 'internal_pages_content.dart';

/// Broyeur : efface en un clic cache, cookies, stockage local, historique et onglets.
Future<void> runShredder(BuildContext context, WidgetRef ref) async {
  final ok = await confirmDialog(
    context,
    'Broyeur',
    'Cache, cookies, stockage local, historique, téléchargements listés et onglets ouverts seront effacés immédiatement.',
    action: 'Tout effacer',
  );
  if (!ok) return;
  final nb = ref.read(browserProvider.notifier);
  await nb.closeAll(secret: true);
  await ref.read(engineProvider).clearAllData();
  await ref.read(historyRepoProvider).clear();
  await ref.read(downloadsProvider.notifier).clearFinished();
  for (final t in ref.read(browserProvider).tabs.toList()) {
    await nb.closeTab(t.id);
  }
  ref.invalidate(historyGroupedProvider);
  toast(ref, 'Données effacées');
}

class SettingsView extends ConsumerWidget {
  final ScrollController? controller;
  final Map<String, GlobalKey>? sectionKeys;
  final String selectedSection;

  const SettingsView({
    super.key,
    this.controller,
    this.sectionKeys,
    this.selectedSection = 'general',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final sn = ref.read(settingsProvider.notifier);
    final services = ref.read(servicesProvider);
    final themeId = s.str('uiTheme', 'strasse');
    Widget settingIcon(String id, IconData fallback, {Color? color}) => Icon(
      BrowserProfileIcons.action(themeId, id, fallback: fallback),
      color: color,
    );
    Widget section(String t, String id) => Padding(
          key: ValueKey<String>('settings-section:$id'),
          padding: const EdgeInsets.fromLTRB(18, 19, 18, 9),
          child: Text(
            t,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
          ),
        );

    final children = <Widget>[
      section('Recherche', 'general'),
      ListTile(
        title: const Text('Moteur de recherche par défaut'),
        trailing: DropdownButton<String>(
          value: s.searchEngine,
          underline: const SizedBox.shrink(),
          items: [for (final e in kSearchEngines) DropdownMenuItem(value: e.id, child: Text(e.name))],
          onChanged: (v) => sn.update((x) => x.copyWith(searchEngine: v)),
        ),
      ),
      section('Vie privée et sécurité', 'privacy'),
      SwitchListTile(
        title: const Text('Bloqueur de publicités et traqueurs'),
        subtitle: Text('EasyList / EasyPrivacy · ${services.adblock.rules.ruleCount} règles'),
        value: s.adblock,
        onChanged: (v) => sn.update((x) => x.copyWith(adblock: v)),
      ),
      ListTile(
        leading: settingIcon('reload', Icons.refresh_rounded),
        title: const Text('Mettre à jour les listes de filtres'),
        onTap: () async {
          toast(ref, 'Téléchargement des listes…');
          final ok = await services.adblock.update();
          await sn.refreshEngine();
          toast(ref, ok ? 'Listes mises à jour' : 'Échec de la mise à jour');
        },
      ),
      SwitchListTile(
        title: const Text('Anti-fingerprinting'),
        subtitle: const Text('Brouille Canvas, AudioContext et WebGL'),
        value: s.antiFingerprint,
        onChanged: (v) => sn.update((x) => x.copyWith(antiFingerprint: v)),
      ),
      SwitchListTile(
        title: const Text('Mode HTTPS uniquement'),
        subtitle: const Text('Force la connexion chiffrée ou affiche un avertissement'),
        value: s.httpsOnly,
        onChanged: (v) => sn.update((x) => x.copyWith(httpsOnly: v)),
      ),
      SwitchListTile(
        secondary: settingIcon('shield', Icons.shield_rounded),
        title: const Text('Mode Isolement'),
        subtitle: const Text('Android désactive JIT, WebGL et WebRTC. iOS applique les protections de page disponibles. Sur Windows, les options moteur de démarrage prennent pleinement effet après redémarrage ; les protections de page sont immédiates.'),
        value: s.b('isolationMode', false),
        onChanged: (v) => sn.put('isolationMode', v),
      ),
      ListTile(
        title: const Text('DNS sécurisé (DNS-over-HTTPS)'),
        subtitle: const Text('Non pris en charge par WebKit sur iOS (profil système requis)'),
        trailing: DropdownButton<String>(
          value: s.doh,
          underline: const SizedBox.shrink(),
          items: [for (final d in kDohProviders) DropdownMenuItem(value: d.id, child: Text(d.name))],
          onChanged: (v) => sn.update((x) => x.copyWith(doh: v)),
        ),
      ),
      ListTile(
        leading: settingIcon('secret', Icons.local_fire_department_rounded, color: themeId == 'retro' ? const Color(0xFFB36B19) : Colors.deepOrange),
        title: const Text('Broyeur'),
        subtitle: const Text('Efface tout en un clic'),
        onTap: () => runShredder(context, ref),
      ),
      section('StrasseVault', 'privacyVault'),
      const _StrasseVaultSettingsPanel(),
      section('Affichage', 'appearance'),
      ListTile(
        title: const Text('Thème'),
        trailing: DropdownButton<int>(
          value: s.themeMode,
          underline: const SizedBox.shrink(),
          items: const [
            DropdownMenuItem(value: 0, child: Text('Système')),
            DropdownMenuItem(value: 1, child: Text('Clair')),
            DropdownMenuItem(value: 2, child: Text('Sombre')),
          ],
          onChanged: (v) => sn.update((x) => x.copyWith(themeMode: v)),
        ),
      ),
      SwitchListTile(
        title: const Text('Mode sombre web forcé'),
        subtitle: const Text('Assombrit les pages claires'),
        value: s.forceDark,
        onChanged: (v) => sn.update((x) => x.copyWith(forceDark: v)),
      ),
      SwitchListTile(
        title: const Text('Version ordinateur par défaut'),
        value: s.desktopModeDefault,
        onChanged: (v) => sn.update((x) => x.copyWith(desktopModeDefault: v)),
      ),
      if (!isDesktopPlatform)
        SwitchListTile(
          title: Text(tr("Barre d'adresse en bas")),
          subtitle: Text(tr("Garde les commandes près du pouce ; désactivez cette option pour placer la barre en haut.")),
          value: s.b('mobileAddressBarBottom', true),
          onChanged: (v) => sn.put('mobileAddressBarBottom', v),
        ),
      if (isDesktopPlatform)
        SwitchListTile(
          title: Text(tr('Mode compact du navigateur')),
          subtitle: Text(tr("Réduit la hauteur des onglets et de la barre d'outils sur Windows.")),
          value: s.b('desktopCompactMode', false),
          onChanged: (v) => sn.put('desktopCompactMode', v),
        ),
      ListTile(
        title: Text('Taille du texte : ${(s.textScale * 100).round()} %'),
        subtitle: Slider(
          min: 0.7,
          max: 2.0,
          divisions: 13,
          value: s.textScale.clamp(0.7, 2.0),
          onChanged: (v) => sn.update((x) => x.copyWith(textScale: double.parse(v.toStringAsFixed(1)))),
        ),
      ),
      SwitchListTile(
        title: const Text('Barre de favoris'),
        value: s.showBookmarksBar,
        onChanged: (v) => sn.update((x) => x.copyWith(showBookmarksBar: v)),
      ),
      section('Interface et langue', 'language'),
      ListTile(
        title: const Text('Langue de l\'interface'),
        trailing: DropdownButton<String>(
          value: s.str('uiLang', 'system'),
          underline: const SizedBox.shrink(),
          items: [
            DropdownMenuItem(value: 'system', child: Text(tr('Langue du système'))),
            for (final e in kUiLanguages.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) async {
            if (v == null) return;
            await I18n.load(I18n.resolve(v, WidgetsBinding.instance.platformDispatcher.locale.languageCode));
            sn.put('uiLang', v);
          },
        ),
      ),
      ListTile(
        title: const Text('Thème de couleur'),
        trailing: DropdownButton<String>(
          value: s.str('themePreset', 'default'),
          underline: const SizedBox.shrink(),
          items: [
            for (final e in kThemePresets.entries) DropdownMenuItem(value: e.key, child: Row(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 7, backgroundColor: e.value.$2 == null ? Theme.of(context).colorScheme.primary : Color(e.value.$2!)), const SizedBox(width: 8), Text(tr(e.value.$1))])),
          ],
          onChanged: (v) => sn.put('themePreset', v),
        ),
      ),
      SwitchListTile(title: const Text('Noir AMOLED (thème sombre)'), value: s.b('amoled', false), onChanged: (v) => sn.put('amoled', v)),
      if (isDesktopPlatform) ...[
        SwitchListTile(title: const Text('Onglets verticaux'), value: s.b('verticalTabs', false), onChanged: (v) => sn.put('verticalTabs', v)),
        ListTile(
          leading: settingIcon('find', Icons.keyboard_alt_outlined),
          title: const Text('Raccourcis clavier'),
          onTap: () => showPanel(context, tr('Raccourcis clavier'), const ShortcutsPanel(), width: 520, height: 640),
        ),
      ],
      section('Onglets', 'tabs'),
      SwitchListTile(title: const Text('Restaurer les onglets au démarrage'), value: s.b('restoreSession', true), onChanged: (v) => sn.put('restoreSession', v)),
      ListTile(
        title: const Text('Mettre les onglets inactifs en veille'),
        subtitle: const Text('Libère la mémoire et la batterie'),
        trailing: DropdownButton<int>(
          value: s.i('sleepMinutes', 20),
          underline: const SizedBox.shrink(),
          items: [
            DropdownMenuItem(value: 0, child: Text(tr('Jamais'))),
            for (final m in [5, 10, 20, 30, 60]) DropdownMenuItem(value: m, child: Text('$m min')),
          ],
          onChanged: (v) => sn.put('sleepMinutes', v),
        ),
      ),
      section('Traduction des pages', 'languageTranslation'),
      ListTile(
        title: const Text('Serveur de traduction (LibreTranslate)'),
        subtitle: _SettingField(value: s.str('translateServer', ''), hint: 'https://translate.exemple.com', onSave: (v) => sn.put('translateServer', v.trim())),
      ),
      ListTile(
        title: const Text('Clé d\'API (facultatif)'),
        subtitle: _SettingField(value: s.str('translateKey', ''), hint: '', obscure: true, onSave: (v) => sn.put('translateKey', v.trim())),
      ),
      ListTile(
        title: const Text('Traduire vers'),
        trailing: DropdownButton<String>(
          value: kTranslateLanguages.containsKey(s.str('translateTarget', I18n.code)) ? s.str('translateTarget', I18n.code) : 'en',
          underline: const SizedBox.shrink(),
          items: [for (final e in kTranslateLanguages.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => sn.put('translateTarget', v),
        ),
      ),
      SwitchListTile(
        title: const Text('Proposer la traduction des pages en langue étrangère'),
        value: s.b('autoTranslate', true),
        onChanged: (v) => sn.put('autoTranslate', v),
      ),
      section('Vidéo et lecture', 'advanced'),
      SwitchListTile(
        title: const Text('Assistant vidéo (gestes)'),
        subtitle: const Text('Luminosité, volume, vitesse et avance rapide par gestes'),
        value: s.b('videoGestures', true),
        onChanged: (v) => sn.put('videoGestures', v),
      ),
      ListTile(
        title: const Text('Recherche visuelle'),
        trailing: DropdownButton<String>(
          value: s.str('visualEngine', 'tineye'),
          underline: const SizedBox.shrink(),
          items: [for (final e in kVisualSearchEngines.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => sn.put('visualEngine', v),
        ),
      ),
      section('Mots de passe et remplissage', 'privacyPasswords'),
      SwitchListTile(
        title: const Text('Proposer le remplissage des identifiants'),
        value: s.b('autofillOffer', true),
        onChanged: (v) => sn.put('autofillOffer', v),
      ),
      ListTile(leading: settingIcon('passwords', Icons.key_outlined), title: const Text('Mots de passe'), onTap: () => Actions.run(context, ref, 'passwords')),
      ListTile(leading: settingIcon('profiles', Icons.contact_mail_outlined), title: const Text('Adresses et cartes'), onTap: () => Actions.run(context, ref, 'autofill')),
      section('Sites', 'advancedSites'),
      ListTile(leading: settingIcon('shield', Icons.privacy_tip_outlined), title: const Text('Autorisations et cookies'), onTap: () => Actions.run(context, ref, 'permissions')),
      ListTile(leading: settingIcon('extensions', Icons.apps_rounded), title: const Text('Applications web installées'), onTap: () => Actions.run(context, ref, 'webApps')),
      ListTile(
        leading: settingIcon('shield', Icons.hide_source_rounded),
        title: const Text('Éléments masqués'),
        onTap: () => showPanel(context, tr('Éléments masqués'), const HiddenElementsPanel(), width: 520, height: 560),
      ),
      ListTile(
        leading: settingIcon('collections', Icons.layers_outlined),
        title: const Text('Ajouter un conteneur'),
        subtitle: const Text('Isole les cookies pour ouvrir plusieurs comptes d\'un même site'),
        onTap: () async {
          final n = await promptText(context, 'Nom du conteneur', hint: 'Ex. Compte 2');
          if (n == null || n.trim().isEmpty) return;
          sn.put('containers', [...s.list('containers', const []), '${n.trim()}:custom']);
        },
      ),
      section('Synchronisation et profils', 'sync'),
      ListTile(leading: settingIcon('sync', Icons.sync_rounded), title: const Text('Synchronisation chiffrée'), onTap: () => Actions.run(context, ref, 'sync')),
      ListTile(leading: settingIcon('share', Icons.send_to_mobile_outlined), title: const Text('Envoyer à un appareil'), onTap: () => Actions.run(context, ref, 'drop')),
      ListTile(leading: settingIcon('profiles', Icons.account_circle_outlined), title: const Text('Profils'), onTap: () => Actions.run(context, ref, 'profiles')),
      section('Développeur', 'advancedDev'),
      SwitchListTile(
        title: const Text('Débogage distant (Android)'),
        subtitle: const Text('about:debugging depuis Firefox sur ordinateur'),
        value: s.b('remoteDebugging', false),
        onChanged: (v) => sn.put('remoteDebugging', v),
      ),
      section('À propos', 'about'),
      FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (_, snap) => ListTile(
          title: const Text('StrasseBrowser'),
          subtitle: Text('Version ${snap.data?.version ?? '1.2.0'} · moteur ${services.engine.name}'),
        ),
      ),
      const SizedBox(height: 24),

    ];
    final marker = ValueKey<String>('settings-section:$selectedSection');
    final first = children.indexWhere((child) => child.key == marker);
    if (first < 0) return const SizedBox.shrink();

    final next = children.indexWhere((child) {
      final key = child.key;
      return key is ValueKey<String> && key.value.startsWith('settings-section:');
    }, first + 1);
    final selectedChildren = children.sublist(
      first,
      next < 0 ? children.length : next,
    );
    final heading = selectedChildren.first;
    final entries = selectedChildren.skip(1).where((child) => child is! SizedBox).toList();
    final radius = switch (themeId) {
      'fluent' => 10.0,
      'retro' => 8.0,
      'ios' => 23.0,
      'oneui' => 25.0,
      'material' => 24.0,
      _ => 19.0,
    };
    final grouped = entries.length == 1 && entries.single is _StrasseVaultSettingsPanel
        ? entries.single
        : Card(
            color: Theme.of(context).colorScheme.surface,
            elevation: 0,
            margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant.withOpacity(
                      Theme.of(context).brightness == Brightness.dark ? 0.65 : 0.45,
                    ),
                width: 0.7,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < entries.length; index++) ...[
                  if (index > 0)
                    Divider(
                      height: 1,
                      thickness: 0.7,
                      indent: 16,
                      endIndent: 16,
                      color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.65),
                    ),
                  entries[index],
                ],
              ],
            ),
          );
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 28),
      children: [
        heading,
        grouped,
      ],
    );
  }
}

class _SettingsCategory {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final List<String> keywords;

  const _SettingsCategory(
    this.id,
    this.title,
    this.subtitle,
    this.icon,
    this.tint,
    this.keywords,
  );
}

class _SettingsCategoryEntry extends StatelessWidget {
  final String profileId;
  final _SettingsCategory category;
  final bool selected;
  final bool hasUpdate;
  final VoidCallback onPressed;

  const _SettingsCategoryEntry({required this.profileId, required this.category, required this.selected, required this.hasUpdate, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<StrasseDesignTheme>()?.palette;
    final isStrasse = profileId == 'strasse';
    final isSafari = profileId == 'ios';
    final icon = BrowserProfileIcons.category(profileId, category.id, fallback: category.icon);

    if (isStrasse) {
      return Material(
        color: selected ? (palette?.selection ?? theme.colorScheme.primary.withOpacity(0.09)) : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(9),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 3,
                height: 34,
                decoration: BoxDecoration(color: selected ? (palette?.accent ?? theme.colorScheme.primary) : Colors.transparent, borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 8),
              StrasseGlyph(icon: icon, semanticId: category.id, tint: palette?.accent, size: 17, tileSize: 30),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.title, style: theme.textTheme.bodyMedium?.copyWith(color: selected ? palette?.accent : palette?.text, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
                  const SizedBox(height: 1),
                  Text(category.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall?.copyWith(color: palette?.textSecondary)),
                ],
              )),
              if (hasUpdate) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.circle, size: 7, color: Color(0xFFE24B4B))),
            ]),
          ),
        ),
      );
    }
    return StrasseMenuItem(
      selected: selected,
      leading: StrasseGlyph(icon: icon, semanticId: category.id, tint: category.tint, size: isSafari ? 18 : 19, tileSize: profileId == 'retro' ? 34 : profileId == 'oneui' ? 40 : 36),
      title: category.title,
      subtitle: category.subtitle,
      trailing: hasUpdate ? const Icon(Icons.circle, size: 8, color: Color(0xFFE24B4B)) : null,
      onPressed: onPressed,
    );
  }
}

class SettingsHubPage extends ConsumerStatefulWidget {
  final String initialSection;
  final VoidCallback? onClose;

  const SettingsHubPage({
    super.key,
    this.initialSection = 'general',
    this.onClose,
  });

  @override
  ConsumerState<SettingsHubPage> createState() => _SettingsHubPageState();
}

class _SettingsHubPageState extends ConsumerState<SettingsHubPage> {
  final TextEditingController _search = TextEditingController();
  String _selected = 'general';
  String _profileId = 'strasse';

  String get _settingsTitle => switch (_profileId) {
        'material' => 'Settings',
        'fluent' => 'Settings',
        'oneui' => 'Paramètres Internet',
        'ios' => 'Réglages Safari',
        'retro' => 'Options Internet',
        _ => 'Paramètres',
      };

  static const _categories = <_SettingsCategory>[
    _SettingsCategory(
      'general', 'Général', 'Recherche et navigation', Icons.tune_rounded,
      Color(0xFF287F95), ['recherche', 'moteur', 'démarrage', 'navigation'],
    ),
    _SettingsCategory(
      'privacy', 'Vie privée', 'Protection et sécurité', Icons.shield_rounded,
      Color(0xFF178B78), ['sécurité', 'protection', 'dns', 'cookies', 'bloqueur'],
    ),
    _SettingsCategory(
      'privacyVault', 'StrasseVault', 'Coffre et récupération', Icons.lock_rounded,
      Color(0xFF3977B7), ['coffre', 'vault', 'phrase', 'récupération', 'biométrie'],
    ),
    _SettingsCategory(
      'privacyPasswords', 'Mots de passe', 'Identifiants et remplissage', Icons.key_rounded,
      Color(0xFF7C65B4), ['mot de passe', 'identifiant', 'remplissage', 'autofill'],
    ),
    _SettingsCategory(
      'appearance', 'Affichage', 'Disposition et apparence', Icons.display_settings_rounded,
      Color(0xFF967044), ['affichage', 'apparence', 'sombre', 'texte', 'barre'],
    ),
    _SettingsCategory(
      'themes', 'Thèmes', 'Six identités visuelles', Icons.palette_rounded,
      Color(0xFF8A65B8), ['thème', 'theme', 'ios', 'safari', 'material', 'oneui', 'fluent', 'retro'],
    ),
    _SettingsCategory(
      'pages', 'Pages Strasse', 'Accueil, Store et informations', Icons.dashboard_customize_rounded,
      Color(0xFF388A9D), ['pages internes', 'newtab', 'home', 'about', 'update', 'store', 'strasse://'],
    ),
    _SettingsCategory(
      'language', 'Langue', 'Langue de l’interface', Icons.translate_rounded,
      Color(0xFFB36B38), ['langue', 'interface', 'français', 'english'],
    ),
    _SettingsCategory(
      'languageTranslation', 'Traduction', 'Traduction des pages', Icons.g_translate_rounded,
      Color(0xFF3D8C9F), ['traduction', 'translate', 'libretranslate'],
    ),
    _SettingsCategory(
      'tabs', 'Onglets', 'Comportement et sessions', Icons.tab_rounded,
      Color(0xFF557FA9), ['onglets', 'session', 'veille', 'restaurer'],
    ),
    _SettingsCategory(
      'advanced', 'Vidéo et lecture', 'Outils de lecture', Icons.play_circle_outline_rounded,
      Color(0xFF8C6F9D), ['vidéo', 'lecture', 'gestes', 'vitesse'],
    ),
    _SettingsCategory(
      'advancedSites', 'Sites', 'Autorisations et applications', Icons.language_rounded,
      Color(0xFF4A8B77), ['sites', 'autorisations', 'cookies', 'applications web'],
    ),
    _SettingsCategory(
      'sync', 'Compte Strasse', 'Compte et synchronisation', Icons.cloud_sync_rounded,
      Color(0xFF3285A7), ['compte', 'google', 'synchronisation', 'appareil', 'cloud'],
    ),
    _SettingsCategory(
      'addons', 'StrasseStore', 'Extensions et modules', Icons.extension_rounded,
      Color(0xFF5678B5), ['extensions', 'addons', 'modules', 'store', 'boutique'],
    ),
    _SettingsCategory(
      'update', 'Mise à jour', 'Version et mises à jour', Icons.system_update_alt_rounded,
      Color(0xFF2C917A), ['mise à jour', 'version', 'update', 'github'],
    ),
    _SettingsCategory(
      'advancedDev', 'Développeur', 'Outils avancés', Icons.code_rounded,
      Color(0xFF65758A), ['développeur', 'debug', 'débogage', 'raccourcis'],
    ),
    _SettingsCategory(
      'about', 'À propos', 'Informations sur StrasseBrowser', Icons.info_outline_rounded,
      Color(0xFF687A8D), ['à propos', 'version', 'moteur', 'profil', 'internet'],
    ),
  ];

  _SettingsCategory get _currentCategory =>
      _categories.firstWhere((category) => category.id == _selected);

  @override
  void initState() {
    super.initState();
    _selected = _categories.any((category) => category.id == widget.initialSection)
        ? widget.initialSection
        : 'general';
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(String id) {
    if (!_categories.any((category) => category.id == id)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _selected = id);
  }

  List<_SettingsCategory> get _filteredCategories {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return _categories;
    return _categories.where((category) {
      return category.title.toLowerCase().contains(query) ||
          category.subtitle.toLowerCase().contains(query) ||
          category.keywords.any((keyword) => keyword.contains(query));
    }).toList();
  }

  Widget _searchField({bool compact = false}) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Rechercher un paramètre',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer la recherche',
                onPressed: () {
                  _search.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        isDense: compact,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _desktopSidebar() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = _filteredCategories;
    final updateAvailable =
        ref.watch(appUpdateProvider).valueOrNull?.updateAvailable == true;
    final isEdge = _profileId == 'fluent';
    final isChrome = _profileId == 'material';
    final isSamsung = _profileId == 'oneui';
    final isSafari = _profileId == 'ios';
    final isRetro = _profileId == 'retro';
    final base = theme.extension<StrasseDesignTheme>()?.palette.surface ??
        colors.surfaceContainerLow;
    final sidebar = Container(
      width: 276,
      decoration: BoxDecoration(
        color: isEdge
            ? base.withOpacity(0.82)
            : isRetro
                ? const Color(0xFFDCE8F3)
                : isChrome
                    ? const Color(0xFFF8F9FA)
                    : isSamsung
                        ? const Color(0xFFF2F3F6)
                        : isSafari
                            ? const Color(0xFFF2F2F7)
                            : colors.surfaceContainerLow,
        gradient: isRetro
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFF5F9FD),
                  Color(0xFFDCE8F3),
                  Color(0xFFC9D8E6),
                ],
              )
            : null,
        border: isRetro
            ? const Border(
                right: BorderSide(color: Color(0xFF8DA8C0)),
              )
            : isEdge
                ? Border(
                    right: BorderSide(
                      color: colors.outlineVariant.withOpacity(0.45),
                    ),
                  )
                : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _settingsTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: isRetro ? 0 : -0.5,
                    color: isRetro ? const Color(0xFF244966) : null,
                  ),
                ),
                const SizedBox(height: 15),
                _searchField(compact: true),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 18),
              children: [
                for (final category in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: _SettingsCategoryEntry(
                      profileId: _profileId,
                      category: category,
                      selected: _selected == category.id,
                      hasUpdate: category.id == 'update' && updateAvailable,
                      onPressed: () => _select(category.id),
                    ),
                  ),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('Aucun paramètre ne correspond à cette recherche.'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Text(
              isChrome
                  ? 'Google Chrome'
                  : isEdge
                      ? 'Microsoft Edge'
                      : isSamsung
                          ? 'Samsung Internet'
                          : isSafari
                              ? 'Safari'
                              : isRetro
                                  ? 'Internet Explorer'
                                  : 'StrasseBrowser',
              style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
    return isEdge
        ? ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: sidebar,
            ),
          )
        : sidebar;
  }

  Widget _mobileCategoryPicker() {
    final categories = _filteredCategories;
    final updateAvailable =
        ref.watch(appUpdateProvider).valueOrNull?.updateAvailable == true;
    final isRetro = _profileId == 'retro';
    final isEdge = _profileId == 'fluent';
    final isSamsung = _profileId == 'oneui';
    final isChrome = _profileId == 'material';
    return SizedBox(
      height: isSamsung ? 78 : 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = category.id == _selected;
          return ChoiceChip(
            selected: selected,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                isRetro ? 3 : isEdge ? 7 : isSamsung ? 22 : isChrome ? 18 : 15,
              ),
              side: isRetro
                  ? const BorderSide(color: Color(0xFF9AB4C8))
                  : BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant
                          .withOpacity(0.45),
                    ),
            ),
            selectedColor: isRetro
                ? const Color(0xFFC9DDED)
                : Theme.of(context).colorScheme.primary.withOpacity(
                    isSamsung ? 0.16 : 0.11,
                  ),
            avatar: StrasseGlyph(
              icon: BrowserProfileIcons.category(_profileId, category.id, fallback: category.icon),
              semanticId: category.id,
              tint: selected ? Theme.of(context).colorScheme.primary : category.tint,
              size: 13,
              tileSize: 24,
            ),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(category.title),
                if (category.id == 'update' && updateAvailable) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.circle,
                    size: 7,
                    color: Color(0xFFE24B4B),
                  ),
                ],
              ],
            ),
            onSelected: (_) => _select(category.id),
          );
        },
      ),
    );
  }

  Widget _pageContent() {
    switch (_selected) {
      case 'themes':
        return const StrasseThemesPage();
      case 'pages':
        return const StrasseInternalPagesPage();
      case 'sync':
        return const StrasseAccountPage();
      case 'addons':
        return const StrasseStorePage();
      case 'update':
        return const StrasseUpdatePage();
      case 'about':
        return const StrasseAboutPage();
      default:
        return SettingsView(selectedSection: _selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 760;
        final colors = Theme.of(context).colorScheme;
        _profileId = ref.watch(settingsProvider).str('uiTheme', 'strasse');
        final page = _pageContent();

        if (desktop) {
          return Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Row(
              children: [
                _desktopSidebar(),
                VerticalDivider(width: 1, color: colors.outlineVariant),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(30, 25, 30, 19),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _currentCategory.title,
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.4,
                                    ),
                              ),
                            ),
                            Text(
                              _currentCategory.subtitle,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 18, 12),
                          child: page,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              _profileId == 'retro'
                  ? 'Internet Options'
                  : _profileId == 'material' || _profileId == 'fluent'
                      ? 'Settings'
                      : _profileId == 'ios'
                          ? 'Réglages Safari'
                          : _profileId == 'oneui'
                              ? 'Paramètres Internet'
                              : _currentCategory.title,
            ),
            leading: IconButton(
              tooltip: 'Retour au navigateur',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: _searchField(compact: true),
              ),
              _mobileCategoryPicker(),
              const Divider(height: 1),
              Expanded(child: page),
            ],
          ),
        );
      },
    );
  }
}

class _StrasseVaultSettingsPanel extends ConsumerStatefulWidget {
  const _StrasseVaultSettingsPanel({super.key});

  @override
  ConsumerState<_StrasseVaultSettingsPanel> createState() => _StrasseVaultSettingsPanelState();
}

class _StrasseVaultSettingsPanelState extends ConsumerState<_StrasseVaultSettingsPanel> {
  bool? _biometricEnabled;
  bool _biometricAvailable = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricState();
  }

  Future<void> _loadBiometricState() async {
    final values = await Future.wait<bool>([
      StrasseVault.canUseBiometrics(),
      StrasseVault.biometricUnlockEnabled(),
    ]);
    if (!mounted) return;
    setState(() {
      _biometricAvailable = values[0];
      _biometricEnabled = values[1];
    });
  }

  Future<void> _openVault() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final allowed = await ensureVaultAccess(context, ref);
      if (allowed && mounted) {
        await ref.read(browserProvider.notifier).setSecretView(true);
      }
    } catch (error) {
      if (mounted) toast(ref, 'Impossible d’ouvrir StrasseVault : $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _lockVault() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(browserProvider.notifier).lockSecretTabs();
    } catch (error) {
      if (mounted) toast(ref, 'Impossible de verrouiller StrasseVault : $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleBiometrics(bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (enabled && !ref.read(servicesProvider).vaultUnlocked) {
        final allowed = await ensureVaultAccess(context, ref);
        if (!allowed) return;
      }
      await StrasseVault.setBiometricUnlockEnabled(enabled);
      if (mounted) {
        setState(() => _biometricEnabled = enabled);
        toast(ref, enabled
            ? 'Déverrouillage biométrique activé'
            : 'Déverrouillage biométrique désactivé');
      }
    } catch (error) {
      if (mounted) toast(ref, 'Impossible de modifier le déverrouillage biométrique : $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePassphrase() async {
    if (_busy || !ref.read(servicesProvider).vaultUnlocked) return;
    final current = await promptText(
      context,
      'Phrase secrète actuelle',
      obscure: true,
    );
    if (current == null || !mounted) return;
    final next = await promptText(
      context,
      'Nouvelle phrase secrète (12 caractères minimum)',
      obscure: true,
    );
    if (next == null || !mounted) return;
    final confirmation = await promptText(
      context,
      'Confirmer la nouvelle phrase secrète',
      obscure: true,
    );
    if (confirmation == null || !mounted) return;
    if (next != confirmation) {
      toast(ref, 'Les deux nouvelles phrases secrètes ne correspondent pas.');
      return;
    }

    setState(() => _busy = true);
    try {
      await StrasseVault.changePassphrase(current, next);
      if (mounted) {
        toast(ref, 'Phrase secrète modifiée. Un nouveau code de récupération a été généré.');
        try {
          await saveStrasseVaultRecoveryFile(context);
        } catch (error) {
          if (mounted) toast(ref, 'Phrase modifiée, mais le fichier de récupération n’a pas pu être enregistré : $error');
        }
      }
    } catch (error) {
      if (mounted) toast(ref, 'Impossible de modifier la phrase secrète : $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadRecoveryCode() async {
    if (_busy || !ref.read(servicesProvider).vaultUnlocked) return;
    final current = await promptText(
      context,
      'Confirmez votre phrase secrète pour générer un code de récupération',
      obscure: true,
    );
    if (current == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await StrasseVault.changePassphrase(current, current);
      if (mounted) {
        try {
          await saveStrasseVaultRecoveryFile(context);
        } catch (error) {
          if (mounted) toast(ref, 'Code créé, mais le fichier n’a pas pu être enregistré : $error');
        }
      }
    } catch (error) {
      if (mounted) toast(ref, 'Impossible de générer le code de récupération : $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = ref.watch(secretUnlockedProvider) &&
        ref.watch(servicesProvider).vaultUnlocked;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  unlocked ? Icons.lock_open_rounded : Icons.shield_outlined,
                  color: unlocked ? colors.primary : colors.secondary,
                ),
                title: const Text('Espace privé'),
                subtitle: Text(unlocked
                    ? 'StrasseVault est déverrouillé.'
                    : 'Mots de passe et données sensibles protégés séparément.'),
                trailing: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(unlocked ? Icons.open_in_new_rounded : Icons.lock_rounded),
                onTap: _busy ? null : _openVault,
              ),
              if (unlocked)
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded),
                  title: const Text('Verrouiller StrasseVault'),
                  onTap: _busy ? null : _lockVault,
                ),
              ListTile(
                leading: const Icon(Icons.fingerprint_rounded),
                title: const Text('Déverrouillage biométrique / Windows Hello'),
                subtitle: Text(!_biometricAvailable
                    ? 'Non disponible sur cet appareil.'
                    : (_biometricEnabled == true
                        ? 'Activé pour ce périphérique.'
                        : 'Désactivé.')),
                trailing: Switch(
                  value: _biometricEnabled ?? false,
                  onChanged: _busy || !_biometricAvailable || _biometricEnabled == null
                      ? null
                      : _toggleBiometrics,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.key_rounded),
                title: const Text('Modifier la phrase secrète'),
                subtitle: Text(unlocked
                    ? 'Vérification de la phrase actuelle obligatoire.'
                    : 'Déverrouillez le coffre pour modifier sa phrase secrète.'),
                enabled: unlocked && !_busy,
                onTap: _changePassphrase,
              ),
              ListTile(
                leading: const Icon(Icons.download_for_offline_rounded),
                title: const Text('Télécharger le code de récupération'),
                subtitle: Text(unlocked
                    ? 'Toute personne possédant ce fichier peut réinitialiser le coffre : gardez-le hors ligne et privé.'
                    : 'Déverrouillez le coffre pour générer ou renouveler le fichier.'),
                enabled: unlocked && !_busy,
                onTap: _downloadRecoveryCode,
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Verrouillage automatique après 5 minutes d’inactivité et lorsque l’application passe en arrière-plan.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Champ de réglage enregistré à la validation (évite de recompiler les règles à chaque frappe).
class _SettingField extends StatefulWidget {
  final String value;
  final String hint;
  final bool obscure;
  final void Function(String) onSave;
  const _SettingField({required this.value, required this.hint, required this.onSave, this.obscure = false});
  @override
  State<_SettingField> createState() => _SettingFieldState();
}

class _SettingFieldState extends State<_SettingField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);
  final FocusNode _f = FocusNode();

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (!_f.hasFocus) widget.onSave(_c.text);
    });
  }

  @override
  void dispose() {
    _f.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        focusNode: _f,
        obscureText: widget.obscure,
        decoration: InputDecoration(hintText: widget.hint, isDense: true),
        onSubmitted: widget.onSave,
      );
}

class HiddenElementsPanel extends ConsumerStatefulWidget {
  const HiddenElementsPanel({super.key});
  @override
  ConsumerState<HiddenElementsPanel> createState() => _HiddenElementsPanelState();
}

class _HiddenElementsPanelState extends ConsumerState<HiddenElementsPanel> {
  @override
  Widget build(BuildContext context) {
    final tools = ref.read(pageToolsProvider);
    final all = tools.allHidden();
    if (all.isEmpty) return Center(child: Text('Aucun élément masqué.'));
    return ListView(children: [
      for (final e in all.entries) ...[
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text(e.key, style: Theme.of(context).textTheme.titleSmall)),
        for (final sel in e.value)
          ListTile(
            dense: true,
            title: Text(sel, maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              icon: const Icon(Icons.restore_from_trash_outlined),
              tooltip: 'Réafficher',
              onPressed: () async {
                await tools.saveHidden(e.key, e.value.where((x) => x != sel).toList());
                setState(() {});
              },
            ),
          ),
      ],
    ]);
  }
}
