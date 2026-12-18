import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/call_service.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_gradient_header.dart';

class CallHistoryScreen extends StatefulWidget {
  final Future<void> Function(String userId, String userName, String callType)?
      onCallback;

  const CallHistoryScreen({super.key, this.onCallback});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

enum _CallFilter { all, missed, audio, video }

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  static const Color _primary = Color(0xFF0F766E);
  static const Color _danger = Color(0xFFDC2626);
  static const Color _success = Color(0xFF059669);

  final CallService _callService = CallService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _calls = [];
  _CallFilter _filter = _CallFilter.all;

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
      final list = await _callService.getCallHistory();
      if (!mounted) return;
      setState(() {
        _calls = list;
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

  List<Map<String, dynamic>> get _filteredCalls {
    switch (_filter) {
      case _CallFilter.all:
        return _calls;
      case _CallFilter.missed:
        return _calls
            .where((c) =>
                c['status'] == 'missed' || c['status'] == 'declined')
            .toList();
      case _CallFilter.audio:
        return _calls.where((c) => c['type'] == 'audio').toList();
      case _CallFilter.video:
        return _calls.where((c) => c['type'] == 'video').toList();
    }
  }

  String _formatDuration(dynamic secondsRaw) {
    final secs = (secondsRaw is num) ? secondsRaw.toInt() : 0;
    if (secs <= 0) return '0s';
    final m = secs ~/ 60;
    final s = secs % 60;
    return m > 0 ? '${m}m ${s}s' : '${s}s';
  }

  String _formatTime(dynamic iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso.toString())?.toLocal();
    if (dt == null) return '';
    return DateFormat('dd MMM, hh:mm a').format(dt);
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

    final filtered = _filteredCalls;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Call History',
            subtitle: 'Recent audio & video calls',
            actionIcon: Icons.refresh_rounded,
            actionTooltip: 'Refresh',
            onActionTap: _load,
          ),
          if (!_loading && _error == null && _calls.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: [
                  _chip(_CallFilter.all, 'All (${_calls.length})', surface, border, textSecondary),
                  const SizedBox(width: 8),
                  _chip(_CallFilter.missed, 'Missed / Declined', surface, border, textSecondary),
                  const SizedBox(width: 8),
                  _chip(_CallFilter.audio, 'Audio', surface, border, textSecondary),
                  const SizedBox(width: 8),
                  _chip(_CallFilter.video, 'Video', surface, border, textSecondary),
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
                        title: 'Unable to Load Calls',
                        subtitle: _error!,
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        onAction: _load,
                      )
                    : filtered.isEmpty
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
                                    icon: Icons.call_end_outlined,
                                    title: 'No call logs yet',
                                    subtitle:
                                        'Your incoming and outgoing audio or video calls will appear here.',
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
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final c = filtered[i];
                                final name =
                                    c['otherUserName']?.toString() ?? 'Unknown';
                                final userId =
                                    c['otherUserId']?.toString() ?? '';
                                final direction =
                                    c['direction']?.toString() ?? 'outgoing';
                                final status =
                                    c['status']?.toString() ?? 'ended';
                                final type = c['type']?.toString() ?? 'audio';
                                final isMissed =
                                    status == 'missed' || status == 'declined';
                                final iconColor = isMissed
                                    ? _danger
                                    : (direction == 'incoming'
                                        ? _success
                                        : _primary);
                                final dirIcon = isMissed
                                    ? Icons.call_missed_rounded
                                    : (direction == 'incoming'
                                        ? Icons.call_received_rounded
                                        : Icons.call_made_rounded);

                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: surface,
                                    borderRadius: BorderRadius.circular(16),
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
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: iconColor.withValues(
                                              alpha: isDark ? 0.2 : 0.1),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(dirIcon,
                                            color: iconColor, size: 21),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${type.toUpperCase()} · ${status.toUpperCase()}${!isMissed ? ' (${_formatDuration(c['duration'])})' : ''} · ${_formatTime(c['startedAt'])}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: isMissed
                                                    ? _danger
                                                    : textSecondary,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (widget.onCallback != null &&
                                          userId.isNotEmpty)
                                        IconButton(
                                          tooltip: 'Call back',
                                          onPressed: () {
                                            Navigator.pop(context);
                                            widget.onCallback!(
                                                userId, name, type);
                                          },
                                          icon: Icon(
                                            type == 'video'
                                                ? Icons.videocam_rounded
                                                : Icons.call_rounded,
                                            color: _primary,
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

  Widget _chip(
    _CallFilter f,
    String label,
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
}
