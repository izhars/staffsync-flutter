import 'dart:io';
import 'package:flutter/material.dart';
import '../screens/notification_screen.dart';
import '../services/avatar_api.dart';
import '../services/local_notification_service.dart';
import '../widgets/route_observer.dart';

class TopBar extends StatefulWidget implements PreferredSizeWidget {
  final String address;
  final bool isLoadingAddress;
  final VoidCallback? onAvatarTap;
  final String? avatarUrl;

  const TopBar({
    super.key,
    required this.address,
    this.isLoadingAddress = false,
    this.onAvatarTap,
    this.avatarUrl,
  });

  @override
  _TopBarState createState() => _TopBarState();

  @override
  Size get preferredSize => const Size.fromHeight(64);
}

class _TopBarState extends State<TopBar> with RouteAware {
  final LocalNotificationService _notificationService =
      LocalNotificationService();
  File? _avatar;
  bool _isLoadingAvatar = false;
  bool _hasLocalAvatar = false;
  bool _isSubscribed = false;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _loadUnreadCount();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe to route events so we know when a pushed screen
    // (e.g. ProfileScreen) is popped back to us.
    if (!_isSubscribed) {
      final route = ModalRoute.of(context);
      if (route is ModalRoute<void>) {
        routeObserver.subscribe(this, route);
        _isSubscribed = true;
      }
    }
  }

  @override
  void dispose() {
    if (_isSubscribed) {
      routeObserver.unsubscribe(this);
      _isSubscribed = false;
    }
    super.dispose();
  }

  /// Called when the route *above* this one was popped and we're
  /// now the topmost route again. This is our trigger to reload
  /// the avatar (profile update flow hits exactly this).
  @override
  void didPopNext() {
    _loadAvatar();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _notificationService.getUnreadCount();
      if (!mounted) return;
      setState(() => _unreadCount = count);
    } catch (_) {
      // Keep existing badge count on transient errors
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationScreen()),
    );
    _loadUnreadCount();
  }

  Future<void> _loadAvatar() async {
    try {
      if (mounted) setState(() => _isLoadingAvatar = true);

      final hasLocal = await AvatarService.hasLocalAvatar();

      if (hasLocal) {
        final localAvatar = await AvatarService.getAvatar();
        if (!mounted) return;
        setState(() {
          _avatar = localAvatar;
          _hasLocalAvatar = localAvatar != null;
          _isLoadingAvatar = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _avatar = null;
          _hasLocalAvatar = false;
          _isLoadingAvatar = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading avatar in TopBar: $e');
      if (!mounted) return;
      setState(() {
        _isLoadingAvatar = false;
        _hasLocalAvatar = false;
      });
    }
  }

  // Helper method to get the profile image (returns null when no photo so we render a clean placeholder)
  ImageProvider? _getProfileImage() {
    if (_hasLocalAvatar && _avatar != null) {
      try {
        return FileImage(_avatar!);
      } catch (e) {
        debugPrint('Error loading local avatar in TopBar: $e');
      }
    }

    if (widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty) {
      return NetworkImage(widget.avatarUrl!);
    }

    return null;
  }

  Widget _buildAvatarPlaceholder(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF134E4A), Color(0xFF0F766E)]
              : const [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.person_rounded,
          size: 20,
          color: isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
        ),
      ),
    );
  }

  List<String> _splitAddress(String address) {
    final parts = address.split(',');
    if (parts.isEmpty) return ['', ''];
    final firstPart = parts[0].trim();
    final restParts =
    parts.length > 1 ? parts.sublist(1).join(',').trim() : '';
    return [firstPart, restParts];
  }

  Widget _buildSkeleton({
    required double width,
    required double height,
    double borderRadius = 8,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 1000),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.grey[300]!,
                Colors.grey[200]!,
                Colors.grey[300]!,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF0F172A) : Colors.white;
    final border = isDark ? const Color(0xFF1E293B) : const Color(0xFFE5E7EB);
    final pillBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    const accent = Color(0xFF0F766E);

    final addressParts = _splitAddress(widget.address);
    final firstPart = addressParts[0];
    final restPart = addressParts[1];

    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              // Avatar / Drawer trigger (Rounded Square)
              GestureDetector(
                onTap: widget.onAvatarTap ??
                    () => Scaffold.of(context).openDrawer(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                          width: 1.4,
                        ),
                        color: pillBg,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9.5),
                        child: _isLoadingAvatar
                            ? const Center(
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: accent,
                                  ),
                                ),
                              )
                            : _getProfileImage() != null
                                ? Image(
                                    image: _getProfileImage()!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _buildAvatarPlaceholder(isDark),
                                  )
                                : _buildAvatarPlaceholder(isDark),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.menu_rounded,
                      size: 20,
                      color: textSecondary,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Location Pill
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 245),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            size: 15,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: widget.isLoadingAddress
                              ? _buildSkeleton(
                                  width: 120,
                                  height: 12,
                                  borderRadius: 4,
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (firstPart.isNotEmpty)
                                      Text(
                                        firstPart,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          height: 1.15,
                                        ),
                                      ),
                                    if (restPart.isNotEmpty)
                                      Text(
                                        restPart,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 11,
                                          height: 1.2,
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Notification Bell with Unread Badge
              Material(
                color: pillBg,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _openNotifications,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          _unreadCount > 0
                              ? Icons.notifications_rounded
                              : Icons.notifications_none_rounded,
                          size: 20,
                          color: _unreadCount > 0 ? accent : textPrimary,
                        ),
                        if (_unreadCount > 0)
                          Positioned(
                            right: 3,
                            top: 3,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: surface, width: 1.5),
                              ),
                              child: Center(
                                child: Text(
                                  _unreadCount > 99 ? '99+' : '$_unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}