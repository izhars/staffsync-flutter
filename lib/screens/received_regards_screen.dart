import 'package:flutter/material.dart';
import '../models/celebration.dart';
import '../services/celebration_api.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_gradient_header.dart';

class ReceivedRegardsScreen extends StatefulWidget {
  const ReceivedRegardsScreen({super.key});

  @override
  State<ReceivedRegardsScreen> createState() => _ReceivedRegardsScreenState();
}

enum _RegardFilter { all, unread, birthday, anniversary }

class _ReceivedRegardsScreenState extends State<ReceivedRegardsScreen> {
  static const _primary = Color(0xFF4F46E5);
  static const _danger = Color(0xFFDC2626);

  final CelebrationService _service = CelebrationService();
  bool _loading = true;
  String? _error;
  List<RegardItem> _items = [];
  _RegardFilter _filter = _RegardFilter.all;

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
      final bucket = await _service.getMyReceivedRegards(limit: 50);
      if (!mounted) return;
      setState(() {
        _items = bucket.data;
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

  Future<void> _markRead(RegardItem r) async {
    if (!r.isUnread) return;
    try {
      await _service.markRegardRead(r.id);
      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((x) => x.id == r.id);
        if (idx != -1) {
          _items[idx] = _items[idx].copyWith(readAt: DateTime.now());
        }
      });
    } catch (_) {
      // Silent fallback
    }
  }

  List<RegardItem> get _filteredItems {
    switch (_filter) {
      case _RegardFilter.all:
        return _items;
      case _RegardFilter.unread:
        return _items.where((e) => e.isUnread).toList();
      case _RegardFilter.birthday:
        return _items.where((e) => e.celebrationType == 'birthday').toList();
      case _RegardFilter.anniversary:
        return _items
            .where((e) =>
                e.celebrationType == 'marriage' ||
                e.celebrationType == 'work')
            .toList();
    }
  }

  String _typeLabel(String t) {
    switch (t) {
      case 'birthday':
        return '🎂 Birthday Wish';
      case 'marriage':
        return '💍 Marriage Anniversary';
      case 'work':
        return '💼 Work Anniversary';
      default:
        return '🎉 Celebration';
    }
  }

  Color _typeColor(String t) {
    switch (t) {
      case 'birthday':
        return const Color(0xFFEC4899);
      case 'marriage':
        return const Color(0xFFD97706);
      case 'work':
        return const Color(0xFF7C3AED);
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
    final textMuted =
        isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);

    final unread = _items.where((e) => e.isUnread).length;
    final filtered = _filteredItems;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Received Regards',
            subtitle: 'Wishes & appreciation from teammates',
            primaryColor: _primary,
            primaryDarkColor: const Color(0xFF4338CA),
            badge: unread > 0
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$unread new',
                      style: const TextStyle(
                        color: Color(0xFF4338CA),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : null,
            actionIcon: Icons.refresh_rounded,
            actionTooltip: 'Refresh',
            onActionTap: _load,
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.8,
                      color: _primary,
                    ),
                  )
                : _error != null
                    ? AppEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Unable to Load Regards',
                        subtitle:
                            _error ?? 'Please check your connection and retry.',
                        accentColor: _danger,
                        actionLabel: 'Retry',
                        actionIcon: Icons.refresh_rounded,
                        onAction: _load,
                      )
                    : _items.isEmpty
                        ? RefreshIndicator(
                            onRefresh: _load,
                            color: _primary,
                            child: LayoutBuilder(
                              builder: (context, constraints) =>
                                  SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: constraints.maxHeight,
                                  child: const AppEmptyState(
                                    icon: Icons.volunteer_activism_rounded,
                                    title: 'No regards yet',
                                    subtitle:
                                        'Wishes and appreciation from teammates will appear here.',
                                    accentColor: _primary,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            color: _primary,
                            child: ListView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 16, 16, 28),
                              children: [
                                _buildSummaryBanner(
                                  total: _items.length,
                                  unread: unread,
                                  isDark: isDark,
                                  surface: surface,
                                  border: border,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                ),
                                const SizedBox(height: 12),
                                _buildFilterChips(
                                  isDark: isDark,
                                  surface: surface,
                                  border: border,
                                  textSecondary: textSecondary,
                                  unread: unread,
                                ),
                                const SizedBox(height: 14),
                                if (filtered.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 24),
                                    child: AppEmptyState(
                                      icon: Icons.filter_list_off_rounded,
                                      title: 'No matching regards',
                                      subtitle:
                                          'Try another filter to view all wishes.',
                                      accentColor: _primary,
                                      actionLabel: 'Show All',
                                      actionIcon: Icons.clear_all_rounded,
                                      onAction: () => setState(
                                        () => _filter = _RegardFilter.all,
                                      ),
                                    ),
                                  )
                                else
                                  ...filtered.map(
                                    (item) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: _buildCard(
                                        item,
                                        isDark: isDark,
                                        surface: surface,
                                        surfaceMuted: surfaceMuted,
                                        border: border,
                                        textPrimary: textPrimary,
                                        textSecondary: textSecondary,
                                        textMuted: textMuted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBanner({
    required int total,
    required int unread,
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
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
              gradient: const LinearGradient(
                colors: [_primary, Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.celebration_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$total ${total == 1 ? 'Regard' : 'Regards'} Received',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  unread > 0
                      ? '$unread unread — tap any card to mark as read'
                      : 'All caught up! Every wish has been read',
                  style: TextStyle(
                    fontSize: 12,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips({
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textSecondary,
    required int unread,
  }) {
    final options = [
      (_RegardFilter.all, 'All (${_items.length})'),
      (_RegardFilter.unread, 'Unread ($unread)'),
      (_RegardFilter.birthday, 'Birthdays'),
      (_RegardFilter.anniversary, 'Anniversaries'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((opt) {
          final selected = _filter == opt.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _filter = opt.$1),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: selected ? _primary : surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? _primary : border,
                  ),
                ),
                child: Text(
                  opt.$2,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCard(
    RegardItem r, {
    required bool isDark,
    required Color surface,
    required Color surfaceMuted,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
  }) {
    final color = _typeColor(r.celebrationType);
    final from = r.from;
    final unread = r.isUnread;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _markRead(r),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread ? color.withValues(alpha: 0.45) : border,
              width: unread ? 1.5 : 1,
            ),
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
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: color.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        from?.avatarInitial ?? '?',
                        style: TextStyle(
                          color: color,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (from?.fullName.isNotEmpty ?? false)
                              ? from!.fullName
                              : 'Unknown sender',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.2,
                            color: textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if ((from?.designation ?? '').isNotEmpty ||
                            (from?.department ?? '').isNotEmpty)
                          Text(
                            [
                              if ((from?.designation ?? '').isNotEmpty)
                                from!.designation,
                              if ((from?.department ?? '').isNotEmpty)
                                from!.department,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (r.createdAt != null)
                        Text(
                          _timeAgo(r.createdAt!),
                          style: TextStyle(
                            fontSize: 11,
                            color: textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 4),
                      if (unread)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'New',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _typeLabel(r.celebrationType),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Text(
                  r.message,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
  }
}
