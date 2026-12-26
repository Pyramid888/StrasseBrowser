import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;

class VaultRecoveryFile {
  final String vaultId;
  final Uint8List recoveryKey;

  const VaultRecoveryFile({required this.vaultId, required this.recoveryKey});
}

/// The exported file is a bearer credential. Anyone who obtains it can reset
/// the passphrase for the matching local vault, so it must be kept private.
class VaultRecoveryCodec {
  static const String format = 'StrasseVaultRecovery';
  static const int version = 1;
  static const int keyLength = 32;

  static String createVaultId() {
    final random = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => random.nextInt(256))).replaceAll('=', '');
  }

  static Map<String, Object> wrapMasterKey(List<int> masterKey, List<int> recoveryKey, String vaultId) {
    if (masterKey.length != keyLength || recoveryKey.length != keyLength || vaultId.isEmpty) {
      throw const FormatException('Paramètres de récupération StrasseVault invalides.');
    }
    final random = Random.secure();
    final nonce = enc.IV(Uint8List.fromList(List<int>.generate(12, (_) => random.nextInt(256))));
    final encrypted = enc.Encrypter(
      enc.AES(enc.Key(Uint8List.fromList(recoveryKey)), mode: enc.AESMode.gcm),
    ).encryptBytes(Uint8List.fromList(masterKey), iv: nonce);
    return <String, Object>{
      'version': version,
      'vaultId': vaultId,
      'nonce': base64Encode(nonce.bytes),
      'ciphertext': base64Encode(encrypted.bytes),
    };
  }

  static Uint8List unwrapMasterKey(Map<String, dynamic> envelope, List<int> recoveryKey, String expectedVaultId) {
    if (recoveryKey.length != keyLength || envelope['version'] != version || envelope['vaultId'] != expectedVaultId) {
      throw const FormatException('Le code de récupération ne correspond pas à ce coffre.');
    }
    List<int>? nonceBytes;
    List<int>? encryptedBytes;
    try {
      nonceBytes = base64Decode(envelope['nonce'] as String);
      encryptedBytes = base64Decode(envelope['ciphertext'] as String);
      if (nonceBytes.length != 12 || encryptedBytes.length < 16) {
        throw const FormatException('Enveloppe de récupération tronquée.');
      }
      final clear = enc.Encrypter(
        enc.AES(enc.Key(Uint8List.fromList(recoveryKey)), mode: enc.AESMode.gcm),
      ).decryptBytes(
        enc.Encrypted(Uint8List.fromList(encryptedBytes)),
        iv: enc.IV(Uint8List.fromList(nonceBytes)),
      );
      try {
        if (clear.length != keyLength) {
          throw const FormatException('Clé maître récupérée invalide.');
        }
        return Uint8List.fromList(clear);
      } finally {
        clear.fillRange(0, clear.length, 0);
      }
    } catch (_) {
      throw const FormatException('Code de récupération invalide ou fichier altéré.');
    } finally {
      nonceBytes?.fillRange(0, nonceBytes.length, 0);
      encryptedBytes?.fillRange(0, encryptedBytes.length, 0);
    }
  }

  static Uint8List encodeRecoveryFile(String vaultId, List<int> recoveryKey) {
    if (vaultId.isEmpty || recoveryKey.length != keyLength) {
      throw const FormatException('Code de récupération invalide.');
    }
    return Uint8List.fromList(utf8.encode(jsonEncode(<String, Object>{
      'format': format,
      'version': version,
      'vaultId': vaultId,
      'recoveryKey': base64Encode(recoveryKey),
    })));
  }

  static VaultRecoveryFile decodeRecoveryFile(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['format'] != format ||
          decoded['version'] != version ||
          decoded['vaultId'] is! String ||
          (decoded['vaultId'] as String).isEmpty ||
          decoded['recoveryKey'] is! String) {
        throw const FormatException('Format de fichier de récupération non pris en charge.');
      }
      final key = base64Decode(decoded['recoveryKey'] as String);
      if (key.length != keyLength) {
        key.fillRange(0, key.length, 0);
        throw const FormatException('Longueur de clé de récupération invalide.');
      }
      final copy = Uint8List.fromList(key);
      key.fillRange(0, key.length, 0);
      return VaultRecoveryFile(vaultId: decoded['vaultId'] as String, recoveryKey: copy);
    } catch (_) {
      throw const FormatException('Fichier de récupération StrasseVault invalide.');
    }
  }
}
