import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'assistant_theme.dart';

class AssistantMarkdownText extends StatefulWidget {
  final String text;
  final AssistantPalette palette;
  final bool animateTyping;
  final VoidCallback? onTypingTick;
  final VoidCallback? onTypingComplete;

  const AssistantMarkdownText({
    super.key,
    required this.text,
    required this.palette,
    this.animateTyping = false,
    this.onTypingTick,
    this.onTypingComplete,
  });

  @override
  State<AssistantMarkdownText> createState() => _AssistantMarkdownTextState();
}

class _AssistantMarkdownTextState extends State<AssistantMarkdownText> {
  Timer? _timer;
  int _visibleLength = 0;

  @override
  void initState() {
    super.initState();
    if (widget.animateTyping && widget.text.isNotEmpty) {
      _visibleLength = 0;
      _startTyping();
    } else {
      _visibleLength = widget.text.length;
    }
  }

  @override
  void didUpdateWidget(covariant AssistantMarkdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _timer?.cancel();
      if (widget.animateTyping && widget.text.isNotEmpty) {
        _visibleLength = 0;
        _startTyping();
      } else {
        _visibleLength = widget.text.length;
      }
    }
  }

  void _startTyping() {
    final total = widget.text.length;
    // Adaptive step so short replies feel crisp and long replies don't drag
    final step = total > 400 ? 10 : (total > 160 ? 5 : 3);
    _timer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _visibleLength = (_visibleLength + step).clamp(0, total);
      });
      if (_visibleLength % (step * 4) == 0) {
        widget.onTypingTick?.call();
      }
      if (_visibleLength >= total) {
        timer.cancel();
        widget.onTypingComplete?.call();
      }
    });
  }

  void _completeImmediately() {
    if (_visibleLength >= widget.text.length) return;
    _timer?.cancel();
    setState(() => _visibleLength = widget.text.length);
    widget.onTypingComplete?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final isRevealing = _visibleLength < widget.text.length;
    final shownText = isRevealing
        ? widget.text.substring(0, _visibleLength)
        : widget.text;

    return GestureDetector(
      onTap: isRevealing ? _completeImmediately : null,
      child: MarkdownBody(
        data: shownText,
        selectable: !isRevealing,
        softLineBreak: true,
        builders: {
          'pre': _CodeBlockBuilder(p),
        },
        styleSheet: MarkdownStyleSheet(
          p: TextStyle(
            fontSize: 14.5,
            height: 1.55,
            color: p.textPrimary,
            letterSpacing: -0.1,
          ),
          h1: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
            height: 1.35,
            letterSpacing: -0.3,
          ),
          h2: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
            height: 1.35,
            letterSpacing: -0.2,
          ),
          h3: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: p.accentText,
            height: 1.35,
          ),
          strong: TextStyle(
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
          em: TextStyle(
            fontStyle: FontStyle.italic,
            color: p.textSecondary,
          ),
          listBullet: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: p.accentText,
          ),
          listIndent: 18,
          blockSpacing: 10,
          blockquote: TextStyle(
            fontSize: 13.8,
            height: 1.45,
            color: p.textSecondary,
          ),
          blockquotePadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          blockquoteDecoration: BoxDecoration(
            color: p.chipBg,
            borderRadius: BorderRadius.circular(10),
            border: Border(
              left: BorderSide(color: AssistantPalette.brand, width: 3),
            ),
          ),
          code: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.8,
            fontWeight: FontWeight.w600,
            color: p.accentText,
            backgroundColor: p.chipBg,
          ),
          tableHead: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
          tableBody: TextStyle(
            fontSize: 12.5,
            color: p.textSecondary,
          ),
          tableBorder: TableBorder.all(color: p.border, width: 1),
          tableCellsPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 6,
          ),
        ),
      ),
    );
  }
}

class _CodeBlockBuilder extends MarkdownElementBuilder {
  final AssistantPalette palette;
  _CodeBlockBuilder(this.palette);

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final code = element.textContent.trimRight();
    if (code.isEmpty) return null;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: palette.codeBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'Snippet',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const Spacer(),
                _CopyCodeButton(text: code),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              code,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                height: 1.5,
                color: Color(0xFFE2E8F0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyCodeButton extends StatefulWidget {
  final String text;
  const _CopyCodeButton({required this.text});

  @override
  State<_CopyCodeButton> createState() => _CopyCodeButtonState();
}

class _CopyCodeButtonState extends State<_CopyCodeButton> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _copy,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 13,
              color: _copied
                  ? AssistantPalette.brandLight
                  : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 4),
            Text(
              _copied ? 'Copied' : 'Copy',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _copied
                    ? AssistantPalette.brandLight
                    : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
