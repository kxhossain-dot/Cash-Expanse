import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart' as acrylic;
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

const List<String> kWindowEffects = ['solid', 'mica', 'acrylic'];

bool get isDesktopPlatform =>
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;

Future<void> applyWindowEffect(
  String effectName, {
  required bool isDark,
}) async {
  if (!Platform.isWindows) return;

  final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFEEF4FB);

  acrylic.WindowEffect effect;
  switch (effectName) {
    case 'mica':
      effect = acrylic.WindowEffect.mica;
      break;
    case 'acrylic':
      effect = acrylic.WindowEffect.acrylic;
      break;
    default:
      effect = acrylic.WindowEffect.solid;
  }

  try {
    await acrylic.Window.setEffect(
      effect: effect,
      color: effect == acrylic.WindowEffect.acrylic
          ? bgColor.withValues(alpha: isDark ? 0.78 : 0.84)
          : bgColor,
      dark: isDark,
    );
  } catch (_) {
    try {
      await acrylic.Window.setEffect(
        effect: acrylic.WindowEffect.solid,
        color: bgColor,
        dark: isDark,
      );
    } catch (_) {
      // Never crash on older Windows builds or VM graphics drivers.
    }
  }
}

Future<void> configureDesktopWindow() async {
  if (!Platform.isWindows) return;

  await windowManager.ensureInitialized();

  final display = await screenRetriever.getPrimaryDisplay();
  final workArea = display.visibleSize ?? display.size;

  // Compact default window for laptops & desktops
  final initialWidth = math.min(1040.0, workArea.width * 0.90);
  final initialHeight = math.min(680.0, workArea.height * 0.88);
  final minWidth = math.min(680.0, workArea.width * 0.75);
  final minHeight = math.min(480.0, workArea.height * 0.72);

  try {
    await acrylic.Window.initialize();
    await applyWindowEffect('solid', isDark: false);
  } catch (_) {
    // Safe fallback if flutter_acrylic cannot initialize.
  }

  final options = WindowOptions(
    size: Size(initialWidth, initialHeight),
    minimumSize: Size(minWidth, minHeight),
    center: true,
    title: 'Cash Expense',
  );

  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
    await windowManager.focus();
  });
}
