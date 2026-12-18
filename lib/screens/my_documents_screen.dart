import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../widgets/app_empty_state.dart';
import 'onboarding_screen.dart';

class MyDocumentsScreen extends StatefulWidget {
  const MyDocumentsScreen({super.key});

  @override
  State<MyDocumentsScreen> createState() => _MyDocumentsScreenState();
}

class _MyDocumentsScreenState extends State<MyDocumentsScreen> {
  static const Color _primary = Color(0xFF4F46E5);
  static const Color _accent = Color(0xFFEA580C);

  final AuthService _auth = AuthService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _docs = [];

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
      final User? user = await _auth.fetchMe(forceRefresh: true) ?? await _auth.getCurrentUser();
      final rawDocs = user?.documents ?? const [];
      final parsed = rawDocs
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _docs = parsed;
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

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open document link')),
      );
    }
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return '';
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
          'My Documents',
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
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : _error != null
              ? AppEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Unable to Load Documents',
                  subtitle: _error!,
                  accentColor: const Color(0xFFDC2626),
                  actionLabel: 'Retry',
                  onAction: _load,
                )
              : RefreshIndicator(
                  color: _primary,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                      // Onboarding & Verification Banner
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.assignment_turned_in_outlined, color: _accent, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Onboarding & Verification Docs',
                                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: textPrimary),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Upload ID proofs, offer letter & track HR verification',
                                      style: TextStyle(fontSize: 12, color: textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: textSecondary),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'PROFILE DOCUMENTS (${_docs.length})',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_docs.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.folder_open_rounded, size: 40, color: textSecondary),
                              const SizedBox(height: 10),
                              Text(
                                'No Profile Documents Yet',
                                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: textPrimary),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Documents uploaded to your employee profile will appear here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: textSecondary),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final doc in _docs)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.description_outlined, color: _primary, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (doc['name'] ?? doc['title'] ?? doc['type'] ?? 'Document').toString(),
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          if ((doc['type'] ?? '').toString().isNotEmpty) doc['type'].toString().toUpperCase(),
                                          if (_fmtDate(doc['uploadedAt']).isNotEmpty) _fmtDate(doc['uploadedAt']),
                                        ].join(' • '),
                                        style: TextStyle(fontSize: 11.5, color: textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                if ((doc['url'] ?? doc['fileUrl'] ?? '').toString().isNotEmpty)
                                  IconButton(
                                    icon: const Icon(Icons.open_in_new_rounded, color: _primary, size: 20),
                                    onPressed: () => _openUrl((doc['url'] ?? doc['fileUrl']).toString()),
                                    tooltip: 'Open Document',
                                  ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
    );
  }
}
