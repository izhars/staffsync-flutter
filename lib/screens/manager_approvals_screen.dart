import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/manager_approval_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_gradient_header.dart';

class ManagerApprovalsScreen extends StatefulWidget {
  const ManagerApprovalsScreen({super.key});

  @override
  State<ManagerApprovalsScreen> createState() => _ManagerApprovalsScreenState();
}

enum _ApprovalTab { leaves, regularizations, comboOffs, expenses, resignations }

class _ManagerApprovalsScreenState extends State<ManagerApprovalsScreen> {
  static const Color _primary = Color(0xFF0F766E);
  static const Color _success = Color(0xFF059669);
  static const Color _danger = Color(0xFFDC2626);
  static const Color _warning = Color(0xFFD97706);

  final ManagerApprovalService _service = ManagerApprovalService();
  final AuthService _auth = AuthService();

  bool _loading = true;
  String? _error;
  bool _isHrOrAdmin = false;
  _ApprovalTab _tab = _ApprovalTab.leaves;

  List<Map<String, dynamic>> _leaves = [];
  List<Map<String, dynamic>> _regularizations = [];
  List<Map<String, dynamic>> _comboOffs = [];
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _resignations = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final role =
          (await _auth.getUserRole())?.toLowerCase().trim() ?? 'employee';
      final hrAdmin = role == 'hr_admin' ||
          role == 'superadmin' ||
          role == 'platform_superadmin' ||
          role == 'platform_admin' ||
          role == 'finance';

      final canLeave = hrAdmin || await _auth.hasManagerPermission('approve_leave');
      final canReg = hrAdmin || await _auth.hasManagerPermission('approve_regularization');
      final canCombo = hrAdmin || await _auth.hasManagerPermission('approve_combo_off');

      final futures = <Future<List<Map<String, dynamic>>>>[
        canLeave
            ? _service.getPendingLeaves().catchError((_) => <Map<String, dynamic>>[])
            : Future.value(<Map<String, dynamic>>[]),
        canReg
            ? _service
                .getPendingRegularizations()
                .catchError((_) => <Map<String, dynamic>>[])
            : Future.value(<Map<String, dynamic>>[]),
        canCombo
            ? _service
                .getPendingComboOffs()
                .catchError((_) => <Map<String, dynamic>>[])
            : Future.value(<Map<String, dynamic>>[]),
        if (hrAdmin)
          _service
              .getPendingExpenses()
              .catchError((_) => <Map<String, dynamic>>[]),
        if (hrAdmin)
          _service
              .getPendingResignations()
              .catchError((_) => <Map<String, dynamic>>[]),
      ];

      final results = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        _isHrOrAdmin = hrAdmin;
        _leaves = results[0];
        _regularizations = results[1];
        _comboOffs = results[2];
        _expenses = hrAdmin && results.length > 3 ? results[3] : [];
        _resignations = hrAdmin && results.length > 4 ? results[4] : [];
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

