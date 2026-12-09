import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../screens/login_screen.dart' show validateEmail;
import '../services/auth_service.dart';

/// Asks for an email, then Supabase sends a "reset your password" link.
Future<void> showForgotPasswordDialog(
  BuildContext context, {
  String initialEmail = '',
}) async {
  final t = AppLocalizations.of(context);
  final controller = TextEditingController(text: initialEmail.trim());
  final formKey = GlobalKey<FormState>();

  final email = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(t.resetPasswordTitle),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.resetPasswordBody),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: t.email,
                prefixIcon: const Icon(Icons.mail_outline),
              ),
              validator: (v) => validateEmail(v, t),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        TextButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(context, controller.text);
            }
          },
          child: Text(t.send),
        ),
      ],
    ),
  );
  if (email == null || !context.mounted) return;

  final error = await AuthService.instance.resetPassword(email);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        error == null ? t.resetEmailSent : authErrorLabel(t, error),
      ),
    ),
  );
}
