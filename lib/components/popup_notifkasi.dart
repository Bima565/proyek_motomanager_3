import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum PopupNotifType { success, error, warning, info }

class PopupNotifikasi {
  static const Duration _defaultDuration = Duration(seconds: 3);

  static Color _backgroundColor(BuildContext context, PopupNotifType type) {
    switch (type) {
      case PopupNotifType.success:
        return AdaptiveColor.snackBar(context, const Color(0xFF15803D));
      case PopupNotifType.error:
        return AdaptiveColor.snackBar(context, const Color(0xFFB91C1C));
      case PopupNotifType.warning:
        return AdaptiveColor.snackBar(context, const Color(0xFFB45309));
      case PopupNotifType.info:
        return AdaptiveColor.snackBar(context, const Color(0xFF1D4ED8));
    }
  }

  static IconData _icon(PopupNotifType type) {
    switch (type) {
      case PopupNotifType.success:
        return Icons.check_circle_rounded;
      case PopupNotifType.error:
        return Icons.error_outline_rounded;
      case PopupNotifType.warning:
        return Icons.warning_amber_rounded;
      case PopupNotifType.info:
        return Icons.info_outline_rounded;
    }
  }

  static void show(
    BuildContext context, {
    required String message,
    PopupNotifType type = PopupNotifType.info,
    Duration duration = _defaultDuration,
    SnackBarBehavior behavior = SnackBarBehavior.floating,
    ShapeBorder? shape,
    bool showIcon = true,
    Widget? leading,
    TextStyle? textStyle,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: _backgroundColor(context, type),
        duration: duration,
        behavior: behavior,
        shape: shape,
        content: Row(
          children: [
            if (leading != null)
              leading
            else if (showIcon)
              Icon(_icon(type), color: Colors.white, size: 20),
            if (leading != null || showIcon) const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: textStyle ?? const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void showCustom(
    BuildContext context, {
    required Widget content,
    Color backgroundColor = const Color(0xFF15803D),
    Duration duration = _defaultDuration,
    SnackBarBehavior behavior = SnackBarBehavior.floating,
    ShapeBorder? shape,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: backgroundColor,
        duration: duration,
        behavior: behavior,
        shape: shape,
        content: content,
      ),
    );
  }

  static void success(BuildContext context, String message,
      {Duration duration = _defaultDuration}) {
    show(context, message: message, type: PopupNotifType.success, duration: duration);
  }

  static void error(BuildContext context, String message,
      {Duration duration = _defaultDuration}) {
    show(context, message: message, type: PopupNotifType.error, duration: duration);
  }

  static void warning(BuildContext context, String message,
      {Duration duration = _defaultDuration}) {
    show(context, message: message, type: PopupNotifType.warning, duration: duration);
  }

  static void info(BuildContext context, String message,
      {Duration duration = _defaultDuration}) {
    show(context, message: message, type: PopupNotifType.info, duration: duration);
  }
}
