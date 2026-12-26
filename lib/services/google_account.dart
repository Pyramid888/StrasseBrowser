import 'dart:convert';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'google_oauth_config.dart';
import 'strasse_account.dart';
import 'package:http/http.dart' as http;

class GoogleAccountSession {
  final String accessToken;
  final String email;
  final String displayName;

  const GoogleAccountSession({
    required this.accessToken,
    required this.email,
    required this.displayName,
  });
}

class GoogleAccountService {
  static const androidClientId =
      '340611064076-ci9avbhuo1e9hnlvf81tb82vgqb62qih.apps.googleusercontent.com';
  static const iosClientId =
      '340611064076-de7q3lmda3vge5iahk0eireigj1u4adm.apps.googleusercontent.com';
  static const webClientId =
      '340611064076-dsfatlrk49h0nl22nu166t39uh567hg5.apps.googleusercontent.com';
  static const windowsClientId =
      '340611064076-83mhp1vgl33hrohe8kjr66qim3t3179b.apps.googleusercontent.com';

  static const driveScope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _refreshTokenKey = 'google_drive_refresh_token';
  static const _secureStorage = FlutterSecureStorage();
  static final http.Client _http = http.Client();
  static Future<void>? _mobileInitialization;

  static Future<void> _initializeMobile() {
    _mobileInitialization ??= GoogleSignIn.instance.initialize(
      clientId: Platform.isIOS ? iosClientId : null,
      serverClientId: webClientId,
    );
    return _mobileInitialization!;
  }

  static Future<GoogleAccountSession> signIn() async {
    if (Platform.isWindows) return _signInWindows();
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw UnsupportedError('La connexion Google est disponible sur Android, iOS et Windows.');
    }

    await _initializeMobile();
    final restored = await _restoreMobile();
    if (restored != null) return restored;

    final account = await GoogleSignIn.instance.authenticate();
    final authorization = await account.authorizationClient.authorizeScopes(
      const [driveScope],
    );
    return GoogleAccountSession(
      accessToken: authorization.accessToken,
      email: account.email,
      displayName: account.displayName ?? account.email,
    );
  }

  static Future<GoogleAccountSession?> restore() async {
    if (Platform.isWindows) return _refreshWindows();
    if (Platform.isAndroid || Platform.isIOS) {
      await _initializeMobile();
      return _restoreMobile();
    }
    return null;
  }

  static Future<GoogleAccountSession?> _restoreMobile() async {
    final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
    if (attempt == null) return null;
    final account = await attempt;
    if (account == null) return null;
    final authorization = await account.authorizationClient.authorizationForScopes(
      const [driveScope],
    );
    if (authorization == null) return null;
    return GoogleAccountSession(
      accessToken: authorization.accessToken,
      email: account.email,
      displayName: account.displayName ?? account.email,
    );
  }

  static Future<void> signOut() async {
    if (Platform.isWindows) {
      await StrasseAccountService.signOut();
      return;
    }
    if (Platform.isAndroid || Platform.isIOS) {
      await _initializeMobile();
      await GoogleSignIn.instance.signOut();
    }
  }

  static Future<GoogleAccountSession> _signInWindows() async {
    if (!StrasseAccountService.isInitialized) {
      throw StateError('Le compte Strasse n’est pas initialisé. Redémarrez StrasseBrowser puis réessayez.');
    }

    await StrasseAccountService.signInWithGoogle();
    final session = _windowsSession();
    if (session == null) {
      throw StateError(
        'Google a authentifié le compte Strasse, mais n’a pas fourni l’autorisation Google Drive. '
        'Reconnectez le compte et acceptez l’accès demandé.',
      );
    }
    return session;
  }

  static Future<GoogleAccountSession?> _refreshWindows() async {
    if (!StrasseAccountService.isInitialized) return null;
    return _windowsSession();
  }

  static GoogleAccountSession? _windowsSession() {
    final session = StrasseAccountService.client.auth.currentSession;
    if (session == null) return null;

    final expiresAtValue = session.toJson()['expires_at'];
    final expiresAt = expiresAtValue is int
        ? expiresAtValue
        : int.tryParse('$expiresAtValue');
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (expiresAt != null && expiresAt <= now + 30) return null;

    final accessToken = session.providerToken;
    if (accessToken == null || accessToken.isEmpty) return null;

    final account = StrasseAccountService.account;
    return GoogleAccountSession(
      accessToken: accessToken,
      email: account?.email ?? session.user.email ?? '',
      displayName: account?.displayName ?? session.user.email ?? 'Google',
    );
  }
}

