import 'package:flutter/material.dart';
import '../models/celebration.dart';
import '../services/celebration_api.dart';

class CelebrationDesign {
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

  static const Color birthday = Color(0xFFDB2777);
  static const Color anniversary = Color(0xFFEA580C);
  static const Color workAnniversary = Color(0xFF4F46E5);
  static const Color today = Color(0xFF7C3AED);
  static const Color upcoming = Color(0xFF0F766E);

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 6),
          spreadRadius: -4,
        ),
      ];
}

enum _EventKind { birthday, anniversary, workAnniversary }

extension _EventKindX on _EventKind {
  Color get color => switch (this) {
        _EventKind.birthday => CelebrationDesign.birthday,
        _EventKind.anniversary => CelebrationDesign.anniversary,
        _EventKind.workAnniversary => CelebrationDesign.workAnniversary,
      };

  IconData get icon => switch (this) {
        _EventKind.birthday => Icons.cake_outlined,
        _EventKind.anniversary => Icons.favorite_outline_rounded,
        _EventKind.workAnniversary => Icons.workspace_premium_outlined,
      };

  String get label => switch (this) {
        _EventKind.birthday => 'Birthday',
        _EventKind.anniversary => 'Anniversary',
        _EventKind.workAnniversary => 'Work Anniversary',
      };
}

class _TodayRow {
  final Employee employee;
  final _EventKind kind;
  const _TodayRow(this.employee, this.kind);
}

class _UpcomingRow {
  final UpcomingEvent event;
  final _EventKind kind;
  const _UpcomingRow(this.event, this.kind);
}

class CelebrationWidget extends StatefulWidget {
  final bool showHeader;
  final bool showViewAllButton;
  final VoidCallback? onViewAllPressed;

  const CelebrationWidget({
    super.key,
    this.showHeader = true,
    this.showViewAllButton = true,
    this.onViewAllPressed,
  });

  @override
  State<CelebrationWidget> createState() => CelebrationWidgetState();
}

class CelebrationWidgetState extends State<CelebrationWidget>
    with AutomaticKeepAliveClientMixin {
  static List<_TodayRow>? _cachedTodayRows;
  static List<_UpcomingRow>? _cachedUpcomingRows;

  final CelebrationService _service = CelebrationService();

  bool _isLoading = true;
  String? _error;
  List<_TodayRow> _todayRows = const [];
  List<_UpcomingRow> _upcomingRows = const [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (_cachedTodayRows != null && _cachedUpcomingRows != null) {
      _todayRows = _cachedTodayRows!;
      _upcomingRows = _cachedUpcomingRows!;
      _isLoading = false;
    } else {
      _load();
    }
  }

  Future<void> refresh() => _load();

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<Object>([
        _service.getTodayCelebrations(),
        _service.getUpcomingCelebrations(),
      ]);

      final today = (results[0] as CelebrationResponse).data.today;
      final upcoming = (results[1] as UpcomingResponse).data.upcoming;

      final todayRows = <_TodayRow>[
        ...today.birthdays.data.map((e) => _TodayRow(e, _EventKind.birthday)),
        ...today.workAnniversaries.data
            .map((e) => _TodayRow(e, _EventKind.workAnniversary)),
        ...today.marriageAnniversaries.data
            .map((e) => _TodayRow(e, _EventKind.anniversary)),
      ];

      final upcomingRows = <_UpcomingRow>[
        ...upcoming.birthdays
            .map((e) => _UpcomingRow(e, _EventKind.birthday)),
        ...upcoming.marriageAnniversaries
            .map((e) => _UpcomingRow(e, _EventKind.anniversary)),
        ...upcoming.workAnniversaries
            .map((e) => _UpcomingRow(e, _EventKind.workAnniversary)),
      ]..sort((a, b) => a.event.daysUntil.compareTo(b.event.daysUntil));

      _cachedTodayRows = todayRows;
      _cachedUpcomingRows = upcomingRows.take(5).toList(growable: false);

      if (!mounted) return;
      setState(() {
        _todayRows = _cachedTodayRows!;
        _upcomingRows = _cachedUpcomingRows!;
        _isLoading = false;
      });
    } catch (e, st) {
      debugPrint('Celebration load failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg =
        isDark ? CelebrationDesign.surfaceDark : CelebrationDesign.surface;
    final border =
        isDark ? CelebrationDesign.borderDark : CelebrationDesign.border;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(CelebrationDesign.radiusLg),
        border: Border.all(color: border),
        boxShadow: isDark ? null : CelebrationDesign.softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CelebrationDesign.radiusLg - 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showHeader) ...[
              _buildHeader(isDark),
              Divider(height: 1, thickness: 1, color: border),
            ],
            _buildBody(isDark, border),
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
              color: CelebrationDesign.birthday.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.celebration_rounded,
              color: CelebrationDesign.birthday,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Celebrations',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : CelebrationDesign.textPrimary,
              ),
            ),
          ),
          if (widget.showViewAllButton && widget.onViewAllPressed != null)
            TextButton(
              onPressed: widget.onViewAllPressed,
              child: const Text('View all'),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(bool isDark, Color border) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: isDark ? Colors.white70 : CelebrationDesign.birthday,
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: Colors.red,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Unable to load celebrations',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : CelebrationDesign.textPrimary,
                ),
              ),
            ),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_todayRows.isEmpty && _upcomingRows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark
                    ? CelebrationDesign.surfaceMutedDark
                    : CelebrationDesign.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.cake_outlined,
                color: CelebrationDesign.textMuted,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No celebrations this week',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color:
                          isDark ? Colors.white : CelebrationDesign.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Team birthdays and work anniversaries will appear here.',
                    style: TextStyle(
                      fontSize: 12,
                      color: CelebrationDesign.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_todayRows.isNotEmpty) ...[
          _buildGroupLabel('Today', CelebrationDesign.today),
          for (int i = 0; i < _todayRows.length; i++) ...[
            _buildTodayRow(_todayRows[i], isDark),
            if (i < _todayRows.length - 1 || _upcomingRows.isNotEmpty)
              Divider(height: 1, thickness: 1, indent: 66, color: border),
          ],
        ],
        if (_upcomingRows.isNotEmpty) ...[
          _buildGroupLabel('Upcoming', CelebrationDesign.upcoming),
          for (int i = 0; i < _upcomingRows.length; i++) ...[
            _buildUpcomingRow(_upcomingRows[i], isDark),
            if (i < _upcomingRows.length - 1)
              Divider(height: 1, thickness: 1, indent: 66, color: border),
          ],
        ],
      ],
    );
  }

  Widget _buildGroupLabel(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTodayRow(_TodayRow row, bool isDark) {
    final color = row.kind.color;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          _buildAvatar(row.employee.initials, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.employee.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? Colors.white : CelebrationDesign.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${row.kind.label} · ${row.employee.department}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : CelebrationDesign.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(row.kind.icon, size: 12, color: color),
                const SizedBox(width: 4),
                Text(
                  'Today',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingRow(_UpcomingRow row, bool isDark) {
    final event = row.event;
    final color = row.kind.color;
    final daysText = switch (event.daysUntil) {
      0 => 'Today',
      1 => 'Tomorrow',
      final d when d < 0 => '${-d}d ago',
      final d => 'In ${d}d',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          _buildAvatar(event.initials, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? Colors.white : CelebrationDesign.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  row.kind.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : CelebrationDesign.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              daysText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String initials, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
