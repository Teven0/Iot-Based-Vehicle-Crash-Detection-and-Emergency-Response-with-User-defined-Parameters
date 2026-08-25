import 'package:flutter/material.dart';

class AppTheme {
  // ================= COLORS =================
  static const bg           = Color(0xFFF5F7FA);
  static const surface      = Color(0xFFFFFFFF);
  static const surfaceAlt   = Color(0xFFF0F3F8);
  static const border       = Color(0xFFE2E8F2);
  static const borderStrong = Color(0xFFCBD5E1);

  // 🔴 DARK RED THEME
  static const primary      = Color(0xFF7F1D1D); // deep red
  static const primarySoft  = Color(0xFFFEF2F2);
  static const primaryLight = Color(0xFFFCA5A5);

  static const danger       = Color(0xFFDC2626);
  static const dangerSoft   = Color(0xFFFEF2F2);
  static const dangerLight  = Color(0xFFFECACA);

  static const success      = Color(0xFF16A34A);
  static const successSoft  = Color(0xFFF0FDF4);
  static const successLight = Color(0xFFBBF7D0);

  static const warning      = Color(0xFFD97706);
  static const warningSoft  = Color(0xFFFFFBEB);

  static const textPrimary  = Color(0xFF0F172A);
  static const textSecond   = Color(0xFF475569);
  static const textMuted    = Color(0xFF94A3B8);

  // ================= FONT =================
  static const String fontFamily = 'Poppins';

  // ================= TEXT STYLES =================
  static TextStyle display(double size) => TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.3,
      );

  static TextStyle label(double size,
      {Color? color, FontWeight? weight}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight ?? FontWeight.w600,
        color: color ?? textPrimary,
        letterSpacing: 0.1,
      );

  static TextStyle body(double size, {Color? color}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w400,
        color: color ?? textSecond,
        height: 1.5,
      );

  static TextStyle caps(double size, {Color? color}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color ?? textMuted,
        letterSpacing: 1.2,
      );

  // ================= BORDER RADIUS =================
  static const r8  = BorderRadius.all(Radius.circular(8));
  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r14 = BorderRadius.all(Radius.circular(14));
  static const r16 = BorderRadius.all(Radius.circular(16));

  // ================= SHADOWS =================
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0xFF0F172A).withOpacity(0.06),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0xFF0F172A).withOpacity(0.03),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static List<BoxShadow> dangerShadow = [
    BoxShadow(
      color: Color(0xFFDC2626).withOpacity(0.12),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];
}