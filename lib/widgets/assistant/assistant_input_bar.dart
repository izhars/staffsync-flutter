import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'assistant_theme.dart';

class AssistantAttachment {
  final String name;
  final String path;
  final String kind; // 'image' | 'file'

  const AssistantAttachment({
    required this.name,
    required this.path,
    required this.kind,
  });
}

class AssistantInputBar extends StatefulWidget {
  final TextEditingController controller;
  final AssistantPalette palette;
  final bool isBusy;
  final AssistantAttachment? attachment;
  final ValueChanged<AssistantAttachment?> onAttachmentChanged;
  final ValueChanged<String> onSend;

  const AssistantInputBar({
    super.key,
    required this.controller,
    required this.palette,
    required this.isBusy,
    required this.attachment,
    required this.onAttachmentChanged,
    required this.onSend,
  });

  @override
  State<AssistantInputBar> createState() => _AssistantInputBarState();
}

class _AssistantInputBarState extends State<AssistantInputBar> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant AssistantInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
      _hasText = widget.controller.text.trim().isNotEmpty;
    }
  }

  void _onTextChanged() {
    final next = widget.controller.text.trim().isNotEmpty;
    if (next != _hasText && mounted) {
      setState(() => _hasText = next);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  Future<void> _showAttachmentSheet() async {
    final p = widget.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Attach to prompt',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: CircleAvatar(
                  backgroundColor: p.chipBg,
                  child: Icon(Icons.image_outlined, color: p.accentText),
                ),
                title: Text(
                  'Choose Image',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Attach a screenshot or receipt from gallery',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picker = ImagePicker();
                  final img =
                      await picker.pickImage(source: ImageSource.gallery);
                  if (img != null) {
                    widget.onAttachmentChanged(
                      AssistantAttachment(
                        name: img.name,
                        path: img.path,
                        kind: 'image',
                      ),
                    );
                  }
                },
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: CircleAvatar(
                  backgroundColor: p.chipBg,
                  child: Icon(Icons.description_outlined, color: p.accentText),
                ),
                title: Text(
                  'Choose Document',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Attach PDF, CSV, or document reference',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final res = await FilePicker.platform.pickFiles();
                  final file = res?.files.firstOrNull;
                  if (file != null && file.path != null) {
                    widget.onAttachmentChanged(
                      AssistantAttachment(
                        name: file.name,
                        path: file.path!,
                        kind: 'file',
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showVoiceSheet() async {
    final p = widget.palette;
    final spoken = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _VoicePromptSheet(palette: p),
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      widget.onSend(spoken.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final canSend = !widget.isBusy && (_hasText || widget.attachment != null);

    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        8,
        14,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: p.bg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.isDark ? 0.28 : 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.attachment != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.chipBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.chipBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.attachment!.kind == 'image'
                                ? Icons.image_outlined
                                : Icons.attach_file_rounded,
                            size: 15,
                            color: p.accentText,
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 200),
                            child: Text(
                              widget.attachment!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.accentText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => widget.onAttachmentChanged(null),
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Attachment Button
                    IconButton(
                      tooltip: 'Attach file or image',
                      onPressed: widget.isBusy ? null : _showAttachmentSheet,
                      icon: Icon(
                        Icons.add_circle_outline_rounded,
                        color: p.textSecondary,
                        size: 22,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),

                    // Multi-line Input
                    Expanded(
                      child: TextField(
                        controller: widget.controller,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (val) {
                          if (canSend) widget.onSend(val);
                        },
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.4,
                          color: p.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Message SCAIL HRMS AI...',
                          hintStyle: TextStyle(
                            fontSize: 14.2,
                            color: p.textMuted,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),

                    // Voice Button
                    IconButton(
                      tooltip: 'Voice prompt',
                      onPressed: widget.isBusy ? null : _showVoiceSheet,
                      icon: Icon(
                        Icons.mic_none_rounded,
                        color: p.textSecondary,
                        size: 22,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 4),

                    // Send Button
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: canSend
                            ? const LinearGradient(
                                colors: [
                                  AssistantPalette.brand,
                                  AssistantPalette.brandLight,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: canSend ? null : p.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: canSend
                              ? () => widget.onSend(widget.controller.text)
                              : null,
                          child: Icon(
                            Icons.arrow_upward_rounded,
                            size: 20,
                            color: canSend ? Colors.white : p.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoicePromptSheet extends StatefulWidget {
  final AssistantPalette palette;
  const _VoicePromptSheet({required this.palette});

  @override
  State<_VoicePromptSheet> createState() => _VoicePromptSheetState();
}

class _VoicePromptSheetState extends State<_VoicePromptSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  final TextEditingController _voiceText = TextEditingController();

  static const List<String> _quickVoicePhrases = [
    'My day summary',
    "Today's attendance",
    'My leave balance',
    'Latest payslip',
    'Upcoming holidays',
    'My tasks',
  ];

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _voiceText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: p.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedBuilder(
            animation: _waveController,
            builder: (context, _) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(7, (i) {
                  final val = math.sin(
                    (_waveController.value * math.pi * 2) + (i * 0.7),
                  );
                  final h = 14 + 18 * val.abs();
                  return Container(
                    width: 4,
                    height: h,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: p.accentText,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Voice Command',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Use your keyboard mic to dictate or tap a quick command',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: p.textSecondary),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _voiceText,
            autofocus: true,
            style: TextStyle(fontSize: 14, color: p.textPrimary),
            decoration: InputDecoration(
              hintText: 'Speak via keyboard mic or type command...',
              hintStyle: TextStyle(color: p.textMuted),
              filled: true,
              fillColor: p.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              suffixIcon: IconButton(
                icon: Icon(Icons.send_rounded, color: p.accentText),
                onPressed: () {
                  final text = _voiceText.text.trim();
                  if (text.isNotEmpty) Navigator.pop(context, text);
                },
              ),
            ),
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) Navigator.pop(context, val.trim());
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickVoicePhrases
                .map(
                  (phrase) => ActionChip(
                    label: Text(phrase),
                    onPressed: () => Navigator.pop(context, phrase),
                    backgroundColor: p.chipBg,
                    side: BorderSide(color: p.chipBorder),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.accentText,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
