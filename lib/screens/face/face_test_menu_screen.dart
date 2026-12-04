import 'package:flutter/material.dart';
import 'face_enrollment_screen.dart';
import 'face_verify_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Face-specific theme (independent of payroll's indigo AppDesign)
// ─────────────────────────────────────────────────────────────────────────────
class FaceDesign {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 24;

  // Primary — deep teal
  static const Color primary = Color(0xFF0F766E);       // teal-700
  static const Color primaryDark = Color(0xFF115E59);   // teal-800
  static const Color primarySoft = Color(0xFFF0FDFA);   // teal-50
  static const Color primaryLight = Color(0xFF99F6E4);  // teal-200

  // Surfaces
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color bg = Color(0xFFF4F7F6);            // cool mint-tinted bg
  static const Color border = Color(0xFFE3E8E7);

  // Text
  static const Color textPrimary = Color(0xFF13201E);
  static const Color textSecondary = Color(0xFF5C6B69);
  static const Color textMuted = Color(0xFF93A29F);

  // Enroll accent — emerald green
  static const Color enroll = Color(0xFF059669);
  static const Color enrollSoft = Color(0xFFECFDF5);
  static const Color enrollBorder = Color(0xFFA7F3D0);

  // Verify accent — amber/orange (warm contrast to teal)
  static const Color verify = Color(0xFFD97706);
  static const Color verifySoft = Color(0xFFFFFBEB);
  static const Color verifyBorder = Color(0xFFFDE68A);

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: const Color(0xFF0F766E).withOpacity(0.04),
      blurRadius: 14,
      offset: const Offset(0, 4),
      spreadRadius: -2,
    ),
  ];
}

// ─────────────────────────────────────────────────────────────────────────────

class FaceTestMenuScreen extends StatelessWidget {
  const FaceTestMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FaceDesign.bg,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                FaceDesign.md,
                FaceDesign.md,
                FaceDesign.md,
                FaceDesign.xl,
              ),
              children: [
                _sectionHeader('Enrollment'),
                _menuCard(
                  context,
                  icon: Icons.face_retouching_natural_rounded,
                  title: 'Face Enrollment',
                  subtitle: 'Capture 5 samples and register',
                  accent: FaceDesign.enroll,
                  accentSoft: FaceDesign.enrollSoft,
                  accentBorder: FaceDesign.enrollBorder,
                  onTap: () async {
                    final result = await Navigator.push<FaceEnrollmentResult>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FaceEnrollmentScreen(),
                      ),
                    );
                    if (!context.mounted) return;
                    _showResult(context, _describeEnrollment(result));
                  },
                ),
                const SizedBox(height: FaceDesign.sm + 4),
                _sectionHeader('Verification'),
                _menuCard(
                  context,
                  icon: Icons.verified_user_rounded,
                  title: 'Face Verify',
                  subtitle:
                  'Send embedding to /face/verify (check-in / check-out)',
                  accent: FaceDesign.verify,
                  accentSoft: FaceDesign.verifySoft,
                  accentBorder: FaceDesign.verifyBorder,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FaceVerifyScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: FaceDesign.lg),
                _infoBanner(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── HEADER ───────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [FaceDesign.primary, FaceDesign.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(FaceDesign.radiusXl),
        ),
        boxShadow: [
          BoxShadow(
            color: FaceDesign.primary.withOpacity(0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            FaceDesign.md,
            FaceDesign.sm,
            FaceDesign.md,
            FaceDesign.md,
          ),
          child: Row(
            children: [
              Material(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(FaceDesign.radiusSm),
                child: InkWell(
                  borderRadius: BorderRadius.circular(FaceDesign.radiusSm),
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: FaceDesign.sm + 4),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Face · Test & Verify',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Enroll and verify face recognition',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(FaceDesign.radiusSm),
                ),
                child: const Icon(
                  Icons.face_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────── SECTION HEADER ───────────────────────────

  Widget _sectionHeader(String title) => Padding(
    padding: const EdgeInsets.only(
      left: 4,
      bottom: FaceDesign.sm + 2,
      top: FaceDesign.sm,
    ),
    child: Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: FaceDesign.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
      ),
    ),
  );

  // ─────────────────────────── MENU CARD ───────────────────────────

  Widget _menuCard(
      BuildContext context, {
        required IconData icon,
        required String title,
        String? subtitle,
        required Color accent,
        required Color accentSoft,
        required Color accentBorder,
        required VoidCallback onTap,
      }) {
    return Container(
      decoration: BoxDecoration(
        color: FaceDesign.surface,
        borderRadius: BorderRadius.circular(FaceDesign.radiusLg),
        border: Border.all(color: FaceDesign.border, width: 1),
        boxShadow: FaceDesign.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(FaceDesign.radiusLg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(FaceDesign.md),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(FaceDesign.radiusSm),
                    border: Border.all(color: accentBorder, width: 1),
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
                const SizedBox(width: FaceDesign.sm + 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: FaceDesign.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: FaceDesign.textSecondary,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: FaceDesign.sm),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(FaceDesign.radiusSm),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────── INFO BANNER ───────────────────────────

  Widget _infoBanner() {
    return Container(
      padding: const EdgeInsets.all(FaceDesign.md),
      decoration: BoxDecoration(
        color: FaceDesign.primarySoft,
        borderRadius: BorderRadius.circular(FaceDesign.radiusMd),
        border: Border.all(color: FaceDesign.primaryLight, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: FaceDesign.surface,
              borderRadius: BorderRadius.circular(FaceDesign.radiusSm),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: FaceDesign.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: FaceDesign.sm + 2),
          const Expanded(
            child: Text(
              'Make sure your face is well-lit and clearly visible during enrollment and verification.',
              style: TextStyle(
                fontSize: 11.5,
                color: FaceDesign.primaryDark,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── HELPERS ───────────────────────────

  String _describeEnrollment(FaceEnrollmentResult? r) {
    switch (r) {
      case FaceEnrollmentResult.success:
        return 'Enrollment complete ✅';
      case FaceEnrollmentResult.alreadyEnrolled:
        return 'Already enrolled — no changes made.';
      case FaceEnrollmentResult.cancelled:
      case null:
        return 'Enrollment cancelled.';
    }
  }

  void _showResult(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }
}