import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/employee.dart';

class TeamMemberProfileScreen extends StatelessWidget {
  final Employee employee;
  final bool isOnline;
  final VoidCallback onMessage;
  final VoidCallback onAudioCall;
  final VoidCallback onVideoCall;

  const TeamMemberProfileScreen({
    super.key,
    required this.employee,
    this.isOnline = false,
    required this.onMessage,
    required this.onAudioCall,
    required this.onVideoCall,
  });

  static const Color _primary = Color(0xFF4F46E5);
  static const Color _primarySoft = Color(0xFFEEF2FF);
  static const Color _success = Color(0xFF059669);
  static const Color _successSoft = Color(0xFFECFDF5);
  static const Color _info = Color(0xFF2563EB);
  static const Color _infoSoft = Color(0xFFEFF6FF);

  String get _fullName {
    final combined = '${employee.firstName} ${employee.lastName}'.trim();
    if (combined.isNotEmpty) return combined;
    if (employee.name.isNotEmpty) return employee.name;
    return 'Team Member';
  }

  String get _initials {
    final parts = _fullName.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'TM';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _cap(String? value) {
    if (value == null || value.trim().isEmpty) return '—';
    return value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('dd MMM yyyy').format(dt.toLocal());
  }

  String _formatMonthYear(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('MMM yyyy').format(dt.toLocal());
  }

  String _currentTenure(DateTime? doj) {
    if (doj == null) return '—';
    final now = DateTime.now();
    if (doj.isAfter(now)) return 'Upcoming';
    int months = (now.year - doj.year) * 12 + (now.month - doj.month);
    if (now.day < doj.day) months -= 1;
    if (months <= 0) return 'Less than a month';
    final years = months ~/ 12;
    final remMonths = months % 12;
    if (years > 0 && remMonths > 0) return '$years yr${years > 1 ? 's' : ''} $remMonths mo${remMonths > 1 ? 's' : ''}';
    if (years > 0) return '$years yr${years > 1 ? 's' : ''}';
    return '$remMonths mo${remMonths > 1 ? 's' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF6F7FB);
    final surface = isDark ? const Color(0xFF111827) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFEAECEF);
    final textPrimary = isDark ? const Color(0xFFF9FAFB) : const Color(0xFF1A1D26);
    final textSecondary = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    final hasPhoto = employee.profilePicture != null && employee.profilePicture!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Member Profile',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // ── HERO CARD + QUICK ACTIONS ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: _primarySoft,
                      backgroundImage: hasPhoto ? NetworkImage(employee.profilePicture!) : null,
                      child: hasPhoto
                          ? null
                          : Text(
                              _initials,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: _primary,
                              ),
                            ),
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: isOnline ? const Color(0xFF10B981) : const Color(0xFF9CA3AF),
                          shape: BoxShape.circle,
                          border: Border.all(color: surface, width: 2.5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  _fullName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (employee.designation.isNotEmpty) employee.designation,
                    if (employee.department.isNotEmpty) employee.department,
                  ].join(' • ').isNotEmpty
                      ? [
                          if (employee.designation.isNotEmpty) employee.designation,
                          if (employee.department.isNotEmpty) employee.department,
                        ].join(' • ')
                      : _cap(employee.role),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                if (employee.employeeId.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : _primarySoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      employee.employeeId,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: onMessage,
                        icon: const Icon(Icons.chat_bubble_rounded, size: 17),
                        label: const Text(
                          'Message',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    if (false) ...[
                      const SizedBox(width: 10),
                      _circleAction(
                        icon: Icons.call_rounded,
                        label: 'Audio',
                        color: _success,
                        bg: isDark ? _success.withValues(alpha: 0.18) : _successSoft,
                        onTap: onAudioCall,
                      ),
                      const SizedBox(width: 10),
                      _circleAction(
                        icon: Icons.videocam_rounded,
                        label: 'Video',
                        color: _info,
                        bg: isDark ? _info.withValues(alpha: 0.18) : _infoSoft,
                        onTap: onVideoCall,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── BASIC DETAILS ──
          _sectionCard(
            title: 'Basic Details',
            icon: Icons.person_outline_rounded,
            surface: surface,
            border: border,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            children: [
              _infoRow('Employee ID', employee.employeeId.isEmpty ? '—' : employee.employeeId, textPrimary, textSecondary, border),
              _infoRow('Email', employee.email.isEmpty ? '—' : employee.email, textPrimary, textSecondary, border),
              _infoRow('Phone', employee.phone.isEmpty ? '—' : employee.phone, textPrimary, textSecondary, border),
              _infoRow('Role', _cap(employee.role), textPrimary, textSecondary, border),
              _infoRow('Employment Type', _cap(employee.employmentType), textPrimary, textSecondary, border),
              _infoRow('Work Mode', _cap(employee.workMode), textPrimary, textSecondary, border),
              if (employee.workLocation != null && employee.workLocation!.isNotEmpty)
                _infoRow('Work Location', employee.workLocation!, textPrimary, textSecondary, border),
              if (employee.reportingManagerName != null)
                _infoRow('Reporting Manager', employee.reportingManagerName!, textPrimary, textSecondary, border, isLast: true),
            ],
          ),

          const SizedBox(height: 14),

          // ── CURRENT EXPERIENCE ──
          _sectionCard(
            title: 'Current Experience',
            icon: Icons.work_outline_rounded,
            surface: surface,
            border: border,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            children: [
              _infoRow('Current Role', employee.designation.isEmpty ? '—' : employee.designation, textPrimary, textSecondary, border),
              _infoRow('Department', employee.department.isEmpty ? '—' : employee.department, textPrimary, textSecondary, border),
              _infoRow('Date of Joining', _formatDate(employee.dateOfJoining), textPrimary, textSecondary, border),
              _infoRow('Current Tenure', _currentTenure(employee.dateOfJoining), textPrimary, textSecondary, border),
              _infoRow(
                'Total Experience',
                employee.totalExperienceYears != null
                    ? '${employee.totalExperienceYears!.toStringAsFixed(employee.totalExperienceYears! % 1 == 0 ? 0 : 1)} yrs'
                    : '—',
                textPrimary,
                textSecondary,
                border,
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── EDUCATION ──
          _sectionCard(
            title: 'Education',
            icon: Icons.school_outlined,
            surface: surface,
            border: border,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            children: [
              _infoRow(
                'Highest Qualification',
                (employee.highestQualification == null || employee.highestQualification!.isEmpty)
                    ? '—'
                    : employee.highestQualification!,
                textPrimary,
                textSecondary,
                border,
                isLast: true,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── PREVIOUS WORK EXPERIENCE ──
          _sectionCard(
            title: 'Previous Work Experience',
            icon: Icons.history_edu_rounded,
            surface: surface,
            border: border,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            children: [
              if (employee.workExperience.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No previous work experience listed.',
                    style: TextStyle(fontSize: 13, color: textSecondary),
                  ),
                )
              else
                for (int i = 0; i < employee.workExperience.length; i++)
                  _experienceTile(
                    employee.workExperience[i],
                    isDark: isDark,
                    border: border,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    isLast: i == employee.workExperience.length - 1,
                  ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circleAction({
    required IconData icon,
    required String label,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: _primary),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value,
    Color textPrimary,
    Color textSecondary,
    Color border, {
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: textSecondary, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _experienceTile(
    dynamic exp, {
    required bool isDark,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required bool isLast,
  }) {
    final dateRange = (exp.fromDate != null || exp.toDate != null)
        ? '${_formatMonthYear(exp.fromDate)} – ${exp.toDate != null ? _formatMonthYear(exp.toDate) : 'Present'}'
        : null;

    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            exp.designation.isNotEmpty ? exp.designation : 'Role',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            [
              if (exp.companyName.isNotEmpty) exp.companyName,
              if (exp.location != null && exp.location!.isNotEmpty) exp.location!,
            ].join(' • '),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
          if (dateRange != null) ...[
            const SizedBox(height: 4),
            Text(
              dateRange,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _primary,
              ),
            ),
          ],
          if (exp.description != null && exp.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              exp.description!,
              style: TextStyle(fontSize: 12, color: textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
