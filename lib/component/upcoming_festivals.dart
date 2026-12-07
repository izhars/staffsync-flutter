import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/holiday_api.dart';

class FestivalDesign {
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

  static const Color festival = Color(0xFF4F46E5);
  static const Color holiday = Color(0xFF059669);
  static const Color celebration = Color(0xFFDB2777);
  static const Color special = Color(0xFFD97706);
  static const Color soon = Color(0xFFDC2626);

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 6),
          spreadRadius: -4,
        ),
      ];
}

class UpcomingFestivals extends StatefulWidget {
  final bool showHeader;
  final int maxItems;

  const UpcomingFestivals({
    super.key,
    this.showHeader = true,
    this.maxItems = 5,
  });

  @override
  State<UpcomingFestivals> createState() => UpcomingFestivalsState();
}

class UpcomingFestivalsState extends State<UpcomingFestivals>
    with AutomaticKeepAliveClientMixin {
  static List<Map<String, dynamic>>? _cachedHolidays;
  final HolidayService _holidayService = HolidayService();
  late Future<List<Map<String, dynamic>>> _holidaysFuture;

  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _holidaysFuture = _cachedHolidays != null
        ? Future.value(_cachedHolidays!)
        : _fetchAndCache();
  }

  Future<List<Map<String, dynamic>>> _fetchAndCache() async {
    final list = await _holidayService.fetchUpcomingHolidays();
    _cachedHolidays = list;
    return list;
  }

  Future<void> refresh() async {
    final future = _fetchAndCache();
    if (mounted) {
      setState(() {
        _holidaysFuture = future;
      });
    }
    await future;
  }

  void _retry() {
    refresh();
  }

  DateTime _convertToIST(DateTime utcDateTime) =>
      utcDateTime.toUtc().add(_istOffset);

  DateTime _getCurrentIST() => _convertToIST(DateTime.now().toUtc());

  DateTime _normalizeDateIST(DateTime dateTime) {
    final istDate = _convertToIST(dateTime);
    return DateTime(istDate.year, istDate.month, istDate.day);
  }

  DateTime _processHolidayDate(DateTime holidayDate) {
    return holidayDate.isUtc
        ? _normalizeDateIST(holidayDate)
        : DateTime(holidayDate.year, holidayDate.month, holidayDate.day);
  }

  int _calculateDaysUntil(DateTime holidayDate) {
    final currentIST = _getCurrentIST();
    final currentISTDate =
        DateTime(currentIST.year, currentIST.month, currentIST.day);
    return _processHolidayDate(holidayDate).difference(currentISTDate).inDays;
  }

  String _getWeekdayName(DateTime date) =>
      DateFormat('EEEE').format(_processHolidayDate(date));

  Color _getFestivalColor(String? type) {
    switch (type?.toLowerCase()) {
      case 'festival':
        return FestivalDesign.festival;
      case 'holiday':
        return FestivalDesign.holiday;
      case 'celebration':
        return FestivalDesign.celebration;
      default:
        return FestivalDesign.special;
    }
  }

  String _getMonthName(int month) {
    const months = [
      '',
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
    return months[month.clamp(1, 12)];
  }

  String _getDaysUntilText(int days) {
    if (days == 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    if (days < 7) return 'In ${days}d';
    if (days < 30) return 'In ${(days / 7).floor()}w';
    return 'In ${(days / 30).floor()}mo';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? FestivalDesign.surfaceDark : FestivalDesign.surface;
    final border = isDark ? FestivalDesign.borderDark : FestivalDesign.border;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FestivalDesign.radiusLg),
        border: Border.all(color: border),
        boxShadow: isDark ? null : FestivalDesign.softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FestivalDesign.radiusLg - 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showHeader) ...[
              _buildHeader(isDark),
              Divider(height: 1, thickness: 1, color: border),
            ],
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _holidaysFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState(isDark);
                }
                if (snapshot.hasError) {
                  return _buildErrorState(isDark);
                }

                final raw = snapshot.data ?? const [];
                final currentIST = _getCurrentIST();
                final currentISTDate = DateTime(
                  currentIST.year,
                  currentIST.month,
                  currentIST.day,
                );

                final upcoming = raw.where((h) {
                  final d = _processHolidayDate(h['date']);
                  return d.isAfter(currentISTDate) ||
                      d.isAtSameMomentAs(currentISTDate);
                }).toList()
                  ..sort((a, b) => _processHolidayDate(a['date'])
                      .compareTo(_processHolidayDate(b['date'])));

                if (upcoming.isEmpty) {
                  return _buildEmptyState(isDark);
                }

                final visible =
                    upcoming.take(widget.maxItems).toList(growable: false);

                return Column(
                  children: [
                    for (int i = 0; i < visible.length; i++) ...[
                      _buildFestivalRow(visible[i], isDark),
                      if (i < visible.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 70,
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: FestivalDesign.festival.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: FestivalDesign.festival,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Holidays & Festivals',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : FestivalDesign.textPrimary,
            ),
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
            color: isDark ? Colors.white70 : FestivalDesign.festival,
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
              color: FestivalDesign.soon.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: FestivalDesign.soon,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Unable to load holidays',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : FestivalDesign.textPrimary,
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
                  ? FestivalDesign.surfaceMutedDark
                  : FestivalDesign.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: FestivalDesign.textMuted,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No upcoming holidays',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : FestivalDesign.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Check back later for upcoming company holidays.',
                  style: TextStyle(
                    fontSize: 12,
                    color: FestivalDesign.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFestivalRow(Map<String, dynamic> holiday, bool isDark) {
    final DateTime originalDate = holiday['date'];
    final DateTime processedDate = _processHolidayDate(originalDate);
    final int daysUntil = _calculateDaysUntil(originalDate);
    final String? type = holiday['type'];
    final color = _getFestivalColor(type);
    final String weekdayName = _getWeekdayName(originalDate);
    final String badgeText = _getDaysUntilText(daysUntil);
    final Color badgeColor = daysUntil <= 1
        ? FestivalDesign.soon
        : (daysUntil <= 7 ? FestivalDesign.special : color);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showHolidayDetails(context, holiday),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _buildDateTile(processedDate, color, isDark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (holiday['name'] ?? 'Holiday').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color:
                            isDark ? Colors.white : FestivalDesign.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$weekdayName · ${(type ?? 'Holiday').toString()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : FestivalDesign.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateTile(DateTime date, Color color, bool isDark) {
    final tileBg =
        isDark ? FestivalDesign.surfaceMutedDark : FestivalDesign.surfaceMuted;
    final tileBorder =
        isDark ? const Color(0xFF334155) : FestivalDesign.border;

    return Container(
      width: 44,
      height: 46,
      decoration: BoxDecoration(
        color: tileBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: tileBorder),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
            ),
            child: Text(
              _getMonthName(date.month),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                date.day.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : FestivalDesign.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showHolidayDetails(BuildContext context, Map<String, dynamic> holiday) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String? type = holiday['type'];
    final color = _getFestivalColor(type);
    final DateTime originalDate = holiday['date'];
    final DateTime processedDate = _processHolidayDate(originalDate);
    final int daysUntil = _calculateDaysUntil(originalDate);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? FestivalDesign.surfaceDark : FestivalDesign.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : FestivalDesign.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _buildDateTile(processedDate, color, isDark),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (holiday['name'] ?? 'Holiday').toString(),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : FestivalDesign.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${DateFormat('EEEE, d MMMM yyyy').format(processedDate)} · ${_getDaysUntilText(daysUntil)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: FestivalDesign.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if ((holiday['description'] ?? '').toString().trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                holiday['description'].toString(),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : FestivalDesign.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
