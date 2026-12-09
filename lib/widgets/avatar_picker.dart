import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../services/profile_service.dart';
import '../theme.dart';

/// The round profile photo of the drawer header.
/// Tap it to take a new photo or pick one from the gallery: it is uploaded
/// to the Supabase "avatars" bucket.
class AvatarPicker extends StatefulWidget {
  const AvatarPicker({super.key});

  @override
  State<AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<AvatarPicker> {
  bool _uploading = false;

  Future<void> _change() async {
    final t = AppLocalizations.of(context);

    // 1. Camera or gallery?
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(t.takePhoto),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(t.gallery),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    // 2. Small square photo = fast upload.
    final photo = await ImagePicker().pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (photo == null || !mounted) return;

    // 3. Upload to Supabase Storage.
    setState(() => _uploading = true);
    String message;
    try {
      await ProfileService.instance.uploadAvatar(File(photo.path));
      message = t.photoUpdated;
    } catch (_) {
      message = t.photoUploadFailed;
    }
    if (!mounted) return;
    setState(() => _uploading = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = ProfileService.instance.current;
    final url = user?.avatarUrl;

    return GestureDetector(
      onTap: _uploading ? null : _change,
      child: CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.excellent,
        // The photo if there is one, else the initials.
        backgroundImage: url != null ? NetworkImage(url) : null,
        child: _uploading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : url == null
            ? Text(
                user?.initials ?? '?',
                style: AppTheme.mono(size: 18, color: Colors.white),
              )
            : null,
      ),
    );
  }
}
