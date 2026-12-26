import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:strasse_browser/data/vault_recovery.dart';

void main() {
  group('VaultRecoveryCodec', () {
    test('exports a recovery file that restores the same master key', () {
      final masterKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
      final recoveryKey = Uint8List.fromList(List<int>.generate(32, (index) => 255 - index));
      final vaultId = VaultRecoveryCodec.createVaultId();
      final envelope = VaultRecoveryCodec.wrapMasterKey(masterKey, recoveryKey, vaultId);
      final fileBytes = VaultRecoveryCodec.encodeRecoveryFile(vaultId, recoveryKey);

      final parsed = VaultRecoveryCodec.decodeRecoveryFile(fileBytes);
      final restored = VaultRecoveryCodec.unwrapMasterKey(envelope, parsed.recoveryKey, parsed.vaultId);

      expect(parsed.vaultId, vaultId);
      expect(parsed.recoveryKey, recoveryKey);
      expect(restored, masterKey);
    });

    test('rejects a recovery file for a different vault', () {
      final masterKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
      final recoveryKey = Uint8List.fromList(List<int>.generate(32, (index) => index + 1));
      final envelope = VaultRecoveryCodec.wrapMasterKey(
        masterKey,
        recoveryKey,
        VaultRecoveryCodec.createVaultId(),
      );
      final otherId = VaultRecoveryCodec.createVaultId();
      final file = VaultRecoveryCodec.decodeRecoveryFile(
        VaultRecoveryCodec.encodeRecoveryFile(otherId, recoveryKey),
      );

      expect(
        () => VaultRecoveryCodec.unwrapMasterKey(envelope, file.recoveryKey, file.vaultId),
        throwsFormatException,
      );
    });

    test('rejects a modified recovery payload', () {
      final masterKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
      final recoveryKey = Uint8List.fromList(List<int>.generate(32, (index) => index + 7));
      final vaultId = VaultRecoveryCodec.createVaultId();
      final envelope = VaultRecoveryCodec.wrapMasterKey(masterKey, recoveryKey, vaultId);
      final encrypted = envelope['ciphertext'] as String;
      final decoded = Map<String, dynamic>.from(envelope)
        ..['ciphertext'] = encrypted.substring(0, encrypted.length - 4) + 'AAAA';

      expect(
        () => VaultRecoveryCodec.unwrapMasterKey(decoded, recoveryKey, vaultId),
        throwsFormatException,
      );
    });

    test('rejects malformed recovery files', () {
      expect(
        () => VaultRecoveryCodec.decodeRecoveryFile(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });
}
