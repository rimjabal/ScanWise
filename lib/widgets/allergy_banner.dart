import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../theme.dart';

/// Full-width warning at the very top of the product screen.
///  - red   : the product CONTAINS one of the user's allergens
///  - amber : it MAY CONTAIN TRACES of one
class AllergyBanner extends StatelessWidget {
  final List<String> allergens; // Allergen names or custom allergies
  final bool tracesOnly;

  const AllergyBanner({
    super.key,
    required this.allergens,
    this.tracesOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final names = allergens.map((a) => allergenLabel(t, a)).join(', ');
    const white = TextStyle(color: Colors.white, fontSize: 14, height: 1.4);

    return Container(
      width: double.infinity,
      color: tracesOnly ? AppColors.poor : AppColors.bad,
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            tracesOnly ? Icons.info_outline : Icons.dangerous_outlined,
            color: Colors.white,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tracesOnly ? t.allergyTracesTitle : t.allergyContainsTitle,
                  style: white.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(names, style: white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
