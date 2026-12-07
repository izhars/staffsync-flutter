import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/assistant_engine.dart';
import 'announcement_screen.dart';
import 'assets_screen.dart';
import 'award_screen.dart';
import 'celebration_screen.dart';
import 'combo_off_screen.dart';
import 'employee_tasks_screen.dart';
import 'expense_list_screen.dart';
import 'faq_screen.dart';
import 'holiday_screen.dart';
import 'leave_screen.dart';
import 'my_shift_screen.dart';
import 'payroll_screen.dart';
import 'policy_screen.dart';
import 'poll_screen.dart';
import 'profile_screen.dart';
import 'projects_screen.dart';
import 'report_screen.dart';
import 'support_screen.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  static const Color _primary = Color(0xFF0F766E);
  static const Color _primarySoft = Color(0xFFF0FDFA);

  final AssistantEngine _engine = AssistantEngine();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<AssistantMessage> _messages = [];
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _messages.add(_engine.buildWelcomeMessage());
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isTyping) return;

    _controller.clear();
    setState(() {
      _messages.add(
        AssistantMessage(
          id: 'user_${DateTime.now().microsecondsSinceEpoch}',
          text: text,
          isUser: true,
        ),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    final reply = await _engine.handleUserMessage(text);
    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _isTyping = false;
    });
    _scrollToBottom();
  }

  Future<void> _confirmAction(AssistantActionCard card) async {
    if (_isTyping || card.resolved) return;
    setState(() => _isTyping = true);
    final reply = await _engine.confirmAction(card);
    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _isTyping = false;
    });
    _scrollToBottom();
  }

  void _cancelAction(AssistantActionCard card) {
    if (_isTyping || card.resolved) return;
    final reply = _engine.cancelAction(card);
    setState(() {
      _messages.add(reply);
    });
    _scrollToBottom();
  }

  void _resetChat() {
    setState(() {
      _messages
        ..clear()
        ..add(_engine.buildWelcomeMessage());
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _navigateTo(AssistantNavTarget target) {
    Widget page;
    switch (target) {
      case AssistantNavTarget.attendanceReport:
        page = const ReportScreen();
      case AssistantNavTarget.leave:
        page = const LeavesScreen();
      case AssistantNavTarget.comboOff:
        page = const ComboOffScreen();
      case AssistantNavTarget.shift:
        page = const MyShiftScreen();
      case AssistantNavTarget.holidays:
        page = const PremiumHolidayCalendar();
      case AssistantNavTarget.payroll:
        page = const PayrollListScreen();
      case AssistantNavTarget.expenses:
        page = const ExpenseListScreen();
      case AssistantNavTarget.tasks:
        page = const EmployeeTasksScreen();
      case AssistantNavTarget.projects:
        page = const ProjectsScreen();
      case AssistantNavTarget.assets:
        page = const AssetsScreen();
      case AssistantNavTarget.awards:
        page = const AwardScreen();
      case AssistantNavTarget.celebrations:
        page = const CelebrationScreen();
      case AssistantNavTarget.polls:
        page = const PollScreen();
      case AssistantNavTarget.announcements:
        page = const AnnouncementsPage();
      case AssistantNavTarget.policies:
        page = const PolicyScreen();
      case AssistantNavTarget.faqs:
        page = const FAQScreen();
      case AssistantNavTarget.support:
        page = const SupportScreen();
      case AssistantNavTarget.profile:
        page = const ProfileScreen();
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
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
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: textPrimary),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? _primary.withValues(alpha: 0.2)
                    : _primarySoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _primary.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 19,
                color: _primary,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'StaffSync Assistant',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                Text(
                  'Instant HR, Attendance & Tasks',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: _resetChat,
            icon: Icon(Icons.refresh_rounded, color: textSecondary),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: border),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _buildTypingBubble(isDark, surface, border, textSecondary);
                }
                final msg = _messages[index];
                return _buildMessageItem(
                  msg,
                  isDark: isDark,
                  surface: surface,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                );
              },
            ),
          ),
          _buildInputBar(isDark, surface, border, textPrimary, textSecondary),
        ],
      ),
    );
  }

  Widget _buildTypingBubble(
    bool isDark,
    Color surface,
    Color border,
    Color textSecondary,
  ) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, right: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Checking StaffSync...',
              style: TextStyle(
                fontSize: 13,
                color: textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageItem(
    AssistantMessage msg, {
    required bool isDark,
    required Color surface,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isUser = msg.isUser;
    final bubbleColor = isUser ? _primary : surface;
    final fgColor = isUser ? Colors.white : textPrimary;

    return Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.84,
          ),
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            border: isUser ? null : Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg.text,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: fgColor,
                ),
              ),
              if (msg.metrics.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (msg.cardTitle != null) ...[
                        Text(
                          msg.cardTitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      ...msg.metrics.map(
                        (m) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Text(
                                  m.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 6,
                                child: Text(
                                  m.value,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (msg.actionCard != null) ...[
                const SizedBox(height: 10),
                _buildActionCard(
                  msg.actionCard!,
                  isDark: isDark,
                  border: border,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
              if (msg.navTarget != null && msg.navLabel != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _navigateTo(msg.navTarget!),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: Text(msg.navLabel!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primary,
                      side: BorderSide(color: _primary.withValues(alpha: 0.45)),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  DateFormat('hh:mm a').format(msg.timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: isUser
                        ? Colors.white.withValues(alpha: 0.72)
                        : textSecondary.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (msg.chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 2),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: msg.chips
                  .map(
                    (c) => ActionChip(
                      label: Text(c.label),
                      onPressed: _isTyping ? null : () => _send(c.query),
                      backgroundColor: surface,
                      side: BorderSide(color: _primary.withValues(alpha: 0.35)),
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _primary,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  )
                  .toList(),
            ),
          )
        else
          const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildActionCard(
    AssistantActionCard card, {
    required bool isDark,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            card.title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _primary,
            ),
          ),
          const SizedBox(height: 8),
          ...card.details.map(
            (d) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      d.label,
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: Text(
                      d.value,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (card.resolved)
            Text(
              card.cancelled ? 'Cancelled' : 'Confirmed',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: card.cancelled ? textSecondary : _primary,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isTyping ? null : () => _cancelAction(card),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textSecondary,
                      side: BorderSide(color: border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isTyping ? null : () => _confirmAction(card),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Confirm'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildInputBar(
    bool isDark,
    Color surface,
    Color border,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.send,
              onSubmitted: _send,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Ask about attendance, leaves, shifts, payslip...',
                hintStyle: TextStyle(fontSize: 13.5, color: textSecondary),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF3F4F6),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _primary,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: _isTyping ? null : () => _send(_controller.text),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
