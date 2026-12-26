import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart' hide Actions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/internal_routes.dart';
import '../../data/models.dart';
import '../../services/strasse_account.dart';
import '../../state/providers.dart';
import '../../state/services.dart';
import 'common.dart';
import 'feature_panels.dart';
import 'strasse_glyph.dart';

const String _storeCatalogUrl =
    'https://raw.githubusercontent.com/Pyramid888/StrasseBrowser/main/store/catalog.json';
const String _storeRepositoryUrl =
    'https://github.com/Pyramid888/StrasseBrowser/tree/main/store';

class StrasseInternalPagesPage extends ConsumerWidget {
  const StrasseInternalPagesPage({super.key});

  static const _pages = <(String, String, String, IconData)>[
    ('newtab', 'Nouvel onglet', 'Ouvrir une nouvelle page de démarrage.', Icons.add_box_outlined),
    ('home', 'Accueil Strasse', 'Revenir à la page d’accueil du navigateur.', Icons.home_outlined),
    ('update', 'Mise à jour', 'Consulter les versions et les notes de version.', Icons.system_update_alt_rounded),
    ('about', 'À propos', 'Version, moteur, profil local et compte.', Icons.info_outline_rounded),
    ('addson', 'StrasseStore', 'Extensions et modules disponibles.', Icons.extension_outlined),
    ('account', 'Compte Strasse', 'Compte partagé et synchronisation.', Icons.account_circle_outlined),
    ('themes', 'Thèmes', 'Choisir une identité visuelle.', Icons.palette_outlined),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          'Toutes les pages internes de StrasseBrowser',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Ces pages sont également accessibles directement avec leur adresse strasse://.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 18),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var index = 0; index < _pages.length; index++) ...[
                if (index > 0) const Divider(height: 1, indent: 64, endIndent: 12),
                ListTile(
                  minVerticalPadding: 13,
                  leading: StrasseGlyph(
                    icon: _pages[index].$4,
                    tint: colors.primary,
                    tileSize: 42,
                    size: 20,
                  ),
                  title: Text(_pages[index].$2),
                  subtitle: Text(
                    '${_pages[index].$3}  ·  strasse://${_pages[index].$1}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final route = strasseInternalUrl(_pages[index].$1);
                    final notifier = ref.read(browserProvider.notifier);
                    if (_pages[index].$1 == 'newtab') {
                      await notifier.openTab(url: route);
                    } else {
                      await notifier.loadUrl(route);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class StrasseUpdatePage extends ConsumerStatefulWidget {
  const StrasseUpdatePage({super.key});

  @override
  ConsumerState<StrasseUpdatePage> createState() => _StrasseUpdatePageState();
}

class _StrasseUpdatePageState extends ConsumerState<StrasseUpdatePage> {
  bool _installing = false;

  Future<void> _openUpdate() async {
    if (_installing) return;
    final info = await ref.read(appUpdateProvider.future);
    if (!mounted) return;

    final installer = info.windowsInstallerUrl;
    if (!Platform.isWindows || installer == null || installer.isEmpty) {
      final uri = Uri.tryParse(info.releasePage);
      if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        toast(ref, 'Impossible d’ouvrir la page des versions StrasseBrowser.');
      }
      return;
    }

    setState(() => _installing = true);
    try {
      final downloads = await getDownloadsDirectory();
      final destination = downloads ?? await getTemporaryDirectory();
      final filePath = destination.path +
          Platform.pathSeparator +
          'StrasseBrowser-Windows-Setup.exe';
      final file = File(filePath);
      await Dio().download(
        installer,
        file.path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      if (!await file.exists() || await file.length() < 1024 * 1024) {
        throw const FormatException('Le programme d’installation téléchargé est incomplet.');
      }
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        throw Exception(result.message.isEmpty
            ? 'Windows n’a pas pu ouvrir le programme d’installation.'
            : result.message);
      }
      if (mounted) {
        toast(ref, 'Programme d’installation ouvert. Suivez les étapes affichées par Windows.');
      }
    } catch (error) {
      if (mounted) toast(ref, 'Mise à jour impossible : $error');
    } finally {
      if (mounted) setState(() => _installing = false);
    }
  }

  Future<void> _checkAgain() async {
    ref.invalidate(appUpdateProvider);
    try {
      await ref.read(appUpdateProvider.future);
    } catch (error) {
      if (mounted) toast(ref, 'Vérification impossible : $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = ref.watch(appUpdateProvider);
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const StrasseGlyph(
              icon: Icons.system_update_alt_rounded,
              tint: Color(0xFF2C9B89),
              tileSize: 50,
              size: 25,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('StrasseBrowser Update',
                      style: Theme.of(context).textTheme.titleLarge),
                  Text(
                    Platform.isWindows
                        ? 'Vérification des versions publiées sur GitHub'
                        : 'Informations de version',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        update.when(
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                  SizedBox(width: 14),
                  Expanded(child: Text('Vérification de la version…')),
                ],
              ),
            ),
          ),
          error: (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 28),
                  const SizedBox(height: 10),
                  const Text('Vérification indisponible'),
                  const SizedBox(height: 6),
                  Text('$error', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _checkAgain,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
          data: (info) => Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        info.updateAvailable
                            ? Icons.new_releases_rounded
                            : Icons.verified_rounded,
                        color: info.updateAvailable
                            ? colors.primary
                            : colors.secondary,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          info.updateAvailable
                              ? 'Une nouvelle version est disponible'
                              : 'Votre version est à jour',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _VersionRow(label: 'Installée', value: info.currentVersion),
                  const SizedBox(height: 6),
                  _VersionRow(label: 'GitHub', value: info.latestVersion),
                  if (info.updateAvailable && info.releaseNotes != null &&
                      info.releaseNotes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('Notes de version',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(info.releaseNotes!),
                  ],
                  const SizedBox(height: 16),
                  if (!Platform.isWindows) ...[
                    const Text(
                      'Sur Android et iOS, les mises à jour restent distribuées par le canal d’installation de l’application. StrasseBrowser ne télécharge ni n’installe de mise à jour depuis cette page.',
                    ),
                    if (info.updateAvailable) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _openUpdate,
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Voir la version officielle'),
                      ),
                    ],
                  ]
                  else if (info.updateAvailable)
                    FilledButton.icon(
                      onPressed: _installing ? null : _openUpdate,
                      icon: _installing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_rounded),
                      label: Text(_installing
                          ? 'Téléchargement…'
                          : 'Télécharger et ouvrir l’installation'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _checkAgain,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Rechercher une mise à jour'),
                    ),
                  if (info.updateAvailable && Platform.isWindows)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        info.windowsInstallerUrl == null
                            ? 'Aucun programme d’installation Windows n’est encore attaché à la dernière version GitHub. La page des versions sera ouverte.'
                            : 'Le programme d’installation sera téléchargé depuis la version GitHub officielle et ouvert avec Windows.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VersionRow extends StatelessWidget {
  final String label;
  final String value;

  const _VersionRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
}

class StrasseThemesPage extends ConsumerWidget {
  const StrasseThemesPage({super.key});

  static const _themes = <_ThemeOption>[
    _ThemeOption('strasse', 'Strasse',
        'Identité Strasse : bleu pétrole, vert doux, surfaces claires et hiérarchie sobre.',
        Color(0xFF278F91), Icons.route_rounded),
    _ThemeOption('ios', 'iOS / macOS',
        'Surfaces lumineuses, bleu système, commandes discrètes et transitions épurées.',
        Color(0xFF0A84FF), Icons.phone_iphone_rounded),
    _ThemeOption('material', 'Material You',
        'Couleurs tonales, composants expressifs et surfaces adaptatives.',
        Color(0xFF6750A4), Icons.auto_awesome_rounded),
    _ThemeOption('oneui', 'One UI',
        'Espaces généreux, grands titres, cartes douces et commandes accessibles.',
        Color(0xFF3977D5), Icons.grid_view_rounded),
    _ThemeOption('fluent', 'Fluent',
        'Structure précise, panneaux légers, accent bleu et profondeur subtile.',
        Color(0xFF0078D4), Icons.window_rounded),
    _ThemeOption('retro', 'Rétro',
        'Chrome brillant, reliefs légers et détails inspirés des navigateurs classiques.',
        Color(0xFF2878B8), Icons.history_toggle_off_rounded),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final current = settings.str('uiTheme', 'strasse');
    final notifier = ref.read(settingsProvider.notifier);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Choisissez l’identité visuelle de StrasseBrowser',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Le thème sélectionné s’applique à l’interface du navigateur sur ordinateur, tablette et mobile. Les pages Web conservent leur propre apparence.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        for (final theme in _themes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => notifier.put('uiTheme', theme.id),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: theme.accent.withOpacity(dark ? 0.22 : 0.13),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.accent.withOpacity(0.35)),
                        ),
                        child: Icon(theme.icon, size: 27, color: theme.accent),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(theme.name,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(theme.description,
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (current == theme.id)
                        Icon(Icons.check_circle_rounded,
                            color: Theme.of(context).colorScheme.primary)
                      else
                        const Icon(Icons.radio_button_unchecked_rounded),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ThemeOption {
  final String id;
  final String name;
  final String description;
  final Color accent;
  final IconData icon;

  const _ThemeOption(
      this.id, this.name, this.description, this.accent, this.icon);
}

class StrasseAccountPage extends StatelessWidget {
  const StrasseAccountPage({super.key});

  @override
  Widget build(BuildContext context) => const SyncPanel();
}

class StrasseAboutPage extends StatefulWidget {
  const StrasseAboutPage({super.key});

  @override
  State<StrasseAboutPage> createState() => _StrasseAboutPageState();
}

class _StrasseAboutPageState extends State<StrasseAboutPage> {
  late final Future<PackageInfo> _package = PackageInfo.fromPlatform();
  late final Future<bool> _internet = _checkInternet();

  Future<bool> _checkInternet() async {
    try {
      final result = await InternetAddress.lookup('github.com')
          .timeout(const Duration(seconds: 4));
      return result.any((address) => address.rawAddress.isNotEmpty);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    final account = StrasseAccountService.account;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: const StrasseGlyph(
            icon: Icons.route_rounded,
            tint: Color(0xFF2B9693),
            tileSize: 76,
            size: 38,
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text('StrasseBrowser',
              style: Theme.of(context).textTheme.headlineSmall),
        ),
        Center(
          child: Text('A browser built around the Strasse ecosystem',
              style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              FutureBuilder<PackageInfo>(
                future: _package,
                builder: (_, snapshot) => ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Version'),
                  subtitle: Text(snapshot.hasData
                      ? '${snapshot.data!.version}+${snapshot.data!.buildNumber}'
                      : 'Lecture…'),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.memory_rounded),
                title: const Text('Moteur du navigateur'),
                subtitle: Text(services.engine.name),
              ),
              ListTile(
                leading: const Icon(Icons.account_tree_outlined),
                title: const Text('Profil local'),
                subtitle: Text(services.profileId),
              ),
              FutureBuilder<bool>(
                future: _internet,
                builder: (_, snapshot) => ListTile(
                  leading: Icon(
                    snapshot.data == true
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                  ),
                  title: const Text('Connexion Internet'),
                  subtitle: Text(snapshot.hasData
                      ? (snapshot.data! ? 'Connexion détectée' : 'Connexion indisponible')
                      : 'Vérification…'),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: const Text('Compte Strasse'),
                subtitle: Text(account == null
                    ? 'Non connecté'
                    : '${account.displayName} · ${account.email}'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ListTile(
          leading: const Icon(Icons.code_rounded),
          title: const Text('Code source'),
          subtitle: const Text('Pyramid888 / StrasseBrowser'),
          onTap: () => launchUrl(
            Uri.parse('https://github.com/Pyramid888/StrasseBrowser'),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    );
  }
}

class StrasseStorePackage {
  final String url;
  final String sha256;

  const StrasseStorePackage({
    required this.url,
    required this.sha256,
  });

  factory StrasseStorePackage.fromJson(Map<String, dynamic> json) {
    final url = json['url'];
    final digest = json['sha256'];
    if (url is! String || digest is! String) {
      throw const FormatException('Le paquet StrasseStore doit fournir son URL et son empreinte SHA-256.');
    }
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('Les paquets StrasseStore doivent utiliser une URL HTTPS valide.');
    }
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(digest)) {
      throw const FormatException('L’empreinte SHA-256 du paquet est invalide.');
    }
    return StrasseStorePackage(url: url, sha256: digest.toLowerCase());
  }
}

class StrasseStoreAddon {
  final String id;
  final String name;
  final String version;
  final String description;
  final String author;
  final List<String> platforms;
  final Map<String, StrasseStorePackage> packages;

  const StrasseStoreAddon({
    required this.id,
    required this.name,
    required this.version,
    required this.description,
    required this.author,
    required this.platforms,
    required this.packages,
  });

  factory StrasseStoreAddon.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final version = json['version'];
    if (id is! String ||
        !RegExp(r'^[a-z0-9][a-z0-9._-]{0,80}

  String get currentPlatform => Platform.isWindows
      ? 'windows'
      : Platform.isIOS
          ? 'ios'
          : Platform.isAndroid
              ? 'android'
              : Platform.operatingSystem;

  StrasseStorePackage? get packageForCurrentPlatform => packages[currentPlatform];

  bool get availableHere =>
      platforms.contains(currentPlatform) && packageForCurrentPlatform != null;
}

final _strasseStoreCatalogProvider =
    FutureProvider<List<StrasseStoreAddon>>((ref) async {
  final response = await http
      .get(Uri.parse(_storeCatalogUrl), headers: const {'Accept': 'application/json'})
      .timeout(const Duration(seconds: 12));
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('Catalogue StrasseStore indisponible (HTTP ${response.statusCode}).');
  }
  final decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic> ||
      decoded['schemaVersion'] != 1 ||
      decoded['addons'] is! List) {
    throw const FormatException('Format du catalogue StrasseStore invalide.');
  }
  return (decoded['addons'] as List)
      .whereType<Map<String, dynamic>>()
      .map(StrasseStoreAddon.fromJson)
      .toList();
});

class StrasseStorePage extends ConsumerWidget {
  const StrasseStorePage({super.key});

  String _platformName() => Platform.isWindows
      ? 'Windows'
      : Platform.isIOS
          ? 'iOS'
          : Platform.isAndroid
              ? 'Android'
              : Platform.operatingSystem;

  Future<void> _install(
      BuildContext context, WidgetRef ref, StrasseStoreAddon addon) async {
    final package = addon.packageForCurrentPlatform;
    if (package == null) {
      toast(ref, 'Ce module ne fournit pas encore de paquet pour ${_platformName()}.');
      return;
    }
    final packageUri = Uri.parse(package.url);
    final fileName = packageUri.pathSegments.isEmpty
        ? ''
        : packageUri.pathSegments.last;
    final fileExtension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    final supportedExtensions = ref.read(engineProvider).extensions.importExtensions
        .map((value) => value.toLowerCase().replaceFirst('.', ''))
        .toSet();
    if (fileExtension.isEmpty || !supportedExtensions.contains(fileExtension)) {
      toast(ref, 'Le format du paquet n’est pas pris en charge par cette plateforme.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Installer ${addon.name} ?'),
        content: Text(
          'Version ${addon.version} · ${addon.author}\n\n'
          '${addon.description}\n\n'
          'Les modules peuvent accéder aux sites indiqués dans leurs autorisations. '
          'Installez uniquement les modules auxquels vous faites confiance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Installer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    String? downloadedPath;
    try {
      final temporaryDirectory = await getTemporaryDirectory();
      final file = File(
        temporaryDirectory.path +
            Platform.pathSeparator +
            'strasse-store-${addon.id}-${addon.version}.$fileExtension',
      );
      downloadedPath = file.path;
      await Dio().download(
        package.url,
        file.path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      final length = await file.length();
      if (length < 1 || length > 80 * 1024 * 1024) {
        throw const FormatException('La taille du paquet StrasseStore est invalide.');
      }
      final digest = crypto.sha256.convert(await file.readAsBytes()).toString();
      if (digest != package.sha256) {
        throw const FormatException('L’empreinte SHA-256 ne correspond pas au catalogue. Installation refusée.');
      }

      await ref.read(engineProvider).extensions.installFromFile(file.path);
      ref.invalidate(extensionsProvider);
      final settings = ref.read(settingsProvider);
      final installed = settings.list('strasseStoreInstalled', const <String>[]);
      if (!installed.contains(addon.id)) {
        ref.read(settingsProvider.notifier).put(
            'strasseStoreInstalled', [...installed, addon.id]);
      }
      toast(ref, '${addon.name} installé et vérifié.');
    } catch (error) {
      toast(ref, 'Installation impossible : $error');
    } finally {
      if (downloadedPath != null) {
        try {
          final downloadedFile = File(downloadedPath);
          if (await downloadedFile.exists()) await downloadedFile.delete();
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(_strasseStoreCatalogProvider);
    final installed = ref.watch(extensionsProvider).valueOrNull ??
        const <ExtensionInfo>[];
    final account = StrasseAccountService.account;
    final sharedIds = ref.watch(settingsProvider).list('strasseStoreInstalled', const <String>[]).toSet();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            const StrasseGlyph(
              icon: Icons.extension_rounded,
              tint: Color(0xFF3B8BCA),
              tileSize: 50,
              size: 25,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('StrasseStore',
                      style: Theme.of(context).textTheme.titleLarge),
                  Text('Modules compatibles avec les plateformes Strasse',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Actualiser le catalogue',
              onPressed: () => ref.invalidate(_strasseStoreCatalogProvider),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Un catalogue commun, des paquets adaptés à chaque plateforme.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(
                  'Chaque fiche indique explicitement les plateformes prises en charge. '
                  'Un module n’est proposé à l’installation que lorsqu’un paquet pour cet appareil est publié.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => pickAndInstallExtension(context, ref),
                      icon: const Icon(Icons.file_open_rounded),
                      label: const Text('Installer un fichier'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => installExtensionFromUrlDialog(context, ref),
                      icon: const Icon(Icons.link_rounded),
                      label: const Text('Installer depuis une URL'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Modules installés',
            style: Theme.of(context).textTheme.titleMedium),
        if (installed.isEmpty)
          const ListTile(
            leading: Icon(Icons.extension_off_outlined),
            title: Text('Aucun module installé'),
          )
        else
          for (final item in installed)
            Card(
              child: ListTile(
                leading: item.icon == null
                    ? const Icon(Icons.extension_rounded)
                    : Image.memory(item.icon!, width: 30, height: 30),
                title: Text(item.name),
                subtitle: Text('Version ${item.version}'),
                trailing: Switch(
                  value: item.enabled,
                  onChanged: (value) async {
                    await ref.read(engineProvider).extensions.setEnabled(item.id, value);
                    ref.invalidate(extensionsProvider);
                  },
                ),
              ),
            ),
        if (account != null && sharedIds.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.sync_rounded),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${sharedIds.length} module(s) associé(s) à votre compte Strasse. Les paquets compatibles peuvent être installés ici.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('Catalogue public',
            style: Theme.of(context).textTheme.titleMedium),
        catalog.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.cloud_off_rounded),
                  const SizedBox(height: 8),
                  const Text('Le catalogue n’est pas encore accessible.'),
                  Text('$error',
                      style: Theme.of(context).textTheme.bodySmall),
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(_storeRepositoryUrl),
                        mode: LaunchMode.externalApplication),
                    child: const Text('Consulter le dépôt du catalogue'),
                  ),
                ],
              ),
            ),
          ),
          data: (addons) => addons.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Icon(Icons.storefront_outlined, size: 34),
                        const SizedBox(height: 10),
                        const Text('Le catalogue est prêt à recevoir ses premiers modules.'),
                        const SizedBox(height: 6),
                        Text(
                          'Aucun module public n’a encore été validé. Les paquets devront être publiés avec leurs plateformes, leurs autorisations et leurs empreintes.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton.icon(
                          onPressed: () => launchUrl(Uri.parse(_storeRepositoryUrl),
                              mode: LaunchMode.externalApplication),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Dépôt du catalogue'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final addon in addons)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.extension_rounded),
                          title: Text(addon.name),
                          subtitle: Text(
                            'v${addon.version} · ${addon.author}\n${addon.description}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: addon.availableHere
                              ? FilledButton(
                                  onPressed: installed.any((item) =>
                                          item.id == addon.id ||
                                          item.name.toLowerCase() == addon.name.toLowerCase())
                                      ? null
                                      : () => _install(context, ref, addon),
                                  child: Text(
                                    installed.any((item) =>
                                            item.id == addon.id ||
                                            item.name.toLowerCase() == addon.name.toLowerCase())
                                        ? 'Installé'
                                        : (sharedIds.contains(addon.id)
                                            ? 'Installer ici'
                                            : 'Installer'),
                                  ),
                                )
                              : const Tooltip(
                                  message: 'Aucun paquet disponible pour cette plateforme',
                                  child: Icon(Icons.devices_other_rounded),
                                ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
).hasMatch(id) ||
        name is! String ||
        name.trim().isEmpty ||
        version is! String ||
        !RegExp(r'^[0-9A-Za-z][0-9A-Za-z.+-]{0,39}

  String get currentPlatform => Platform.isWindows
      ? 'windows'
      : Platform.isIOS
          ? 'ios'
          : Platform.isAndroid
              ? 'android'
              : Platform.operatingSystem;

  StrasseStorePackage? get packageForCurrentPlatform => packages[currentPlatform];

  bool get availableHere =>
      platforms.contains(currentPlatform) && packageForCurrentPlatform != null;
}

final _strasseStoreCatalogProvider =
    FutureProvider<List<StrasseStoreAddon>>((ref) async {
  final response = await http
      .get(Uri.parse(_storeCatalogUrl), headers: const {'Accept': 'application/json'})
      .timeout(const Duration(seconds: 12));
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('Catalogue StrasseStore indisponible (HTTP ${response.statusCode}).');
  }
  final decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic> ||
      decoded['schemaVersion'] != 1 ||
      decoded['addons'] is! List) {
    throw const FormatException('Format du catalogue StrasseStore invalide.');
  }
  return (decoded['addons'] as List)
      .whereType<Map<String, dynamic>>()
      .map(StrasseStoreAddon.fromJson)
      .toList();
});

class StrasseStorePage extends ConsumerWidget {
  const StrasseStorePage({super.key});

  String _platformName() => Platform.isWindows
      ? 'Windows'
      : Platform.isIOS
          ? 'iOS'
          : Platform.isAndroid
              ? 'Android'
              : Platform.operatingSystem;

  Future<void> _install(
      BuildContext context, WidgetRef ref, StrasseStoreAddon addon) async {
    final package = addon.packageForCurrentPlatform;
    if (package == null) {
      toast(ref, 'Ce module ne fournit pas encore de paquet pour ${_platformName()}.');
      return;
    }
    final packageUri = Uri.parse(package.url);
    final fileName = packageUri.pathSegments.isEmpty
        ? ''
        : packageUri.pathSegments.last;
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    final supportedExtensions = ref.read(engineProvider).extensions.importExtensions
        .map((value) => value.toLowerCase().replaceFirst('.', ''))
        .toSet();
    if (extension.isEmpty || !supportedExtensions.contains(extension)) {
      toast(ref, 'Le format du paquet n’est pas pris en charge par cette plateforme.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Installer ${addon.name} ?'),
        content: Text(
          'Version ${addon.version} · ${addon.author}\n\n'
          '${addon.description}\n\n'
          'Les modules peuvent accéder aux sites indiqués dans leurs autorisations. '
          'Installez uniquement les modules auxquels vous faites confiance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Installer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    String? downloadedPath;
    try {
      final temporaryDirectory = await getTemporaryDirectory();
      final file = File(
        temporaryDirectory.path +
            Platform.pathSeparator +
            'strasse-store-${addon.id}-${addon.version}.$extension',
      );
      downloadedPath = file.path;
      await Dio().download(
        package.url,
        file.path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      final length = await file.length();
      if (length < 1 || length > 80 * 1024 * 1024) {
        throw const FormatException('La taille du paquet StrasseStore est invalide.');
      }
      final digest = crypto.sha256.convert(await file.readAsBytes()).toString();
      if (digest != package.sha256) {
        throw const FormatException('L’empreinte SHA-256 ne correspond pas au catalogue. Installation refusée.');
      }

      await ref.read(engineProvider).extensions.installFromFile(file.path);
      ref.invalidate(extensionsProvider);
      final settings = ref.read(settingsProvider);
      final installed = settings.list('strasseStoreInstalled', const <String>[]);
      if (!installed.contains(addon.id)) {
        ref.read(settingsProvider.notifier).put(
            'strasseStoreInstalled', [...installed, addon.id]);
      }
      toast(ref, '${addon.name} installé et vérifié.');
    } catch (error) {
      toast(ref, 'Installation impossible : $error');
    } finally {
      if (downloadedPath != null) {
        try {
          final downloadedFile = File(downloadedPath);
          if (await downloadedFile.exists()) await downloadedFile.delete();
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(_strasseStoreCatalogProvider);
    final installed = ref.watch(extensionsProvider).valueOrNull ??
        const <ExtensionInfo>[];
    final account = StrasseAccountService.account;
    final sharedIds = ref.watch(settingsProvider).list('strasseStoreInstalled', const <String>[]).toSet();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            const StrasseGlyph(
              icon: Icons.extension_rounded,
              tint: Color(0xFF3B8BCA),
              tileSize: 50,
              size: 25,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('StrasseStore',
                      style: Theme.of(context).textTheme.titleLarge),
                  Text('Modules compatibles avec les plateformes Strasse',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Actualiser le catalogue',
              onPressed: () => ref.invalidate(_strasseStoreCatalogProvider),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Un catalogue commun, des paquets adaptés à chaque plateforme.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(
                  'Chaque fiche indique explicitement les plateformes prises en charge. '
                  'Un module n’est proposé à l’installation que lorsqu’un paquet pour cet appareil est publié.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => pickAndInstallExtension(context, ref),
                      icon: const Icon(Icons.file_open_rounded),
                      label: const Text('Installer un fichier'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => installExtensionFromUrlDialog(context, ref),
                      icon: const Icon(Icons.link_rounded),
                      label: const Text('Installer depuis une URL'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Modules installés',
            style: Theme.of(context).textTheme.titleMedium),
        if (installed.isEmpty)
          const ListTile(
            leading: Icon(Icons.extension_off_outlined),
            title: Text('Aucun module installé'),
          )
        else
          for (final item in installed)
            Card(
              child: ListTile(
                leading: item.icon == null
                    ? const Icon(Icons.extension_rounded)
                    : Image.memory(item.icon!, width: 30, height: 30),
                title: Text(item.name),
                subtitle: Text('Version ${item.version}'),
                trailing: Switch(
                  value: item.enabled,
                  onChanged: (value) async {
                    await ref.read(engineProvider).extensions.setEnabled(item.id, value);
                    ref.invalidate(extensionsProvider);
                  },
                ),
              ),
            ),
        if (account != null && sharedIds.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.sync_rounded),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${sharedIds.length} module(s) associé(s) à votre compte Strasse. Les paquets compatibles peuvent être installés ici.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('Catalogue public',
            style: Theme.of(context).textTheme.titleMedium),
        catalog.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.cloud_off_rounded),
                  const SizedBox(height: 8),
                  const Text('Le catalogue n’est pas encore accessible.'),
                  Text('$error',
                      style: Theme.of(context).textTheme.bodySmall),
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(_storeRepositoryUrl),
                        mode: LaunchMode.externalApplication),
                    child: const Text('Consulter le dépôt du catalogue'),
                  ),
                ],
              ),
            ),
          ),
          data: (addons) => addons.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Icon(Icons.storefront_outlined, size: 34),
                        const SizedBox(height: 10),
                        const Text('Le catalogue est prêt à recevoir ses premiers modules.'),
                        const SizedBox(height: 6),
                        Text(
                          'Aucun module public n’a encore été validé. Les paquets devront être publiés avec leurs plateformes, leurs autorisations et leurs empreintes.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton.icon(
                          onPressed: () => launchUrl(Uri.parse(_storeRepositoryUrl),
                              mode: LaunchMode.externalApplication),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Dépôt du catalogue'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final addon in addons)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.extension_rounded),
                          title: Text(addon.name),
                          subtitle: Text(
                            'v${addon.version} · ${addon.author}\n${addon.description}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: addon.availableHere
                              ? FilledButton(
                                  onPressed: installed.any((item) =>
                                          item.id == addon.id ||
                                          item.name.toLowerCase() == addon.name.toLowerCase())
                                      ? null
                                      : () => _install(context, ref, addon),
                                  child: Text(
                                    installed.any((item) =>
                                            item.id == addon.id ||
                                            item.name.toLowerCase() == addon.name.toLowerCase())
                                        ? 'Installé'
                                        : (sharedIds.contains(addon.id)
                                            ? 'Installer ici'
                                            : 'Installer'),
                                  ),
                                )
                              : const Tooltip(
                                  message: 'Aucun paquet disponible pour cette plateforme',
                                  child: Icon(Icons.devices_other_rounded),
                                ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
).hasMatch(version)) {
      throw const FormatException('Identifiant, nom ou version StrasseStore invalide.');
    }

    final rawPlatforms = json['platforms'];
    if (rawPlatforms is! List || rawPlatforms.isEmpty) {
      throw const FormatException('Chaque module StrasseStore doit déclarer ses plateformes.');
    }
    const supportedPlatforms = {'android', 'ios', 'windows'};
    final platforms = <String>{};
    for (final entry in rawPlatforms) {
      if (entry is! String || !supportedPlatforms.contains(entry.toLowerCase())) {
        throw const FormatException('Plateforme StrasseStore non prise en charge.');
      }
      platforms.add(entry.toLowerCase());
    }

    final rawPackages = json['packages'];
    if (rawPackages is! Map) {
      throw const FormatException('Les paquets StrasseStore sont absents.');
    }
    final packages = <String, StrasseStorePackage>{};
    for (final entry in rawPackages.entries) {
      if (entry.key is! String ||
          !supportedPlatforms.contains((entry.key as String).toLowerCase()) ||
          entry.value is! Map) {
        throw const FormatException('Entrée de paquet StrasseStore invalide.');
      }
      packages[(entry.key as String).toLowerCase()] =
          StrasseStorePackage.fromJson(
        Map<String, dynamic>.from(entry.value as Map),
      );
    }
    if (!platforms.containsAll(packages.keys) ||
        !packages.keys.containsAll(platforms)) {
      throw const FormatException('Les plateformes et les paquets StrasseStore ne correspondent pas.');
    }

    return StrasseStoreAddon(
      id: id,
      name: name,
      version: version,
      description: json['description'] as String? ?? '',
      author: json['author'] as String? ?? 'Community',
      platforms: platforms.toList(),
      packages: packages,
    );
  }

  String get currentPlatform => Platform.isWindows
      ? 'windows'
      : Platform.isIOS
          ? 'ios'
          : Platform.isAndroid
              ? 'android'
              : Platform.operatingSystem;

  StrasseStorePackage? get packageForCurrentPlatform => packages[currentPlatform];

  bool get availableHere =>
      platforms.contains(currentPlatform) && packageForCurrentPlatform != null;
}

final _strasseStoreCatalogProvider =
    FutureProvider<List<StrasseStoreAddon>>((ref) async {
  final response = await http
      .get(Uri.parse(_storeCatalogUrl), headers: const {'Accept': 'application/json'})
      .timeout(const Duration(seconds: 12));
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('Catalogue StrasseStore indisponible (HTTP ${response.statusCode}).');
  }
  final decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic> ||
      decoded['schemaVersion'] != 1 ||
      decoded['addons'] is! List) {
    throw const FormatException('Format du catalogue StrasseStore invalide.');
  }
  return (decoded['addons'] as List)
      .whereType<Map<String, dynamic>>()
      .map(StrasseStoreAddon.fromJson)
      .toList();
});

class StrasseStorePage extends ConsumerWidget {
  const StrasseStorePage({super.key});

  String _platformName() => Platform.isWindows
      ? 'Windows'
      : Platform.isIOS
          ? 'iOS'
          : Platform.isAndroid
              ? 'Android'
              : Platform.operatingSystem;

  Future<void> _install(
      BuildContext context, WidgetRef ref, StrasseStoreAddon addon) async {
    final package = addon.packageForCurrentPlatform;
    if (package == null) {
      toast(ref, 'Ce module ne fournit pas encore de paquet pour ${_platformName()}.');
      return;
    }
    final packageUri = Uri.parse(package.url);
    final fileName = packageUri.pathSegments.isEmpty
        ? ''
        : packageUri.pathSegments.last;
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    final supportedExtensions = ref.read(engineProvider).extensions.importExtensions
        .map((value) => value.toLowerCase().replaceFirst('.', ''))
        .toSet();
    if (extension.isEmpty || !supportedExtensions.contains(extension)) {
      toast(ref, 'Le format du paquet n’est pas pris en charge par cette plateforme.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Installer ${addon.name} ?'),
        content: Text(
          'Version ${addon.version} · ${addon.author}\n\n'
          '${addon.description}\n\n'
          'Les modules peuvent accéder aux sites indiqués dans leurs autorisations. '
          'Installez uniquement les modules auxquels vous faites confiance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Installer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    String? downloadedPath;
    try {
      final temporaryDirectory = await getTemporaryDirectory();
      final file = File(
        temporaryDirectory.path +
            Platform.pathSeparator +
            'strasse-store-${addon.id}-${addon.version}.$extension',
      );
      downloadedPath = file.path;
      await Dio().download(
        package.url,
        file.path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      final length = await file.length();
      if (length < 1 || length > 80 * 1024 * 1024) {
        throw const FormatException('La taille du paquet StrasseStore est invalide.');
      }
      final digest = crypto.sha256.convert(await file.readAsBytes()).toString();
      if (digest != package.sha256) {
        throw const FormatException('L’empreinte SHA-256 ne correspond pas au catalogue. Installation refusée.');
      }

      await ref.read(engineProvider).extensions.installFromFile(file.path);
      ref.invalidate(extensionsProvider);
      final settings = ref.read(settingsProvider);
      final installed = settings.list('strasseStoreInstalled', const <String>[]);
      if (!installed.contains(addon.id)) {
        ref.read(settingsProvider.notifier).put(
            'strasseStoreInstalled', [...installed, addon.id]);
      }
      toast(ref, '${addon.name} installé et vérifié.');
    } catch (error) {
      toast(ref, 'Installation impossible : $error');
    } finally {
      if (downloadedPath != null) {
        try {
          final downloadedFile = File(downloadedPath);
          if (await downloadedFile.exists()) await downloadedFile.delete();
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(_strasseStoreCatalogProvider);
    final installed = ref.watch(extensionsProvider).valueOrNull ??
        const <ExtensionInfo>[];
    final account = StrasseAccountService.account;
    final sharedIds = ref.watch(settingsProvider).list('strasseStoreInstalled', const <String>[]).toSet();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            const StrasseGlyph(
              icon: Icons.extension_rounded,
              tint: Color(0xFF3B8BCA),
              tileSize: 50,
              size: 25,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('StrasseStore',
                      style: Theme.of(context).textTheme.titleLarge),
                  Text('Modules compatibles avec les plateformes Strasse',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Actualiser le catalogue',
              onPressed: () => ref.invalidate(_strasseStoreCatalogProvider),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Un catalogue commun, des paquets adaptés à chaque plateforme.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(
                  'Chaque fiche indique explicitement les plateformes prises en charge. '
                  'Un module n’est proposé à l’installation que lorsqu’un paquet pour cet appareil est publié.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => pickAndInstallExtension(context, ref),
                      icon: const Icon(Icons.file_open_rounded),
                      label: const Text('Installer un fichier'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => installExtensionFromUrlDialog(context, ref),
                      icon: const Icon(Icons.link_rounded),
                      label: const Text('Installer depuis une URL'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Modules installés',
            style: Theme.of(context).textTheme.titleMedium),
        if (installed.isEmpty)
          const ListTile(
            leading: Icon(Icons.extension_off_outlined),
            title: Text('Aucun module installé'),
          )
        else
          for (final item in installed)
            Card(
              child: ListTile(
                leading: item.icon == null
                    ? const Icon(Icons.extension_rounded)
                    : Image.memory(item.icon!, width: 30, height: 30),
                title: Text(item.name),
                subtitle: Text('Version ${item.version}'),
                trailing: Switch(
                  value: item.enabled,
                  onChanged: (value) async {
                    await ref.read(engineProvider).extensions.setEnabled(item.id, value);
                    ref.invalidate(extensionsProvider);
                  },
                ),
              ),
            ),
        if (account != null && sharedIds.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.sync_rounded),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${sharedIds.length} module(s) associé(s) à votre compte Strasse. Les paquets compatibles peuvent être installés ici.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('Catalogue public',
            style: Theme.of(context).textTheme.titleMedium),
        catalog.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.cloud_off_rounded),
                  const SizedBox(height: 8),
                  const Text('Le catalogue n’est pas encore accessible.'),
                  Text('$error',
                      style: Theme.of(context).textTheme.bodySmall),
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(_storeRepositoryUrl),
                        mode: LaunchMode.externalApplication),
                    child: const Text('Consulter le dépôt du catalogue'),
                  ),
                ],
              ),
            ),
          ),
          data: (addons) => addons.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Icon(Icons.storefront_outlined, size: 34),
                        const SizedBox(height: 10),
                        const Text('Le catalogue est prêt à recevoir ses premiers modules.'),
                        const SizedBox(height: 6),
                        Text(
                          'Aucun module public n’a encore été validé. Les paquets devront être publiés avec leurs plateformes, leurs autorisations et leurs empreintes.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton.icon(
                          onPressed: () => launchUrl(Uri.parse(_storeRepositoryUrl),
                              mode: LaunchMode.externalApplication),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Dépôt du catalogue'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final addon in addons)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.extension_rounded),
                          title: Text(addon.name),
                          subtitle: Text(
                            'v${addon.version} · ${addon.author}\n${addon.description}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: addon.availableHere
                              ? FilledButton(
                                  onPressed: installed.any((item) =>
                                          item.id == addon.id ||
                                          item.name.toLowerCase() == addon.name.toLowerCase())
                                      ? null
                                      : () => _install(context, ref, addon),
                                  child: Text(
                                    installed.any((item) =>
                                            item.id == addon.id ||
                                            item.name.toLowerCase() == addon.name.toLowerCase())
                                        ? 'Installé'
                                        : (sharedIds.contains(addon.id)
                                            ? 'Installer ici'
                                            : 'Installer'),
                                  ),
                                )
                              : const Tooltip(
                                  message: 'Aucun paquet disponible pour cette plateforme',
                                  child: Icon(Icons.devices_other_rounded),
                                ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
