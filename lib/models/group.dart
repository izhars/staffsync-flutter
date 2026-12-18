import 'package:flutter/material.dart';

class GroupParticipant {
  final String id;
  final String userId;
  final String role; // 'owner', 'admin', 'member'
  final DateTime joinedAt;
  final bool isActive;
  final Map<String, dynamic> notificationSettings;
  final Map<String, dynamic> user;

  GroupParticipant({
    required this.id,
    required this.userId,
    required this.role,
    required this.joinedAt,
    required this.isActive,
    required this.notificationSettings,
    required this.user,
  });

  factory GroupParticipant.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final Map<String, dynamic> userMap = rawUser is Map
        ? Map<String, dynamic>.from(rawUser)
        : (rawUser != null ? {'_id': rawUser.toString()} : {});
    final resolvedUserId = (userMap['_id'] ?? userMap['id'] ?? '').toString();

    return GroupParticipant(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      userId: resolvedUserId,
      role: (json['role'] ?? 'member').toString(),
      joinedAt: DateTime.tryParse(json['joinedAt']?.toString() ?? '') ?? DateTime.now(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : json['isActive']?.toString() != 'false',
      notificationSettings: json['notificationSettings'] is Map
          ? Map<String, dynamic>.from(json['notificationSettings'])
          : {},
      user: userMap,
    );
  }

  String get fullName {
    final firstName = user['firstName'] ?? '';
    final lastName = user['lastName'] ?? '';
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    }
    return firstName.isNotEmpty ? firstName : user['email'] ?? '';
  }

  String get email => user['email'] ?? '';
  String get profilePicture => user['profilePicture'] ?? '';
  String get userRole => user['role'] ?? '';
}

class GroupSettings {
  final bool isPublic;
  final bool approvalRequired;
  final bool allowMedia;
  final bool allowReactions;
  final bool allowEditing;
  final int maxParticipants;

  GroupSettings({
    required this.isPublic,
    required this.approvalRequired,
    required this.allowMedia,
    required this.allowReactions,
    required this.allowEditing,
    required this.maxParticipants,
  });

  factory GroupSettings.fromJson(Map<String, dynamic> json) {
    bool parseBool(dynamic v, bool fallback) {
      if (v is bool) return v;
      if (v is String) return v.toLowerCase() == 'true';
      return fallback;
    }

    int parseInt(dynamic v, int fallback) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }

    return GroupSettings(
      isPublic: parseBool(json['isPublic'], false),
      approvalRequired: parseBool(json['approvalRequired'], false),
      allowMedia: parseBool(json['allowMedia'], true),
      allowReactions: parseBool(json['allowReactions'], true),
      allowEditing: parseBool(json['allowEditing'], true),
      maxParticipants: parseInt(json['maxParticipants'], 100),
    );
  }
}

class Group {
  final String id;
  final String name;
  final String description;
  final String type;
  final bool isDirect;
  final bool isArchived;
  final List<GroupParticipant> participants;
  final List<dynamic> directParticipants;
  final List<dynamic> tags;
  final GroupSettings settings;
  final Map<String, dynamic> createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int messageCount;
  final int unreadCount;
  final GroupAvatar avatar;
  List<Map<String, dynamic>> admins;

  Group({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.isDirect,
    required this.isArchived,
    required this.participants,
    required this.directParticipants,
    required this.tags,
    required this.settings,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    required this.messageCount,
    required this.unreadCount,
    required this.avatar, // 👈 ADD
    required this.admins,
  });

  factory Group.fromJson(Map<String, dynamic> json) {
    // Extract participants
    final rawParticipants = json['participants'];
    final participants = (rawParticipants is List ? rawParticipants : const [])
        .whereType<Map>()
        .map((p) => GroupParticipant.fromJson(Map<String, dynamic>.from(p)))
        .toList();

    // Extract admins - both owner and admin roles
    final admins = <Map<String, dynamic>>[];

    for (var participant in participants) {
      if (participant.role == 'owner' || participant.role == 'admin') {
        admins.add({
          '_id': participant.userId,
          'firstName': participant.user['firstName'],
          'lastName': participant.user['lastName'],
          'email': participant.user['email'],
          'role': participant.role,
        });
      }
    }

    // Handle createdBy field (could be string or object)
    Map<String, dynamic> createdByData;
    if (json['createdBy'] is Map) {
      createdByData = Map<String, dynamic>.from(json['createdBy']);
    } else {
      createdByData = {
        '_id': json['createdBy']?.toString() ?? '',
        'firstName': '',
        'lastName': ''
      };
    }

    final rawSettings = json['settings'];
    final settingsMap = rawSettings is Map ? Map<String, dynamic>.from(rawSettings) : <String, dynamic>{};

    final rawAvatar = json['avatar'];
    final avatarMap = rawAvatar is Map
        ? Map<String, dynamic>.from(rawAvatar)
        : (rawAvatar is String && rawAvatar.isNotEmpty ? {'url': rawAvatar} : null);

    return Group(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      type: (json['type'] ?? 'group').toString(),
      isDirect: json['isDirect'] == true,
      isArchived: json['isArchived'] == true,
      participants: participants,
      directParticipants: json['directParticipants'] is List ? json['directParticipants'] : [],
      tags: json['tags'] is List ? json['tags'] : [],
      settings: GroupSettings.fromJson(settingsMap),
      createdBy: createdByData,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
      messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      avatar: GroupAvatar.fromJson(avatarMap),
      admins: admins,
    );
  }

  // Helper getters
  int get memberCount => participants.length;
  bool get isPublic => settings.isPublic;

  // Check if current user is admin
  bool get isAdmin {
    if (currentUserId == null) return false;
    return admins.any((admin) => admin['_id'] == currentUserId);
  }

  // Check if current user is owner
  bool get isOwner {
    if (currentUserId == null) return false;
    return participants.any((p) =>
    p.userId == currentUserId && p.role == 'owner'
    );
  }

  // This should be set based on current logged in user
  String? currentUserId;

  List<GroupParticipant> get activeParticipants =>
      participants.where((p) => p.isActive).toList();

  // Get current user's participant info
  GroupParticipant? get currentUserParticipant {
    if (currentUserId == null) return null;
    return participants.firstWhere(
          (p) => p.userId == currentUserId,
      orElse: () => GroupParticipant.fromJson({}),
    );
  }

  // Get creator name
  String get creatorName {
    final firstName = createdBy['firstName'] ?? '';
    final lastName = createdBy['lastName'] ?? '';
    if (firstName.isNotEmpty && lastName.isNotEmpty) {
      return '$firstName $lastName';
    }
    return firstName.isNotEmpty ? firstName : createdBy['email'] ?? 'Unknown';
  }
}

class GroupAvatar {
  final String url;
  final String publicId;

  GroupAvatar({
    required this.url,
    required this.publicId,
  });

  factory GroupAvatar.fromJson(Map<String, dynamic>? json) {
    return GroupAvatar(
      url: json?['url'] ?? 'https://i.pravatar.cc/300',
      publicId: json?['publicId'] ?? '',
    );
  }
}
