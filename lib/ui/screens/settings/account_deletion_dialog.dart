part of 'package:dsa_heldenverwaltung/ui/screens/settings_screen.dart';

Future<void> _openAccountDeletionDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final controller = ref.read(accountDeletionControllerProvider);
  if (controller == null) {
    return;
  }
  final result = await showDialog<AccountDeletionResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _AccountDeletionDialog(controller: controller),
  );
  if (result == null || !context.mounted) {
    return;
  }

  final message = result.localCleanupError != null
      ? 'Das Cloud-Konto wurde gelöscht. Lokale Daten konnten nicht '
            'vollständig entfernt werden.'
      : result.signOutError != null
      ? 'Das Konto wurde gelöscht. Bitte starte die App neu.'
      : 'Das Konto wurde vollständig gelöscht.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _AccountDeletionDialog extends StatefulWidget {
  const _AccountDeletionDialog({required this.controller});

  final AccountDeletionController controller;

  @override
  State<_AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<_AccountDeletionDialog> {
  final _passwordController = TextEditingController();
  bool _deleteLocalData = false;
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return AlertDialog(
      title: const Text('Konto endgültig löschen?'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gelöscht werden dein Firebase-Konto, synchronisierte '
                'Heldendaten, Avatare, Remote-Geheimnisse und interne '
                'Feedback-Metadaten.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Gemeinsame Einträge in Gruppen anderer bleiben für die '
                'Gruppe erhalten.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Bereits öffentlich erstellte GitHub-Feedback-Issues werden '
                'nicht automatisch gelöscht. Löschwünsche dafür können über '
                'die im Impressum genannte Kontaktadresse gestellt werden.',
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey<String>('account-delete-password'),
                controller: _passwordController,
                enabled: !_isDeleting,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(
                  labelText: 'Aktuelles Passwort',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() => _errorMessage = null),
                onSubmitted: (_) => _canDelete ? _deleteAccount() : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const ValueKey<String>('account-delete-local-data'),
                value: _deleteLocalData,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Lokale Daten dieses Kontos auf diesem Gerät ebenfalls '
                  'löschen',
                ),
                subtitle: const Text('Reine Offline-Helden bleiben erhalten.'),
                onChanged: _isDeleting
                    ? null
                    : (value) {
                        setState(() => _deleteLocalData = value ?? false);
                      },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(_errorMessage!, style: TextStyle(color: errorColor)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          key: const ValueKey<String>('account-delete-confirm-button'),
          onPressed: _canDelete ? _deleteAccount : null,
          style: FilledButton.styleFrom(
            backgroundColor: errorColor,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: _isDeleting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Endgültig löschen'),
        ),
      ],
    );
  }

  bool get _canDelete =>
      !_isDeleting && _passwordController.text.trim().isNotEmpty;

  // Die UI wiederholt die destruktive Anfrage nie automatisch.
  Future<void> _deleteAccount() async {
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.controller.deleteAccount(
        password: _passwordController.text,
        deleteLocalData: _deleteLocalData,
      );
      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isDeleting = false;
        _errorMessage = _accountDeletionErrorMessage(error);
      });
    }
  }
}

String _accountDeletionErrorMessage(Object error) {
  if (error is firebase_auth.FirebaseAuthException) {
    if (error.code == 'wrong-password' || error.code == 'invalid-credential') {
      return 'Das Passwort ist nicht korrekt.';
    }
    if (error.code == 'too-many-requests') {
      return 'Zu viele Versuche. Bitte warte und versuche es später erneut.';
    }
  }
  if (error is AccountDeletionException) {
    return switch (error.code) {
      'PASSWORD_REQUIRED' => 'Bitte gib dein aktuelles Passwort ein.',
      'EMAIL_NOT_VERIFIED' => 'Bitte bestätige zuerst deine E-Mail-Adresse.',
      'REAUTH_REQUIRED' =>
        'Die Anmeldung ist nicht mehr aktuell. Bitte versuche es erneut.',
      'NETWORK_ERROR' =>
        'Die Löschung konnte nicht bestätigt werden. Bitte prüfe deine '
            'Verbindung und versuche es erneut.',
      _ => 'Das Konto konnte nicht gelöscht werden. Bitte versuche es später.',
    };
  }
  return 'Das Konto konnte nicht gelöscht werden. Bitte prüfe das Passwort.';
}
