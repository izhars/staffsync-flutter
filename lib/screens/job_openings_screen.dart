import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/network_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_gradient_header.dart';

class JobOpeningsScreen extends StatefulWidget {
  const JobOpeningsScreen({super.key});

  @override
  State<JobOpeningsScreen> createState() => _JobOpeningsScreenState();
}

class _JobOpeningsScreenState extends State<JobOpeningsScreen> {
  static const Color _primary = Color(0xFF0F766E);
  static const Color _danger = Color(0xFFDC2626);
  static const Color _success = Color(0xFF059669);

  final NetworkService _network = NetworkService();
  final AuthService _auth = AuthService();

  bool _loading = true;
  String? _error;
  String _orgCode = '';
  List<Map<String, dynamic>> _jobs = [];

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
      final code = (await _auth.getOrganizationCode())?.trim() ?? '';
      if (code.isEmpty) {
        if (!mounted) return;
        setState(() {
          _orgCode = '';
          _jobs = [];
          _loading = false;
        });
        return;
      }

      final res = await _network.get('/recruitment/public/$code/jobs');
      final raw = (res['jobs'] ?? res['data'] ?? []) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _orgCode = code;
        _jobs = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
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

  Future<void> _openReferralSheet(Map<String, dynamic> job) async {
    final jobId = (job['_id'] ?? job['id'] ?? '').toString();
    final title = (job['title'] ?? 'Position').toString();
    if (jobId.isEmpty || _orgCode.isEmpty) return;

    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Refer Candidate · $title',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Candidate Full Name *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Candidate Email *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Referral Note / Skills',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty ||
                                emailCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setModalState(() => submitting = true);
                            try {
                              await _network.post(
                                '/recruitment/public/$_orgCode/jobs/$jobId/apply',
                                {
                                  'candidateName': nameCtrl.text.trim(),
                                  'email': emailCtrl.text.trim(),
                                  'phone': phoneCtrl.text.trim(),
                                  'source': 'referral',
                                  'coverLetter': noteCtrl.text.trim(),
                                },
                              );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      const Text('Candidate referral submitted!'),
                                  backgroundColor: _success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } catch (e) {
                              setModalState(() => submitting = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed: $e'),
                                  backgroundColor: _danger,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(submitting ? 'Submitting...' : 'Submit Referral'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    noteCtrl.dispose();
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

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Open Positions',
            subtitle: 'Internal openings & employee referrals',
            actionIcon: Icons.refresh_rounded,
            actionTooltip: 'Refresh',
            onActionTap: _load,
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _primary),
                  )
                : _error != null
                    ? AppEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Unable to Load Openings',
                        subtitle: _error!,
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        onAction: _load,
                      )
                    : _jobs.isEmpty
                        ? RefreshIndicator(
                            color: _primary,
                            onRefresh: _load,
                            child: LayoutBuilder(
                              builder: (context, constraints) =>
                                  SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: constraints.maxHeight,
                                  child: const AppEmptyState(
                                    icon: Icons.work_outline_rounded,
                                    title: 'No Open Positions',
                                    subtitle:
                                        'Current job openings in your organization will appear here.',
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
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                              itemCount: _jobs.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, i) {
                                final job = _jobs[i];
                                final title =
                                    (job['title'] ?? 'Open Role').toString();
                                final dept = (job['departmentName'] ??
                                        job['department'] ??
                                        '')
                                    .toString();
                                final loc =
                                    (job['location'] ?? 'On-site').toString();
                                final type =
                                    (job['employmentType'] ?? 'Full-time')
                                        .toString();
                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: surface,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: border),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.2 : 0.035),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              title,
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                color: textPrimary,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: _primary.withValues(
                                                  alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              type,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: _primary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        [
                                          if (dept.isNotEmpty) dept,
                                          loc,
                                        ].join(' · '),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: () =>
                                              _openReferralSheet(job),
                                          icon: const Icon(
                                              Icons.person_add_alt_1_rounded,
                                              size: 17),
                                          label: const Text('Refer Candidate'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: _primary,
                                            side: BorderSide(
                                                color: _primary.withValues(
                                                    alpha: 0.45)),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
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
