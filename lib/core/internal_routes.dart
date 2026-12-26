const Map<String, String> kStrasseInternalPages = {
  'newtab': 'Nouvel onglet',
  'home': 'Accueil Strasse',
  'settings': 'Paramètres',
  'update': 'Mise à jour',
  'about': 'À propos de StrasseBrowser',
  'addons': 'StrasseStore',
  'addson': 'StrasseStore',
  'account': 'Compte Strasse',
  'themes': 'Thèmes',
};

String? strasseInternalPage(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null) return null;
  if (uri.scheme.toLowerCase() == 'pyramid' && uri.host.toLowerCase() == 'home') {
    return 'home';
  }
  if (uri.scheme.toLowerCase() != 'strasse') return null;
  final host = uri.host.toLowerCase();
  final path = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first.toLowerCase();
  final page = host.isNotEmpty ? host : path;
  return kStrasseInternalPages.containsKey(page) ? page : null;
}

bool isStrasseInternalUrl(String value) => strasseInternalPage(value) != null;

String strasseInternalUrl(String page) {
  final normalized = page.trim().toLowerCase();
  if (!kStrasseInternalPages.containsKey(normalized)) {
    throw ArgumentError.value(page, 'page', 'Page Strasse interne inconnue.');
  }
  return 'strasse://$normalized';
}

String strasseInternalTitle(String value) {
  final page = strasseInternalPage(value);
  return page == null ? 'StrasseBrowser' : kStrasseInternalPages[page]!;
}
