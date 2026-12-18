import 'package:flutter/material.dart';
import '../services/manager_approval_service.dart';
import '../widgets/app_empty_state.dart';

class TeamAttendanceScreen extends StatefulWidget {
  const TeamAttendanceScreen({super.key});

  @override
  State<TeamAttendanceScreen> createState() => _TeamAttendanceScreenState();
}

enum _AttendanceFilter { all, present, late, onLeave, absent }

class _TeamAttendanceScreenState extends State<TeamAttendanceScreen> {
  static const Color _primary = Color(0xFF4F46E5);
  static const Color _success = Color(0xFF059669);
  static const Color _warning = Color(0xFFD97706);
  static const Color _info = Color(0xFF2563EB);
  static const Color _danger = Color(0xFFDC2626);

  final ManagerApprovalService _service = ManagerApprovalService();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  String _dateLabel = '';
  List<Map<String, dynamic>> _records = [];
  _AttendanceFilter _filter = _AttendanceFilter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getTodayTeamAttendance();
      final list = (res['attendance'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _records = list;
        _dateLabel = (res['date'] ?? '').toString();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _statusOf(Map<String, dynamic> r) =>
      (r['status'] ?? 'absent').toString().toLowerCase();

  bool _isPresent(Map<String, dynamic> r) {
    final s = _statusOf(r);
    return s == 'present' || s == 'late' || s == 'half-day' || r['checkIn'] != null;
  }

  bool _isLate(Map<String, dynamic> r) =>
      r['isLate'] == true || _statusOf(r) == 'late';

  bool _isOnLeave(Map<String, dynamic> r) {
    final s = _statusOf(r);
    return s == 'on-leave' || s == 'combo-off';
  }

  bool _isAbsent(Map<String, dynamic> r) => _statusOf(r) == 'absent';

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    return _records.where((r) {
      final matchFilter = switch (_filter) {
        _AttendanceFilter.all => true,
        _AttendanceFilter.present => _isPresent(r),
        _AttendanceFilter.late => _isLate(r),
        _AttendanceFilter.onLeave => _isOnLeave(r),
        _AttendanceFilter.absent => _isAbsent(r),
      };
      if (!matchFilter) return false;
      if (q.isEmpty) return true;
      final emp = (r['employee'] as Map?) ?? const {};
      final name = (emp['name'] ?? '').toString().toLowerCase();
      final empId = (emp['employeeId'] ?? '').toString().toLowerCase();
      final dept = (emp['department'] ?? '').toString().toLowerCase();
      return name.contains(q) || empId.contains(q) || dept.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF6F7FB);
    final surface = isDark ? const Color(0xFF111827) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFEAECEF);
    final textPrimary = isDark ? const Color(0xFFF9FAFB) : const Color(0xFF1A1D26);
    final textSecondary = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    final totalCount = _records.length;
    final presentCount = _records.where(_isPresent).length;
    final lateCount = _records.where(_isLate).length;
    final leaveCount = _records.where(_isOnLeave).length;
    final absentCount = _records.where(_isAbsent).length;
    final items = _filtered;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(
              'Team Attendance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            if (_dateLabel.isNotEmpty)
              Text(
                _dateLabel,
                style: TextStyle(fontSize: 11, color: textSecondary, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: textPrimary),
            onPressed: _load,
            tooltip: 'Refresh',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: border),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: textPrimary, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Search by name, ID or department...',
                hintStyle: TextStyle(color: textSecondary, fontSize: 13),
                prefixIcon: Icon(Icons.search_rounded, color: textSecondary, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, color: textSecondary, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: border),
                ),
              ),
            ),
          ),

          // Filter Chips with Counts
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                _chip(_AttendanceFilter.all, 'All ($totalCount)', _primary, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_AttendanceFilter.present, 'Present ($presentCount)', _success, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_AttendanceFilter.late, 'Late ($lateCount)', _warning, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_AttendanceFilter.onLeave, 'On Leave ($leaveCount)', _info, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_AttendanceFilter.absent, 'Absent ($absentCount)', _danger, surface, border, textSecondary),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _primary))
                : _error != null
                    ? AppEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Unable to Load Team Attendance',
                        subtitle: _error!,
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        onAction: _load,
                      )
                    : items.isEmpty
                        ? RefreshIndicator(
                            color: _primary,
                            onRefresh: _load,
                            child: LayoutBuilder(
                              builder: (context, constraints) => SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: constraints.maxHeight,
                                  child: const AppEmptyState(
                                    icon: Icons.groups_outlined,
                                    title: 'No Records Found',
                                    subtitle: 'No team members match the current filter.',
                                    accentColor: _primary,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            color: _primary,
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                              itemCount: items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) => _buildMemberCard(
                                items[i],
                                isDark: isDark,
                                surface: surface,
                                border: border,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _chip(
    _AttendanceFilter f,
    String label,
    Color accent,
    Color surface,
    Color border,
    Color textSecondary,
  ) {
    final selected = _filter == f;
    return InkWell(
      onTap: () => setState(() => _filter = f),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent : surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? accent : border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildMemberCard(
    Map<String, dynamic> r, {
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final emp = (r['employee'] as Map?) ?? const {};
    final name = (emp['name'] ?? 'Employee').toString().trim();
    final empId = (emp['employeeId'] ?? '').toString();
    final dept = (emp['department'] ?? '').toString();
    final status = _statusOf(r);
    final isLate = r['isLate'] == true;
    final lateBy = (r['lateBy'] as num?)?.toInt() ?? 0;
    final checkIn = r['checkIn'] is Map ? r['checkIn'] as Map : null;
    final checkOut = r['checkOut'] is Map ? r['checkOut'] as Map : null;
    final workHours = (r['workHours'] as num?)?.toDouble() ?? 0;

    final (String badgeText, Color badgeColor) = switch (status) {
      'present' => isLate ? ('Late (${lateBy}m)', _warning) : ('Present', _success),
      'late' => ('Late (${lateBy}m)', _warning),
      'half-day' => ('Half Day', _warning),
      'on-leave' => ('On Leave', _info),
      'combo-off' => ('Comp-Off', _info),
      'holiday' => ('Holiday', _primary),
      'weekend' => ('Weekend', textSecondary),
      _ => ('Absent', _danger),
    };

    final parts = name.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? 'E'
        : parts.length == 1
            ? parts[0][0].toUpperCase()
            : '${parts[0][0]}${parts[1][0]}'.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: badgeColor.withValues(alpha: 0.14),
                child: Text(
                  initials,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: badgeColor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? empId : name,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [if (empId.isNotEmpty) empId, if (dept.isNotEmpty && dept != 'N/A') dept].join(' • '),
                      style: TextStyle(fontSize: 12, color: textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: badgeColor),
                ),
              ),
            ],
          ),
          if (checkIn != null || workHours > 0) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: border),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.login_rounded, size: 14, color: _success),
                const SizedBox(width: 4),
                Text(
                  'In: ${checkIn?['time'] ?? '—'}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textPrimary),
                ),
                const SizedBox(width: 14),
                Icon(Icons.logout_rounded, size: 14, color: _danger),
                const SizedBox(width: 4),
                Text(
                  'Out: ${checkOut?['time'] ?? 'Active'}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textPrimary),
                ),
                const Spacer(),
                Text(
                  '${workHours.toStringAsFixed(1)}h',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _primary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
