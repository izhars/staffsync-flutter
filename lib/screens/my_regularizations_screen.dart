import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/attendance_api.dart';
import '../widgets/app_empty_state.dart';

class MyRegularizationsScreen extends StatefulWidget {
  const MyRegularizationsScreen({super.key});

  @override
  State<MyRegularizationsScreen> createState() =>
      _MyRegularizationsScreenState();
}

enum _RegFilter { all, pending, approved, rejected }

class _MyRegularizationsScreenState extends State<MyRegularizationsScreen> {
  static const Color _primary = Color(0xFF4F46E5);
  static const Color _success = Color(0xFF059669);
  static const Color _warning = Color(0xFFD97706);
  static const Color _danger = Color(0xFFDC2626);

  final AttendanceService _api = AttendanceService();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  _RegFilter _filter = _RegFilter.all;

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
      final res = await _api.fetchMyRegularizations();
      final raw = (res['regularizations'] ?? res['data'] ?? []) as List<dynamic>;
      final list =
          raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      if (!mounted) return;
      setState(() {
        _items = list;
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
      (r['status'] ?? 'pending').toString().toLowerCase();

  List<Map<String, dynamic>> get _filtered {
    return switch (_filter) {
      _RegFilter.all => _items,
      _RegFilter.pending =>
        _items.where((r) => _statusOf(r) == 'pending').toList(),
      _RegFilter.approved =>
        _items.where((r) => _statusOf(r) == 'approved').toList(),
      _RegFilter.rejected =>
        _items.where((r) => _statusOf(r) == 'rejected').toList(),
    };
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '—';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return raw.toString();
    return DateFormat('dd MMM yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF6F7FB);
    final surface = isDark ? const Color(0xFF111827) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFEAECEF);
    final textPrimary = isDark ? const Color(0xFFF9FAFB) : const Color(0xFF1A1D26);
    final textSecondary = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    final pendingCount = _items.where((r) => _statusOf(r) == 'pending').length;
    final approvedCount = _items.where((r) => _statusOf(r) == 'approved').length;
    final rejectedCount = _items.where((r) => _statusOf(r) == 'rejected').length;
    final visible = _filtered;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Regularizations',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openRequestSheet,
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_calendar_rounded, size: 18),
        label: const Text(
          'Request (Last 15 Days)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                _chip(_RegFilter.all, 'All (${_items.length})', _primary, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_RegFilter.pending, 'Pending ($pendingCount)', _warning, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_RegFilter.approved, 'Approved ($approvedCount)', _success, surface, border, textSecondary),
                const SizedBox(width: 8),
                _chip(_RegFilter.rejected, 'Rejected ($rejectedCount)', _danger, surface, border, textSecondary),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _primary))
                : _error != null
                    ? AppEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Unable to Load Regularizations',
                        subtitle: _error!,
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        onAction: _load,
                      )
                    : visible.isEmpty
                        ? RefreshIndicator(
                            color: _primary,
                            onRefresh: _load,
                            child: LayoutBuilder(
                              builder: (context, constraints) => SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: constraints.maxHeight,
                                  child: const AppEmptyState(
                                    icon: Icons.edit_calendar_outlined,
                                    title: 'No Regularization Requests',
                                    subtitle: 'Your attendance regularization requests will appear here.',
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
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                              itemCount: visible.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) => _buildCard(
                                visible[i],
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

  Future<void> _openRequestSheet() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minDate = today.subtract(const Duration(days: 15));
    DateTime selectedDate = today.subtract(const Duration(days: 1));
    TimeOfDay checkInTime = const TimeOfDay(hour: 9, minute: 30);
    TimeOfDay checkOutTime = const TimeOfDay(hour: 18, minute: 30);
    final reasonCtrl = TextEditingController();
    bool submitting = false;
    String? err;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final textPrimary = isDark ? const Color(0xFFF9FAFB) : const Color(0xFF1A1D26);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Request Regularization',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Eligible for absent or missed punch-in/out in the last 15 days',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_rounded, color: _primary),
                  title: const Text('Attendance Date', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  subtitle: Text(
                    DateFormat('dd MMM yyyy').format(selectedDate),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: textPrimary),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: minDate,
                        lastDate: today,
                      );
                      if (picked != null) setModalState(() => selectedDate = picked);
                    },
                    child: const Text('Change'),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final t = await showTimePicker(context: ctx, initialTime: checkInTime);
                          if (t != null) setModalState(() => checkInTime = t);
                        },
                        icon: const Icon(Icons.login_rounded, size: 16),
                        label: Text('In: ${checkInTime.format(ctx)}'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final t = await showTimePicker(context: ctx, initialTime: checkOutTime);
                          if (t != null) setModalState(() => checkOutTime = t);
                        },
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: Text('Out: ${checkOutTime.format(ctx)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'e.g., Forgot to punch in/out, site work...',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(err!, style: const TextStyle(color: _danger, fontSize: 12.5)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final reason = reasonCtrl.text.trim();
                          if (reason.isEmpty) {
                            setModalState(() => err = 'Please enter a reason');
                            return;
                          }
                          setModalState(() {
                            submitting = true;
                            err = null;
                          });
                          try {
                            final ci = DateTime(
                              selectedDate.year,
                              selectedDate.month,
                              selectedDate.day,
                              checkInTime.hour,
                              checkInTime.minute,
                            );
                            final co = DateTime(
                              selectedDate.year,
                              selectedDate.month,
                              selectedDate.day,
                              checkOutTime.hour,
                              checkOutTime.minute,
                            );
                            final res = await _api.requestRegularization(
                              date: DateFormat('yyyy-MM-dd').format(selectedDate),
                              checkInTime: ci.toIso8601String(),
                              checkOutTime: co.toIso8601String(),
                              reason: reason,
                            );
                            if (res['success'] == true) {
                              if (ctx.mounted) Navigator.pop(ctx);
                              _load();
                            } else {
                              setModalState(() {
                                err = res['message']?.toString() ?? 'Failed to submit';
                                submitting = false;
                              });
                            }
                          } catch (e) {
                            setModalState(() {
                              err = e.toString().replaceFirst('Exception: ', '');
                              submitting = false;
                            });
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: submitting
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Submit Request', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _chip(
    _RegFilter f,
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

  Widget _buildCard(
    Map<String, dynamic> r, {
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final status = _statusOf(r);
    final (Color badgeColor, String badgeLabel) = switch (status) {
      'approved' => (_success, 'APPROVED'),
      'rejected' => (_danger, 'REJECTED'),
      _ => (_warning, 'PENDING'),
    };
    final dateStr = _fmtDate(r['date'] ?? r['attendanceDate'] ?? r['createdAt']);
    final reason = (r['reason'] ?? '').toString().trim();
    final remarks = (r['reviewRemarks'] ?? r['remarks'] ?? '').toString().trim();
    final checkIn = (r['requestedCheckIn'] ?? r['checkInTime'] ?? '').toString().trim();
    final checkOut = (r['requestedCheckOut'] ?? r['checkOutTime'] ?? '').toString().trim();

    return Container(
      padding: const EdgeInsets.all(15),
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
              Icon(Icons.event_note_rounded, size: 18, color: _primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dateStr,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: textPrimary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: badgeColor),
                ),
              ),
            ],
          ),
          if (checkIn.isNotEmpty || checkOut.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (checkIn.isNotEmpty) 'In: $checkIn',
                if (checkOut.isNotEmpty) 'Out: $checkOut',
              ].join(' • '),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary),
            ),
          ],
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              reason,
              style: TextStyle(fontSize: 13, color: textPrimary, height: 1.35),
            ),
          ],
          if (remarks.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Reviewer: $remarks',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: badgeColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
