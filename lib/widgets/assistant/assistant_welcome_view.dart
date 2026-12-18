import 'package:flutter/material.dart';
import '../../services/assistant_engine.dart';
import 'assistant_theme.dart';

class _PromptSuggestion {
  final IconData icon;
  final String title;
  final String subtitle;
  final String query;
  final Color accent;

  const _PromptSuggestion({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.query,
    required this.accent,
  });
}

class AssistantWelcomeView extends StatelessWidget {
  final AssistantPalette palette;
  final ValueChanged<String> onPromptSelected;

  const AssistantWelcomeView({
    super.key,
    required this.palette,
    required this.onPromptSelected,
  });

  static const List<_PromptSuggestion> _featuredPrompts = [
    _PromptSuggestion(
      icon: Icons.wb_sunny_outlined,
      title: 'My Day Briefing',
      subtitle: 'Attendance, shift & pending tasks',
      query: 'my day summary',
      accent: Color(0xFF0F766E),
    ),
    _PromptSuggestion(
      icon: Icons.event_available_outlined,
      title: 'Apply for Leave',
      subtitle: 'Guided leave or comp-off request',
      query: 'apply leave',
      accent: Color(0xFF2563EB),
    ),
    _PromptSuggestion(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Latest Payslip',
      subtitle: 'Net salary, deductions & summary',
      query: 'latest payslip',
      accent: Color(0xFF7C3AED),
    ),
    _PromptSuggestion(
      icon: Icons.access_time_rounded,
      title: "Today's Attendance",
      subtitle: 'Punch-in status & work hours',
      query: "today's attendance",
      accent: Color(0xFFD97706),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),
                  // Glowing StaffSync AI Emblem
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AssistantPalette.brand,
                          AssistantPalette.brandLight,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color:
                              AssistantPalette.brand.withValues(alpha: 0.32),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 30,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'How can I help you today?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                      letterSpacing: -0.6,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ask about attendance, leaves, shifts, payslips, expenses, tasks, or start a guided workflow.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.8,
                      height: 1.5,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Suggested Prompt Cards Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _featuredPrompts.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isWide ? 2 : 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: isWide ? 2.6 : 1.52,
                    ),
                    itemBuilder: (context, index) {
                      final item = _featuredPrompts[index];
                      return _PromptCard(
                        item: item,
                        palette: p,
                        onTap: () => onPromptSelected(item.query),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Quick Actions Label
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'QUICK EXPLORE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AssistantEngine.defaultStarterChips
                          .skip(2)
                          .map(
                            (chip) => InkWell(
                              onTap: () => onPromptSelected(chip.query),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: p.border),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: p.isDark ? 0.14 : 0.025,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  chip.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PromptCard extends StatelessWidget {
  final _PromptSuggestion item;
  final AssistantPalette palette;
  final VoidCallback onTap;

  const _PromptCard({
    required this.item,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: p.isDark ? 0.18 : 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: item.accent.withValues(alpha: p.isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(item.icon, size: 17, color: item.accent),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
