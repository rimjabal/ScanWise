import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../services/additive_service.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';

/// First screen: shows the logo, loads data, then decides where to go:
/// Home if a Supabase session is saved on the phone, otherwise Login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    // Load the local additive / cosmetic databases while the logo shows.
    await Future.wait([
      AdditiveService.instance.load(),
      Future.delayed(const Duration(milliseconds: 1400)),
    ]);

    String next = AppRoutes.login;
    if (AuthService.instance.hasSession) {
      // Profile from Supabase (or the local copy when offline),
      // then send the scans made offline.
      await ProfileService.instance.load();
      unawaited(StorageService.instance.sync()); // runs in the background
      next = AppRoutes.home;
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, next);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(flex: 3),
              Text('ScanWise', style: theme.textTheme.displayLarge),
              const SizedBox(height: 16),
              Container(height: 1, width: 64, color: theme.dividerColor),
              const SizedBox(height: 16),
              Text(t.splashTagline, style: theme.textTheme.bodyLarge),
              const Spacer(flex: 4),
              // The 4 score colors as a quiet signature.
              Row(
                children: [
                  for (final c in [
                    AppColors.excellent,
                    AppColors.good,
                    AppColors.poor,
                    AppColors.bad,
                  ])
                    Container(width: 24, height: 4, color: c),
                ],
              ),
              const SizedBox(height: 12),
              Text('0 — 100', style: AppTheme.mono(size: 13)),
              const SizedBox(height: 24),
              // Author credit.
              Text(t.madeBy('Rim Jabal'), style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
