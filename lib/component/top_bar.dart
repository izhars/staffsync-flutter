import 'dart:io';
import 'package:flutter/material.dart';
import '../services/avatar_api.dart';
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
  File? _avatar;
  bool _isLoadingAvatar = false;
  bool _hasLocalAvatar = false;
  bool _isSubscribed = false;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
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

  // Helper method to get the profile image
  ImageProvider? _getProfileImage() {
    // Priority 1: local image if available
    if (_hasLocalAvatar && _avatar != null) {
      try {
        return FileImage(_avatar!);
      } catch (e) {
        debugPrint('Error loading local avatar in TopBar: $e');
      }
    }

    // Priority 2: network image
    if (widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty) {
      return NetworkImage(widget.avatarUrl!);
    }

    // Priority 3: default asset
    return const AssetImage('assets/profile.png');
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
              // Avatar / Drawer trigger
              GestureDetector(
                onTap: widget.onAvatarTap ??
                    () => Scaffold.of(context).openDrawer(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      child: _isLoadingAvatar
                          ? CircleAvatar(
                              radius: 18,
                              backgroundColor: pillBg,
                              child: const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: accent,
                                ),
                              ),
                            )
                          : CircleAvatar(
                              radius: 18,
                              backgroundColor: pillBg,
                              backgroundImage: _getProfileImage(),
                              child: !_hasLocalAvatar &&
                                      (widget.avatarUrl == null ||
                                          widget.avatarUrl!.isEmpty)
                                  ? Icon(
                                      Icons.person_outline_rounded,
                                      size: 18,
                                      color: textSecondary,
                                    )
                                  : null,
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
            ],
          ),
        ),
      ),
    );
  }
}