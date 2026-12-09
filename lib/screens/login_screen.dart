import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../routes.dart';
import '../services/auth_service.dart';
import '../widgets/forgot_password_dialog.dart';
import '../widgets/password_field.dart';

/// Login with email + password (Supabase Auth).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    // 1. Validate the form (runs every validator below).
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final error = await AuthService.instance.login(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);

    // 2. Supabase refused (wrong password, no internet…) -> SnackBar
    //    with the message in the user's language.
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorLabel(t, error))));
      return;
    }

    // 3. Logged in: the profile was loaded by AuthService.
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 64, 28, 28),
          children: [
            Text('ScanWise', style: theme.textTheme.labelLarge),
            const SizedBox(height: 48),
            Text(t.loginTitle, style: theme.textTheme.displaySmall),
            const SizedBox(height: 12),
            Text(t.loginSubtitle, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 40),
            const Divider(),
            const SizedBox(height: 32),
            Form(
              key: _formKey,
              child: Column(
                children: [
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
                        (v == null || v.isEmpty) ? t.fieldRequired : null,
                  ),
                ],
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => showForgotPasswordDialog(
                  context,
                  initialEmail: _email.text,
                ),
                child: Text(t.forgotPassword),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(t.login),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
              child: Text(t.noAccount),
            ),
          ],
        ),
      ),
    );
  }
}

/// Email validator (also used by the register screen).
String? validateEmail(String? value, AppLocalizations t) {
  if (value == null || value.trim().isEmpty) return t.fieldRequired;
  final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!emailRegex.hasMatch(value.trim())) return t.invalidEmail;
  return null;
}
