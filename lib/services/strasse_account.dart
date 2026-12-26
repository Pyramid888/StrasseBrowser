import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'google_oauth_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class StrasseAccountInfo {
  final String userId;
  final String email;
  final String displayName;
  final String? avatarUrl;

  const StrasseAccountInfo({
    required this.userId,
    required this.email,
    required this.displayName,
    this.avatarUrl,
  });
}

class _StrasseAuthSessionStorage extends LocalStorage {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _storage.read(key: supabasePersistSessionKey);

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: supabasePersistSessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: supabasePersistSessionKey, value: persistSessionString);

  @override
  Future<void> removePersistedSession() =>
      _storage.delete(key: supabasePersistSessionKey);
}

class _StrasseAuthPkceStorage extends GotrueAsyncStorage {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<String?> getItem({required String key}) => _storage.read(key: key);

  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: key);
}

/// Supabase Auth is the Strasse account identity. Google is only the login
/// provider; the stable Supabase user UUID is shared by every Strasse app.
class StrasseAccountService {
  static const String supabaseUrl = 'https://msgaoprkocgbsirbjaab.supabase.co';
  static const String publishableKey = 'sb_publishable_3TXETm0ckp57A6TQfyJ-eg_dD_EkyOd';
  static const String redirectUri = 'http://127.0.0.1:43829/auth-callback';

  static bool _initialized = false;
  static Object? _initializationError;
  static Future<void>? _googleInitialization;

