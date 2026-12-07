import 'package:intl/intl.dart';

class ParsedDateQuery {
  final DateTime? date;
  final int? month;
  final int? year;
  final bool isMonthOnly;
  final String label;

  const ParsedDateQuery({
    this.date,
    this.month,
    this.year,
    this.isMonthOnly = false,
    required this.label,
  });
}

/// Lightweight natural-language date & month parser for StaffSync Assistant.
/// Supports phrases like:
/// - "today", "yesterday", "tomorrow"
/// - "4th of september", "4 sep", "september 4", "4th sep 2025"
/// - "04/09/2026", "2026-09-04", "4/9"
/// - "this month", "last month", "in september", "august 2026"
class AssistantDateParser {
  static const Map<String, int> _monthMap = {
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  static final String _monthPattern = _monthMap.keys.join('|');

  static ParsedDateQuery? parse(
    String input, {
    bool preferPast = true,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final text = input.toLowerCase().trim();

    if (text.contains('today')) {
      return ParsedDateQuery(
        date: today,
        month: today.month,
        year: today.year,
        label: DateFormat('dd MMM yyyy').format(today),
      );
    }

    if (text.contains('yesterday')) {
      final d = today.subtract(const Duration(days: 1));
      return ParsedDateQuery(
        date: d,
        month: d.month,
        year: d.year,
        label: DateFormat('dd MMM yyyy').format(d),
      );
    }

    if (text.contains('tomorrow')) {
      final d = today.add(const Duration(days: 1));
      return ParsedDateQuery(
        date: d,
        month: d.month,
        year: d.year,
        label: DateFormat('dd MMM yyyy').format(d),
      );
    }

    if (text.contains('this month')) {
      return ParsedDateQuery(
        month: today.month,
        year: today.year,
        isMonthOnly: true,
        label: DateFormat('MMMM yyyy').format(today),
      );
    }

    if (text.contains('last month') || text.contains('previous month')) {
      final prev = DateTime(today.year, today.month - 1, 1);
      return ParsedDateQuery(
        month: prev.month,
        year: prev.year,
        isMonthOnly: true,
        label: DateFormat('MMMM yyyy').format(prev),
      );
    }

    // 1. ISO date: 2026-09-04
    final isoMatch = RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b').firstMatch(text);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!);
      final m = int.tryParse(isoMatch.group(2)!);
      final d = int.tryParse(isoMatch.group(3)!);
      final parsed = _safeDate(y, m, d);
      if (parsed != null) {
        return ParsedDateQuery(
          date: parsed,
          month: parsed.month,
          year: parsed.year,
          label: DateFormat('dd MMM yyyy').format(parsed),
        );
      }
    }

    // 2. Slash/dash date: 04/09/2026 or 4/9 or 04-09-2026 (DD/MM[/YYYY])
    final dmyMatch =
        RegExp(r'\b(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?\b').firstMatch(text);
    if (dmyMatch != null) {
      final d = int.tryParse(dmyMatch.group(1)!);
      final m = int.tryParse(dmyMatch.group(2)!);
      int? y = dmyMatch.group(3) != null ? int.tryParse(dmyMatch.group(3)!) : null;
      if (y != null && y < 100) y += 2000;
      if (d != null && m != null && m >= 1 && m <= 12) {
        final resolvedYear = y ?? _inferYear(m, d, today, preferPast);
        final parsed = _safeDate(resolvedYear, m, d);
        if (parsed != null) {
          return ParsedDateQuery(
            date: parsed,
            month: parsed.month,
            year: parsed.year,
            label: DateFormat('dd MMM yyyy').format(parsed),
          );
        }
      }
    }

    // 3. "4th of september 2026", "4 sep", "4th sept"
    final dayFirstRegex = RegExp(
      '\\b(\\d{1,2})(?:st|nd|rd|th)?\\s+(?:of\\s+)?($_monthPattern)(?:\\s+(\\d{4}))?\\b',
    );
    final dayFirst = dayFirstRegex.firstMatch(text);
    if (dayFirst != null) {
      final d = int.tryParse(dayFirst.group(1)!);
      final m = _monthMap[dayFirst.group(2)!];
      final y = dayFirst.group(3) != null ? int.tryParse(dayFirst.group(3)!) : null;
      if (d != null && m != null) {
        final resolvedYear = y ?? _inferYear(m, d, today, preferPast);
        final parsed = _safeDate(resolvedYear, m, d);
        if (parsed != null) {
          return ParsedDateQuery(
            date: parsed,
            month: parsed.month,
            year: parsed.year,
            label: DateFormat('dd MMM yyyy').format(parsed),
          );
        }
      }
    }

    // 4. "september 4th 2026", "sep 4"
    final monthFirstRegex = RegExp(
      '\\b($_monthPattern)\\s+(\\d{1,2})(?:st|nd|rd|th)?(?:,?\\s+(\\d{4}))?\\b',
    );
    final monthFirst = monthFirstRegex.firstMatch(text);
    if (monthFirst != null) {
      final m = _monthMap[monthFirst.group(1)!];
      final d = int.tryParse(monthFirst.group(2)!);
      final y =
          monthFirst.group(3) != null ? int.tryParse(monthFirst.group(3)!) : null;
      if (d != null && m != null) {
        final resolvedYear = y ?? _inferYear(m, d, today, preferPast);
        final parsed = _safeDate(resolvedYear, m, d);
        if (parsed != null) {
          return ParsedDateQuery(
            date: parsed,
            month: parsed.month,
            year: parsed.year,
            label: DateFormat('dd MMM yyyy').format(parsed),
          );
        }
      }
    }

    // 5. Month only: "in september", "august 2026"
    final monthOnlyRegex = RegExp(
      '\\b($_monthPattern)(?:\\s+(\\d{4}))?\\b',
    );
    final monthOnly = monthOnlyRegex.firstMatch(text);
    if (monthOnly != null) {
      final m = _monthMap[monthOnly.group(1)!];
      final y =
          monthOnly.group(2) != null ? int.tryParse(monthOnly.group(2)!) : null;
      if (m != null) {
        final resolvedYear = y ?? _inferMonthYear(m, today, preferPast);
        final monthDate = DateTime(resolvedYear, m, 1);
        return ParsedDateQuery(
          month: m,
          year: resolvedYear,
          isMonthOnly: true,
          label: DateFormat('MMMM yyyy').format(monthDate),
        );
      }
    }

    return null;
  }

  static int _inferYear(int month, int day, DateTime today, bool preferPast) {
    final candidate = _safeDate(today.year, month, day);
    if (candidate == null) return today.year;
    if (preferPast && candidate.isAfter(today)) {
      return today.year - 1;
    }
    if (!preferPast && candidate.isBefore(today)) {
      return today.year + 1;
    }
    return today.year;
  }

  static int _inferMonthYear(int month, DateTime today, bool preferPast) {
    if (preferPast && month > today.month) {
      return today.year - 1;
    }
    if (!preferPast && month < today.month) {
      return today.year + 1;
    }
    return today.year;
  }

  static DateTime? _safeDate(int? year, int? month, int? day) {
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }
}
