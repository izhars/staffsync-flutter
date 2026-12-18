import 'package:flutter/material.dart';
import '../models/onboarding_model.dart';
import '../services/onboarding_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_gradient_header.dart';
import 'onboarding_detail_screen.dart';

class OnboardingDesign {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 8;
  static const double lg = 24;
  static const double xl = 32;

  static const double radiusSm = 12;
  static const double radiusMd = 18;
  static const double radiusLg = 24;
  static const double radiusXl = 28;

  static const Color bg = Color(0xFFF6F7FB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A1D26);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFEAECEF);
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFFCCFBF1);
  static const Color primarySoft = Color(0xFFF0FDFA);

  static const Color success = Color(0xFF10B981);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSoft = Color(0xFFEFF6FF);

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 16,
      offset: const Offset(0, 6),
      spreadRadius: -4,
    ),
  ];

  static List<BoxShadow> get mediumShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 10),
      spreadRadius: -6,
    ),
  ];
}


class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _service = OnboardingService();
  OnboardingModel? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.getMyOnboarding();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : OnboardingDesign.bg;
    final surface = isDark ? const Color(0xFF111827) : OnboardingDesign.surface;
    final border = isDark ? const Color(0xFF1F2937) : OnboardingDesign.border;
    final textPrimary = isDark ? Colors.white : OnboardingDesign.textPrimary;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : OnboardingDesign.textSecondary;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'My Onboarding',
            subtitle: 'Track joining tasks & documents',
            actionIcon: Icons.refresh_rounded,
            actionTooltip: 'Refresh',
            onActionTap: _load,
          ),
          Expanded(
            child: RefreshIndicator(
              color: OnboardingDesign.primary,
              backgroundColor: surface,
              onRefresh: _load,
              child: _buildBody(
                isDark: isDark,
                surface: surface,
                border: border,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody({
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: OnboardingDesign.primary),
      );
    }
    if (_error != null) {
      return AppEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Unable to Load Onboarding',
        subtitle: _error!.replaceFirst('Exception: ', ''),
        accentColor: OnboardingDesign.danger,
        actionLabel: 'Retry',
        actionIcon: Icons.refresh_rounded,
        onAction: _load,
      );
    }
    if (_data == null) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: const AppEmptyState(
              icon: Icons.hourglass_empty_rounded,
              title: 'No Onboarding Assigned',
              subtitle:
                  'Your onboarding has not started yet. Please contact HR.',
              accentColor: OnboardingDesign.primary,
            ),
          ),
        ),
      );
    }
    return _buildHero(
      _data!,
      isDark: isDark,
      surface: surface,
      border: border,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
    );
  }

  Widget _buildHero(
    OnboardingModel o, {
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final start = o.startDate;
    final target = o.targetCompletionDate;
    final surfaceMuted =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);

    final (statusBg, statusFg) = switch (o.status) {
      'pending' => (
          isDark
              ? OnboardingDesign.warning.withValues(alpha: 0.18)
              : OnboardingDesign.warningSoft,
          OnboardingDesign.warning,
        ),
      'in-progress' => (
          isDark
              ? OnboardingDesign.info.withValues(alpha: 0.18)
              : OnboardingDesign.infoSoft,
          OnboardingDesign.info,
        ),
      'completed' => (
          isDark
              ? OnboardingDesign.success.withValues(alpha: 0.18)
              : OnboardingDesign.successSoft,
          OnboardingDesign.success,
        ),
      'cancelled' => (
          isDark
              ? OnboardingDesign.danger.withValues(alpha: 0.18)
              : OnboardingDesign.dangerSoft,
          OnboardingDesign.danger,
        ),
      _ => (surfaceMuted, textSecondary),
    };

    final docItems = o.documentChecklist;
    final taskItems = o.taskChecklist;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // ── Hero card ──
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(OnboardingDesign.radiusLg),
            border: Border.all(color: border),
            boxShadow: OnboardingDesign.mediumShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isDark
                          ? OnboardingDesign.primary.withValues(alpha: 0.2)
                          : OnboardingDesign.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.waving_hand_rounded,
                      color: OnboardingDesign.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.employee?.fullName ?? 'Your Onboarding',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                            letterSpacing: -0.3,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          o.employee?.employeeId ?? '',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: OnboardingDesign.sm),
                  _StatusPill(
                    label: o.status,
                    bg: statusBg,
                    fg: statusFg,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (o.progress / 100).clamp(0, 1),
                        minHeight: 10,
                        backgroundColor: border,
                        valueColor: const AlwaysStoppedAnimation(
                          OnboardingDesign.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${o.progress}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              if (start != null || target != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      if (start != null)
                        Expanded(
                          child: _MetaLine(
                            label: 'Started',
                            value: _fmt(start),
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                          ),
                        ),
                      if (start != null && target != null)
                        Container(width: 1, height: 28, color: border),
                      if (target != null)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: start != null ? 12 : 0),
                            child: _MetaLine(
                              label: 'Target',
                              value: _fmt(target),
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Quick stats ──
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Tasks Completed',
                value:
                    '${taskItems.where((c) => c.completed).length}/${taskItems.length}',
                color: OnboardingDesign.info,
                soft: isDark
                    ? OnboardingDesign.info.withValues(alpha: 0.16)
                    : OnboardingDesign.infoSoft,
                surface: surface,
                border: border,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                icon: Icons.checklist_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Documents Done',
                value:
                    '${docItems.where((c) => c.completed).length}/${docItems.length}',
                color: OnboardingDesign.success,
                soft: isDark
                    ? OnboardingDesign.success.withValues(alpha: 0.16)
                    : OnboardingDesign.successSoft,
                surface: surface,
                border: border,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                icon: Icons.folder_copy_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── CTA ──
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: OnboardingDesign.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(OnboardingDesign.radiusSm),
              ),
            ),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OnboardingDetailScreen(onboardingId: o.id),
                ),
              );
              _load();
            },
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text(
              'Open Onboarding Checklist',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
          ),
        ),
      ],
    );
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

// ===================== SUB-WIDGETS =====================

class _StatusPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _StatusPill({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  final String label;
  final String value;
  final Color textPrimary;
  final Color textSecondary;

  const _MetaLine({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color soft;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.soft,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(OnboardingDesign.radiusMd),
        border: Border.all(color: border),
        boxShadow: OnboardingDesign.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: soft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}