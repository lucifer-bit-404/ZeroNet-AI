// lib/core/theme.dart
import 'package:flutter/material.dart';

class ZnColors {
  ZnColors._();
  static const Color bg = Color(0xFF0B0F19);
  static const Color panel = Color(0xFF121826);
  static const Color line = Color(0xFF243049);
  static const Color cyan = Color(0xFF00F0FF);
  static const Color cyanDim = Color(0x2600F0FF);
  static const Color amber = Color(0xFFFF9F1C);
  static const Color amberDim = Color(0x26FF9F1C);
  static const Color red = Color(0xFFFF4D4D);
  static const Color green = Color(0xFF3DDC84);
  static const Color text = Color(0xFFE6EDF7);
  static const Color muted = Color(0xFF8A94A6);
}

class ZnTheme {
  ZnTheme._();

  static const TextStyle label = TextStyle(
    color: ZnColors.muted,
    fontSize: 12,
    letterSpacing: 1.5,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle mono = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    color: ZnColors.muted,
  );
}
