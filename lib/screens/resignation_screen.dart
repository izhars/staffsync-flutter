import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/resignation_service.dart';

class ResignationScreen extends StatefulWidget {
  const ResignationScreen({super.key});

  @override
  State<ResignationScreen> createState() => _ResignationScreenState();
}

class _ResignationScreenState extends State<ResignationScreen> {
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
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '—';
    final dt = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
    if (dt == null) return '—';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String _isoDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool isLwd}) async {
    final initial = isLwd ? _proposedLwd : _resignationDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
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
        const SnackBar(content: Text('Resignation request submitted successfully')),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red.shade700),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _withdraw() async {
    final id = _current?['_id']?.toString();
    if (id == null) return;
    setState(() => _submitting = true);
    try {
      await _service.withdrawResignation(id, remarks: 'Withdrawn from mobile portal');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resignation request withdrawn')),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red.shade700),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _current?['status']?.toString() ?? '';
    final hasActive = ['Pending Approval', 'Approved', 'Notice Period'].contains(status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resignation & Exit'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(_error!, style: TextStyle(color: Colors.red.shade800)),
                    ),
                  if (_current != null) _buildCurrentCard(status),
                  if (!hasActive) _buildFormCard(),
                  if (_history.length > 1) _buildHistoryCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildCurrentCard(String status) {
    final clearances = (_current?['clearances'] as List<dynamic>?) ?? [];
    final settlement = (_current?['settlement'] as Map<String, dynamic>?) ?? {};
    final hrRemarks = _current?['hrRemarks']?.toString() ?? '';
    final remaining = _current?['remainingNoticeDays'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Status: $status', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                if (status == 'Pending Approval')
                  TextButton(
                    onPressed: _submitting ? null : _withdraw,
                    child: const Text('Withdraw', style: TextStyle(color: Colors.red)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Resigned On: ${_fmtDate(_current?['resignationDate'])}'),
            Text('Proposed LWD: ${_fmtDate(_current?['proposedLastWorkingDate'])}'),
            Text('Approved LWD: ${_fmtDate(_current?['approvedLastWorkingDate'])}'),
            Text('Remaining Notice Days: $remaining days'),
            Text('F&F Settlement: ${settlement['status'] ?? 'Draft'}'),
            if (hrRemarks.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('HR Remarks: $hrRemarks', style: const TextStyle(fontWeight: FontWeight.w500)),
              ),
            ],
            if (clearances.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Exit Clearances', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...clearances.map((c) {
                final dept = c['department']?.toString() ?? '';
                final st = c['status']?.toString() ?? 'Pending';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(dept),
                      Text(st, style: TextStyle(fontWeight: FontWeight.w600, color: st == 'Cleared' ? Colors.green : Colors.grey.shade700)),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Submit Resignation Request', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Policy Notice Period: $_policyDays days', style: TextStyle(color: Colors.blue.shade700, fontSize: 13)),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Resignation Date'),
              subtitle: Text(_fmtDate(_resignationDate)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () => _pickDate(isLwd: false),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Proposed Last Working Day'),
              subtitle: Text(_fmtDate(_proposedLwd)),
              trailing: const Icon(Icons.event_outlined),
              onTap: () => _pickDate(isLwd: true),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _reason,
              decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder()),
              items: _reasons.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _reason = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _remarksCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Remarks / Handover Notes',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(_pickedFileName ?? 'Attach Supporting Document (Optional)'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Submitting...' : 'Submit Resignation'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Past Resignation Requests', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._history.skip(1).map((h) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${_fmtDate(h['resignationDate'])} — ${h['reason'] ?? ''}'),
                  trailing: Text(h['status']?.toString() ?? ''),
                )),
          ],
        ),
      ),
    );
  }
}
