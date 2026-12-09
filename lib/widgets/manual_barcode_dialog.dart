import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Asks the user to type a barcode (when the camera fails).
/// Returns the barcode, or null if cancelled.
Future<String?> showManualBarcodeDialog(BuildContext context) {
  final t = AppLocalizations.of(context);
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(t.enterBarcode),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: t.barcode,
            prefixIcon: const Icon(Icons.pin_outlined),
          ),
          // EAN-8, UPC (12) and EAN-13 barcodes have 8 to 13 digits.
          validator: (v) => RegExp(r'^\d{8,13}$').hasMatch(v?.trim() ?? '')
              ? null
              : t.invalidBarcode,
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
              Navigator.pop(context, controller.text.trim());
            }
          },
          child: Text(t.search),
        ),
      ],
    ),
  );
}
