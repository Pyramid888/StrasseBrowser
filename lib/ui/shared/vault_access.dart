import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/strasse_vault.dart';
import '../../state/providers.dart';
import '../../state/services.dart';
import 'common.dart';

class _VaultAccessInput {
  final String phrase;
  final String confirmation;
  final bool biometric;
  final bool enableBiometrics;
  final bool recovery;

  const _VaultAccessInput({
    this.phrase = '',
    this.confirmation = '',
    this.biometric = false,
    this.enableBiometrics = false,
    this.recovery = false,
  });
}

Future<bool> ensureVaultAccess(BuildContext context, WidgetRef ref) async {
  final services = ref.read(servicesProvider);
  if (services.vaultUnlocked) {
    ref.read(secretUnlockedProvider.notifier).state = true;
    return true;
  }

  final existing = await StrasseVault.hasExistingVault();
  final biometricAvailable = await StrasseVault.canUseBiometrics();
  final biometricEnabled = biometricAvailable && await StrasseVault.biometricUnlockEnabled();
  if (!context.mounted) return false;

  final input = await showDialog<_VaultAccessInput>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _VaultAccessPrompt(
      existing: existing,
      biometricAvailable: biometricAvailable,
      biometricEnabled: biometricEnabled,
    ),
  );
  if (input == null || !context.mounted) return false;

  try {
    var recoveryCodeMustBeSaved = false;
    if (input.recovery) {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['strasse-recovery'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty || !context.mounted) return false;
      final selected = picked.files.single;
      final bytes = selected.bytes ??
          (selected.path == null ? null : await File(selected.path!).readAsBytes());
      if (bytes == null || bytes.isEmpty) {
        throw const StrasseVaultException('Le fichier de récupération est vide ou illisible.');
      }
      final nextPhrase = await promptText(
        context,
        'Nouvelle phrase secrète (12 caractères minimum)',
        obscure: true,
      );
      if (nextPhrase == null || !context.mounted) return false;
      final confirmation = await promptText(
        context,
        'Confirmer la nouvelle phrase secrète',
        obscure: true,
      );
      if (confirmation == null || !context.mounted) return false;
      if (nextPhrase != confirmation) {
        throw const StrasseVaultException('Les deux nouvelles phrases secrètes ne correspondent pas.');
      }
      await StrasseVault.recoverWithRecoveryFile(bytes, nextPhrase);
      recoveryCodeMustBeSaved = true;
    } else if (input.biometric) {
      await StrasseVault.unlockWithBiometrics();
    } else if (existing) {
      await StrasseVault.unlock(input.phrase, requireBiometrics: false);
    } else {
      if (input.phrase != input.confirmation) {
        throw const StrasseVaultException('Les deux phrases secrètes ne correspondent pas.');
      }
      await StrasseVault.create(input.phrase);
      recoveryCodeMustBeSaved = true;
      if (input.enableBiometrics) {
        await StrasseVault.setBiometricUnlockEnabled(true);
      }
    }

    await services.unlockVault();
    if (!context.mounted) {
      await services.lockVault();
      return false;
    }
    if (recoveryCodeMustBeSaved) {
      try {
        await saveStrasseVaultRecoveryFile(context);
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Le coffre est prêt, mais le fichier de récupération n’a pas été enregistré : $error')),
          );
        }
      }
    }
    if (services.legacyVaultMigrationPending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une ancienne base chiffrée a été conservée. Sa clé historique manque : ses données ne sont pas importées, mais StrasseVault peut maintenant s’ouvrir.'),
          duration: Duration(seconds: 8),
        ),
      );
    }
    ref.read(secretUnlockedProvider.notifier).state = true;
    ref.invalidate(passwordsProvider);
    ref.invalidate(autofillProvider);
    ref.invalidate(vaultBookmarksProvider);
    ref.invalidate(vaultDownloadsProvider);
    return true;
  } catch (error) {
    await StrasseVault.lock();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’ouvrir StrasseVault : $error')),
      );
    }
    return false;
  }
}

