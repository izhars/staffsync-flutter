import 'package:flutter/material.dart';
import '../models/assistant_session.dart';
import '../services/assistant_engine.dart';
import '../widgets/assistant/assistant_history_sheet.dart';
import '../widgets/assistant/assistant_input_bar.dart';
import '../widgets/assistant/assistant_message_bubble.dart';
import '../widgets/assistant/assistant_theme.dart';
import '../widgets/assistant/assistant_typing_indicator.dart';
import '../widgets/assistant/assistant_welcome_view.dart';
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
  final AssistantEngine _engine = AssistantEngine();
  final AssistantHistoryStore _historyStore = AssistantHistoryStore();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<AssistantMessage> _messages = [];
  List<AssistantChatSession> _sessions = [];
  late String _activeSessionId;
  bool _isTyping = false;
  String? _animatedMessageId;
  AssistantAttachment? _pendingAttachment;

  bool get _hasConversationStarted => _messages.any((m) => m.isUser);

  @override
  void initState() {
    super.initState();
    _activeSessionId = _newSessionId();
    _loadHistory();
  }

  String _newSessionId() =>
      'session_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> _loadHistory() async {
    final loaded = await _historyStore.loadSessions();
    if (!mounted) return;
    setState(() => _sessions = loaded);
  }

  Future<void> _persistActiveSession() async {
    if (!_hasConversationStarted) return;
    final firstUserMsg = _messages.firstWhere((m) => m.isUser);
    final cleanTitle = firstUserMsg.text.split('\n').first.trim();
    final title = cleanTitle.length > 42
        ? '${cleanTitle.substring(0, 42)}...'
        : cleanTitle;
    final now = DateTime.now();

    final idx = _sessions.indexWhere((s) => s.id == _activeSessionId);
    final updated = AssistantChatSession(
      id: _activeSessionId,
      title: title.isEmpty ? 'Conversation' : title,
      createdAt: idx >= 0 ? _sessions[idx].createdAt : now,
      updatedAt: now,
      messages: List<AssistantMessage>.from(_messages),
    );

    final nextList = List<AssistantChatSession>.from(_sessions);
    if (idx >= 0) {
      nextList[idx] = updated;
    } else {
      nextList.insert(0, updated);
    }
    nextList.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (mounted) {
      setState(() => _sessions = nextList);
    }
    await _historyStore.saveSessions(nextList);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String rawText) async {
    var text = rawText.trim();
    final attachment = _pendingAttachment;
    if (text.isEmpty && attachment == null) return;
    if (_isTyping) return;

    if (attachment != null) {
      final tag = '[Attached ${attachment.kind}: ${attachment.name}]';
      text = text.isEmpty ? tag : '$text\n$tag';
    }

    _controller.clear();
    setState(() {
      _pendingAttachment = null;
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
      _animatedMessageId = reply.id;
      _messages.add(reply);
      _isTyping = false;
    });
    _scrollToBottom();
    await _persistActiveSession();
  }

  Future<void> _confirmAction(AssistantActionCard card) async {
    if (_isTyping || card.resolved) return;
    setState(() => _isTyping = true);
    final reply = await _engine.confirmAction(card);
    if (!mounted) return;
    setState(() {
      _animatedMessageId = reply.id;
      _messages.add(reply);
      _isTyping = false;
    });
    _scrollToBottom();
    await _persistActiveSession();
  }

  Future<void> _cancelAction(AssistantActionCard card) async {
    if (_isTyping || card.resolved) return;
    final reply = _engine.cancelAction(card);
    setState(() {
      _animatedMessageId = reply.id;
      _messages.add(reply);
    });
    _scrollToBottom();
    await _persistActiveSession();
  }

  void _startNewChat() {
    setState(() {
      _activeSessionId = _newSessionId();
      _messages.clear();
      _animatedMessageId = null;
      _pendingAttachment = null;
      _isTyping = false;
      _controller.clear();
    });
  }

  void _openSession(AssistantChatSession session) {
    setState(() {
      _activeSessionId = session.id;
      _messages
        ..clear()
        ..addAll(session.messages);
      _animatedMessageId = null;
      _pendingAttachment = null;
      _isTyping = false;
    });
    _scrollToBottom();
  }

  Future<void> _deleteSession(String sessionId) async {
    final next = _sessions.where((s) => s.id != sessionId).toList();
    setState(() => _sessions = next);
    await _historyStore.saveSessions(next);
    if (_activeSessionId == sessionId) {
      _startNewChat();
    }
  }

  void _openHistorySheet(AssistantPalette palette) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AssistantHistorySheet(
        sessions: _sessions,
        activeSessionId: _activeSessionId,
        palette: palette,
        onNewChat: _startNewChat,
        onSelectSession: _openSession,
        onDeleteSession: (id) {
          Navigator.pop(context);
          _deleteSession(id);
        },
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 160,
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
    final p = AssistantPalette(isDark);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: p.textPrimary),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AssistantPalette.brand,
                    AssistantPalette.brandLight,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AssistantPalette.brand.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'SCAIL HRMS AI',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.chipBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: p.chipBorder),
                      ),
                      child: Text(
                        'Assistant',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'HR, Attendance, Payroll & Workflows',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Chat history',
            onPressed: () => _openHistorySheet(p),
            icon: Icon(Icons.history_rounded, color: p.textSecondary),
          ),
          IconButton(
            tooltip: 'New conversation',
            onPressed: _startNewChat,
            icon: Icon(Icons.edit_square, size: 20, color: p.textSecondary),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: p.border),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOut,
              child: !_hasConversationStarted
                  ? AssistantWelcomeView(
                      key: const ValueKey('welcome'),
                      palette: p,
                      onPromptSelected: _send,
                    )
                  : Center(
                      key: ValueKey('chat_$_activeSessionId'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                          itemCount: _messages.length + (_isTyping ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_isTyping && index == _messages.length) {
                              return AssistantTypingIndicator(palette: p);
                            }
                            final msg = _messages[index];
                            return AssistantMessageBubble(
                              key: ValueKey(msg.id),
                              message: msg,
                              palette: p,
                              animateTyping: !msg.isUser &&
                                  msg.id == _animatedMessageId,
                              isBusy: _isTyping,
                              onTypingTick: _scrollToBottom,
                              onChipTap: _send,
                              onConfirmAction: _confirmAction,
                              onCancelAction: _cancelAction,
                              onNavigate: _navigateTo,
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ),
          AssistantInputBar(
            controller: _controller,
            palette: p,
            isBusy: _isTyping,
            attachment: _pendingAttachment,
            onAttachmentChanged: (att) =>
                setState(() => _pendingAttachment = att),
            onSend: _send,
          ),
        ],
      ),
    );
  }
}