class GoogleDriveVault {
  final String accessToken;
  final http.Client _client;

  GoogleDriveVault(this.accessToken, {http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $accessToken',
      };

  Future<String?> readEncrypted() async {
    final id = await _findFileId();
    if (id == null) return null;

    final response = await _client.get(
      Uri.https('www.googleapis.com', '/drive/v3/files/$id', {'alt': 'media'}),
      headers: _headers,
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode == HttpStatus.unauthorized) {
      throw Exception('Session Google expirée. Reconnectez votre compte puis réessayez.');
    }
    if (response.statusCode != HttpStatus.ok) {
      throw Exception('Lecture Google Drive impossible (${response.statusCode}).');
    }
    return response.body;
  }

  Future<void> writeEncrypted(String encryptedData) async {
    final id = await _findFileId();
    if (id != null) {
      final response = await _client.patch(
        Uri.https('www.googleapis.com', '/upload/drive/v3/files/$id', {'uploadType': 'media'}),
        headers: {..._headers, 'Content-Type': 'application/octet-stream'},
        body: encryptedData,
      ).timeout(const Duration(seconds: 45));
      if (response.statusCode == HttpStatus.unauthorized) {
        throw Exception('Session Google expirée. Reconnectez votre compte puis réessayez.');
      }
      if (response.statusCode != HttpStatus.ok) {
        throw Exception('Mise à jour Google Drive impossible (${response.statusCode}).');
      }
      return;
    }

    final boundary = 'pyramidbrowser_${DateTime.now().microsecondsSinceEpoch}';
    final metadata = jsonEncode({
      'name': 'PyramidBrowser-vault-v1',
      'mimeType': 'application/octet-stream',
      'parents': ['appDataFolder'],
    });
    final body = StringBuffer()
      ..write('--$boundary\r\n')
      ..write('Content-Type: application/json; charset=UTF-8\r\n\r\n')
      ..write('$metadata\r\n')
      ..write('--$boundary\r\n')
      ..write('Content-Type: application/octet-stream\r\n\r\n')
      ..write('$encryptedData\r\n')
      ..write('--$boundary--');

    final response = await _client.post(
      Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
        'uploadType': 'multipart',
        'fields': 'id,name',
      }),
      headers: {
        ..._headers,
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      body: body.toString(),
    ).timeout(const Duration(seconds: 45));
    if (response.statusCode == HttpStatus.unauthorized) {
      throw Exception('Session Google expirée. Reconnectez votre compte puis réessayez.');
    }
    if (response.statusCode != HttpStatus.ok && response.statusCode != HttpStatus.created) {
      throw Exception('Création du coffre Google Drive impossible (${response.statusCode}) : ${response.body}');
    }
  }

  Future<String?> _findFileId() async {
    final response = await _client.get(
      Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q': "name='PyramidBrowser-vault-v1' and 'appDataFolder' in parents and trashed=false",
        'spaces': 'appDataFolder',
        'pageSize': '1',
        'fields': 'files(id,name)',
      }),
      headers: _headers,
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode == HttpStatus.unauthorized) {
      throw Exception('Session Google expirée. Reconnectez votre compte puis réessayez.');
    }
    if (response.statusCode != HttpStatus.ok) {
      throw Exception('Accès au dossier privé Google Drive impossible (${response.statusCode}) : ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final files = data['files'] as List? ?? const [];
    if (files.isEmpty) return null;
    return (files.first as Map<String, dynamic>)['id'] as String?;
  }
}
