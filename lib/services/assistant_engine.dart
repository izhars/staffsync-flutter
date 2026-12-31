import 'package:intl/intl.dart';

import 'announcement_api.dart';
import 'assets_service.dart';
import 'assistant_date_parser.dart';
import 'attendance_api.dart';
import 'auth_service.dart';
import 'award_service.dart';
import 'celebration_api.dart';
import 'combo_services.dart';
import 'expense_api.dart';
import 'faq_api.dart';
import 'holiday_api.dart';
import 'leave_api.dart';
import 'payroll_api.dart';
import 'policy_service.dart';
import 'poll_service.dart';
import 'project_service.dart';
import 'shift_service.dart';
import 'task_api.dart';
import 'ticket_service.dart';

enum AssistantNavTarget {
  attendanceReport,
  leave,
  comboOff,
  shift,
  holidays,
  payroll,
  expenses,
  tasks,
  projects,
  assets,
  awards,
  celebrations,
  polls,
  announcements,
  policies,
  faqs,
  support,
  profile,
}

class AssistantMetric {
  final String label;
  final String value;

  const AssistantMetric({required this.label, required this.value});
}

class AssistantChip {
  final String label;
  final String query;

  const AssistantChip({required this.label, required this.query});
}

enum AssistantPendingActionType { applyLeave, applyComboOff, raiseTicket }

class AssistantActionCard {
  final AssistantPendingActionType type;
  final String title;
  final List<AssistantMetric> details;
  final Map<String, dynamic> payload;
  bool resolved;
  bool cancelled;

  AssistantActionCard({
    required this.type,
    required this.title,
    required this.details,
    required this.payload,
    this.resolved = false,
    this.cancelled = false,
  });
}

class AssistantMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? cardTitle;
  final List<AssistantMetric> metrics;
  final List<AssistantChip> chips;
  final AssistantActionCard? actionCard;
  final AssistantNavTarget? navTarget;
  final String? navLabel;

  AssistantMessage({
    required this.id,
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.cardTitle,
    this.metrics = const [],
    this.chips = const [],
    this.actionCard,
    this.navTarget,
    this.navLabel,
  }) : timestamp = timestamp ?? DateTime.now();
}

enum _FlowType { none, applyLeave, applyComboOff, raiseTicket }

enum _LeaveStep { type, startDate, endDate, duration, reason }

enum _ComboOffStep { date, reason }

enum _TicketStep { category, subject, description }

class AssistantEngine {
  final AuthService _authService = AuthService();
  final AttendanceService _attendanceService = AttendanceService();
  final LeavesService _leavesService = LeavesService();
  final ComboApi _comboApi = ComboApi();
  final ShiftService _shiftService = ShiftService();
  final HolidayService _holidayService = HolidayService();
  final PayrollService _payrollService = PayrollService();
  final ExpenseService _expenseService = ExpenseService();
  final TaskApi _taskApi = TaskApi();
  final ProjectService _projectService = ProjectService();
  final AssetsService _assetsService = AssetsService();
  final AwardService _awardService = AwardService();
  final CelebrationService _celebrationService = CelebrationService();
  final PollService _pollService = PollService();
  final AnnouncementService _announcementService = AnnouncementService();
  final PolicyService _policyService = PolicyService();
  final FAQService _faqService = FAQService();
  final TicketService _ticketService = TicketService();

  _FlowType _activeFlow = _FlowType.none;
  _LeaveStep _leaveStep = _LeaveStep.type;
  _ComboOffStep _comboStep = _ComboOffStep.date;
  _TicketStep _ticketStep = _TicketStep.category;

  String? _draftLeaveType;
  DateTime? _draftLeaveStart;
  DateTime? _draftLeaveEnd;
  String _draftLeaveDuration = 'full';
  String? _draftHalfDayType;
  bool _punchedInToday = false;
  double _draftCasualBalance = 0;
  double _draftComboBalance = 0;
  DateTime? _draftComboDate;
  String? _draftTicketCategory;
  String? _draftTicketSubject;

