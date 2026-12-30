import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Shows "[message] — Undo" at the bottom of the screen for 4 seconds.
/// Returns true if the user tapped "Undo", false otherwise.
///
/// Used before a delete: the screen hides the item at once, and only
/// deletes it for real when this returns false.
Future<bool> showUndoSnackBar(BuildContext context, String message) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  // A previous "Undo" bar closes: its delete goes ahead.
  messenger.hideCurrentSnackBar();
  final reason = await messenger
      .showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 4),
          // A bar with a button stays open by default: close it by itself.
          persist: false,
          action: SnackBarAction(label: t.undo, onPressed: () {}),
        ),
      )
      .closed;
  return reason == SnackBarClosedReason.action;
}
