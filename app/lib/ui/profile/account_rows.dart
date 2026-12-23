import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

/// Greek text for a Firebase Auth error code; Firebase's own messages are
/// English.
String authErrorText(String code) => switch (code) {
      'invalid-email' => 'Το email δεν είναι σωστό.',
      // Android reports an empty field as channel-error.
      'missing-password' ||
      'channel-error' =>
        'Γράψε το email και τον κωδικό σου.',
      'invalid-credential' ||
      'INVALID_LOGIN_CREDENTIALS' ||
      'user-not-found' ||
      'wrong-password' =>
        'Λάθος email ή κωδικός.',
      'email-already-in-use' =>
        'Υπάρχει ήδη λογαριασμός με αυτό το email. Πάτα «Σύνδεση».',
      'weak-password' => 'Διάλεξε κωδικό με τουλάχιστον 6 χαρακτήρες.',
      'user-disabled' => 'Ο λογαριασμός έχει απενεργοποιηθεί.',
      'too-many-requests' => 'Πολλές προσπάθειες. Δοκίμασε ξανά αργότερα.',
      'network-request-failed' =>
        'Δεν υπάρχει σύνδεση. Έλεγξε το internet και δοκίμασε ξανά.',
      'requires-recent-login' =>
        'Αποσυνδέσου, συνδέσου ξανά και μετά διάγραψε τον λογαριασμό.',
      _ => 'Κάτι πήγε στραβά. Δοκίμασε ξανά. ($code)',
    };

/// Sign in or create account, then log out and delete account once signed
/// in; a disabled row while Firebase has no config on this build.
class AccountRows extends StatelessWidget {
  const AccountRows({super.key, required this.auth});

  final FirebaseAuth? auth;

  @override
  Widget build(BuildContext context) {
    final auth = this.auth;
    if (auth == null) {
      return const ListTile(
        enabled: false,
        leading: Icon(Icons.person_add_alt_outlined),
        title: Text('Σύνδεση'),
        subtitle: Text('Δεν είναι ακόμη διαθέσιμη'),
      );
    }
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      initialData: auth.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          return ListTile(
            leading: const Icon(Icons.person_add_alt_outlined),
            title: const Text('Σύνδεση ή δημιουργία λογαριασμού'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _SignInDialog(auth: auth),
            ),
          );
        }
        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Συνδεδεμένος λογαριασμός'),
              subtitle: Text(user.email ?? user.uid),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Αποσύνδεση'),
              onTap: auth.signOut,
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Διαγραφή λογαριασμού'),
              onTap: () => _confirmDelete(context, user),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, User user) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Διαγραφή λογαριασμού;'),
        content: const Text(
          'Ο λογαριασμός σου διαγράφεται από το Mediahub News. Τα θέματα και '
          'τα αποθηκευμένα άρθρα μένουν σε αυτή τη συσκευή.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Άκυρο'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Διαγραφή'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      // Firebase refuses without a recent sign-in.
      messenger.showSnackBar(SnackBar(
        content: Text(authErrorText(e.code)),
      ));
    }
  }
}

class _SignInDialog extends StatefulWidget {
  const _SignInDialog({required this.auth});

  final FirebaseAuth auth;

  @override
  State<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<_SignInDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool create}) async {
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      if (create) {
        await widget.auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await widget.auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = authErrorText(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Σύνδεση'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _email,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Κωδικός'),
            onSubmitted: _busy ? null : (_) => _submit(create: false),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => _submit(create: true),
          child: const Text('Δημιουργία λογαριασμού'),
        ),
        FilledButton(
          onPressed: _busy ? null : () => _submit(create: false),
          child: const Text('Σύνδεση'),
        ),
      ],
    );
  }
}
