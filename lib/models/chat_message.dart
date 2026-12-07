class Message {
  String id;
  String senderId;
  String senderName;
  String senderRole;
  String senderAvatar;
  String toUserId;
  String text;
  DateTime timestamp;

  /// 'sending', 'sent', 'delivered', 'read', 'error'
  String status;

  /// 'text', 'image', 'file'
  String messageType;

  Map<String, dynamic>? attachment;
  DateTime? deliveredAt;
  DateTime? readAt;
  String? conversationId;
  Map<String, dynamic>? metadata;

  /// 🆕 Local image before upload
  String? localImagePath;

  /// 🆕 Upload tracking
  String? uploadTaskId;
  double? uploadProgress; // 0.0 → 1.0

  Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.senderAvatar,
    required this.toUserId,
    required this.text,
    required this.timestamp,
    required this.status,
    required this.messageType,
    this.attachment,
    this.deliveredAt,
    this.readAt,
    this.conversationId,
    this.metadata,
    this.localImagePath,
    this.uploadTaskId,
    this.uploadProgress,
  });

  // ======================
  // 🧠 Smart getters
  // ======================

  bool get hasLocalImage =>
      localImagePath != null && localImagePath!.isNotEmpty;

  bool get isImage => messageType == 'image';

  bool get isUploading => status == 'sending';

  bool get hasUploadError => status == 'error';

  bool get isImageReady =>
      isImage &&
          attachment?['url']?.isNotEmpty == true &&
          !isUploading;

  // ======================
  // 🔁 copyWith (THE FIX)
  // ======================

  Message copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? senderRole,
    String? senderAvatar,
    String? toUserId,
    String? text,
    DateTime? timestamp,
    String? status,
    String? messageType,
    Map<String, dynamic>? attachment,
    DateTime? deliveredAt,
    DateTime? readAt,
    String? conversationId,
    Map<String, dynamic>? metadata,
    String? localImagePath,
    String? uploadTaskId,
    double? uploadProgress,
  }) {
    return Message(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      toUserId: toUserId ?? this.toUserId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      messageType: messageType ?? this.messageType,
      attachment: attachment ?? this.attachment,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      conversationId: conversationId ?? this.conversationId,
      metadata: metadata ?? this.metadata,
      localImagePath: localImagePath ?? this.localImagePath,
      uploadTaskId: uploadTaskId ?? this.uploadTaskId,
      uploadProgress: uploadProgress ?? this.uploadProgress,
    );
  }

  // ======================
  // 🔁 From JSON
  // ======================

  factory Message.fromJson(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final id =
        (json['_id'] ?? json['id'] ?? DateTime.now().millisecondsSinceEpoch)
            .toString();

    final rawSender = json['sender'];
    final senderId = rawSender is Map
        ? (rawSender['_id'] ?? rawSender['id'] ?? '').toString()
        : (json['senderId'] ?? rawSender ?? '').toString();

    final rawTo = json['to'] ?? json['toUserId'];
    final toUserId = rawTo is Map
        ? (rawTo['_id'] ?? rawTo['id'] ?? '').toString()
        : (rawTo ?? '').toString();

    DateTime timestamp;
    if (json['timestamp'] is String) {
      timestamp = DateTime.tryParse(json['timestamp']) ?? DateTime.now();
    } else if (json['timestamp'] is int) {
      timestamp = DateTime.fromMillisecondsSinceEpoch(json['timestamp']);
    } else if (json['createdAt'] is String) {
      timestamp = DateTime.tryParse(json['createdAt']) ?? DateTime.now();
    } else {
      timestamp = DateTime.now();
    }

    String senderName = '';
    if (json['senderName'] != null && json['senderName'].toString().isNotEmpty) {
      senderName = json['senderName'].toString();
    } else if (rawSender is Map) {
      final first = rawSender['firstName']?.toString() ?? '';
      final last = rawSender['lastName']?.toString() ?? '';
      senderName = '$first $last'.trim();
    }

    final senderRole = (json['senderRole'] ??
            (rawSender is Map ? rawSender['role'] : null) ??
            '')
        .toString();

    final senderAvatar = (json['senderAvatar'] ??
            (rawSender is Map ? rawSender['profilePicture'] : null) ??
            '/default-avatar.png')
        .toString();

    final attachment = json['attachment'] is Map
        ? Map<String, dynamic>.from(json['attachment'] as Map)
        : null;

    DateTime? parseOptDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) return DateTime.tryParse(val);
      return null;
    }

    return Message(
      id: id,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      senderAvatar: senderAvatar,
      toUserId: toUserId,
      text: (json['text'] ?? '').toString(),
      timestamp: timestamp,
      status: (json['status'] ?? 'received').toString(),
      messageType: (json['messageType'] ?? 'text').toString(),
      attachment: attachment,
      deliveredAt: parseOptDate(json['deliveredAt']),
      readAt: parseOptDate(json['readAt']),
      conversationId: json['conversationId']?.toString(),
      metadata: json['metadata'] is Map
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : null,
      uploadTaskId: json['uploadTaskId']?.toString(),
      uploadProgress: (json['uploadProgress'] as num?)?.toDouble(),
      localImagePath: json['localImagePath']?.toString(),
    );
  }

  // ======================
  // 🔁 To JSON
  // ======================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'senderAvatar': senderAvatar,
      'toUserId': toUserId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'messageType': messageType,
      'attachment': attachment,
      'deliveredAt': deliveredAt?.toIso8601String(),
      'readAt': readAt?.toIso8601String(),
      'conversationId': conversationId,
      'metadata': metadata,
      'uploadTaskId': uploadTaskId,
      'uploadProgress': uploadProgress,
      'localImagePath': localImagePath,
    };
  }
}



// lib/models/conversation.dart
class Conversation {
  String id;
  String name;
  String type; // 'direct', 'group'
  List<dynamic> participants;
  Map<String, dynamic>? lastMessage;
  int messageCount;
  int unreadCount;
  DateTime updatedAt;
  DateTime createdAt;
  Map<String, dynamic>? otherParticipant;

  Conversation({
    required this.id,
    required this.name,
    required this.type,
    required this.participants,
    this.lastMessage,
    required this.messageCount,
    required this.unreadCount,
    required this.updatedAt,
    required this.createdAt,
    this.otherParticipant,
  });

  factory Conversation.fromJson(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    Map<String, dynamic>? parseMap(dynamic val) {
      if (val is Map) return Map<String, dynamic>.from(val);
      if (val is String && val.trim().isNotEmpty) return {'text': val};
      return null;
    }

    int parseInt(dynamic val) {
      if (val is int) return val;
      if (val is num) return val.toInt();
      if (val is String) return int.tryParse(val) ?? 0;
      return 0;
    }

    DateTime parseDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return Conversation(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'direct').toString(),
      participants: (json['participants'] as List?) ?? const [],
      lastMessage: parseMap(json['lastMessage']),
      messageCount: parseInt(json['messageCount']),
      unreadCount: parseInt(json['unreadCount']),
      updatedAt: parseDate(json['updatedAt']),
      createdAt: parseDate(json['createdAt']),
      otherParticipant: json['otherParticipant'] is Map
          ? Map<String, dynamic>.from(json['otherParticipant'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'participants': participants,
      'lastMessage': lastMessage,
      'messageCount': messageCount,
      'unreadCount': unreadCount,
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'otherParticipant': otherParticipant,
    };
  }
}
