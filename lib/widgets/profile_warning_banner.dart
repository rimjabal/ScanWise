import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/score_result.dart';
import '../theme.dart';

/// Solid red banner listing why the product doesn't fit the user's profile.
class ProfileWarningBanner extends StatelessWidget {
  final List<ProfileNote> conflicts;
  const ProfileWarningBanner({super.key, required this.conflicts});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    const white = TextStyle(color: Colors.white, fontSize: 14, height: 1.4);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bad,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_outlined, color: Colors.white),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.notForYou,
                  style: white.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                for (final c in conflicts)
                  Text('· ${noteLabel(t, c.type)}', style: white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
