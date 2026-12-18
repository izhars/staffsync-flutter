import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../services/assistant_engine.dart';
import 'assistant_markdown.dart';
import 'assistant_theme.dart';

class AssistantMessageBubble extends StatefulWidget {
  final AssistantMessage message;
  final AssistantPalette palette;
  final bool animateTyping;
  final bool isBusy;
  final VoidCallback? onTypingTick;
  final ValueChanged<String> onChipTap;
  final ValueChanged<AssistantActionCard> onConfirmAction;
  final ValueChanged<AssistantActionCard> onCancelAction;
  final ValueChanged<AssistantNavTarget> onNavigate;

  const AssistantMessageBubble({
    super.key,
    required this.message,
    required this.palette,
    required this.animateTyping,
    required this.isBusy,
    this.onTypingTick,
    required this.onChipTap,
    required this.onConfirmAction,
    required this.onCancelAction,
    required this.onNavigate,
  });

  @override
  State<AssistantMessageBubble> createState() => _AssistantMessageBubbleState();
}

class _AssistantMessageBubbleState extends State<AssistantMessageBubble> {
  bool _copied = false;

  Future<void> _copyMessage() async {
    final buffer = StringBuffer(widget.message.text);
    if (widget.message.metrics.isNotEmpty) {
      buffer.writeln();
      for (final m in widget.message.metrics) {
        buffer.writeln('${m.label}: ${m.value}');
      }
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    if (msg.isUser) {
      return _buildUserBubble(msg);
    }
    return _buildAiMessage(msg);
  }

  Widget _buildUserBubble(AssistantMessage msg) {
    final p = widget.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, left: 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AssistantPalette.brand,
                  Color(0xFF0D9488),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(6),
              ),
              boxShadow: [
                BoxShadow(
                  color: AssistantPalette.brand.withValues(alpha: 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SelectableText(
              msg.text,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: Colors.white,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Text(
              DateFormat('hh:mm a').format(msg.timestamp),
              style: TextStyle(
                fontSize: 10.5,
                color: p.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiMessage(AssistantMessage msg) {
    final p = widget.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // StaffSync AI Avatar
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 2),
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
                  color: AssistantPalette.brand.withValues(alpha: 0.24),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Text(
                      'SCAIL HRMS AI',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('hh:mm a').format(msg.timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        color: p.textMuted,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: _copyMessage,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _copied
                                  ? Icons.check_rounded
                                  : Icons.copy_rounded,
                              size: 13.5,
                              color: _copied ? p.accentText : p.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _copied ? 'Copied' : 'Copy',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _copied ? p.accentText : p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Main AI Response Container
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                    border: Border.all(color: p.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: p.isDark ? 0.2 : 0.035,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AssistantMarkdownText(
                        text: msg.text,
                        palette: p,
                        animateTyping: widget.animateTyping,
                        onTypingTick: widget.onTypingTick,
                      ),
                      if (msg.metrics.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildMetricsCard(msg, p),
                      ],
                      if (msg.actionCard != null) ...[
                        const SizedBox(height: 14),
                        _buildActionCard(msg.actionCard!, p),
                      ],
                      if (msg.navTarget != null && msg.navLabel != null) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => widget.onNavigate(msg.navTarget!),
                            icon: Icon(
                              Icons.arrow_outward_rounded,
                              size: 16,
                              color: p.accentText,
                            ),
                            label: Text(msg.navLabel!),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.accentText,
                              backgroundColor: p.chipBg,
                              side: BorderSide(color: p.chipBorder),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Follow-up Suggestion Chips
                if (msg.chips.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: msg.chips
                        .map(
                          (chip) => Material(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              onTap: widget.isBusy
                                  ? null
                                  : () => widget.onChipTap(chip.query),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: p.chipBorder),
                                  color: p.chipBg,
                                ),
                                child: Text(
                                  chip.label,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w600,
                                    color: p.accentText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard(AssistantMessage msg, AssistantPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (msg.cardTitle != null) ...[
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: p.accentText,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  msg.cardTitle!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.accentText,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: p.border),
            const SizedBox(height: 8),
          ],
          ...msg.metrics.map(
            (m) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      m.label,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: Text(
                      m.value,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12.8,
                        color: p.textPrimary,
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
    );
  }

  Widget _buildActionCard(AssistantActionCard card, AssistantPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.chipBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_outlined,
                size: 16,
                color: p.accentText,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  card.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.accentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...card.details.map(
            (d) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      d.label,
                      style: TextStyle(fontSize: 12.2, color: p.textSecondary),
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
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (card.resolved)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: card.cancelled
                    ? p.surfaceElevated
                    : p.chipBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: card.cancelled ? p.border : p.chipBorder,
                ),
              ),
              child: Text(
                card.cancelled ? 'Cancelled' : 'Confirmed',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: card.cancelled ? p.textSecondary : p.accentText,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        widget.isBusy ? null : () => widget.onCancelAction(card),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textSecondary,
                      side: BorderSide(color: p.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: widget.isBusy
                        ? null
                        : () => widget.onConfirmAction(card),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AssistantPalette.brand,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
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
}