  static bool get isInitialized => _initialized;
  static Object? get initializationError => _initializationError;

  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError('Le service de compte Strasse n’est pas initialisé.');
    }
    return Supabase.instance.client;
  }

  static Stream<void> get changes => client.auth.onAuthStateChange.map((_) {});

  static StrasseAccountInfo? get account {
    if (!_initialized) return null;
    final user = client.auth.currentUser;
    if (user == null) return null;
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final displayName = '${metadata['full_name'] ?? metadata['name'] ?? user.email?.split('@').first ?? 'Utilisateur Strasse'}';
    final avatar = metadata['avatar_url'] ?? metadata['picture'];
    return StrasseAccountInfo(
      userId: user.id,
      email: user.email ?? '',
      displayName: displayName,
      avatarUrl: avatar is String && avatar.isNotEmpty ? avatar : null,
    );
  }

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: publishableKey,
        authOptions: FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
          autoRefreshToken: true,
          localStorage: _StrasseAuthSessionStorage(),
          pkceAsyncStorage: _StrasseAuthPkceStorage(),
          detectSessionInUri: false,
        ),
      );
      _initialized = true;
      // Profile creation happens after sign-in or when the account panel opens.
      // Do not block cold startup on a network request.
    } catch (error) {
      _initializationError = error;
      rethrow;
    }
  }

  static Future<bool> signInWithGoogle() async {
    if (!_initialized) {
      throw StateError('Le service de compte Strasse n’est pas disponible.');
    }

    if (Platform.isAndroid || Platform.isIOS) {
      _googleInitialization ??= GoogleSignIn.instance.initialize(
        clientId: Platform.isIOS ? GoogleOAuthConfig.iosClientId : null,
        serverClientId: GoogleOAuthConfig.webClientId,
      );
      await _googleInitialization!;
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw StateError('Google n’a pas fourni de jeton d’identité.');
      }
      final authorization = await googleUser.authorizationClient.authorizeScopes(
        const ['email', 'profile'],
      );
      final accessToken = authorization.accessToken;
      if (accessToken.isEmpty) {
        throw StateError('Google n’a pas fourni de jeton d’accès.');
      }
      await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
      await ensureProfile();
      return true;
    }

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 43829);
    final callback = Completer<Map<String, String>>();
    final subscription = server.listen((request) async {
      final response = request.response;
      if (request.uri.path != '/auth-callback') {
        response.statusCode = HttpStatus.notFound;
        response.write('Not found');
        await response.close();
        return;
      }
      final query = request.uri.queryParameters;
      response.statusCode = query.containsKey('code') ? HttpStatus.ok : HttpStatus.badRequest;
      response.headers.contentType = ContentType.html;
      response.write(
        '<!doctype html><html><head><meta charset="utf-8"><title>Strasse</title></head>'
        '<body style="font:16px sans-serif;padding:32px;text-align:center">'
        '<h2>Connexion Strasse terminée</h2><p>Vous pouvez fermer cette fenêtre et revenir à StrasseBrowser.</p></body></html>',
      );
      await response.close();
      if (!callback.isCompleted) callback.complete(query);
    });

    try {
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUri,
        scopes: 'openid email profile ${GoogleOAuthConfig.driveScope}',
        authScreenLaunchMode: LaunchMode.externalApplication,
        queryParams: const {
          'access_type': 'offline',
          'prompt': 'select_account',
        },
      );
      if (!launched) throw StateError('Impossible d’ouvrir le navigateur pour la connexion Google.');
      final query = await callback.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () => throw TimeoutException('La connexion au compte Strasse a expiré.'),
      );
      final error = query['error_description'] ?? query['error'];
      if (error != null && error.isNotEmpty) {
        throw StateError('Google a refusé la connexion : $error');
      }
      final code = query['code'];
      if (code == null || code.isEmpty) {
        throw StateError('Le serveur Strasse n’a pas reçu le code OAuth.');
      }
      await client.auth.exchangeCodeForSession(code);
      await ensureProfile();
      return true;
    } finally {
      await subscription.cancel();
      await server.close(force: true);
    }
  }

  static Future<void> handleAuthCallback(Uri uri) async {
    if (uri.scheme != 'pyramid' || uri.host != 'auth-callback') return;
    final error = uri.queryParameters['error_description'] ?? uri.queryParameters['error'];
    if (error != null && error.isNotEmpty) {
      throw StateError('Google a refusé la connexion : $error');
    }
    final code = uri.queryParameters['code'];
    if (code == null || code.isEmpty) {
      throw StateError('Google n’a pas renvoyé le code de connexion Strasse.');
    }
    await client.auth.exchangeCodeForSession(code);
    await ensureProfile();
  }

  static Future<void> ensureProfile() async {
    final user = client.auth.currentUser;
    if (user == null) return;
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final name = '${metadata['full_name'] ?? metadata['name'] ?? user.email?.split('@').first ?? 'Utilisateur Strasse'}';
    final avatar = metadata['avatar_url'] ?? metadata['picture'];
    await client.from('strasse_accounts').upsert({
      'user_id': user.id,
      'display_name': name,
      'avatar_url': avatar is String && avatar.isNotEmpty ? avatar : null,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  static const String _sharedSettingsKind = 'browser-settings';
  static const String _sharedSettingsId = 'browser-ui-v1';
  static const Set<String> _sharedSettingsKeys = {
    'uiTheme',
    'themeMode',
    'themePreset',
    'amoled',
    'uiLang',
    'searchEngine',
    'forceDark',
    'desktopModeDefault',
    'showBookmarksBar',
    'textScale',
    'mobileAddressBarBottom',
    'desktopCompactMode',
    'verticalTabs',
    'restoreSession',
    'sleepMinutes',
    'tabsViewMode',
    'strasseStoreInstalled',
  };

  static Future<Map<String, dynamic>?> readSharedBrowserSettings() async {
    final current = account;
    if (current == null) return null;
    final row = await client
        .from('sync_items')
        .select('data')
        .eq('user_id', current.userId)
        .eq('kind', _sharedSettingsKind)
        .eq('id', _sharedSettingsId)
        .maybeSingle();
    if (row == null) return null;

    final data = Map<String, dynamic>.from(row['data'] as Map);
    if (data['schemaVersion'] != 1 || data['values'] is! Map) {
      throw const FormatException('Les préférences du compte Strasse ont un format inconnu.');
    }
    final rawValues = Map<String, dynamic>.from(data['values'] as Map);
    final values = <String, dynamic>{
      for (final entry in rawValues.entries)
        if (_sharedSettingsKeys.contains(entry.key)) entry.key: entry.value,
    };
    return {
      'updatedAt': data['updatedAt'] is num ? (data['updatedAt'] as num).toInt() : 0,
      'values': values,
    };
  }

  static Future<void> writeSharedBrowserSettings(
    Map<String, dynamic> values, {
    required int updatedAt,
  }) async {
    final current = account;
    if (current == null) return;
    final safeValues = <String, dynamic>{
      for (final entry in values.entries)
        if (_sharedSettingsKeys.contains(entry.key)) entry.key: entry.value,
    };
    if (safeValues.isEmpty) return;

    await client.from('sync_items').upsert([
      {
        'user_id': current.userId,
        'kind': _sharedSettingsKind,
        'id': _sharedSettingsId,
        'data': {
          'schemaVersion': 1,
          'updatedAt': updatedAt,
          'values': safeValues,
        },
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          updatedAt,
          isUtc: true,
        ).toIso8601String(),
        'deleted': false,
      },
    ], onConflict: 'user_id,kind,id');
  }

  static Future<void> signOut() async {
    if (!_initialized) return;
    await client.auth.signOut();
  }
}
