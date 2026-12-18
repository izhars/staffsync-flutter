import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/assistant_engine.dart';

class AssistantChatSession {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<AssistantMessage> messages;

  const AssistantChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
  });

  AssistantChatSession copyWith({
    String? title,
    DateTime? updatedAt,
    List<AssistantMessage>? messages,
  }) {
    return AssistantChatSession(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map(_messageToJson).toList(),
      };

  factory AssistantChatSession.fromJson(Map<String, dynamic> json) {
    final rawMsgs = (json['messages'] as List<dynamic>? ?? []);
    return AssistantChatSession(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'New conversation',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
      messages: rawMsgs
          .whereType<Map>()
          .map((m) => _messageFromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  static Map<String, dynamic> _messageToJson(AssistantMessage m) => {
        'id': m.id,
        'text': m.text,
        'isUser': m.isUser,
        'timestamp': m.timestamp.toIso8601String(),
        'cardTitle': m.cardTitle,
        'metrics': m.metrics
            .map((e) => {'label': e.label, 'value': e.value})
            .toList(),
        'chips': m.chips
            .map((e) => {'label': e.label, 'query': e.query})
            .toList(),
        'navTarget': m.navTarget?.name,
        'navLabel': m.navLabel,
      };

  static AssistantMessage _messageFromJson(Map<String, dynamic> json) {
    final navName = json['navTarget']?.toString();
    AssistantNavTarget? navTarget;
    if (navName != null) {
      for (final v in AssistantNavTarget.values) {
        if (v.name == navName) {
          navTarget = v;
          break;
        }
      }
    }

    return AssistantMessage(
      id: json['id']?.toString() ??
          'msg_${DateTime.now().microsecondsSinceEpoch}',
      text: json['text']?.toString() ?? '',
      isUser: json['isUser'] == true,
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      cardTitle: json['cardTitle']?.toString(),
      metrics: (json['metrics'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map(
            (e) => AssistantMetric(
              label: e['label']?.toString() ?? '',
              value: e['value']?.toString() ?? '',
            ),
          )
          .toList(),
      chips: (json['chips'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map(
            (e) => AssistantChip(
              label: e['label']?.toString() ?? '',
              query: e['query']?.toString() ?? '',
            ),
          )
          .toList(),
      navTarget: navTarget,
      navLabel: json['navLabel']?.toString(),
    );
  }
}

class AssistantHistoryStore {
  static const String _storageKey = 'staffsync_ai_sessions_v1';
  static const int _maxSessions = 25;

  Future<List<AssistantChatSession>> loadSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final sessions = decoded
          .whereType<Map>()
          .map((e) => AssistantChatSession.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return sessions;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(List<AssistantChatSession> sessions) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = sessions.take(_maxSessions).map((s) => s.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(trimmed));
    } catch (_) {
      // Ignore persistence errors so chat never breaks
    }
  }
}
