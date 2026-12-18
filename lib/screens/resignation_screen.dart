import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/resignation_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_gradient_header.dart';

class ResignationScreen extends StatefulWidget {
  const ResignationScreen({super.key});

  @override
  State<ResignationScreen> createState() => _ResignationScreenState();
}

class _ResignationScreenState extends State<ResignationScreen> {
  static const Color _primary = Color(0xFF0F766E);
  static const Color _danger = Color(0xFFDC2626);
  static const Color _warning = Color(0xFFD97706);
  static const Color _success = Color(0xFF059669);
  static const Color _info = Color(0xFF2563EB);

  final ResignationService _service = ResignationService();

  bool _loading = true;
  bool _submitting = false;
  Map<String, dynamic>? _current;
  List<dynamic> _history = [];
  int _policyDays = 30;
  String? _error;

  DateTime _resignationDate = DateTime.now();
  DateTime _proposedLwd = DateTime.now().add(const Duration(days: 30));
  String _reason = 'Better Opportunity';
  final TextEditingController _remarksCtrl = TextEditingController();
  String? _pickedFilePath;
  String? _pickedFileName;

  static const List<String> _reasons = [
    'Better Opportunity',
    'Career Growth',
    'Personal Reasons',
    'Relocation',
    'Higher Studies',
    'Health Reasons',
    'Compensation',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getMyResignation();
      if (!mounted) return;
      setState(() {
        _current = res['data'] as Map<String, dynamic>?;
        _history = (res['history'] as List<dynamic>?) ?? [];
        _policyDays = (res['noticePolicyDays'] as num?)?.toInt() ?? 30;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '—';
    final dt = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
    if (dt == null) return '—';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String _isoDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool isLwd}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initial = isLwd ? _proposedLwd : _resignationDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: _primary,
                    onPrimary: Colors.white,
                    surface: Color(0xFF111827),
                  )
                : const ColorScheme.light(
                    primary: _primary,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      if (isLwd) {
        _proposedLwd = picked;
      } else {
        _resignationDate = picked;
      }
    });
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _pickedFilePath = result.files.single.path;
        _pickedFileName = result.files.single.name;
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await _service.submitResignation(
        resignationDate: _isoDate(_resignationDate),
        proposedLastWorkingDate: _isoDate(_proposedLwd),
        reason: _reason,
        remarks: _remarksCtrl.text.trim(),
        documentPath: _pickedFilePath,
      );
      if (!mounted) return;
      _remarksCtrl.clear();
      _pickedFilePath = null;
      _pickedFileName = null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Resignation request submitted successfully'),
          backgroundColor: _success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: _danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _withdraw() async {
    final id = _current?['_id']?.toString();
    if (id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Withdraw Resignation?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: const Text(
          'Are you sure you want to withdraw your pending resignation request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _submitting = true);
    try {
      await _service.withdrawResignation(
        id,
        remarks: 'Withdrawn from mobile portal',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Resignation request withdrawn'),
          backgroundColor: _primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: _danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
        return _success;
      case 'pending approval':
        return _warning;
      case 'notice period':
        return _info;
      case 'rejected':
      case 'withdrawn':
        return _danger;
      default:
        return _primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF6F7FB);
    final surface = isDark ? const Color(0xFF111827) : Colors.white;
    final surfaceMuted =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFEAECEF);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1D26);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);

    final status = _current?['status']?.toString() ?? '';
    final hasActive =
        ['Pending Approval', 'Approved', 'Notice Period'].contains(status);

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Resignation & Exit',
            subtitle: 'Manage resignation, notice & clearances',
            actionIcon: Icons.refresh_rounded,
            actionTooltip: 'Refresh',
            onActionTap: _loadData,
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.8,
                      color: _primary,
                    ),
                  )
                : _error != null && _current == null && _history.isEmpty
                    ? AppEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Unable to Load Exit Details',
                        subtitle: _error!,
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        actionIcon: Icons.refresh_rounded,
                        onAction: _loadData,
                      )
                    : RefreshIndicator(
                        color: _primary,
                        onRefresh: _loadData,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          children: [
                            if (_error != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: _danger.withValues(
                                      alpha: isDark ? 0.16 : 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _danger.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: _danger,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: _danger,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_current != null)
                              _buildCurrentCard(
                                status,
                                isDark: isDark,
                                surface: surface,
                                surfaceMuted: surfaceMuted,
                                border: border,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                              ),
                            if (!hasActive)
                              _buildFormCard(
                                isDark: isDark,
                                surface: surface,
                                surfaceMuted: surfaceMuted,
                                border: border,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                              ),
                            if (_history.length > 1)
                              _buildHistoryCard(
                                isDark: isDark,
                                surface: surface,
                                surfaceMuted: surfaceMuted,
                                border: border,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                              ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentCard(
    String status, {
    required bool isDark,
    required Color surface,
    required Color surfaceMuted,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final clearances = (_current?['clearances'] as List<dynamic>?) ?? [];
    final settlement =
        (_current?['settlement'] as Map<String, dynamic>?) ?? {};
    final hrRemarks = _current?['hrRemarks']?.toString() ?? '';
    final remaining = _current?['remainingNoticeDays'] ?? 0;
    final stColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Exit Request',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: stColor.withValues(alpha: isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: stColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        status.isEmpty ? 'Submitted' : status,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: stColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (status == 'Pending Approval')
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _withdraw,
                  icon: const Icon(Icons.undo_rounded, size: 16),
                  label: const Text('Withdraw'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _danger,
                    side: BorderSide(color: _danger.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Resigned On',
                  value: _fmtDate(_current?['resignationDate']),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 16, color: border),
                _buildInfoRow(
                  icon: Icons.event_outlined,
                  label: 'Proposed LWD',
                  value: _fmtDate(_current?['proposedLastWorkingDate']),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 16, color: border),
                _buildInfoRow(
                  icon: Icons.event_available_rounded,
                  label: 'Approved LWD',
                  value: _fmtDate(_current?['approvedLastWorkingDate']),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 16, color: border),
                _buildInfoRow(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'Remaining Notice',
                  value: '$remaining days',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 16, color: border),
                _buildInfoRow(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'F&F Settlement',
                  value: settlement['status']?.toString() ?? 'Draft',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
            ),
          ),
          if (hrRemarks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _warning.withValues(alpha: isDark ? 0.16 : 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _warning.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.comment_outlined,
                    size: 17,
                    color: _warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'HR Remarks: $hrRemarks',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (clearances.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Exit Clearances',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: surfaceMuted,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Column(
                children: clearances.map((c) {
                  final dept = c['department']?.toString() ?? '';
                  final st = c['status']?.toString() ?? 'Pending';
                  final cleared = st == 'Cleared';
                  final cColor = cleared ? _success : _warning;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          cleared
                              ? Icons.check_circle_rounded
                              : Icons.pending_outlined,
                          size: 17,
                          color: cColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dept,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: cColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            st,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: cColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard({
    required bool isDark,
    required Color surface,
    required Color surfaceMuted,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Submit Resignation Request',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: _info.withValues(alpha: isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _info.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: _info),
                const SizedBox(width: 8),
                Text(
                  'Policy Notice Period: $_policyDays days',
                  style: const TextStyle(
                    color: _info,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDateTile(
                  label: 'Resignation Date',
                  value: _fmtDate(_resignationDate),
                  icon: Icons.calendar_today_rounded,
                  onTap: () => _pickDate(isLwd: false),
                  surfaceMuted: surfaceMuted,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDateTile(
                  label: 'Proposed LWD',
                  value: _fmtDate(_proposedLwd),
                  icon: Icons.event_outlined,
                  onTap: () => _pickDate(isLwd: true),
                  surfaceMuted: surfaceMuted,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _reason,
            dropdownColor: surface,
            style: TextStyle(fontSize: 14, color: textPrimary),
            decoration: InputDecoration(
              labelText: 'Reason',
              labelStyle: TextStyle(color: textSecondary),
              filled: true,
              fillColor: surfaceMuted,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: border),
              ),
            ),
            items: _reasons
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _reason = v);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _remarksCtrl,
            maxLines: 3,
            style: TextStyle(fontSize: 14, color: textPrimary),
            decoration: InputDecoration(
              labelText: 'Remarks / Handover Notes',
              labelStyle: TextStyle(color: textSecondary),
              filled: true,
              fillColor: surfaceMuted,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: border),
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _pickFile,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file_rounded,
                      size: 18, color: _primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pickedFileName ??
                          'Attach Supporting Document (Optional)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _pickedFileName != null
                            ? textPrimary
                            : textSecondary,
                      ),
                    ),
                  ),
                  if (_pickedFileName != null)
                    GestureDetector(
                      onTap: () => setState(() {
                        _pickedFilePath = null;
                        _pickedFileName = null;
                      }),
                      child: Icon(Icons.close_rounded,
                          size: 18, color: textSecondary),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _submitting ? 'Submitting...' : 'Submit Resignation',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required Color surfaceMuted,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: _primary),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard({
    required bool isDark,
    required Color surface,
    required Color surfaceMuted,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Past Resignation Requests',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ..._history.skip(1).map((h) {
            final st = h['status']?.toString() ?? '';
            final stColor = _statusColor(st);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          h['reason']?.toString() ?? 'Resignation Request',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _fmtDate(h['resignationDate']),
                          style: TextStyle(fontSize: 11.5, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: stColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      st,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: stColor,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
