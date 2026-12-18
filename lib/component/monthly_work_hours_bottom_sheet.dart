import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../screens/report_screen.dart';
import '../services/attendance_api.dart';

class MonthlyWorkHoursBottomSheet extends StatefulWidget {
  const MonthlyWorkHoursBottomSheet({super.key});

  @override
  State<MonthlyWorkHoursBottomSheet> createState() =>
      _MonthlyWorkHoursBottomSheetState();
}

enum _DayFilter { all, fullDay, shortDay, weekend }

class _MonthlyWorkHoursBottomSheetState
    extends State<MonthlyWorkHoursBottomSheet> {
  final AttendanceService _attendanceService = AttendanceService();

  late int selectedMonth;
  late int selectedYear;

  Map<String, dynamic>? apiData;
  bool isLoading = true;
  bool _showBarChart = false;
  _DayFilter _dayFilter = _DayFilter.all;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    selectedMonth = now.month;
    selectedYear = now.year;
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => isLoading = true);
    try {
      final data = await _attendanceService.getMonthlyWorkHours(
        month: selectedMonth,
        year: selectedYear,
      );
      if (!mounted) return;
      setState(() {
        apiData = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading data: $e'),
          backgroundColor: ReportDesign.absent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
          ),
        ),
      );
    }
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return selectedYear == now.year && selectedMonth == now.month;
  }

  void _shiftMonth(int delta) {
    final next = DateTime(selectedYear, selectedMonth + delta);
    final now = DateTime.now();
    if (next.year > now.year ||
        (next.year == now.year && next.month > now.month)) {
      return;
    }
    if (next.year < 2020) return;
    setState(() {
      selectedMonth = next.month;
      selectedYear = next.year;
    });
    _fetchData();
  }

  void _selectPreset(int monthsAgo) {
    final now = DateTime.now();
    final target = DateTime(now.year, now.month - monthsAgo);
    if (target.month == selectedMonth && target.year == selectedYear) return;
    setState(() {
      selectedMonth = target.month;
      selectedYear = target.year;
    });
    _fetchData();
  }

  Future<void> _pickMonthAndYear() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(selectedYear, selectedMonth),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Select Month & Year',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
              primary: ReportDesign.primary,
              onPrimary: Colors.white,
              surface: Color(0xFF111827),
            )
                : const ColorScheme.light(
              primary: ReportDesign.primary,
              onPrimary: Colors.white,
              surface: ReportDesign.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        selectedMonth = pickedDate.month;
        selectedYear = pickedDate.year;
      });
      await _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : ReportDesign.bg;
    final surface = isDark ? const Color(0xFF111827) : ReportDesign.surface;
    final border = isDark ? const Color(0xFF1F2937) : ReportDesign.border;
    final textPrimary = isDark ? Colors.white : ReportDesign.textPrimary;
    final textSecondary =
    isDark ? const Color(0xFF94A3B8) : ReportDesign.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ReportDesign.radiusXl),
        ),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.6,
        maxChildSize: 0.97,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              // Top header card matching StaffSync ReportDesign
              Container(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(ReportDesign.radiusXl),
                  ),
                  border: Border(bottom: BorderSide(color: border)),
                ),
                child: Column(
                  children: [
                    // Drag handle
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 12),
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 16, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? ReportDesign.primary.withValues(alpha: 0.18)
                                  : ReportDesign.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ReportDesign.primary.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            child: const Icon(
                              Icons.analytics_outlined,
                              color: ReportDesign.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Work Hours Analysis',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  apiData != null && apiData!['period'] != null
                                      ? (apiData!['period']['display'] ??
                                      '${_monthName(selectedMonth)} $selectedYear')
                                      : '${_monthName(selectedMonth)} $selectedYear',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(
                              Icons.close_rounded,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Date Filter Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: _buildDateFilterBar(
                        isDark: isDark,
                        surface: surface,
                        border: border,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: isLoading
                    ? _buildLoadingState(textSecondary)
                    : apiData == null ||
                    apiData!['success'] != true ||
                    (apiData!['chart'] as List?)?.isEmpty == true
                    ? _buildEmptyState(
                  surface: surface,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                )
                    : RefreshIndicator(
                  color: ReportDesign.primary,
                  onRefresh: _fetchData,
                  child: SingleChildScrollView(
                    controller: scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      20,
                      16,
                      40,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummarySection(
                          apiData!,
                          isDark: isDark,
                          surface: surface,
                          border: border,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 20),
                        _buildChartSection(
                          apiData!,
                          isDark: isDark,
                          surface: surface,
                          border: border,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 20),
                        _buildDetailedList(
                          apiData!,
                          isDark: isDark,
                          surface: surface,
                          border: border,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateFilterBar({
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    final isLastMonth = selectedYear == lastMonth.year &&
        selectedMonth == lastMonth.month;

    return Row(
      children: [
        // Stepper + Month Picker Pill
        Expanded(
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1E293B)
                  : ReportDesign.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous Month',
                  onPressed: isLoading ? null : () => _shiftMonth(-1),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: textPrimary,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: InkWell(
                    onTap: isLoading ? null : _pickMonthAndYear,
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13.5,
                          color: ReportDesign.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${_shortMonthName(selectedMonth)} $selectedYear',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next Month',
                  onPressed:
                  (isLoading || _isCurrentMonth) ? null : () => _shiftMonth(1),
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: _isCurrentMonth
                        ? textSecondary.withValues(alpha: 0.35)
                        : textPrimary,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _buildPresetChip(
          label: 'This',
          selected: _isCurrentMonth,
          onTap: () => _selectPreset(0),
          isDark: isDark,
          border: border,
          textSecondary: textSecondary,
        ),
        const SizedBox(width: 6),
        _buildPresetChip(
          label: 'Last',
          selected: isLastMonth,
          onTap: () => _selectPreset(1),
          isDark: isDark,
          border: border,
          textSecondary: textSecondary,
        ),
      ],
    );
  }

  Widget _buildPresetChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required bool isDark,
    required Color border,
    required Color textSecondary,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? ReportDesign.primary
              : (isDark
              ? const Color(0xFF1E293B)
              : ReportDesign.surfaceMuted),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? ReportDesign.primary : border,
          ),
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

  Widget _buildLoadingState(Color textSecondary) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.8,
              color: ReportDesign.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Loading work hours data...',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(ReportDesign.radiusLg),
            border: Border.all(color: border),
            boxShadow: ReportDesign.softShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: ReportDesign.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.hourglass_empty_rounded,
                  size: 30,
                  color: ReportDesign.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No work hours recorded',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'No attendance hours were logged for ${_monthName(selectedMonth)} $selectedYear.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _pickMonthAndYear,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('Choose Another Month'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ReportDesign.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummarySection(
      Map<String, dynamic> data, {
        required bool isDark,
        required Color surface,
        required Color border,
        required Color textPrimary,
        required Color textSecondary,
      }) {
    final summary = data['summary'] as Map<String, dynamic>? ?? {};
    final totalHours = (summary['totalWorkHours'] as num?)?.toDouble() ?? 0.0;
    final avgHours = (summary['averageDaily'] as num?)?.toDouble() ?? 0.0;
    final workingDays = (summary['workingDays'] as num?)?.toInt() ?? 0;

    final chartList = (data['chart'] as List?) ?? const [];
    double peakHours = 0;
    String peakLabel = '--';
    int targetMetDays = 0;
    for (final raw in chartList) {
      final h = (raw['workHours'] as num?)?.toDouble() ?? 0.0;
      if (h >= 8.0) targetMetDays++;
      if (h > peakHours) {
        peakHours = h;
        peakLabel = (raw['label'] as String?) ?? '--';
      }
    }
    final targetProgress = (avgHours / 8.0).clamp(0.0, 1.0);

    // Slide hint ke liye card width screen ke hisaab se
    final cardWidth = MediaQuery.of(context).size.width * 0.42;

    return Column(
      children: [
        // 3 KPI Stat Cards — horizontal slide
        SizedBox(
          height: 132,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(right: 20),
            children: [
              SizedBox(
                width: cardWidth,
                child: _buildStatCard(
                  icon: Icons.schedule_rounded,
                  label: 'Total Hours',
                  value: '${totalHours.toStringAsFixed(1)}h',
                  accent: ReportDesign.primary,
                  softBg: isDark
                      ? ReportDesign.primary.withValues(alpha: 0.16)
                      : ReportDesign.primarySoft,
                  surface: surface,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: cardWidth,
                child: _buildStatCard(
                  icon: Icons.trending_up_rounded,
                  label: 'Avg / Day',
                  value: '${avgHours.toStringAsFixed(1)}h',
                  accent: ReportDesign.present,
                  softBg: isDark
                      ? ReportDesign.present.withValues(alpha: 0.16)
                      : ReportDesign.presentSoft,
                  surface: surface,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: cardWidth,
                child: _buildStatCard(
                  icon: Icons.event_available_rounded,
                  label: 'Work Days',
                  value: workingDays.toString(),
                  accent: ReportDesign.late,
                  softBg: isDark
                      ? ReportDesign.late.withValues(alpha: 0.16)
                      : ReportDesign.lateSoft,
                  surface: surface,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Daily Target & Peak Highlight Strip
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(ReportDesign.radiusMd),
            border: Border.all(color: border),
            boxShadow: ReportDesign.softShadow,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily 8h Target Pace',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$targetMetDays of $workingDays working days met 8h+',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? ReportDesign.holiday.withValues(alpha: 0.16)
                          : ReportDesign.holidaySoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ReportDesign.holiday.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      peakHours > 0
                          ? 'Peak: ${peakHours.toStringAsFixed(1)}h ($peakLabel)'
                          : 'Peak: --',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ReportDesign.holiday,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: targetProgress,
                  minHeight: 7,
                  backgroundColor: isDark
                      ? const Color(0xFF1E293B)
                      : ReportDesign.neutralSoft,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    avgHours >= 8.0
                        ? ReportDesign.present
                        : ReportDesign.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
    required Color softBg,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(ReportDesign.radiusMd),
        border: Border.all(color: border),
        boxShadow: ReportDesign.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection(
      Map<String, dynamic> data, {
        required bool isDark,
        required Color surface,
        required Color border,
        required Color textPrimary,
        required Color textSecondary,
      }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(ReportDesign.radiusLg),
        border: Border.all(color: border),
        boxShadow: ReportDesign.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.show_chart_rounded,
                color: ReportDesign.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Trend',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      'Dashed line marks 8h daily target',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // Line / Bar Toggle
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : ReportDesign.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildChartToggleBtn(
                      icon: Icons.show_chart_rounded,
                      selected: !_showBarChart,
                      onTap: () => setState(() => _showBarChart = false),
                      textSecondary: textSecondary,
                    ),
                    _buildChartToggleBtn(
                      icon: Icons.bar_chart_rounded,
                      selected: _showBarChart,
                      onTap: () => setState(() => _showBarChart = true),
                      textSecondary: textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.28,
            child: _showBarChart
                ? _buildBarChart(data, border: border, textSecondary: textSecondary)
                : _buildLineChart(data, border: border, textSecondary: textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildChartToggleBtn({
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    required Color textSecondary,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? ReportDesign.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          size: 16,
          color: selected ? Colors.white : textSecondary,
        ),
      ),
    );
  }

  Widget _buildLineChart(
      Map<String, dynamic> data, {
        required Color border,
        required Color textSecondary,
      }) {
    final chartData = (data['chart'] ?? []) as List;
    if (chartData.isEmpty) {
      return const Center(child: Text('No chart data available'));
    }

    final workHours = chartData
        .map((d) => (d['workHours'] as num?)?.toDouble() ?? 0.0)
        .toList();
    final labels =
    chartData.map((d) => (d['label'] as String?) ?? '').toList();

    final maxHours = workHours.reduce((a, b) => a > b ? a : b);
    final maxY = maxHours > 8 ? (maxHours + 2).ceilToDouble() : 10.0;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 2,
          getDrawingHorizontalLine: (value) => FlLine(
            color: border,
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: 8,
              color: ReportDesign.present.withValues(alpha: 0.55),
              strokeWidth: 1.5,
              dashArray: [6, 4],
            ),
          ],
        ),
        titlesData: _buildChartTitles(labels, textSecondary),
        borderData: FlBorderData(
          show: true,
          border: Border(
            bottom: BorderSide(color: border, width: 1),
            left: BorderSide(color: border, width: 1),
          ),
        ),
        minX: 0,
        maxX: (workHours.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(
              workHours.length,
                  (i) => FlSpot(i.toDouble(), workHours[i]),
            ),
            isCurved: true,
            preventCurveOverShooting: true,
            color: ReportDesign.primary,
            barWidth: 2.8,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                if (spot.y > 0) {
                  return FlDotCirclePainter(
                    radius: 3.5,
                    color: Colors.white,
                    strokeWidth: 2,
                    strokeColor: ReportDesign.primary,
                  );
                }
                return FlDotCirclePainter(
                  radius: 0,
                  color: Colors.transparent,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  ReportDesign.primary.withValues(alpha: 0.24),
                  ReportDesign.primary.withValues(alpha: 0.02),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => ReportDesign.textPrimary,
            tooltipRoundedRadius: 10,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final dataPoint = chartData[spot.x.toInt()];
                final date = dataPoint['label'] as String? ?? '';
                final day = dataPoint['day'] as String? ?? '';
                return LineTooltipItem(
                  '$date ($day)\n${spot.y.toStringAsFixed(2)} hrs',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart(
      Map<String, dynamic> data, {
        required Color border,
        required Color textSecondary,
      }) {
    final chartData = (data['chart'] ?? []) as List;
    if (chartData.isEmpty) {
      return const Center(child: Text('No chart data available'));
    }

    final workHours = chartData
        .map((d) => (d['workHours'] as num?)?.toDouble() ?? 0.0)
        .toList();
    final labels =
    chartData.map((d) => (d['label'] as String?) ?? '').toList();

    final maxHours = workHours.reduce((a, b) => a > b ? a : b);
    final maxY = maxHours > 8 ? (maxHours + 2).ceilToDouble() : 10.0;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 2,
          getDrawingHorizontalLine: (value) => FlLine(
            color: border,
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: 8,
              color: ReportDesign.present.withValues(alpha: 0.55),
              strokeWidth: 1.5,
              dashArray: [6, 4],
            ),
          ],
        ),
        titlesData: _buildChartTitles(labels, textSecondary),
        borderData: FlBorderData(
          show: true,
          border: Border(
            bottom: BorderSide(color: border, width: 1),
            left: BorderSide(color: border, width: 1),
          ),
        ),
        barGroups: List.generate(workHours.length, (i) {
          final h = workHours[i];
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: h,
                width: workHours.length > 20 ? 6 : 10,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
                color: h >= 8
                    ? ReportDesign.present
                    : (h > 0 ? ReportDesign.primary : Colors.transparent),
              ),
            ],
          );
        }),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => ReportDesign.textPrimary,
            tooltipRoundedRadius: 10,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final dataPoint = chartData[group.x];
              final date = dataPoint['label'] as String? ?? '';
              final day = dataPoint['day'] as String? ?? '';
              return BarTooltipItem(
                '$date ($day)\n${rod.toY.toStringAsFixed(2)} hrs',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  FlTitlesData _buildChartTitles(List<String> labels, Color textSecondary) {
    return FlTitlesData(
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 34,
          interval: 2,
          getTitlesWidget: (value, meta) => Text(
            '${value.toInt()}h',
            style: TextStyle(
              color: textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 32,
          interval: labels.length > 15 ? 5 : (labels.length > 10 ? 3 : 2),
          getTitlesWidget: (value, meta) {
            final idx = value.toInt();
            if (idx >= 0 && idx < labels.length) {
              final raw = labels[idx].split(' ')[0]; // "01" ya "1"
              final day = int.tryParse(raw)?.toString() ?? raw; // leading zero hatao
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  day,
                  style: TextStyle(
                    fontSize: 10,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildDetailedList(
      Map<String, dynamic> data, {
        required bool isDark,
        required Color surface,
        required Color border,
        required Color textPrimary,
        required Color textSecondary,
      }) {
    final chartData = (data['chart'] ?? []) as List;
    if (chartData.isEmpty) return const SizedBox.shrink();

    final workingDaysData = chartData.where((item) {
      final hours = (item['workHours'] as num?)?.toDouble() ?? 0.0;
      return hours > 0;
    }).toList();

    final filteredDays = workingDaysData.where((item) {
      final hours = (item['workHours'] as num?)?.toDouble() ?? 0.0;
      final day = item['day'] as String? ?? '';
      final isWeekend = day == 'Sat' || day == 'Sun';
      switch (_dayFilter) {
        case _DayFilter.all:
          return true;
        case _DayFilter.fullDay:
          return hours >= 8.0;
        case _DayFilter.shortDay:
          return hours < 8.0;
        case _DayFilter.weekend:
          return isWeekend;
      }
    }).toList();

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(ReportDesign.radiusLg),
        border: Border.all(color: border),
        boxShadow: ReportDesign.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.list_alt_rounded,
                      color: ReportDesign.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Working Days Breakdown',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? ReportDesign.primary.withValues(alpha: 0.16)
                            : ReportDesign.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${filteredDays.length} days',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: ReportDesign.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (workingDaysData.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          label: 'All (${workingDaysData.length})',
                          selected: _dayFilter == _DayFilter.all,
                          onTap: () => setState(() => _dayFilter = _DayFilter.all),
                          isDark: isDark,
                          border: border,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: '8h+ Target',
                          selected: _dayFilter == _DayFilter.fullDay,
                          onTap: () =>
                              setState(() => _dayFilter = _DayFilter.fullDay),
                          isDark: isDark,
                          border: border,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: 'Under 8h',
                          selected: _dayFilter == _DayFilter.shortDay,
                          onTap: () =>
                              setState(() => _dayFilter = _DayFilter.shortDay),
                          isDark: isDark,
                          border: border,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: 'Weekends',
                          selected: _dayFilter == _DayFilter.weekend,
                          onTap: () =>
                              setState(() => _dayFilter = _DayFilter.weekend),
                          isDark: isDark,
                          border: border,
                          textSecondary: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: border),
          if (filteredDays.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.event_busy_rounded,
                      size: 36,
                      color: textSecondary.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      workingDaysData.isEmpty
                          ? 'No working days recorded'
                          : 'No days match this filter',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredDays.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: border),
              itemBuilder: (context, index) {
                final item = filteredDays[index];
                final label = item['label'] as String? ?? '';
                final day = item['day'] as String? ?? '';
                final hours = (item['workHours'] as num?)?.toDouble() ?? 0.0;
                final date = item['date'] as String? ?? '';
                final isWeekend = day == 'Sat' || day == 'Sun';
                final statusColor = _getHoursColor(hours);
                final progress = (hours / 8.0).clamp(0.0, 1.0);

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      // Date Badge
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isWeekend
                              ? (isDark
                              ? ReportDesign.absent.withValues(alpha: 0.16)
                              : ReportDesign.absentSoft)
                              : (isDark
                              ? ReportDesign.primary.withValues(alpha: 0.16)
                              : ReportDesign.primarySoft),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isWeekend
                                ? ReportDesign.absent.withValues(alpha: 0.3)
                                : ReportDesign.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              label.split(' ')[0],
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: isWeekend
                                    ? ReportDesign.absent
                                    : ReportDesign.primary,
                              ),
                            ),
                            Text(
                              day,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isWeekend
                                    ? ReportDesign.absent
                                    : ReportDesign.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatDate(date),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 4,
                                backgroundColor: isDark
                                    ? const Color(0xFF1E293B)
                                    : ReportDesign.neutralSoft,
                                valueColor:
                                AlwaysStoppedAnimation<Color>(statusColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(
                            alpha: isDark ? 0.18 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getHoursIcon(hours),
                              size: 14,
                              color: statusColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${hours.toStringAsFixed(2)}h',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required bool isDark,
    required Color border,
    required Color textSecondary,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? ReportDesign.primary
              : (isDark
              ? const Color(0xFF1E293B)
              : ReportDesign.surfaceMuted),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? ReportDesign.primary : border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : textSecondary,
          ),
        ),
      ),
    );
  }

  Color _getHoursColor(double hours) {
    if (hours >= 8) return ReportDesign.present;
    if (hours >= 6) return ReportDesign.late;
    if (hours > 0) return ReportDesign.absent;
    return ReportDesign.neutral;
  }

  IconData _getHoursIcon(double hours) {
    if (hours >= 8) return Icons.check_circle_rounded;
    if (hours >= 6) return Icons.warning_amber_rounded;
    return Icons.error_outline_rounded;
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateStr;
    }
  }

  String _monthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month];
  }

  String _shortMonthName(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month];
  }
}