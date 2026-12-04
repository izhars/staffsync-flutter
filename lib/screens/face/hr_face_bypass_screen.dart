import 'package:flutter/material.dart';
import '../../services/employee_service.dart';
import '../../services/face_service.dart';

String _formatBypassExpiry(DateTime dt) {
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$d/$m/${local.year} $h:$min';
}

/// Shared modal bottom sheet to enable, extend, or revoke a temporary
/// GPS-only face verification bypass (used by both employee self-service and HR).
Future<void> showFaceBypassBottomSheet({
  required BuildContext context,
  required String displayName,
  required DateTime? activeUntil,
  required String? existingReason,
  required Future<Map<String, dynamic>> Function({
    required bool enabled,
    required int durationHours,
    required String reason,
  }) onSubmit,
  Future<void> Function()? onSuccess,
}) async {
  final isActive =
      activeUntil != null && activeUntil.toLocal().isAfter(DateTime.now());
  int durationHours = 24;
  final reasonController = TextEditingController(text: existingReason ?? '');
  bool saving = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> submit(bool enabled) async {
            setSheetState(() => saving = true);
            try {
              final res = await onSubmit(
                enabled: enabled,
                durationHours: durationHours,
                reason: reasonController.text.trim(),
              );
              if (!context.mounted) return;
              if (res['success'] == true) {
                if (sheetContext.mounted) {
                  Navigator.of(sheetContext).pop();
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      enabled
                          ? 'Location-only punch allowed for $displayName (${durationHours}h).'
                          : 'Face verification restored for $displayName.',
                    ),
                    backgroundColor:
                        enabled ? const Color(0xFF16A34A) : const Color(0xFF2563EB),
                  ),
                );
                if (onSuccess != null) {
                  await onSuccess();
                }
              } else {
                setSheetState(() => saving = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      (res['message'] ?? 'Failed to update face bypass').toString(),
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            } catch (e) {
              if (!context.mounted) return;
              setSheetState(() => saving = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Location-Only Face Bypass',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: saving ? null : () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Allow $displayName to punch in/out using GPS Geo-Fence only without face verification.',
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
                ),
                if (isActive) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Currently active until ${_formatBypassExpiry(activeUntil)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Bypass Duration',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: durationHours,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 12, child: Text("12 Hours (Today's shift)")),
                    DropdownMenuItem(value: 24, child: Text('24 Hours (1 Day)')),
                    DropdownMenuItem(value: 72, child: Text('3 Days')),
                    DropdownMenuItem(value: 168, child: Text('7 Days')),
                  ],
                  onChanged: saving
                      ? null
                      : (val) {
                          if (val != null) setSheetState(() => durationHours = val);
                        },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Reason',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: reasonController,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'e.g. Front camera issue / lighting exception',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (isActive)
                      TextButton(
                        onPressed: saving ? null : () => submit(false),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                        ),
                        child: const Text('Revoke Bypass'),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: saving ? null : () => Navigator.of(sheetContext).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: saving ? null : () => submit(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                      ),
                      icon: saving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.location_on_outlined, size: 18),
                      label: Text(isActive ? 'Extend Bypass' : 'Enable Bypass'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  );
  reasonController.dispose();
}

/// HR / Admin screen to manage temporary GPS-only face verification bypasses
/// for employees across the organization.
class HrFaceBypassScreen extends StatefulWidget {
  const HrFaceBypassScreen({super.key});

  @override
  State<HrFaceBypassScreen> createState() => _HrFaceBypassScreenState();
}

