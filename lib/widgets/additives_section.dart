import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/additive.dart';
import '../services/settings_service.dart';
import '../theme.dart';

/// List of food additives (or risky cosmetic ingredients) with their risk.
/// Tap a line to read a short explanation.
class AdditivesSection extends StatelessWidget {
  final List<Additive> additives;
  final bool isCosmetic;

  const AdditivesSection({
    super.key,
    required this.additives,
    required this.isCosmetic,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = SettingsService.instance.languageCode;

    if (additives.isEmpty) {
      return Text(
        isCosmetic ? t.noRiskyIngredients : t.noAdditives,
        style: theme.textTheme.bodyMedium,
      );
    }

    return Column(
      children: [
        for (final a in additives) ...[
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 16),
            shape: const Border(), // no lines when opened
            collapsedShape: const Border(),
            expandedAlignment: AlignmentDirectional.centerStart,
            leading: Container(
              width: 10,
              height: 10,
              color: AppColors.forRisk(a.risk),
            ),
            title: Text(a.name),
            subtitle: isCosmetic
                ? null
                : Text(a.code.toUpperCase(), style: AppTheme.mono(size: 12)),
            trailing: Text(
              riskLabel(t, a.risk),
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.forRisk(a.risk),
              ),
            ),
            children: [
              Text(
                a.description(lang).isEmpty
                    ? t.noDescription
                    : a.description(lang),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          const Divider(),
        ],
      ],
    );
  }
}
