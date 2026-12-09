import 'package:flutter/widgets.dart';

import '../../services/settings_service.dart';

/// Small helper used by every effect widget.
///
/// Motion is reduced when the user enabled "Reduce motion" in our Settings
/// screen OR in the phone accessibility settings.
class Motion {
  static bool isReduced(BuildContext context) {
    final fromPhone = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return fromPhone || SettingsService.instance.reduceMotion.value;
  }
}
