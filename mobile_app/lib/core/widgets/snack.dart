import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Small helpers for consistent feedback.
class Snack {
  Snack._();

  static void ok(String message) => _show(message, Colors.green.shade700);
  static void error(String message) => _show(message, Colors.red.shade700);
  static void info(String message) => _show(message, Colors.blueGrey.shade700);

  /// Shown on the next event-loop turn: callers often do `Snack.ok(..)` then `Get.back()` to close their
  /// dialog, and GetX's `back()` closes an open snackbar instead of the dialog.
  static void _show(String message, Color color) {
    if (Get.context == null) return;
    Timer.run(() => _display(message, color));
  }

  static void _display(String message, Color color) {
    if (Get.context == null) return;
    Get.closeAllSnackbars();
    Get.rawSnackbar(
      message: message,
      backgroundColor: color,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
    );
  }
}