class _HrFaceBypassScreenState extends State<HrFaceBypassScreen> {
  final EmployeeService _employeeService = EmployeeService();
  final FaceService _faceService = FaceService();
  final TextEditingController _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  bool _onlyActiveBypass = false;
  List<Map<String, dynamic>> _employees = [];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _employeeService.getAllEmployees(isActive: true);
      if (!mounted) return;
      list.sort((a, b) {
        final aActive = _isBypassActive(a);
        final bActive = _isBypassActive(b);
        if (aActive != bActive) return aActive ? -1 : 1;
        return (a['fullName'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['fullName'] ?? '').toString().toLowerCase());
      });
      setState(() {
        _employees = list;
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

  DateTime? _parseUntil(Map<String, dynamic> emp) {
    final raw = emp['faceBypassUntil'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  bool _isBypassActive(Map<String, dynamic> emp) {
    final until = _parseUntil(emp);
    return until != null && until.isAfter(DateTime.now());
  }

  List<Map<String, dynamic>> get _filteredEmployees {
    final q = _searchController.text.trim().toLowerCase();
    return _employees.where((emp) {
      if (_onlyActiveBypass && !_isBypassActive(emp)) return false;
      if (q.isEmpty) return true;
      final name = (emp['fullName'] ?? '').toString().toLowerCase();
      final empId = (emp['employeeId'] ?? '').toString().toLowerCase();
      final email = (emp['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || empId.contains(q) || email.contains(q);
    }).toList();
  }

  Future<void> _openBypassSheet(Map<String, dynamic> emp) async {
    final id = (emp['id'] ?? emp['_id'] ?? '').toString();
    if (id.isEmpty) return;

    final name = (emp['fullName'] ?? emp['employeeId'] ?? 'Employee').toString();
    await showFaceBypassBottomSheet(
      context: context,
      displayName: name,
      activeUntil: _parseUntil(emp),
      existingReason: emp['faceBypassReason']?.toString(),
      onSubmit: ({required enabled, required durationHours, required reason}) {
        return _faceService.setFaceBypass(
          employeeId: id,
          enabled: enabled,
          durationHours: durationHours,
          reason: reason,
        );
      },
      onSuccess: _loadEmployees,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredEmployees;
    final activeCount = _employees.where(_isBypassActive).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Face Bypasses'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadEmployees,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search employee by name, ID or email...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilterChip(
                      label: Text('All (${_employees.length})'),
                      selected: !_onlyActiveBypass,
                      onSelected: (_) => setState(() => _onlyActiveBypass = false),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text('Bypass Active ($activeCount)'),
                      selected: _onlyActiveBypass,
                      onSelected: (_) => setState(() => _onlyActiveBypass = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadEmployees,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'No employees match your filter.',
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadEmployees,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (_, index) {
                                final emp = filtered[index];
                                final active = _isBypassActive(emp);
                                final until = _parseUntil(emp);
                                final name =
                                    (emp['fullName'] ?? emp['employeeId'] ?? 'Employee')
                                        .toString();
                                final empId = (emp['employeeId'] ?? '').toString();
                                final reason =
                                    (emp['faceBypassReason'] ?? '').toString().trim();

                                return Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: BorderSide(
                                      color: active
                                          ? const Color(0xFF86EFAC)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor: active
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFEFF6FF),
                                      child: Icon(
                                        active
                                            ? Icons.location_on_rounded
                                            : Icons.face_retouching_natural,
                                        color: active
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFF2563EB),
                                      ),
                                    ),
                                    title: Text(
                                      name,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          empId.isNotEmpty
                                              ? '$empId · ${emp['designation'] ?? 'Employee'}'
                                              : (emp['designation'] ?? 'Employee').toString(),
                                          style: const TextStyle(fontSize: 12.5),
                                        ),
                                        if (active && until != null)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Bypass active until ${_formatBypassExpiry(until)}'
                                              '${reason.isNotEmpty ? ' · $reason' : ''}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF15803D),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    trailing: OutlinedButton(
                                      onPressed: () => _openBypassSheet(emp),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: active
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFF2563EB),
                                        side: BorderSide(
                                          color: active
                                              ? const Color(0xFF86EFAC)
                                              : const Color(0xFFBFDBFE),
                                        ),
                                      ),
                                      child: Text(active ? 'Bypass On' : 'Bypass'),
                                    ),
                                    onTap: () => _openBypassSheet(emp),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
