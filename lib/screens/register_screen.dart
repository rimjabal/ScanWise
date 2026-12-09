import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../routes.dart';
import '../services/auth_service.dart';
import '../widgets/password_field.dart';
import 'login_screen.dart' show validateEmail;

/// Create a Supabase account, then continue to Profile Setup.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;

    final error = await AuthService.instance.register(
      _name.text,
      _email.text,
      _password.text,
    );
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorLabel(t, error))));
      // "Confirm email" is ON in Supabase: back to Login, the user logs in
      // after clicking the link in the email.
      if (error == AuthError.confirmEmailSent) Navigator.pop(context);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.accountCreated)));
    // Remove Login/Register from the stack: the user can't go "back" to them.
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.profileSetup,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
            children: [
              Text(t.registerTitle, style: theme.textTheme.displaySmall),
              const SizedBox(height: 12),
              Text(t.registerSubtitle, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 32),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: t.fullName,
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? t.nameTooShort : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: t.email,
                  prefixIcon: const Icon(Icons.mail_outline),
                ),
                validator: (v) => validateEmail(v, t),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: t.password,
                validator: (v) =>
                    (v == null || v.length < 6) ? t.passwordTooShort : null,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _confirm,
                label: t.confirmPassword,
                validator: (v) =>
                    v != _password.text ? t.passwordsDontMatch : null,
              ),
              const SizedBox(height: 28),
              FilledButton(onPressed: _submit, child: Text(t.createAccount)),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(t.haveAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