  Future<void> _handleReview({
    required String itemTitle,
    required bool approve,
    required Future<void> Function(String remarks) submit,
  }) async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          '${approve ? 'Approve' : 'Reject'} Request',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(itemTitle, style: const TextStyle(fontSize: 13.5)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: approve ? 'Remarks (optional)' : 'Reason / Remarks',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? _success : _danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    final remarks = ctrl.text;
    ctrl.dispose();
    if (confirmed != true) return;

    try {
      await submit(remarks);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request ${approve ? 'approved' : 'rejected'}'),
          backgroundColor: approve ? _success : _warning,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action failed: $e'),
          backgroundColor: _danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _empName(dynamic emp) {
    if (emp is Map) {
      final full = emp['fullName']?.toString();
      if (full != null && full.trim().isNotEmpty) return full.trim();
      final combined =
          '${emp['firstName'] ?? ''} ${emp['lastName'] ?? ''}'.trim();
      if (combined.isNotEmpty) return combined;
      return emp['employeeId']?.toString() ?? 'Employee';
    }
    return 'Employee';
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
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1D26);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);

    final totalPending = _leaves.length +
        _regularizations.length +
        _comboOffs.length +
        _expenses.length +
        _resignations.length;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Approvals Center',
            subtitle: '$totalPending pending requests across your team',
            actionIcon: Icons.refresh_rounded,
            actionTooltip: 'Refresh',
            onActionTap: _loadAll,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                _tabChip(
                  _ApprovalTab.leaves,
                  'Leaves (${_leaves.length})',
                  surface,
                  border,
                  textSecondary,
                ),
                const SizedBox(width: 8),
                _tabChip(
                  _ApprovalTab.regularizations,
                  'Regularize (${_regularizations.length})',
                  surface,
                  border,
                  textSecondary,
                ),
                const SizedBox(width: 8),
                _tabChip(
                  _ApprovalTab.comboOffs,
                  'Comp-Off (${_comboOffs.length})',
                  surface,
                  border,
                  textSecondary,
                ),
                if (_isHrOrAdmin) ...[
                  const SizedBox(width: 8),
                  _tabChip(
                    _ApprovalTab.expenses,
                    'Expenses (${_expenses.length})',
                    surface,
                    border,
                    textSecondary,
                  ),
                  const SizedBox(width: 8),
                  _tabChip(
                    _ApprovalTab.resignations,
                    'Resignations (${_resignations.length})',
                    surface,
                    border,
                    textSecondary,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _primary),
                  )
                : _error != null
                    ? AppEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Unable to Load Approvals',
                        subtitle: _error!,
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        onAction: _loadAll,
                      )
                    : _buildActiveList(
                        isDark: isDark,
                        surface: surface,
                        border: border,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
          ),
        ],
      ),
    );
  }

  Widget _tabChip(
    _ApprovalTab t,
    String label,
    Color surface,
    Color border,
    Color textSecondary,
  ) {
    final selected = _tab == t;
    return InkWell(
      onTap: () => setState(() => _tab = t),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _primary : surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? _primary : border),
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

  Widget _buildActiveList({
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final items = switch (_tab) {
      _ApprovalTab.leaves => _leaves,
      _ApprovalTab.regularizations => _regularizations,
      _ApprovalTab.comboOffs => _comboOffs,
      _ApprovalTab.expenses => _expenses,
      _ApprovalTab.resignations => _resignations,
    };

    if (items.isEmpty) {
      return RefreshIndicator(
        color: _primary,
        onRefresh: _loadAll,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: const AppEmptyState(
                icon: Icons.task_alt_rounded,
                title: 'All Caught Up!',
                subtitle: 'No pending requests in this category.',
                accentColor: _success,
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _primary,
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _buildApprovalCard(
          items[i],
          isDark: isDark,
          surface: surface,
          border: border,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
        ),
      ),
    );
  }

  Widget _buildApprovalCard(
    Map<String, dynamic> item, {
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final id = (item['_id'] ?? item['id'] ?? '').toString();
    final emp = _empName(item['employee'] ?? item['user']);
    String badge = '';
    String subtitle = '';
    String detail = '';

    switch (_tab) {
      case _ApprovalTab.leaves:
        badge = (item['leaveType'] ?? 'Leave').toString().toUpperCase();
        subtitle =
            '${_fmtDate(item['startDate'])} → ${_fmtDate(item['endDate'])}';
        detail = (item['reason'] ?? '').toString();
      case _ApprovalTab.regularizations:
        badge = 'REGULARIZE';
        subtitle = _fmtDate(item['date'] ?? item['attendanceDate']);
        detail = (item['reason'] ?? '').toString();
      case _ApprovalTab.comboOffs:
        badge = 'COMP-OFF';
        subtitle = _fmtDate(item['workDate'] ?? item['date']);
        detail = (item['reason'] ?? '').toString();
      case _ApprovalTab.expenses:
        final amount = item['amount'] ?? 0;
        badge = '₹$amount';
        subtitle = (item['categoryName'] ?? item['category'] ?? 'Expense')
            .toString();
        detail = (item['description'] ?? item['title'] ?? '').toString();
      case _ApprovalTab.resignations:
        final empDisplay = item['employeeName']?.toString();
        badge = 'RESIGNATION';
        subtitle =
            '${empDisplay != null && empDisplay.isNotEmpty ? '$empDisplay · ' : ''}LWD: ${_fmtDate(item['proposedLastWorkingDate'])}';
        detail = (item['reason'] ?? item['comments'] ?? '').toString();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  emp,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: _primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
          if (detail.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              detail,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: textPrimary, height: 1.4),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: id.isEmpty
                      ? null
                      : () => _handleReview(
                            itemTitle: '$emp · $badge ($subtitle)',
                            approve: false,
                            submit: (remarks) => _submitReview(id, false, remarks),
                          ),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _danger,
                    side: BorderSide(color: _danger.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: id.isEmpty
                      ? null
                      : () => _handleReview(
                            itemTitle: '$emp · $badge ($subtitle)',
                            approve: true,
                            submit: (remarks) => _submitReview(id, true, remarks),
                          ),
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _submitReview(String id, bool approve, String remarks) {
    switch (_tab) {
      case _ApprovalTab.leaves:
        return _service.reviewLeave(id, approve: approve, remarks: remarks);
      case _ApprovalTab.regularizations:
        return _service.reviewRegularization(
          id,
          approve: approve,
          reviewRemarks: remarks,
        );
      case _ApprovalTab.comboOffs:
        return _service.reviewComboOff(id, approve: approve, remarks: remarks);
      case _ApprovalTab.expenses:
        return _service.reviewExpense(id, approve: approve, comments: remarks);
      case _ApprovalTab.resignations:
        return _service.reviewResignation(id, approve: approve, remarks: remarks);
    }
  }
}
