import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../state/providers.dart';

class SafariPreferencesWindow extends ConsumerStatefulWidget {
  final ValueChanged<String> onAction;

  const SafariPreferencesWindow({
    super.key,
    required this.onAction,
  });

  @override
  ConsumerState<SafariPreferencesWindow> createState() =>
      _SafariPreferencesWindowState();
}

class _SafariPreferencesWindowState
    extends ConsumerState<SafariPreferencesWindow> {
  static const _panes = <_SafariPreferencePane>[
    _SafariPreferencePane('Général', Icons.settings_outlined),
    _SafariPreferencePane('Onglets', Icons.tab_outlined),
    _SafariPreferencePane('AutoFill', Icons.edit_note_outlined),
    _SafariPreferencePane('Mots de passe', Icons.key_outlined),
    _SafariPreferencePane('Recherche', Icons.search_rounded),
    _SafariPreferencePane('Sécurité', Icons.lock_outline_rounded),
    _SafariPreferencePane('Confidentialité', Icons.pan_tool_outlined),
    _SafariPreferencePane('Sites web', Icons.language_rounded),
    _SafariPreferencePane('Profils', Icons.account_circle_outlined),
    _SafariPreferencePane('Extensions', Icons.extension_outlined),
    _SafariPreferencePane('Avancé', Icons.tune_rounded),
  ];

  String _selected = 'Général';

  void _put(String key, Object? value) {
    ref.read(settingsProvider.notifier).put(key, value);
  }

  Widget _checkRow({
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: value,
              onChanged: (next) {
                if (next != null) onChanged(next);
              },
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      );

  Widget _choiceRow({
    required String title,
    required Widget control,
    String? subtitle,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 18),
          control,
        ],
      ),
    );
  }

  Widget _actionRow({
    required String title,
    required String subtitle,
    required String action,
    String buttonLabel = 'Ouvrir…',
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => widget.onAction(action),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }

  Widget _paneContent() {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final theme = Theme.of(context);
    final sectionDivider = Divider(
      height: 1,
      color: theme.colorScheme.outlineVariant.withOpacity(0.7),
    );

    switch (_selected) {
      case 'Général':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Page de démarrage'),
            Text(
              'La page d’accueil StrasseBrowser s’ouvre dans un nouvel onglet. '
              'Les favoris et la barre de favoris utilisent les données locales du navigateur.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            _sectionTitle('Barre des favoris'),
            _checkRow(
              title: 'Afficher la barre des favoris',
              value: settings.showBookmarksBar,
              onChanged: (value) => notifier.update(
                (current) => current.copyWith(showBookmarksBar: value),
              ),
            ),
            sectionDivider,
            _sectionTitle('Session'),
            _checkRow(
              title: 'Restaurer les onglets à l’ouverture de StrasseBrowser',
              value: settings.b('restoreSession', true),
              onChanged: (value) => _put('restoreSession', value),
            ),
          ],
        );
      case 'Onglets':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Disposition des onglets'),
            _choiceRow(
              title: 'Disposition de la barre d’onglets',
              subtitle: 'Séparée : les onglets restent sous la barre d’outils. Compacte : ils sont intégrés à la barre d’outils.',
              control: DropdownButton<String>(
                value: settings.str('safariMacTabLayout', 'separate'),
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'separate', child: Text('Séparée')),
                  DropdownMenuItem(value: 'compact', child: Text('Compacte')),
                ],
                onChanged: (value) {
                  if (value != null) _put('safariMacTabLayout', value);
                },
              ),
            ),
            _checkRow(
              title: 'Afficher les onglets verticalement dans la barre latérale',
              subtitle: 'Safari 27.3 ou ultérieur.',
              value: settings.b('verticalTabs', false),
              onChanged: (value) => _put('verticalTabs', value),
            ),
            _checkRow(
              title: 'Mode compact de l’interface',
              value: settings.b('desktopCompactMode', false),
              onChanged: (value) => _put('desktopCompactMode', value),
            ),
            sectionDivider,
            _sectionTitle('Gestion de la mémoire'),
            _choiceRow(
              title: 'Mettre les onglets inactifs en veille après',
              control: DropdownButton<int>(
                value: settings.i('sleepMinutes', 20),
                underline: const SizedBox.shrink(),
                items: [
                  const DropdownMenuItem(value: 0, child: Text('Jamais')),
                  for (final minutes in [5, 10, 20, 30, 60])
                    DropdownMenuItem(
                      value: minutes,
                      child: Text('$minutes min'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) _put('sleepMinutes', value);
                },
              ),
            ),
          ],
        );
      case 'AutoFill':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Remplissage automatique'),
            _checkRow(
              title: 'Proposer le remplissage des identifiants',
              subtitle: 'Utilise les identifiants enregistrés dans StrasseVault.',
              value: settings.b('autofillOffer', true),
              onChanged: (value) => _put('autofillOffer', value),
            ),
            _actionRow(
              title: 'Adresses et cartes',
              subtitle: 'Gérer les informations enregistrées pour les formulaires.',
              action: 'autofill',
            ),
          ],
        );
      case 'Mots de passe':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Identifiants enregistrés'),
            Text(
              'Les mots de passe sont stockés dans StrasseVault et protégés par le verrouillage du coffre.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            _actionRow(
              title: 'Mots de passe',
              subtitle: 'Afficher, rechercher et gérer les identifiants enregistrés.',
              action: 'passwords',
            ),
          ],
        );
      case 'Recherche':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Moteur de recherche'),
            _choiceRow(
              title: 'Moteur de recherche par défaut',
              control: DropdownButton<String>(
                value: settings.searchEngine,
                underline: const SizedBox.shrink(),
                items: [
                  for (final engine in kSearchEngines)
                    DropdownMenuItem(
                      value: engine.id,
                      child: Text(engine.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    notifier.update(
                      (current) => current.copyWith(searchEngine: value),
                    );
                  }
                },
              ),
            ),
          ],
        );
      case 'Sécurité':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Navigation sécurisée'),
            _checkRow(
              title: 'Utiliser HTTPS en priorité',
              subtitle: 'Tente une connexion chiffrée avant une connexion HTTP.',
              value: settings.httpsOnly,
              onChanged: (value) => notifier.update(
                (current) => current.copyWith(httpsOnly: value),
              ),
            ),
            _checkRow(
              title: 'Protection contre le fingerprinting',
              value: settings.antiFingerprint,
              onChanged: (value) => notifier.update(
                (current) => current.copyWith(antiFingerprint: value),
              ),
            ),
          ],
        );
      case 'Confidentialité':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Protection contre le pistage'),
            _checkRow(
              title: 'Bloquer les publicités et les traqueurs',
              subtitle: 'Listes EasyList et EasyPrivacy.',
              value: settings.adblock,
              onChanged: (value) => notifier.update(
                (current) => current.copyWith(adblock: value),
              ),
            ),
            _checkRow(
              title: 'Activer le Mode Isolement',
              subtitle: 'Renforce l’isolation des pages web.',
              value: settings.b('isolationMode', false),
              onChanged: (value) => _put('isolationMode', value),
            ),
          ],
        );
      case 'Sites web':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Autorisations des sites web'),
            _actionRow(
              title: 'Autorisations et cookies',
              subtitle: 'Consulter les autorisations enregistrées pour les sites.',
              action: 'permissions',
            ),
            _actionRow(
              title: 'Éléments masqués',
              subtitle: 'Gérer les éléments masqués sur les pages web.',
              action: 'hidden',
            ),
          ],
        );
      case 'Profils':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Profils de navigation'),
            _actionRow(
              title: 'Gérer les profils',
              subtitle: 'Séparer les sessions et les données de navigation.',
              action: 'profiles',
            ),
          ],
        );
      case 'Extensions':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Extensions installées'),
            _actionRow(
              title: 'Gérer les extensions',
              subtitle: 'Activer, désactiver ou supprimer les extensions installées.',
              action: 'extensions',
            ),
          ],
        );
      case 'Avancé':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Outils avancés'),
            _actionRow(
              title: 'Raccourcis clavier',
              subtitle: 'Consulter et personnaliser les raccourcis du navigateur.',
              action: 'shortcuts',
            ),
            _actionRow(
              title: 'Outils de développement',
              subtitle: 'Ouvrir les outils de diagnostic de la page actuelle.',
              action: 'devtools',
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 19, 18, 9),
            child: Text(
              'Réglages de Safari',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            height: 78,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  for (final pane in _panes)
                    _SafariPreferenceTab(
                      pane: pane,
                      selected: pane.title == _selected,
                      dark: dark,
                      onTap: () => setState(() => _selected = pane.title),
                    ),
                ],
              ),
            ),
          ),
          Divider(
            height: 1,
            color: theme.colorScheme.outlineVariant.withOpacity(0.75),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(30, 18, 30, 28),
                  children: [
                    Text(
                      _selected,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _paneContent(),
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

class _SafariPreferencePane {
  final String title;
  final IconData icon;

  const _SafariPreferencePane(this.title, this.icon);
}

class _SafariPreferenceTab extends StatelessWidget {
  final _SafariPreferencePane pane;
  final bool selected;
  final bool dark;
  final VoidCallback onTap;

  const _SafariPreferenceTab({
    required this.pane,
    required this.selected,
    required this.dark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withOpacity(dark ? 0.22 : 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? colors.primary.withOpacity(0.35)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                pane.icon,
                size: 23,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(height: 5),
              Text(
                pane.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
