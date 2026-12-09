import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Small "Not medical advice — consult a doctor" line, shown under every
/// health warning, the calculator and the meal plans.
class MedicalDisclaimer extends StatelessWidget {
  const MedicalDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.medical_information_outlined,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).notMedicalAdvice,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
