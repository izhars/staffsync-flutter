import 'package:flutter/material.dart';
import 'package:staffsync/models/announcement.dart';
import 'package:staffsync/services/announcement_api.dart';
import '../screens/announcement_screen.dart';

class AnnouncementDesign {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;

  static const Color surface = Colors.white;
  static const Color surfaceDark = Color(0xFF111827);
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color surfaceMutedDark = Color(0xFF1F2937);
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderDark = Color(0xFF1F2937);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color high = Color(0xFFDC2626);
  static const Color medium = Color(0xFFD97706);
  static const Color low = Color(0xFF059669);

  static const Color holiday = Color(0xFF7C3AED);
  static const Color general = Color(0xFF2563EB);
  static const Color event = Color(0xFFEA580C);
  static const Color info = Color(0xFF0F766E);

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 6),
          spreadRadius: -4,
        ),
      ];
}

class AnnouncementsHomeWidget extends StatefulWidget {
  final int maxItems;
  final bool showViewAll;
  final bool showHeader;

  const AnnouncementsHomeWidget({
    super.key,
    this.maxItems = 3,
    this.showViewAll = true,
    this.showHeader = true,
  });

  @override
  State<AnnouncementsHomeWidget> createState() =>
      AnnouncementsHomeWidgetState();
}

class AnnouncementsHomeWidgetState extends State<AnnouncementsHomeWidget>
    with AutomaticKeepAliveClientMixin {
  static List<Announcement>? _cachedItems;
  late Future<List<Announcement>> _futureAnnouncements;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _futureAnnouncements = _cachedItems != null
        ? Future.value(_cachedItems!)
        : _fetchAndCache();
  }

  Future<List<Announcement>> _fetchAndCache() async {
    final list = await AnnouncementService().fetchAnnouncements();
    _cachedItems = list;
    return list;
  }

  Future<void> refresh() async {
    final future = _fetchAndCache();
    if (mounted) {
      setState(() {
        _futureAnnouncements = future;
      });
    }
    await future;
  }

  void _retry() {
    refresh();
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return AnnouncementDesign.high;
      case 'medium':
        return AnnouncementDesign.medium;
      case 'low':
        return AnnouncementDesign.low;
      default:
        return AnnouncementDesign.general;
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'holiday':
        return AnnouncementDesign.holiday;
      case 'general':
        return AnnouncementDesign.general;
      case 'event':
        return AnnouncementDesign.event;
      default:
        return AnnouncementDesign.info;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'holiday':
        return Icons.celebration_rounded;
      case 'general':
        return Icons.campaign_rounded;
      case 'event':
        return Icons.event_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _getRelativeTime(String dateString) {
    final parsed = DateTime.tryParse(dateString);
    if (parsed == null) return '';
    final diff = DateTime.now().difference(parsed);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AnnouncementDesign.surfaceDark : AnnouncementDesign.surface;
    final border =
        isDark ? AnnouncementDesign.borderDark : AnnouncementDesign.border;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AnnouncementDesign.radiusLg),
        border: Border.all(color: border),
        boxShadow: isDark ? null : AnnouncementDesign.softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AnnouncementDesign.radiusLg - 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showHeader) ...[
              _buildHeader(isDark),
              Divider(height: 1, thickness: 1, color: border),
            ],
            FutureBuilder<List<Announcement>>(
              future: _futureAnnouncements,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState(isDark);
                }
                if (snapshot.hasError) {
                  return _buildErrorState(isDark);
                }
                final items = (snapshot.data ?? const [])
                    .take(widget.maxItems)
                    .toList(growable: false);
                if (items.isEmpty) {
                  return _buildEmptyState(isDark);
                }

                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      _buildAnnouncementRow(items[i], isDark),
                      if (i < items.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 66,
                          color: border,
                        ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AnnouncementDesign.general.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.campaign_rounded,
              color: AnnouncementDesign.general,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Announcements',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AnnouncementDesign.textPrimary,
              ),
            ),
          ),
          if (widget.showViewAll)
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AnnouncementsPage()),
                );
              },
              child: const Text('View all'),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: isDark ? Colors.white70 : AnnouncementDesign.general,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AnnouncementDesign.high.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: AnnouncementDesign.high,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Unable to load announcements',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AnnouncementDesign.textPrimary,
              ),
            ),
          ),
          TextButton(onPressed: _retry, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark
                  ? AnnouncementDesign.surfaceMutedDark
                  : AnnouncementDesign.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AnnouncementDesign.textMuted,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No announcements yet',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? Colors.white : AnnouncementDesign.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Team updates and notices will appear here.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AnnouncementDesign.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementRow(Announcement announcement, bool isDark) {
    final priorityColor = _getPriorityColor(announcement.priority);
    final typeColor = _getTypeColor(announcement.type);
    final typeIcon = _getTypeIcon(announcement.type);
    final relTime = _getRelativeTime(announcement.publishDate);
    final authorName =
        '${announcement.createdBy.firstName} ${announcement.createdBy.lastName}'
            .trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AnnouncementsPage()),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(typeIcon, color: typeColor, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            announcement.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : AnnouncementDesign.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: priorityColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            announcement.priority.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: priorityColor,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      announcement.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : AnnouncementDesign.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (authorName.isNotEmpty) ...[
                          Flexible(
                            child: Text(
                              authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AnnouncementDesign.textMuted,
                              ),
                            ),
                          ),
                          if (relTime.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '·',
                                style: TextStyle(
                                  color: AnnouncementDesign.textMuted,
                                ),
                              ),
                            ),
                        ],
                        if (relTime.isNotEmpty)
                          Text(
                            relTime,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AnnouncementDesign.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AnnouncementDesign.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
