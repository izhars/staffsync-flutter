import 'package:flutter/material.dart';

class AssistantPalette {
  final bool isDark;

  const AssistantPalette(this.isDark);

  static const Color brand = Color(0xFF0F766E);
  static const Color brandLight = Color(0xFF14B8A6);
  static const Color brandDeep = Color(0xFF115E59);

  Color get bg => isDark ? const Color(0xFF090D16) : const Color(0xFFF8FAFC);
  Color get surface => isDark ? const Color(0xFF111827) : Colors.white;
  Color get surfaceElevated =>
      isDark ? const Color(0xFF172033) : const Color(0xFFF1F5F9);
  Color get surfaceSubtle =>
      isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
  Color get border =>
      isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0);
  Color get borderStrong =>
      isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
  Color get textPrimary =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  Color get textSecondary =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  Color get textMuted =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
  Color get codeBg =>
      isDark ? const Color(0xFF0B1120) : const Color(0xFF0F172A);
  Color get chipBg =>
      isDark ? brand.withValues(alpha: 0.14) : const Color(0xFFF0FDFA);
  Color get chipBorder =>
      isDark ? brandLight.withValues(alpha: 0.3) : brand.withValues(alpha: 0.25);
  Color get accentText => isDark ? brandLight : brand;
}