Future<void> saveStrasseVaultRecoveryFile(BuildContext context) async {
  final bytes = await StrasseVault.exportRecoveryCode();
  final path = await FilePicker.platform.saveFile(
    dialogTitle: 'Enregistrer le code de récupération StrasseVault',
    fileName: 'StrasseVault-Recovery.strasse-recovery',
    type: FileType.custom,
    allowedExtensions: const ['strasse-recovery'],
    bytes: bytes,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(path == null
          ? 'Enregistrement annulé. Vous pourrez télécharger le code depuis les paramètres de StrasseVault.'
          : 'Code de récupération enregistré : $path. Toute personne possédant ce fichier peut réinitialiser ce coffre : conservez-le hors ligne et privé.'),
      duration: const Duration(seconds: 6),
    ),
  );
}

class _VaultAccessPrompt extends StatefulWidget {
  final bool existing;
  final bool biometricAvailable;
  final bool biometricEnabled;

  const _VaultAccessPrompt({
    required this.existing,
    required this.biometricAvailable,
    required this.biometricEnabled,
  });

  @override
  State<_VaultAccessPrompt> createState() => _VaultAccessPromptState();
}

class _VaultAccessPromptState extends State<_VaultAccessPrompt> {
  final _phrase = TextEditingController();
  final _confirmation = TextEditingController();
  bool _enableBiometrics = true;
  bool _showPhrase = false;

  @override
  void dispose() {
    _phrase.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_VaultAccessInput(
      phrase: _phrase.text,
      confirmation: _confirmation.text,
      enableBiometrics: !widget.existing && widget.biometricAvailable && _enableBiometrics,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(
        Icons.shield_rounded,
        size: 38,
        color: colors.primary,
      ),
      title: Text(widget.existing ? 'Ouvrir StrasseVault' : 'Créer StrasseVault'),
      content: SizedBox(
        width: 390,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing
                    ? 'Les mots de passe, les données de remplissage et les éléments scellés sont conservés dans cet espace séparé.'
                    : 'StrasseVault conserve séparément les mots de passe, les données de remplissage et les éléments scellés.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _phrase,
                obscureText: !_showPhrase,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: widget.existing ? TextInputAction.done : TextInputAction.next,
                onSubmitted: (_) {
                  if (widget.existing) _submit();
                },
                decoration: InputDecoration(
                  labelText: 'Phrase secrète',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.key_rounded),
                  suffixIcon: IconButton(
                    tooltip: _showPhrase ? 'Masquer la phrase' : 'Afficher la phrase',
                    icon: Icon(_showPhrase ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _showPhrase = !_showPhrase),
                  ),
                ),
              ),
              if (!widget.existing) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmation,
                  obscureText: !_showPhrase,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Confirmer la phrase secrète',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '12 caractères minimum. Cette phrase ne peut pas être récupérée si elle est perdue.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (widget.biometricAvailable) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _enableBiometrics,
                    onChanged: (value) => setState(() => _enableBiometrics = value ?? false),
                    title: const Text('Activer le déverrouillage biométrique'),
                    subtitle: const Text('La clé du coffre reste protégée par le système.'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        if (widget.existing)
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(
              const _VaultAccessInput(recovery: true),
            ),
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Récupérer avec un fichier'),
          ),
        if (widget.existing && widget.biometricEnabled)
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(
              const _VaultAccessInput(biometric: true),
            ),
            icon: const Icon(Icons.fingerprint_rounded),
            label: const Text('Biométrie'),
          ),
        FilledButton.icon(
          onPressed: _submit,
          icon: Icon(widget.existing ? Icons.lock_open_rounded : Icons.shield_rounded),
          label: Text(widget.existing ? 'Déverrouiller' : 'Créer le coffre'),
        ),
      ],
    );
  }
}