  int _idCounter = 0;
  String _nextId() => 'msg_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  static const List<AssistantChip> defaultStarterChips = [
    AssistantChip(label: 'My Day Briefing', query: 'my day summary'),
    AssistantChip(label: "Today's Attendance", query: "today's attendance"),
    AssistantChip(label: 'Leave Balance', query: 'my leave balance'),
    AssistantChip(label: 'Apply Leave', query: 'apply leave'),
    AssistantChip(label: 'Comp-Offs', query: 'my comp off'),
    AssistantChip(label: 'Apply Comp-Off', query: 'apply comp off'),
    AssistantChip(label: 'My Shift', query: 'my shift'),
    AssistantChip(label: 'Next Holiday', query: 'upcoming holidays'),
    AssistantChip(label: 'Latest Payslip', query: 'latest payslip'),
    AssistantChip(label: 'My Tasks', query: 'my tasks'),
    AssistantChip(label: 'My Expenses', query: 'my expenses'),
    AssistantChip(label: 'Celebrations', query: 'today celebrations'),
    AssistantChip(label: 'My Assets', query: 'my assets'),
    AssistantChip(label: 'Raise Ticket', query: 'raise support ticket'),
  ];

  AssistantMessage buildWelcomeMessage() {
    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text:
          'Hi! I\'m your SCAIL HRMS Assistant. Ask me anything about your attendance '
          '(e.g. "on 4th of september give me the attendance data"), leave balance, '
          'comp-offs, shifts, payslips, expenses, tasks, projects, assets, awards, '
          'celebrations, polls, policies, or start a guided action below.',
      chips: defaultStarterChips,
    );
  }

  void _resetFlow() {
    _activeFlow = _FlowType.none;
    _draftLeaveType = null;
    _draftLeaveStart = null;
    _draftLeaveEnd = null;
    _draftLeaveDuration = 'full';
    _draftHalfDayType = null;
    _punchedInToday = false;
    _draftCasualBalance = 0;
    _draftComboBalance = 0;
    _draftComboDate = null;
    _draftTicketCategory = null;
    _draftTicketSubject = null;
  }

  Future<AssistantMessage> handleUserMessage(String rawInput) async {
    final input = rawInput.trim();
    final lower = input.toLowerCase();

    if (lower == 'cancel' || lower == 'stop' || lower == 'exit') {
      if (_activeFlow != _FlowType.none) {
        _resetFlow();
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Cancelled. How else can I help you?',
          chips: defaultStarterChips,
        );
      }
    }

    if (_activeFlow != _FlowType.none && _isExplicitFlowSwitch(lower)) {
      _resetFlow();
    }

    if (_activeFlow == _FlowType.applyLeave) {
      return _handleLeaveFlowInput(input);
    }
    if (_activeFlow == _FlowType.applyComboOff) {
      return _handleComboOffFlowInput(input);
    }
    if (_activeFlow == _FlowType.raiseTicket) {
      return _handleTicketFlowInput(input);
    }

    // Greeting / Help
    if (_matchesAny(lower, ['hi', 'hello', 'hey', 'help', 'what can you do'])) {
      if (lower.split(RegExp(r'\s+')).length <= 5) {
        return buildWelcomeMessage();
      }
    }

    // Daily Briefing / Overview
    if (_matchesAny(lower, [
      'my day',
      'daily briefing',
      'briefing',
      'overview',
      'summary',
      'dashboard',
    ]) &&
        !_matchesAny(lower, ['attendance', 'leave', 'expense', 'payroll'])) {
      return _handleDailyBriefing();
    }

    // Guided Apply Comp-Off
    if (_matchesAny(lower, [
      'apply comp off',
      'apply comp-off',
      'apply comp of',
      'apply combo off',
      'apply combo-off',
      'apply combo of',
      'apply for comp off',
      'apply for combo off',
      'request comp off',
      'request comp of',
      'request combo off',
      'claim comp off',
      'claim combo off',
      'apply compoff',
      'apply combooff',
    ])) {
      return await _startComboOffFlow(lower);
    }

    // Guided Apply Leave
    if (_matchesAny(lower, [
      'apply leave',
      'apply for leave',
      'request leave',
      'take leave',
      'need leave',
      'book leave',
      'apply casual leave',
      'apply combo leave',
    ])) {
      return await _startLeaveFlow(lower);
    }

    // Guided Raise Support Ticket
    if (_matchesAny(lower, [
      'raise ticket',
      'create ticket',
      'support ticket',
      'raise a ticket',
      'open ticket',
      'report issue',
      'raise support',
      'create support',
      'helpdesk',
    ])) {
      return _startTicketFlow();
    }

    // My Tickets
    if (_matchesAny(lower, ['my ticket', 'tickets', 'ticket status'])) {
      return _handleMyTickets();
    }

    // Profile / Identity
    if (_matchesAny(lower, [
      'who am i',
      'my profile',
      'employee id',
      'my department',
      'my designation',
      'my role',
      'my email',
      'profile',
    ])) {
      return _handleProfileQuery();
    }

    // Attendance (today, specific date, or month)
    if (_matchesAny(lower, [
      'attendance',
      'check in',
      'checkin',
      'check-in',
      'check out',
      'checkout',
      'present',
      'absent',
      'work hours',
      'working hours',
      'attendance report',
      'late',
    ])) {
      return _handleAttendanceQuery(input);
    }

    // Comp-Off
    if (_matchesAny(lower, [
      'comp off',
      'comp-off',
      'comp of',
      'combo off',
      'combo-off',
      'combo of',
      'combooff',
      'compoff',
      'compensatory off',
    ])) {
      return _handleMyComboOffs();
    }

    // Leave Balance / My Leaves
    if (_matchesAny(lower, ['leave', 'leaves', 'chutti'])) {
      final asksBalance = _matchesAny(lower, ['balance', 'bal', 'remaining', 'left', 'available']);
      if (!asksBalance && _matchesAny(lower, ['my leave', 'applied', 'pending', 'status', 'history'])) {
        return _handleMyLeaves();
      }
      return _handleLeaveBalance();
    }

    // Shift
    if (_matchesAny(lower, ['shift', 'timing', 'work schedule', 'working days'])) {
      return _handleMyShift();
    }

    // Holidays
    if (_matchesAny(lower, ['holiday', 'holidays', 'festival', 'off day'])) {
      return _handleHolidaysQuery(input);
    }

    // Payroll / Salary
    if (_matchesAny(lower, ['salary', 'payslip', 'pay slip', 'payroll', 'ctc'])) {
      return _handlePayrollQuery(input);
    }

    // Expenses
    if (_matchesAny(lower, ['expense', 'expenses', 'reimbursement', 'claim'])) {
      return _handleExpensesQuery();
    }

    // Projects
    if (_matchesAny(lower, ['project', 'projects'])) {
      return _handleProjectsQuery();
    }

    // Tasks
    if (_matchesAny(lower, ['task', 'tasks', 'todo', 'to-do'])) {
      return _handleTasksQuery();
    }

    // Assets
    if (_matchesAny(lower, ['asset', 'assets', 'laptop', 'device', 'hardware'])) {
      return _handleAssetsQuery();
    }

    // Awards
    if (_matchesAny(lower, ['award', 'awards', 'recognition', 'badge'])) {
      return _handleAwardsQuery();
    }

    // Celebrations
    if (_matchesAny(lower, [
      'celebration',
      'celebrations',
      'birthday',
      'birthdays',
      'anniversary',
      'anniversaries',
    ])) {
      return _handleCelebrationsQuery();
    }

    // Polls
    if (_matchesAny(lower, ['poll', 'polls', 'vote', 'voting', 'survey'])) {
      return _handlePollsQuery();
    }

    // Announcements
    if (_matchesAny(lower, ['announcement', 'announcements', 'news', 'update'])) {
      return _handleAnnouncementsQuery();
    }

    // Policies
    if (_matchesAny(lower, ['policy', 'policies', 'rule', 'wfh', 'guideline'])) {
      return _handlePoliciesQuery(lower);
    }

    // FAQs
    if (_matchesAny(lower, ['faq', 'faqs', 'question', 'how to'])) {
      return _handleFaqsQuery(lower);
    }

    // Fallback
    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text:
          'I didn\'t quite catch that. You can ask about attendance for any date '
          '(e.g. "on 4th of september give me the attendance data"), my day briefing, '
          'leave balance, comp-off, shift, holidays, payslip, expenses, tasks, '
          'projects, assets, awards, celebrations, polls, or policies.',
      chips: defaultStarterChips,
    );
  }

  // ===================== CONFIRMATION EXECUTION =====================

  Future<AssistantMessage> confirmAction(AssistantActionCard card) async {
    if (card.resolved) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'This action has already been processed.',
      );
    }

    try {
      if (card.type == AssistantPendingActionType.applyLeave) {
        await _leavesService.applyLeave(card.payload);
        card.resolved = true;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Your leave request has been submitted successfully.',
          cardTitle: 'Leave Submitted',
          metrics: card.details,
          navTarget: AssistantNavTarget.leave,
          navLabel: 'Open Leave Screen',
        );
      }

      if (card.type == AssistantPendingActionType.applyComboOff) {
        final date = DateTime.parse(card.payload['date'] as String);
        final reason = card.payload['reason'] as String;
        final ok = await _comboApi.applyComboOff(reason, date);
        card.resolved = true;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: ok
              ? 'Your comp-off request has been submitted.'
              : 'Comp-off request could not be submitted.',
          cardTitle: ok ? 'Comp-Off Submitted' : 'Comp-Off Failed',
          metrics: card.details,
          navTarget: AssistantNavTarget.comboOff,
          navLabel: 'Open Comp-Off Screen',
        );
      }

      if (card.type == AssistantPendingActionType.raiseTicket) {
        final ticket = await _ticketService.createTicket(
          subject: card.payload['subject'] as String,
          category: card.payload['category'] as String,
          priority: card.payload['priority'] as String,
          description: card.payload['description'] as String,
        );
        card.resolved = true;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Support ticket created successfully.',
          cardTitle: 'Ticket Created',
          metrics: [
            AssistantMetric(label: 'Ticket #', value: ticket.displayTicketId),
            ...card.details,
          ],
          navTarget: AssistantNavTarget.support,
          navLabel: 'Open Support Tickets',
        );
      }
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Failed to complete the action: $e',
      );
    }

    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text: 'Unknown action.',
    );
  }

  AssistantMessage cancelAction(AssistantActionCard card) {
    card.resolved = true;
    card.cancelled = true;
    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text: 'Action cancelled. Let me know if you need anything else.',
      chips: defaultStarterChips,
    );
  }

  // ===================== DAILY BRIEFING =====================

  Future<AssistantMessage> _handleDailyBriefing() async {
    try {
      final results = await Future.wait([
        _attendanceService.fetchTodayAttendance().catchError((_) => <String, dynamic>{}),
        _shiftService.getMyShift().catchError((_) => null),
        _leavesService.getLeaveBalance().catchError((_) => <String, dynamic>{}),
        _taskApi.getMyTasks(limit: 5).catchError((_) => <String, dynamic>{}),
      ]);

      final attData = results[0] as Map<String, dynamic>;
      final att = (attData['attendance'] ?? attData['data'] ?? attData) as Map<String, dynamic>?;
      final status = (att != null && att['status'] != null)
          ? _titleCase(att['status'].toString())
          : 'Not Checked In';
      final checkIn = att != null && att['checkIn'] is Map
          ? _formatTime(att['checkIn']['time']?.toString())
          : '--';

      final shift = results[1];
      final shiftStr = shift != null
          ? '${(shift as dynamic).shift.startTime} - ${(shift as dynamic).shift.endTime}'
          : '--';

      final tasksMap = results[3] as Map<String, dynamic>;
      final tasksList = (tasksMap['tasks'] ?? tasksMap['data'] ?? []) as List<dynamic>;

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here is your SCAIL HRMS briefing for today (${DateFormat('dd MMM yyyy').format(DateTime.now())}):',
        cardTitle: 'My Day Summary',
        metrics: [
          AssistantMetric(label: 'Attendance', value: '$status ($checkIn)'),
          AssistantMetric(label: 'My Shift', value: shiftStr),
          AssistantMetric(label: 'Open Tasks', value: '${tasksList.length}'),
        ],
        chips: const [
          AssistantChip(label: 'Leave Balance', query: 'my leave balance'),
          AssistantChip(label: 'My Tasks', query: 'my tasks'),
          AssistantChip(label: 'Today Celebrations', query: 'today celebrations'),
        ],
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not build daily briefing: $e',
      );
    }
  }

  // ===================== PROFILE =====================

  Future<AssistantMessage> _handleProfileQuery() async {
    try {
      final user = await _authService.getCurrentUser();
      if (user == null) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Could not load your profile details right now.',
          navTarget: AssistantNavTarget.profile,
          navLabel: 'Open Profile',
        );
      }

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your profile details:',
        cardTitle: user.fullName,
        metrics: [
          AssistantMetric(label: 'Employee ID', value: user.employeeId),
          AssistantMetric(label: 'Role', value: _titleCase(user.role)),
          AssistantMetric(
            label: 'Department',
            value: (user.department?.toString() ?? '').isNotEmpty
                ? user.department.toString()
                : '--',
          ),
          AssistantMetric(
            label: 'Designation',
            value: (user.designation ?? '').isNotEmpty ? user.designation! : '--',
          ),
          AssistantMetric(label: 'Email', value: user.email),
        ],
        navTarget: AssistantNavTarget.profile,
        navLabel: 'Open My Profile',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load profile: $e',
      );
    }
  }

  // ===================== ATTENDANCE =====================

  Future<AssistantMessage> _handleAttendanceQuery(String input) async {
    try {
      final parsed = AssistantDateParser.parse(input, preferPast: true);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      if (parsed == null ||
          (parsed.date != null &&
              parsed.date!.year == today.year &&
              parsed.date!.month == today.month &&
              parsed.date!.day == today.day)) {
        final data = await _attendanceService.fetchTodayAttendance();
        final att = (data['attendance'] ?? data['data'] ?? data) as Map<String, dynamic>?;
        if (att == null || att.isEmpty || (att['checkIn'] == null && att['status'] == null)) {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text: 'No attendance record found for today (${DateFormat('dd MMM yyyy').format(today)}) yet.',
            navTarget: AssistantNavTarget.attendanceReport,
            navLabel: 'Open Attendance Report',
            chips: const [
              AssistantChip(label: 'Yesterday Attendance', query: 'yesterday attendance'),
              AssistantChip(label: 'This Month Attendance', query: 'this month attendance'),
            ],
          );
        }
        return _formatSingleAttendance(
          att,
          'Today • ${DateFormat('dd MMM yyyy').format(today)}',
        );
      }

      final month = parsed.month ?? today.month;
      final year = parsed.year ?? today.year;
      final data = await _attendanceService.fetchMyAttendance(month: month, year: year);
      final list = (data['attendance'] as List<dynamic>?) ?? const [];

      if (parsed.isMonthOnly || parsed.date == null) {
        return _formatMonthlyAttendance(list, parsed.label);
      }

      final target = parsed.date!;
      Map<String, dynamic>? match;
      for (final item in list) {
        if (item is! Map) continue;
        final rawDate = item['date']?.toString();
        if (rawDate == null) continue;
        final dt = DateTime.tryParse(rawDate)?.toLocal();
        if (dt != null &&
            dt.year == target.year &&
            dt.month == target.month &&
            dt.day == target.day) {
          match = Map<String, dynamic>.from(item);
          break;
        }
      }

      if (match == null) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text:
              'No attendance record was found for ${parsed.label}. '
              'It may be a weekend, holiday, or absent day.',
          navTarget: AssistantNavTarget.attendanceReport,
          navLabel: 'Open Attendance Report',
          chips: [
            AssistantChip(
              label: '${DateFormat('MMMM').format(target)} Summary',
              query: 'attendance for ${DateFormat('MMMM yyyy').format(target)}',
            ),
            const AssistantChip(label: 'Holidays', query: 'upcoming holidays'),
          ],
        );
      }

      return _formatSingleAttendance(match, parsed.label);
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load attendance data: $e',
      );
    }
  }

  AssistantMessage _formatSingleAttendance(
    Map<String, dynamic> record,
    String dateLabel,
  ) {
    final status = (record['status'] ?? 'Recorded').toString();
    final checkInRaw = record['checkIn'] is Map ? record['checkIn']['time']?.toString() : null;
    final checkOutRaw = record['checkOut'] is Map ? record['checkOut']['time']?.toString() : null;
    final checkInStr = _formatTime(checkInRaw);
    final checkOutStr = _formatTime(checkOutRaw);
    final workHours = _attendanceService.getWorkHours(record);
    final hoursStr = workHours != null ? '${workHours.toStringAsFixed(2)} hrs' : '--';
    final isLate = record['isLate'] == true ? 'Yes' : 'No';

    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text: 'Here is your attendance record for $dateLabel:',
      cardTitle: 'Attendance • $dateLabel',
      metrics: [
        AssistantMetric(label: 'Status', value: _titleCase(status)),
        AssistantMetric(label: 'Check In', value: checkInStr),
        AssistantMetric(label: 'Check Out', value: checkOutStr),
        AssistantMetric(label: 'Work Hours', value: hoursStr),
        AssistantMetric(label: 'Late', value: isLate),
      ],
      navTarget: AssistantNavTarget.attendanceReport,
      navLabel: 'Open Attendance Report',
    );
  }

  AssistantMessage _formatMonthlyAttendance(List<dynamic> list, String label) {
    int present = 0;
    int halfDay = 0;
    int absent = 0;
    int leave = 0;
    int late = 0;

    for (final item in list) {
      if (item is! Map) continue;
      final status = (item['status'] ?? '').toString().toLowerCase();
      if (status.contains('present')) {
        present++;
      } else if (status.contains('half')) {
        halfDay++;
      } else if (status.contains('leave')) {
        leave++;
      } else if (status.contains('absent')) {
        absent++;
      }
      if (item['isLate'] == true) late++;
    }

    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text: 'Here is your attendance summary for $label:',
      cardTitle: 'Attendance Summary • $label',
      metrics: [
        AssistantMetric(label: 'Records Found', value: '${list.length}'),
        AssistantMetric(label: 'Present', value: '$present'),
        AssistantMetric(label: 'Half Day', value: '$halfDay'),
        AssistantMetric(label: 'On Leave', value: '$leave'),
        AssistantMetric(label: 'Absent', value: '$absent'),
        AssistantMetric(label: 'Late Check-Ins', value: '$late'),
      ],
      navTarget: AssistantNavTarget.attendanceReport,
      navLabel: 'Open Full Report',
    );
  }

  // ===================== LEAVES & COMP-OFF =====================

  Future<AssistantMessage> _handleLeaveBalance() async {
    try {
      final rawBal = await _leavesService.getLeaveBalance();
      final bal = (rawBal['leaveBalance'] is Map)
          ? Map<String, dynamic>.from(rawBal['leaveBalance'] as Map)
          : rawBal;
      if (bal.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No leave balance details were returned right now.',
          navTarget: AssistantNavTarget.leave,
          navLabel: 'Open Leaves',
        );
      }

      final metrics = <AssistantMetric>[];
      bal.forEach((key, value) {
        if (value is Map && value.containsKey('remaining')) {
          metrics.add(
            AssistantMetric(
              label: _titleCase(key.toString()),
              value: '${value['remaining']} left',
            ),
          );
        } else if (value is num || value is String) {
          final parsed = double.tryParse(value.toString());
          metrics.add(
            AssistantMetric(
              label: _titleCase(key.toString()),
              value: parsed != null ? '${_formatBalanceNum(parsed)} left' : value.toString(),
            ),
          );
        }
      });

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here is your current leave balance:',
        cardTitle: 'Leave Balance',
        metrics: metrics.take(6).toList(),
        navTarget: AssistantNavTarget.leave,
        navLabel: 'Open Leave Screen',
        chips: const [
          AssistantChip(label: 'Apply Leave', query: 'apply leave'),
          AssistantChip(label: 'My Leave History', query: 'my leaves'),
          AssistantChip(label: 'Comp-Offs', query: 'my comp off'),
        ],
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not fetch leave balance: $e',
      );
    }
  }

  Future<AssistantMessage> _handleMyLeaves() async {
    try {
      final leaves = await _leavesService.getMyLeaves();
      if (leaves.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'You have no leave applications on record.',
          navTarget: AssistantNavTarget.leave,
          navLabel: 'Open Leave Screen',
        );
      }

      final metrics = <AssistantMetric>[];
      for (final item in leaves.take(5)) {
        if (item is! Map) continue;
        final type = _titleCase((item['leaveType'] ?? 'Leave').toString());
        final status = _titleCase((item['status'] ?? 'Pending').toString());
        final start = _formatShortDate(item['startDate']?.toString());
        metrics.add(AssistantMetric(label: '$type ($start)', value: status));
      }

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Showing your ${leaves.length > 5 ? 'latest 5 of ${leaves.length}' : leaves.length} leave requests:',
        cardTitle: 'My Leaves',
        metrics: metrics,
        navTarget: AssistantNavTarget.leave,
        navLabel: 'Manage Leaves',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load your leaves: $e',
      );
    }
  }

  Future<AssistantMessage> _handleMyComboOffs() async {
    if (await _isSiteEmployee()) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'Site employees (SCAIPLS) are not eligible for Combo-Off / Comp-Off. '
            'Please use regular Leave Management with your Casual leave balance.',
        navTarget: AssistantNavTarget.leave,
        navLabel: 'Open Leave Screen',
        chips: const [
          AssistantChip(label: 'Leave Balance', query: 'my leave balance'),
          AssistantChip(label: 'Apply Casual Leave', query: 'apply casual leave'),
        ],
      );
    }
    try {
      final list = await _comboApi.getMyComboOffs();
      if (list.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'You have no comp-off requests yet.',
          navTarget: AssistantNavTarget.comboOff,
          navLabel: 'Open Comp-Off Screen',
          chips: const [
            AssistantChip(label: 'Apply Comp-Off', query: 'apply comp off'),
          ],
        );
      }

      final metrics = list.take(5).map((c) {
        return AssistantMetric(
          label: '${DateFormat('dd MMM yyyy').format(c.date)} • ${c.reason}',
          value: _titleCase(c.status),
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your comp-off requests:',
        cardTitle: 'My Comp-Offs',
        metrics: metrics,
        navTarget: AssistantNavTarget.comboOff,
        navLabel: 'Open Comp-Off Screen',
        chips: const [
          AssistantChip(label: 'Apply Comp-Off', query: 'apply comp off'),
        ],
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load comp-offs: $e',
      );
    }
  }

  Future<bool> _isSiteEmployee() async {
    try {
      final user = await _authService.getCurrentUser();
      if (user != null) return user.isSiteEmployee;
      final empId = await _authService.getEmployeeId();
      return (empId ?? '').trim().toUpperCase().startsWith('SCAIPLS');
    } catch (_) {
      return false;
    }
  }

  Future<AssistantMessage> _startComboOffFlow(String lower) async {
    _resetFlow();
    if (await _isSiteEmployee()) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'Site employees (SCAIPLS) are not eligible for Combo-Off. '
            'Please apply through regular Leave Management using your Casual leave balance.',
        navTarget: AssistantNavTarget.leave,
        navLabel: 'Open Leave Screen',
        chips: const [
          AssistantChip(label: 'Apply Casual Leave', query: 'apply casual leave'),
          AssistantChip(label: 'Leave Balance', query: 'my leave balance'),
        ],
      );
    }
    _activeFlow = _FlowType.applyComboOff;
    final parsed = AssistantDateParser.parse(lower, preferPast: true);
    if (parsed?.date != null) {
      _draftComboDate = parsed!.date;
      _comboStep = _ComboOffStep.reason;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'Applying comp-off for ${DateFormat('dd MMM yyyy').format(_draftComboDate!)}. '
            'What is the reason?',
        chips: const [
          AssistantChip(label: 'Weekend work', query: 'Worked on weekend'),
          AssistantChip(label: 'Holiday work', query: 'Worked on holiday'),
          AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    _comboStep = _ComboOffStep.date;
    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text: 'Which date did you work for this comp-off? (e.g. "yesterday" or "29 nov")',
      chips: const [
        AssistantChip(label: 'Yesterday', query: 'yesterday'),
        AssistantChip(label: 'Today', query: 'today'),
        AssistantChip(label: 'Cancel', query: 'cancel'),
      ],
    );
  }

  AssistantMessage _handleComboOffFlowInput(String input) {
    switch (_comboStep) {
      case _ComboOffStep.date:
        final parsed = AssistantDateParser.parse(input, preferPast: true);
        if (parsed?.date == null) {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text: 'Please provide a valid date (e.g. "yesterday" or "30 nov").',
            chips: const [AssistantChip(label: 'Cancel', query: 'cancel')],
          );
        }
        _draftComboDate = parsed!.date;
        _comboStep = _ComboOffStep.reason;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text:
              'Date set to ${DateFormat('dd MMM yyyy').format(_draftComboDate!)}. '
              'Please enter the reason:',
          chips: const [
            AssistantChip(label: 'Weekend work', query: 'Worked on weekend'),
            AssistantChip(label: 'Holiday work', query: 'Worked on holiday'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );

      case _ComboOffStep.reason:
        final reason = input.trim();
        final date = _draftComboDate!;
        final details = [
          AssistantMetric(
            label: 'Date',
            value: DateFormat('dd MMM yyyy').format(date),
          ),
          AssistantMetric(label: 'Reason', value: reason),
        ];
        _resetFlow();
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Please review and confirm your comp-off request:',
          actionCard: AssistantActionCard(
            type: AssistantPendingActionType.applyComboOff,
            title: 'Confirm Comp-Off Request',
            details: details,
            payload: {
              'date': date.toIso8601String(),
              'reason': reason,
            },
          ),
        );
    }
  }

  double _extractLeaveDays(Map<String, dynamic> rawBal, String key) {
    final bal = (rawBal['leaveBalance'] is Map)
        ? Map<String, dynamic>.from(rawBal['leaveBalance'] as Map)
        : rawBal;
    final val = bal[key];
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0;
    if (val is Map) {
      final rem = val['remaining'] ?? val['available'] ?? val['balance'];
      if (rem is num) return rem.toDouble();
      if (rem is String) return double.tryParse(rem) ?? 0;
    }
    return 0;
  }

  String _formatBalanceNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<bool> _checkPunchedInToday() async {
    try {
      final data = await _attendanceService.fetchTodayAttendance();
      final att = (data['attendance'] ?? data['data'] ?? data) as Map<String, dynamic>?;
      if (att == null) return false;
      final checkIn = att['checkIn'];
      if (checkIn is Map && checkIn['time'] != null && checkIn['time'].toString().isNotEmpty) {
        return true;
      }
      if (data['hasCheckedIn'] == true) return true;
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<AssistantMessage> _startLeaveFlow(String lower) async {
    _resetFlow();

    Map<String, dynamic> bal = {};
    try {
      final results = await Future.wait([
        _leavesService.getLeaveBalance(),
        _checkPunchedInToday(),
      ]);
      bal = results[0] as Map<String, dynamic>;
      _punchedInToday = results[1] as bool;
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not verify your leave balance before applying: $e',
        navTarget: AssistantNavTarget.leave,
        navLabel: 'Open Leave Screen',
      );
    }

    final siteEmployee = await _isSiteEmployee();
    _draftCasualBalance = _extractLeaveDays(bal, 'casual');
    _draftComboBalance = siteEmployee ? 0 : _extractLeaveDays(bal, 'combo');

    if (_draftCasualBalance <= 0 && _draftComboBalance < 1) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'You currently have no remaining Casual or Combo leave balance to apply.',
        cardTitle: 'Remaining Leave Balance',
        metrics: [
          AssistantMetric(
            label: 'Casual',
            value: '${_formatBalanceNum(_draftCasualBalance)} left',
          ),
          AssistantMetric(
            label: 'Combo',
            value: '${_formatBalanceNum(_draftComboBalance)} left',
          ),
        ],
        navTarget: AssistantNavTarget.leave,
        navLabel: 'Open Leave Screen',
        chips: const [
          AssistantChip(label: 'Apply Comp-Off', query: 'apply comp off'),
          AssistantChip(label: 'My Leaves', query: 'my leaves'),
        ],
      );
    }

    _activeFlow = _FlowType.applyLeave;

    if (lower.contains('casual')) {
      _draftLeaveType = 'casual';
    } else if (lower.contains('combo') || lower.contains('comp')) {
      _draftLeaveType = 'combo';
    }

    if (_draftLeaveType == 'casual' && _draftCasualBalance <= 0) {
      _draftLeaveType = null;
      _leaveStep = _LeaveStep.type;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'You have 0 Casual leave remaining. '
            'You have ${_formatBalanceNum(_draftComboBalance)} Combo leave(s) available — would you like to apply Combo leave instead?',
        chips: [
          AssistantChip(
            label: 'Combo (${_formatBalanceNum(_draftComboBalance)} left)',
            query: 'combo',
          ),
          const AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    if (_draftLeaveType == 'combo' && _draftComboBalance < 1) {
      _draftLeaveType = null;
      _leaveStep = _LeaveStep.type;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'You have 0 Combo credits available. '
            'You have ${_formatBalanceNum(_draftCasualBalance)} Casual leave(s) remaining — would you like to apply Casual leave instead?',
        chips: [
          AssistantChip(
            label: 'Casual (${_formatBalanceNum(_draftCasualBalance)} left)',
            query: 'casual',
          ),
          const AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    final parsed = AssistantDateParser.parse(lower, preferPast: false);
    if (parsed?.date != null) {
      _draftLeaveStart = parsed!.date;
    }

    if (_draftLeaveType == null) {
      _leaveStep = _LeaveStep.type;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Sure! Here is your remaining balance. Which leave type would you like to apply?',
        cardTitle: 'Available Leave Balance',
        metrics: [
          AssistantMetric(
            label: 'Casual',
            value: '${_formatBalanceNum(_draftCasualBalance)} day(s)',
          ),
          AssistantMetric(
            label: 'Combo',
            value: '${_formatBalanceNum(_draftComboBalance)} day(s)',
          ),
        ],
        chips: [
          if (_draftCasualBalance > 0)
            AssistantChip(
              label: 'Casual (${_formatBalanceNum(_draftCasualBalance)} left)',
              query: 'casual',
            ),
          if (_draftComboBalance >= 1)
            AssistantChip(
              label: 'Combo (${_formatBalanceNum(_draftComboBalance)} left)',
              query: 'combo',
            ),
          const AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    if (_draftLeaveStart == null) {
      _leaveStep = _LeaveStep.startDate;
      final avail = _draftLeaveType == 'combo'
          ? _draftComboBalance
          : _draftCasualBalance;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'Got it (${_titleCase(_draftLeaveType!)} leave • ${_formatBalanceNum(avail)} day(s) remaining). '
            'What is the start date? (e.g. "tomorrow", "10 dec", or "2026-12-10")',
        chips: const [
          AssistantChip(label: 'Today', query: 'today'),
          AssistantChip(label: 'Tomorrow', query: 'tomorrow'),
          AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    if (_punchedInToday && _isSameCalendarDay(_draftLeaveStart!, DateTime.now())) {
      if (_draftLeaveType == 'combo') {
        _leaveStep = _LeaveStep.startDate;
        _draftLeaveStart = null;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text:
              'You have already punched in today, so only Second Half Casual leave is allowed today (Combo leave cannot be half-day). Please pick a future date or switch to Casual leave.',
          chips: const [
            AssistantChip(label: 'Tomorrow', query: 'tomorrow'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );
      }
      _draftLeaveEnd = _draftLeaveStart;
      _draftLeaveDuration = 'half';
      _draftHalfDayType = 'second_half';
      _leaveStep = _LeaveStep.reason;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'You have already punched in today, so only Second Half leave (0.5 day) is allowed for today (${DateFormat('dd MMM yyyy').format(_draftLeaveStart!)}). '
            'Please enter the reason:',
        chips: const [
          AssistantChip(label: 'Personal work', query: 'Personal work'),
          AssistantChip(label: 'Not feeling well', query: 'Not feeling well'),
          AssistantChip(label: 'Family commitment', query: 'Family commitment'),
          AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    _leaveStep = _LeaveStep.endDate;
    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text:
          'Start date set to ${DateFormat('dd MMM yyyy').format(_draftLeaveStart!)}. '
          'What is the end date? (Tap "Same day" for a 1-day leave)',
      chips: const [
        AssistantChip(label: 'Same day', query: 'same day'),
        AssistantChip(label: 'Cancel', query: 'cancel'),
      ],
    );
  }

  AssistantMessage _handleLeaveFlowInput(String input) {
    final lower = input.toLowerCase().trim();

    switch (_leaveStep) {
      case _LeaveStep.type:
        if (lower.contains('casual')) {
          if (_draftCasualBalance <= 0) {
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text:
                  'You have 0 Casual leave remaining. Please choose Combo leave or type "cancel".',
              chips: [
                if (_draftComboBalance >= 1)
                  AssistantChip(
                    label: 'Combo (${_formatBalanceNum(_draftComboBalance)} left)',
                    query: 'combo',
                  ),
                const AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _draftLeaveType = 'casual';
        } else if (lower.contains('combo') || lower.contains('comp')) {
          if (_draftComboBalance < 1) {
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text:
                  'You have 0 Combo credits remaining. Please choose Casual leave or type "cancel".',
              chips: [
                if (_draftCasualBalance > 0)
                  AssistantChip(
                    label: 'Casual (${_formatBalanceNum(_draftCasualBalance)} left)',
                    query: 'casual',
                  ),
                const AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _draftLeaveType = 'combo';
        } else {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text:
                'Only Casual and Combo leave are supported. Please select one below (or type "cancel"):',
            chips: [
              if (_draftCasualBalance > 0)
                AssistantChip(
                  label: 'Casual (${_formatBalanceNum(_draftCasualBalance)} left)',
                  query: 'casual',
                ),
              if (_draftComboBalance >= 1)
                AssistantChip(
                  label: 'Combo (${_formatBalanceNum(_draftComboBalance)} left)',
                  query: 'combo',
                ),
              const AssistantChip(label: 'Cancel', query: 'cancel'),
            ],
          );
        }
        _leaveStep = _LeaveStep.startDate;
        final avail = _draftLeaveType == 'combo'
            ? _draftComboBalance
            : _draftCasualBalance;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text:
              'Selected ${_titleCase(_draftLeaveType!)} leave (${_formatBalanceNum(avail)} day(s) remaining). '
              'What is the start date? (e.g. "today", "tomorrow", or "15 dec")',
          chips: const [
            AssistantChip(label: 'Today', query: 'today'),
            AssistantChip(label: 'Tomorrow', query: 'tomorrow'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );

      case _LeaveStep.startDate:
        final parsed = AssistantDateParser.parse(input, preferPast: false);
        if (parsed?.date == null) {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text: 'I couldn\'t read that date. Try "tomorrow", "12 dec", or "2026-12-12".',
            chips: const [
              AssistantChip(label: 'Today', query: 'today'),
              AssistantChip(label: 'Tomorrow', query: 'tomorrow'),
              AssistantChip(label: 'Cancel', query: 'cancel'),
            ],
          );
        }
        _draftLeaveStart = parsed!.date;
        if (_punchedInToday && _isSameCalendarDay(_draftLeaveStart!, DateTime.now())) {
          if (_draftLeaveType == 'combo') {
            _leaveStep = _LeaveStep.startDate;
            _draftLeaveStart = null;
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text:
                  'You have already punched in today, so only Second Half Casual leave is allowed today (Combo leave cannot be half-day). Please pick a future date or switch to Casual leave.',
              chips: const [
                AssistantChip(label: 'Tomorrow', query: 'tomorrow'),
                AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _draftLeaveEnd = _draftLeaveStart;
          _draftLeaveDuration = 'half';
          _draftHalfDayType = 'second_half';
          _leaveStep = _LeaveStep.reason;
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text:
                'You have already punched in today, so only Second Half leave (0.5 day) is allowed for today (${DateFormat('dd MMM yyyy').format(_draftLeaveStart!)}). '
                'Please enter the reason:',
            chips: const [
              AssistantChip(label: 'Personal work', query: 'Personal work'),
              AssistantChip(label: 'Not feeling well', query: 'Not feeling well'),
              AssistantChip(label: 'Family commitment', query: 'Family commitment'),
              AssistantChip(label: 'Cancel', query: 'cancel'),
            ],
          );
        }
        if (_punchedInToday && _isSameCalendarDay(_draftLeaveStart!, DateTime.now())) {
      if (_draftLeaveType == 'combo') {
        _leaveStep = _LeaveStep.startDate;
        _draftLeaveStart = null;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text:
              'You have already punched in today, so only Second Half Casual leave is allowed today (Combo leave cannot be half-day). Please pick a future date or switch to Casual leave.',
          chips: const [
            AssistantChip(label: 'Tomorrow', query: 'tomorrow'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );
      }
      _draftLeaveEnd = _draftLeaveStart;
      _draftLeaveDuration = 'half';
      _draftHalfDayType = 'second_half';
      _leaveStep = _LeaveStep.reason;
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text:
            'You have already punched in today, so only Second Half leave (0.5 day) is allowed for today (${DateFormat('dd MMM yyyy').format(_draftLeaveStart!)}). '
            'Please enter the reason:',
        chips: const [
          AssistantChip(label: 'Personal work', query: 'Personal work'),
          AssistantChip(label: 'Not feeling well', query: 'Not feeling well'),
          AssistantChip(label: 'Family commitment', query: 'Family commitment'),
          AssistantChip(label: 'Cancel', query: 'cancel'),
        ],
      );
    }

    _leaveStep = _LeaveStep.endDate;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text:
              'Start date: ${DateFormat('dd MMM yyyy').format(_draftLeaveStart!)}. '
              'What is the end date?',
          chips: const [
            AssistantChip(label: 'Same day', query: 'same day'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );

      case _LeaveStep.endDate:
        if (lower == 'same day' || lower == 'same' || lower == '1 day') {
          _draftLeaveEnd = _draftLeaveStart;
        } else {
          final parsed = AssistantDateParser.parse(input, preferPast: false);
          if (parsed?.date == null) {
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text: 'Please enter a valid end date, or tap "Same day".',
              chips: const [
                AssistantChip(label: 'Same day', query: 'same day'),
                AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _draftLeaveEnd = parsed!.date;
        }
        if (_draftLeaveEnd!.isBefore(_draftLeaveStart!)) {
          _draftLeaveEnd = _draftLeaveStart;
        }
        final requestedDays =
            _draftLeaveEnd!.difference(_draftLeaveStart!).inDays + 1;
        final available = _draftLeaveType == 'combo'
            ? _draftComboBalance
            : _draftCasualBalance;
        if (requestedDays > available) {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text:
                'You requested $requestedDays day(s), but you only have '
                '${_formatBalanceNum(available)} ${_titleCase(_draftLeaveType!)} leave(s) remaining. '
                'Please enter an earlier end date (or tap "Same day" / "Cancel").',
            chips: const [
              AssistantChip(label: 'Same day', query: 'same day'),
              AssistantChip(label: 'Cancel', query: 'cancel'),
            ],
          );
        }

        if (_isSameCalendarDay(_draftLeaveStart!, _draftLeaveEnd!) && _draftLeaveType != 'combo') {
          if (_punchedInToday && _isSameCalendarDay(_draftLeaveStart!, DateTime.now())) {
            _draftLeaveDuration = 'half';
            _draftHalfDayType = 'second_half';
            _leaveStep = _LeaveStep.reason;
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text:
                  'You have already punched in today, so only Second Half leave (0.5 day) is allowed. Please enter the reason:',
              chips: const [
                AssistantChip(label: 'Personal work', query: 'Personal work'),
                AssistantChip(label: 'Not feeling well', query: 'Not feeling well'),
                AssistantChip(label: 'Family commitment', query: 'Family commitment'),
                AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _leaveStep = _LeaveStep.duration;
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text: 'Which duration would you like for ${DateFormat('dd MMM yyyy').format(_draftLeaveStart!)}?',
            chips: const [
              AssistantChip(label: 'Full Day', query: 'full day'),
              AssistantChip(label: 'First Half', query: 'first half'),
              AssistantChip(label: 'Second Half', query: 'second half'),
              AssistantChip(label: 'Cancel', query: 'cancel'),
            ],
          );
        }

        _draftLeaveDuration = 'full';
        _draftHalfDayType = null;
        _leaveStep = _LeaveStep.reason;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Please enter the reason for your leave ($requestedDays day(s)):',
          chips: const [
            AssistantChip(label: 'Personal work', query: 'Personal work'),
            AssistantChip(label: 'Not feeling well', query: 'Not feeling well'),
            AssistantChip(label: 'Family commitment', query: 'Family commitment'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );

      case _LeaveStep.duration:
        final isToday = _isSameCalendarDay(_draftLeaveStart!, DateTime.now());
        if (lower.contains('second') || lower.contains('2nd')) {
          _draftLeaveDuration = 'half';
          _draftHalfDayType = 'second_half';
        } else if (lower.contains('first') || lower.contains('1st')) {
          if (isToday && _punchedInToday) {
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text: 'You already punched in today. First Half leave is not allowed — please select Second Half.',
              chips: const [
                AssistantChip(label: 'Second Half', query: 'second half'),
                AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _draftLeaveDuration = 'half';
          _draftHalfDayType = 'first_half';
        } else if (lower.contains('full')) {
          if (isToday && _punchedInToday) {
            return AssistantMessage(
              id: _nextId(),
              isUser: false,
              text: 'You already punched in today. Full Day leave is not allowed — please select Second Half.',
              chips: const [
                AssistantChip(label: 'Second Half', query: 'second half'),
                AssistantChip(label: 'Cancel', query: 'cancel'),
              ],
            );
          }
          _draftLeaveDuration = 'full';
          _draftHalfDayType = null;
        } else {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text: 'Please choose Full Day, First Half, or Second Half.',
            chips: const [
              AssistantChip(label: 'Full Day', query: 'full day'),
              AssistantChip(label: 'First Half', query: 'first half'),
              AssistantChip(label: 'Second Half', query: 'second half'),
              AssistantChip(label: 'Cancel', query: 'cancel'),
            ],
          );
        }
        _leaveStep = _LeaveStep.reason;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Please enter the reason for your leave:',
          chips: const [
            AssistantChip(label: 'Personal work', query: 'Personal work'),
            AssistantChip(label: 'Not feeling well', query: 'Not feeling well'),
            AssistantChip(label: 'Family commitment', query: 'Family commitment'),
            AssistantChip(label: 'Cancel', query: 'cancel'),
          ],
        );

      case _LeaveStep.reason:
        final reason = input.trim();
        if (reason.isEmpty) {
          return AssistantMessage(
            id: _nextId(),
            isUser: false,
            text: 'Please provide a short reason for your leave.',
          );
        }
        final startApi = DateFormat('yyyy-MM-dd').format(_draftLeaveStart!);
        final endApi = DateFormat('yyyy-MM-dd').format(_draftLeaveEnd!);
        final leaveType = _draftLeaveType!;
        final leaveDuration = _draftLeaveDuration;
        final halfDayType = _draftHalfDayType;
        final durationLabel = leaveDuration == 'half'
            ? (halfDayType == 'first_half' ? 'First Half (0.5 day)' : 'Second Half (0.5 day)')
            : 'Full Day';
        final details = [
          AssistantMetric(label: 'Type', value: _titleCase(leaveType)),
          AssistantMetric(label: 'Duration', value: durationLabel),
          AssistantMetric(
            label: 'From',
            value: DateFormat('dd MMM yyyy').format(_draftLeaveStart!),
          ),
          AssistantMetric(
            label: 'To',
            value: DateFormat('dd MMM yyyy').format(_draftLeaveEnd!),
          ),
          AssistantMetric(label: 'Reason', value: reason),
        ];
        final payload = <String, dynamic>{
          'leaveType': leaveType,
          'startDate': startApi,
          'endDate': endApi,
          'reason': reason,
          'leaveDuration': leaveDuration,
        };
        if (leaveDuration == 'half' && halfDayType != null) {
          payload['halfDayType'] = halfDayType;
        }
        _resetFlow();

        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Please review and confirm your leave request:',
          actionCard: AssistantActionCard(
            type: AssistantPendingActionType.applyLeave,
            title: 'Confirm Leave Request',
            details: details,
            payload: payload,
          ),
        );
    }
  }

  // ===================== SHIFT =====================

  Future<AssistantMessage> _handleMyShift() async {
    try {
      final res = await _shiftService.getMyShift();
      if (res == null) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No shift is currently assigned to your profile.',
          navTarget: AssistantNavTarget.shift,
          navLabel: 'Open Shift Screen',
        );
      }

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your assigned shift details:',
        cardTitle: res.shift.name.isNotEmpty ? res.shift.name : 'My Shift',
        metrics: [
          AssistantMetric(
            label: 'Timing',
            value: '${res.shift.startTime} - ${res.shift.endTime}',
          ),
          AssistantMetric(
            label: 'Duration',
            value: res.shift.durationHours.isNotEmpty
                ? res.shift.durationHours
                : '${(res.shift.durationMinutes / 60).toStringAsFixed(1)} hrs',
          ),
          AssistantMetric(
            label: 'Grace Period',
            value: '${res.shift.gracePeriod} min',
          ),
          AssistantMetric(
            label: 'Working Days',
            value: res.workingDays.isNotEmpty ? res.workingDays.join(', ') : '--',
          ),
        ],
        navTarget: AssistantNavTarget.shift,
        navLabel: 'Open My Shift',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load shift details: $e',
      );
    }
  }

  // ===================== HOLIDAYS =====================

  Future<AssistantMessage> _handleHolidaysQuery(String input) async {
    try {
      final parsed = AssistantDateParser.parse(input, preferPast: false);
      final holidays = parsed?.month != null
          ? await _holidayService.fetchHolidays(
              year: parsed!.year,
              month: parsed.month,
            )
          : await _holidayService.fetchUpcomingHolidays();

      if (holidays.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: parsed != null
              ? 'No holidays found for ${parsed.label}.'
              : 'No upcoming holidays found.',
          navTarget: AssistantNavTarget.holidays,
          navLabel: 'Open Holiday Calendar',
        );
      }

      final metrics = holidays.take(5).map((h) {
        final name = (h['name'] ?? h['title'] ?? 'Holiday').toString();
        final dateStr = _formatShortDate(h['date']?.toString());
        return AssistantMetric(label: name, value: dateStr);
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: parsed != null
            ? 'Holidays for ${parsed.label}:'
            : 'Here are the upcoming holidays:',
        cardTitle: 'Holidays',
        metrics: metrics,
        navTarget: AssistantNavTarget.holidays,
        navLabel: 'View All Holidays',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load holidays: $e',
      );
    }
  }

  // ===================== PAYROLL & EXPENSES =====================

  Future<AssistantMessage> _handlePayrollQuery(String input) async {
    try {
      final payrolls = await _payrollService.fetchMyPayrolls();
      if (payrolls.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No payroll records or salary slips are available yet.',
          navTarget: AssistantNavTarget.payroll,
          navLabel: 'Open Payroll',
        );
      }

      final parsed = AssistantDateParser.parse(input, preferPast: true);
      Map<String, dynamic>? target;
      if (parsed?.month != null) {
        for (final item in payrolls) {
          if (item is! Map) continue;
          final m = int.tryParse(item['month']?.toString() ?? '');
          final y = int.tryParse(item['year']?.toString() ?? '');
          if (m == parsed!.month && (parsed.year == null || y == parsed.year)) {
            target = Map<String, dynamic>.from(item);
            break;
          }
        }
      }

      target ??= Map<String, dynamic>.from(payrolls.first as Map);
      final month = target['month']?.toString() ?? '--';
      final year = target['year']?.toString() ?? '--';
      final netPay = target['netSalary'] ?? target['netPay'] ?? target['totalEarnings'] ?? '--';
      final status = _titleCase((target['status'] ?? 'Generated').toString());

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here is your payslip summary:',
        cardTitle: 'Payslip • $month/$year',
        metrics: [
          AssistantMetric(label: 'Period', value: '$month/$year'),
          AssistantMetric(label: 'Net Salary', value: netPay.toString()),
          AssistantMetric(label: 'Status', value: status),
        ],
        navTarget: AssistantNavTarget.payroll,
        navLabel: 'Open Payroll & Slips',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load payroll data: $e',
      );
    }
  }

  Future<AssistantMessage> _handleExpensesQuery() async {
    try {
      final expenses = await _expenseService.getMyExpenses(limit: 5);
      if (expenses.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'You have no expense claims submitted yet.',
          navTarget: AssistantNavTarget.expenses,
          navLabel: 'Open Expenses',
        );
      }

      final metrics = expenses.take(4).map((e) {
        return AssistantMetric(
          label: e.description.isNotEmpty
              ? e.description
              : (e.categoryName ?? 'Expense'),
          value: '${e.amount.toStringAsFixed(0)} • ${_titleCase(e.status)}',
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your recent expense claims:',
        cardTitle: 'My Expenses',
        metrics: metrics,
        navTarget: AssistantNavTarget.expenses,
        navLabel: 'Open Expenses Screen',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load expenses: $e',
      );
    }
  }

  // ===================== TASKS & PROJECTS =====================

  Future<AssistantMessage> _handleTasksQuery() async {
    try {
      final res = await _taskApi.getMyTasks(limit: 5);
      final list = (res['tasks'] ?? res['data'] ?? []) as List<dynamic>;
      if (list.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'You have no tasks assigned right now.',
          navTarget: AssistantNavTarget.tasks,
          navLabel: 'Open Tasks',
        );
      }

      final metrics = list.take(5).map((t) {
        final map = t is Map ? t : const {};
        final title = (map['title'] ?? 'Task').toString();
        final status = _titleCase((map['status'] ?? 'pending').toString());
        return AssistantMetric(label: title, value: status);
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your recent tasks:',
        cardTitle: 'My Tasks',
        metrics: metrics,
        navTarget: AssistantNavTarget.tasks,
        navLabel: 'Open Tasks Screen',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load your tasks: $e',
      );
    }
  }

  Future<AssistantMessage> _handleProjectsQuery() async {
    try {
      final res = await _projectService.getAllProjects();
      final list = (res['projects'] ?? res['data'] ?? []) as List<dynamic>;
      if (list.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No projects found for your account.',
          navTarget: AssistantNavTarget.projects,
          navLabel: 'Open Projects',
        );
      }

      final metrics = list.take(5).map((p) {
        final map = p is Map ? p : const {};
        final name = (map['name'] ?? map['title'] ?? 'Project').toString();
        final status = _titleCase((map['status'] ?? 'active').toString());
        return AssistantMetric(label: name, value: status);
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your projects:',
        cardTitle: 'Projects',
        metrics: metrics,
        navTarget: AssistantNavTarget.projects,
        navLabel: 'Open Projects Screen',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load projects: $e',
      );
    }
  }

  // ===================== ASSETS / AWARDS / CELEBRATIONS / POLLS =====================

  Future<AssistantMessage> _handleAssetsQuery() async {
    try {
      final assets = await _assetsService.getMyAssets();
      if (assets.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No company assets are currently assigned to you.',
          navTarget: AssistantNavTarget.assets,
          navLabel: 'Open Assets',
        );
      }

      final metrics = assets.take(5).map((a) {
        return AssistantMetric(
          label: a.name,
          value: a.assetId.isNotEmpty ? a.assetId : _titleCase(a.condition),
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are the company assets assigned to you:',
        cardTitle: 'My Assets (${assets.length})',
        metrics: metrics,
        navTarget: AssistantNavTarget.assets,
        navLabel: 'Open Assets Screen',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load assets: $e',
      );
    }
  }

  Future<AssistantMessage> _handleAwardsQuery() async {
    try {
      final awards = await _awardService.fetchMyAwards();
      if (awards.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No awards found yet. Keep up the great work!',
          navTarget: AssistantNavTarget.awards,
          navLabel: 'Open Awards',
        );
      }

      final metrics = awards.take(4).map((a) {
        return AssistantMetric(
          label: a.name,
          value: _formatShortDate(a.dateAwarded),
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your awards & recognitions:',
        cardTitle: 'My Awards (${awards.length})',
        metrics: metrics,
        navTarget: AssistantNavTarget.awards,
        navLabel: 'Open Awards Screen',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load awards: $e',
      );
    }
  }

  Future<AssistantMessage> _handleCelebrationsQuery() async {
    try {
      final todayRes = await _celebrationService.getTodayCelebrations();
      final today = todayRes.data.today;
      final metrics = <AssistantMetric>[];

      for (final b in today.birthdays.data.take(3)) {
        metrics.add(AssistantMetric(label: b.fullName, value: 'Birthday Today'));
      }
      for (final w in today.workAnniversaries.data.take(3)) {
        metrics.add(AssistantMetric(label: w.fullName, value: 'Work Anniversary'));
      }
      for (final m in today.marriageAnniversaries.data.take(2)) {
        metrics.add(AssistantMetric(label: m.fullName, value: 'Anniversary'));
      }

      if (metrics.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No birthdays or anniversaries today. Check upcoming celebrations in the Celebrations screen!',
          navTarget: AssistantNavTarget.celebrations,
          navLabel: 'Open Celebrations',
        );
      }

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Today\'s celebrations:',
        cardTitle: 'Celebrations',
        metrics: metrics,
        navTarget: AssistantNavTarget.celebrations,
        navLabel: 'Send Regards & View All',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load celebrations: $e',
      );
    }
  }

  Future<AssistantMessage> _handlePollsQuery() async {
    try {
      final polls = await _pollService.fetchPolls();
      if (polls.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'There are no active polls right now.',
          navTarget: AssistantNavTarget.polls,
          navLabel: 'Open Polls',
        );
      }

      final metrics = <AssistantMetric>[];
      for (final p in polls.take(4)) {
        if (p is! Map) continue;
        final q = (p['question'] ?? p['title'] ?? 'Poll').toString();
        final status = p['isActive'] == false ? 'Closed' : 'Active';
        metrics.add(AssistantMetric(label: q, value: status));
      }

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are the latest company polls:',
        cardTitle: 'Polls',
        metrics: metrics,
        navTarget: AssistantNavTarget.polls,
        navLabel: 'Vote in Polls',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load polls: $e',
      );
    }
  }

  // ===================== ANNOUNCEMENTS / POLICIES / FAQS =====================

  Future<AssistantMessage> _handleAnnouncementsQuery() async {
    try {
      final list = await _announcementService.fetchAnnouncements();
      if (list.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'There are no recent announcements.',
          navTarget: AssistantNavTarget.announcements,
          navLabel: 'Open Announcements',
        );
      }

      final metrics = list.take(4).map((a) {
        return AssistantMetric(
          label: a.title,
          value: _formatShortDate(a.publishDate),
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Latest company announcements:',
        cardTitle: 'Announcements',
        metrics: metrics,
        navTarget: AssistantNavTarget.announcements,
        navLabel: 'View Announcements',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load announcements: $e',
      );
    }
  }

  Future<AssistantMessage> _handlePoliciesQuery(String lower) async {
    try {
      final policies = await _policyService.getPolicies();
      if (policies.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No company policies are published yet.',
          navTarget: AssistantNavTarget.policies,
          navLabel: 'Open Policies',
        );
      }

      // Smart keyword filter on policy title/description
      final terms = lower
          .split(RegExp(r'\s+'))
          .where((w) =>
              w.length > 2 &&
              !['what', 'the', 'our', 'policy', 'policies', 'rule', 'show', 'give', 'tell', 'about']
                  .contains(w))
          .toList();

      final filtered = terms.isEmpty
          ? policies
          : policies.where((p) {
              final hay = '${p.title} ${p.description} ${p.category}'.toLowerCase();
              return terms.any((t) => hay.contains(t));
            }).toList();

      final display = filtered.isNotEmpty ? filtered : policies;

      final metrics = display.take(4).map((p) {
        return AssistantMetric(
          label: p.title,
          value: p.isAcknowledged ? 'Acknowledged' : 'Pending',
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: filtered.isNotEmpty && terms.isNotEmpty
            ? 'Matching company policies:'
            : 'Here are the available company policies:',
        cardTitle: 'Company Policies',
        metrics: metrics,
        navTarget: AssistantNavTarget.policies,
        navLabel: 'Read Full Policies',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load policies: $e',
      );
    }
  }

  Future<AssistantMessage> _handleFaqsQuery(String lower) async {
    try {
      final faqs = await _faqService.getAllFAQs();
      if (faqs.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'No FAQs found right now.',
          navTarget: AssistantNavTarget.faqs,
          navLabel: 'Open FAQs',
        );
      }

      final terms = lower
          .split(RegExp(r'\s+'))
          .where((w) =>
              w.length > 2 &&
              !['faq', 'faqs', 'how', 'what', 'the', 'can', 'for', 'question'].contains(w))
          .toList();

      final matched = terms.isEmpty
          ? faqs
          : faqs.where((f) {
              if (f is! Map) return false;
              final hay =
                  '${f['question'] ?? ''} ${f['answer'] ?? ''} ${f['title'] ?? ''}'
                      .toLowerCase();
              return terms.any((t) => hay.contains(t));
            }).toList();

      final display = matched.isNotEmpty ? matched : faqs;
      final metrics = <AssistantMetric>[];
      for (final f in display.take(3)) {
        if (f is! Map) continue;
        final q = (f['question'] ?? f['title'] ?? 'FAQ').toString();
        final a = (f['answer'] ?? f['description'] ?? '').toString();
        metrics.add(AssistantMetric(
          label: q,
          value: a.length > 75 ? '${a.substring(0, 72)}...' : a,
        ));
      }

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are the relevant FAQs:',
        cardTitle: 'FAQs',
        metrics: metrics,
        navTarget: AssistantNavTarget.faqs,
        navLabel: 'View All FAQs',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load FAQs: $e',
      );
    }
  }

  // ===================== SUPPORT TICKETS =====================

  Future<AssistantMessage> _handleMyTickets() async {
    try {
      final tickets = await _ticketService.getMyTickets(limit: 5);
      if (tickets.isEmpty) {
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'You have not raised any support tickets yet.',
          navTarget: AssistantNavTarget.support,
          navLabel: 'Open Support',
          chips: const [
            AssistantChip(label: 'Raise Ticket', query: 'raise support ticket'),
          ],
        );
      }

      final metrics = tickets.take(4).map((t) {
        return AssistantMetric(
          label: t.subject,
          value: _titleCase(t.status),
        );
      }).toList();

      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Here are your recent support tickets:',
        cardTitle: 'My Tickets',
        metrics: metrics,
        navTarget: AssistantNavTarget.support,
        navLabel: 'Open Support Tickets',
      );
    } catch (e) {
      return AssistantMessage(
        id: _nextId(),
        isUser: false,
        text: 'Could not load your tickets: $e',
      );
    }
  }

  AssistantMessage _startTicketFlow() {
    _resetFlow();
    _activeFlow = _FlowType.raiseTicket;
    _ticketStep = _TicketStep.category;
    return AssistantMessage(
      id: _nextId(),
      isUser: false,
      text: 'Let\'s raise a support ticket. Select a category:',
      chips: const [
        AssistantChip(label: 'Attendance', query: 'Attendance'),
        AssistantChip(label: 'Payroll', query: 'Payroll'),
        AssistantChip(label: 'Leave', query: 'Leave'),
        AssistantChip(label: 'Technical', query: 'Technical'),
        AssistantChip(label: 'HR', query: 'HR'),
        AssistantChip(label: 'Other', query: 'Other'),
        AssistantChip(label: 'Cancel', query: 'cancel'),
      ],
    );
  }

  String _normalizeTicketCategory(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.contains('attendance')) return 'Attendance';
    if (lower.contains('payroll') || lower.contains('salary')) return 'Payroll';
    if (lower.contains('leave')) return 'Leave';
    if (lower.contains('tech') || lower == 'it') return 'Technical';
    if (lower == 'hr') return 'HR';
    return 'Other';
  }

  AssistantMessage _handleTicketFlowInput(String input) {
    switch (_ticketStep) {
      case _TicketStep.category:
        _draftTicketCategory = _normalizeTicketCategory(input);
        _ticketStep = _TicketStep.subject;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Category: $_draftTicketCategory. What is the short subject of your issue?',
          chips: const [AssistantChip(label: 'Cancel', query: 'cancel')],
        );

      case _TicketStep.subject:
        _draftTicketSubject = input.trim();
        _ticketStep = _TicketStep.description;
        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Got it. Please describe the issue in detail:',
          chips: const [AssistantChip(label: 'Cancel', query: 'cancel')],
        );

      case _TicketStep.description:
        final description = input.trim();
        final category = _draftTicketCategory ?? 'Other';
        final subject = _draftTicketSubject ?? 'Support Request';
        const priority = 'Medium';
        final details = [
          AssistantMetric(label: 'Category', value: category),
          AssistantMetric(label: 'Priority', value: priority),
          AssistantMetric(label: 'Subject', value: subject),
          AssistantMetric(label: 'Description', value: description),
        ];
        _resetFlow();

        return AssistantMessage(
          id: _nextId(),
          isUser: false,
          text: 'Please review and confirm your support ticket:',
          actionCard: AssistantActionCard(
            type: AssistantPendingActionType.raiseTicket,
            title: 'Confirm Support Ticket',
            details: details,
            payload: {
              'category': category,
              'subject': subject,
              'priority': priority,
              'description': description,
            },
          ),
        );
    }
  }

  // ===================== HELPERS =====================

  bool _isExplicitFlowSwitch(String lower) {
    return _matchesAny(lower, [
      'my day summary',
      "today's attendance",
      'my leave balance',
      'apply leave',
      'apply for leave',
      'apply comp off',
      'apply comp-off',
      'apply combo off',
      'my shift',
      'upcoming holidays',
      'latest payslip',
      'my tasks',
      'my expenses',
      'today celebrations',
      'my assets',
      'raise support',
      'raise ticket',
      'support ticket',
      'create ticket',
      'my profile',
      'my tickets',
    ]);
  }

  bool _matchesAny(String text, List<String> keywords) {
    for (final k in keywords) {
      final pattern = RegExp(r'\b' + RegExp.escape(k) + r'\b');
      if (pattern.hasMatch(text)) return true;
    }
    return false;
  }

  String _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return '--';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    return DateFormat('hh:mm a').format(dt);
  }

  String _formatShortDate(String? raw) {
    if (raw == null || raw.isEmpty) return '--';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    return DateFormat('dd MMM yyyy').format(dt);
  }

  String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }
}
