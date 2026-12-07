import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/auth_service.dart';
import '../core/location_service.dart';
import '../services/notification_service.dart';
import 'snapchat_login_screen.dart';
import 'dashboard/dashboard_screen.dart';

class SplashDesign {
  // Spacing
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  // Radii
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 24;

  // Primary indigo palette (matches ReportDesign)
  static const Color primary = Color(0xFF4F46E5);       // indigo-600
  static const Color primaryDark = Color(0xFF4338CA);   // indigo-700
  static const Color primarySoft = Color(0xFFEEF2FF);   // indigo-50
  static const Color primaryLight = Color(0xFFC7D2FE);  // indigo-200

  // Surfaces
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color bg = Color(0xFFF6F7FB);
  static const Color border = Color(0xFFEAECEF);

  // Text
  static const Color textPrimary = Color(0xFF1A1D26);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // Semantic (same names/values as ReportDesign)
  static const Color present = Color(0xFF059669);
  static const Color presentSoft = Color(0xFFECFDF5);
  static const Color presentBorder = Color(0xFFA7F3D0);

  static const Color late = Color(0xFFD97706);
  static const Color lateSoft = Color(0xFFFFFBEB);
  static const Color lateBorder = Color(0xFFFDE68A);

  static const Color absent = Color(0xFFDC2626);
  static const Color absentSoft = Color(0xFFFEF2F2);
  static const Color absentBorder = Color(0xFFFECACA);

  static const Color info = Color(0xFF2563EB);
  static const Color infoSoft = Color(0xFFEFF6FF);
  static const Color infoBorder = Color(0xFFBFDBFE);

  static const Color neutral = Color(0xFF6B7280);
  static const Color neutralSoft = Color(0xFFF3F4F6);
  static const Color neutralBorder = Color(0xFFE5E7EB);

  // Shadows
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 14,
      offset: const Offset(0, 4),
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 22,
      offset: const Offset(0, 8),
      spreadRadius: -6,
    ),
  ];

  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: primary.withOpacity(0.25),
      blurRadius: 20,
      offset: const Offset(0, 8),
      spreadRadius: -6,
    ),
  ];

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Typography
  static const TextStyle displayLg = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.8,
  );

  static const TextStyle displayMd = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.5,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.4,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.3,
  );

  static const TextStyle h4 = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  static const TextStyle body = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    color: textSecondary,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: textMuted,
    letterSpacing: 0.1,
  );

  static const TextStyle button = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  static const TextStyle label = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w800,
    color: textMuted,
    letterSpacing: 0.6,
  );
}

class SplashScreen extends StatefulWidget {
  final Map<String, dynamic>? initialNotificationData;
  final bool isFromNotification;

  const SplashScreen({
    super.key,
    this.initialNotificationData,
    required this.isFromNotification,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();

  late final AnimationController _logoController;
  late final Animation<double> _logoScale;
  late final Animation<double> _haloScale;
  late final Animation<double> _haloOpacity;

  bool _processing = true;
  bool _hasHandledNotification = false;
  String _statusMessage = 'Initializing...';

  bool _checkingLocation = true;
  bool _locationGranted = false;
  bool _locationActionInFlight = false;
  bool _initialLocationCheckDone = false;
  LocationAvailability _locationStatus = LocationAvailability.error;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    final curved = CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeInOut,
    );
    _logoScale = Tween<double>(begin: 0.98, end: 1.045).animate(curved);
    _haloScale = Tween<double>(begin: 0.96, end: 1.18).animate(curved);
    _haloOpacity = Tween<double>(begin: 0.24, end: 0.05).animate(curved);

    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _logoController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_checkingLocation &&
        !_locationGranted) {
      _checkLocation();
    }
  }

  // ==================== BOOTSTRAP ====================

  Future<void> _bootstrap() async {
    await _checkLocation();
    if (!_locationGranted) return;
    await _initializeApp();
  }

  Future<void> _checkLocation() async {
    if (mounted) setState(() => _checkingLocation = true);

    var result = await LocationService.checkAvailability();

    if (!result.isGranted &&
        result.status == LocationAvailability.serviceDisabled) {
      for (var i = 0; i < 3 && !result.isGranted; i++) {
        await Future.delayed(const Duration(milliseconds: 600));
        result = await LocationService.checkAvailability();
      }
    }

    if (!mounted) return;
    setState(() {
      _checkingLocation = false;
      _initialLocationCheckDone = true;
      _locationGranted = result.isGranted;
      _locationStatus = result.status;
    });

    if (_locationGranted &&
        _processing &&
        _statusMessage == 'Initializing...') {
      await _initializeApp();
    }
  }

  Future<void> _initializeApp() async {
    if (mounted) {
      setState(() {
        _processing = true;
        _statusMessage = 'Initializing...';
      });
    }

    try {
      final isLoggedIn = await _authService.isLoggedIn();
      if (!isLoggedIn) {
        await _handleNotLoggedIn();
        return;
      }
      final sessionStatus = await _authService.checkSession();
      await _handleSessionStatus(sessionStatus);
    } catch (e) {
      await _showErrorDialog('Initialization Failed', e.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  // ==================== SESSION HANDLING ====================

  Future<void> _handleSessionStatus(SessionStatus status) async {
    switch (status) {
      case SessionStatus.valid:
        await _handleValidSession();
        break;
      case SessionStatus.requiresLogout:
      case SessionStatus.expired:
        await _showSessionExpiredDialog();
        break;
      case SessionStatus.invalid:
        await _navigateToLogin();
        break;
      case SessionStatus.deviceMismatch:
        await _showDeviceMismatchDialog();
        break;
      case SessionStatus.unknown:
        await _showNetworkErrorDialog();
        break;
    }
  }

  Future<void> _handleValidSession() async {
    final user = await _authService.getCurrentUser();
    if (user == null) {
      await _navigateToLogin();
      return;
    }

    // Dashboard will call NotificationNavigator.markAppReady() in initState.
    await _navigateToDashboard();

    // Now that the app is navigable, dispatch the pending notification.
    if (widget.isFromNotification &&
        widget.initialNotificationData != null &&
        !_hasHandledNotification) {
      _hasHandledNotification = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        NotificationNavigator.navigateFromNotification(
          widget.initialNotificationData!,
        );
      });
    }
  }


  Future<void> _handleNotLoggedIn() async {
    if (widget.isFromNotification && widget.initialNotificationData != null) {
      await _navigateToLoginWithNotification();
    } else {
      await _navigateToLogin();
    }
  }

  Future<void> _handleNotificationNavigation(Map<String, dynamic> data) async {
    final type = data['type']?.toString().toLowerCase();
    if (!mounted) return;
    switch (type) {
      case 'leave_update':
      case 'attendance_reminder':
      case 'announcement':
      case 'test_notification':
        await _navigateToDashboard();
        break;
      default:
        debugPrint('⚠️ Unknown notification type: $type');
        await _navigateToDashboard();
    }
  }

  // ==================== NAVIGATION ====================

  Future<void> _navigateToLogin() async {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SnapchatLoginScreen()),
          (route) => false,
    );
  }

  Future<void> _navigateToLoginWithNotification() async {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => SnapchatLoginScreen(
          pendingNotificationData: widget.initialNotificationData,
        ),
      ),
          (route) => false,
    );
  }

  Future<void> _navigateToDashboard() async {
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
    );

    // App navigation is complete — release any pending call notification.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationNavigator.markAppReady();
    });
  }

  // ==================== LOCATION ACTIONS ====================

  Future<void> _runThenRecheck(Future<void> Function() action) async {
    if (_locationActionInFlight) return;
    setState(() => _locationActionInFlight = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _locationActionInFlight = false);
    }
    await _checkLocation();
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (_) => _buildDialog(
        title: 'Exit App?',
        content:
        'Staff Sync needs location access to work correctly. You can '
            'close the app now and come back once it\'s enabled.',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: SplashDesign.button),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Exit',
              style: SplashDesign.button
                  .copyWith(color: SplashDesign.absent),
            ),
          ),
        ],
      ),
    );
    if (shouldExit == true) SystemNavigator.pop();
  }

  // ==================== DIALOGS ====================

  AlertDialog _buildDialog({
    required String title,
    required String content,
    required List<Widget> actions,
    bool barrierDismissible = true,
  }) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SplashDesign.radiusLg),
      ),
      backgroundColor: SplashDesign.surface,
      title: Text(title, style: SplashDesign.h3),
      content: Text(content, style: SplashDesign.body),
      actions: actions,
    );
  }

  Future<void> _showSessionExpiredDialog() => _showLogoutDialog(
    title: 'Session Expired',
    content: 'Your session has expired. Please login again.',
  );

  Future<void> _showDeviceMismatchDialog() => _showLogoutDialog(
    title: 'Device Mismatch',
    content: 'Account is logged in on another device. Please login again.',
  );

  Future<void> _showLogoutDialog({
    required String title,
    required String content,
  }) async {
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _buildDialog(
        title: title,
        content: content,
        actions: [
          TextButton(
            onPressed: () async {
              await _authService.logout();
              if (!mounted) return;
              Navigator.of(context).pop();
              await _navigateToLogin();
            },
            child: const Text('OK', style: SplashDesign.button),
          ),
        ],
      ),
    );
  }

  Future<void> _showNetworkErrorDialog() async {
    if (!mounted) return;
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _buildDialog(
        title: 'Connection Error',
        content:
        'Unable to connect to server. Please check your internet connection.',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('retry'),
            child: const Text('Retry', style: SplashDesign.button),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('offline'),
            child: const Text('Try Anyway', style: SplashDesign.button),
          ),
        ],
      ),
    );
    if (result == 'retry') {
      await _initializeApp();
    } else if (result == 'offline') {
      await _navigateToDashboard();
    }
  }

  Future<void> _showErrorDialog(String title, String message) async {
    if (!mounted) return;
    setState(() => _statusMessage = 'Error: $message');
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _buildDialog(
        title: title,
        content: message,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('retry'),
            child: const Text('Retry', style: SplashDesign.button),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('login'),
            child: const Text('Go to Login', style: SplashDesign.button),
          ),
        ],
      ),
    );
    if (result == 'retry') {
      await _initializeApp();
    } else if (result == 'login') {
      await _navigateToLogin();
    }
  }

  // ==================== LOCATION UI HELPERS ====================

  IconData get _locationIcon {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return Icons.location_off_rounded;
      case LocationAvailability.permissionDenied:
      case LocationAvailability.permissionDeniedForever:
        return Icons.location_disabled_rounded;
      case LocationAvailability.timedOut:
        return Icons.timer_off_rounded;
      case LocationAvailability.granted:
      case LocationAvailability.error:
        return Icons.error_outline_rounded;
    }
  }

  IconData get _locationButtonIcon {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
      case LocationAvailability.permissionDeniedForever:
        return Icons.settings_rounded;
      case LocationAvailability.permissionDenied:
        return Icons.check_circle_outline_rounded;
      case LocationAvailability.timedOut:
      case LocationAvailability.error:
      case LocationAvailability.granted:
        return Icons.refresh_rounded;
    }
  }

  String get _locationTitle {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return 'Location Services Off';
      case LocationAvailability.permissionDenied:
        return 'Location Permission Needed';
      case LocationAvailability.permissionDeniedForever:
        return 'Location Permission Blocked';
      case LocationAvailability.timedOut:
        return 'Still Finding Your Location';
      case LocationAvailability.granted:
      case LocationAvailability.error:
        return 'Location Unavailable';
    }
  }

  String get _locationMessage {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return 'Turn on location services on your device to continue using '
            'Staff Sync.';
      case LocationAvailability.permissionDenied:
        return 'Staff Sync needs location access to verify attendance. Please '
            'grant permission when prompted.';
      case LocationAvailability.permissionDeniedForever:
        return 'Location permission was permanently denied. Enable it from '
            'your device\'s app settings to continue.';
      case LocationAvailability.timedOut:
        return 'We\'re still looking for a GPS signal. If you\'re indoors, '
            'try stepping near a window or moving outside, then tap Retry.';
      case LocationAvailability.granted:
      case LocationAvailability.error:
        return 'Something went wrong while checking your location. Please try '
            'again.';
    }
  }

  VoidCallback? get _locationPrimaryOnPressed {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return () => _runThenRecheck(
              () => LocationService.openLocationSettings(),
        );
      case LocationAvailability.permissionDeniedForever:
        return () => _runThenRecheck(
              () => LocationService.openAppSettings(),
        );
      case LocationAvailability.permissionDenied:
      case LocationAvailability.timedOut:
      case LocationAvailability.error:
      case LocationAvailability.granted:
        return () => _runThenRecheck(() async {});
    }
  }

  String get _locationPrimaryLabel {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return 'Open Location Settings';
      case LocationAvailability.permissionDeniedForever:
        return 'Open App Settings';
      case LocationAvailability.permissionDenied:
        return 'Grant Permission';
      case LocationAvailability.timedOut:
      case LocationAvailability.error:
      case LocationAvailability.granted:
        return 'Retry';
    }
  }

  // Status accent colors
  Color get _accent {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return SplashDesign.info;
      case LocationAvailability.permissionDenied:
      case LocationAvailability.timedOut:
        return SplashDesign.late;
      case LocationAvailability.permissionDeniedForever:
        return SplashDesign.absent;
      case LocationAvailability.granted:
      case LocationAvailability.error:
        return SplashDesign.neutral;
    }
  }

  Color get _accentSoft {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return SplashDesign.infoSoft;
      case LocationAvailability.permissionDenied:
      case LocationAvailability.timedOut:
        return SplashDesign.lateSoft;
      case LocationAvailability.permissionDeniedForever:
        return SplashDesign.absentSoft;
      case LocationAvailability.granted:
      case LocationAvailability.error:
        return SplashDesign.neutralSoft;
    }
  }

  Color get _accentBorder {
    switch (_locationStatus) {
      case LocationAvailability.serviceDisabled:
        return SplashDesign.infoBorder;
      case LocationAvailability.permissionDenied:
      case LocationAvailability.timedOut:
        return SplashDesign.lateBorder;
      case LocationAvailability.permissionDeniedForever:
        return SplashDesign.absentBorder;
      case LocationAvailability.granted:
      case LocationAvailability.error:
        return SplashDesign.neutralBorder;
    }
  }

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: _buildBody(isDark),
    );
  }

  Widget _buildBody(bool isDark) {
    if (!_initialLocationCheckDone && _checkingLocation) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0B0F19) : SplashDesign.bg,
        body: _buildBackdrop(
          isDark: isDark,
          child: const Center(
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(SplashDesign.primary),
              ),
            ),
          ),
        ),
      );
    }
    if (!_locationGranted) return _buildLocationGate(isDark);
    return _buildSplash(isDark);
  }

  // ===================== SHARED BACKDROP =====================

  Widget _buildBackdrop({required bool isDark, required Widget child}) {
    final topTint = isDark
        ? const Color(0xFF1E1B4B).withValues(alpha: 0.45)
        : SplashDesign.primarySoft;
    final baseBg = isDark ? const Color(0xFF0B0F19) : SplashDesign.bg;

    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [topTint, baseBg, baseBg],
                stops: const [0.0, 0.42, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }

  // ===================== BRAND HEADER =====================

  Widget _buildBrandHeader({bool compact = false, bool isDark = false}) {
    final tile = compact ? 76.0 : 96.0;
    final logo = compact ? 48.0 : 62.0;
    final cardSurface = isDark ? const Color(0xFF111827) : SplashDesign.surface;
    final cardBorder = isDark ? const Color(0xFF1F2937) : SplashDesign.border;
    final titleColor = isDark ? Colors.white : SplashDesign.textPrimary;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 14),
          child: child,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _logoController,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Transform.scale(
                    scale: _haloScale.value,
                    child: Container(
                      width: tile,
                      height: tile,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: SplashDesign.primary.withValues(
                            alpha: _haloOpacity.value,
                          ),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: SplashDesign.primary.withValues(
                              alpha: _haloOpacity.value * 0.75,
                            ),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: _logoScale.value,
                    child: child,
                  ),
                ],
              );
            },
            child: Container(
              width: tile,
              height: tile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cardSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cardBorder, width: 1),
                boxShadow: isDark ? null : SplashDesign.cardShadow,
              ),
              child: Image.asset(
                'assets/staff_syncc.png',
                width: logo,
                height: logo,
                fit: BoxFit.contain,
              ),
            ),
          ),
          SizedBox(height: compact ? 14 : 20),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Staff',
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: compact ? 28 : 34,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                  letterSpacing: -1.0,
                  height: 1.08,
                ),
              ),
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    SplashDesign.primary,
                    Color(0xFF38BDF8),
                    Color(0xFF6366F1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds),
                child: Text(
                  'Sync',
                  style: TextStyle(
                    fontFamily: 'DM Sans',
                    fontSize: compact ? 28 : 34,
                    fontWeight: FontWeight.w700,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                    letterSpacing: -0.6,
                    height: 1.08,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'SMART WORKFORCE & ATTENDANCE',
            style: TextStyle(
              fontFamily: 'DM Mono',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: SplashDesign.textMuted,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }

  // ===================== LOCATION GATE =====================

  Widget _buildLocationGate(bool isDark) {
    final busy = _locationActionInFlight || _checkingLocation;
    final surface = isDark ? const Color(0xFF111827) : SplashDesign.surface;
    final border = isDark ? const Color(0xFF1F2937) : SplashDesign.border;
    final mutedSurface =
        isDark ? const Color(0xFF1E293B) : SplashDesign.surfaceMuted;
    final titleColor = isDark ? Colors.white : SplashDesign.textPrimary;
    final subColor =
        isDark ? const Color(0xFF94A3B8) : SplashDesign.textSecondary;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : SplashDesign.bg,
      body: _buildBackdrop(
        isDark: isDark,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildBrandHeader(compact: true, isDark: isDark),
                        const SizedBox(height: 24),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: border),
                            boxShadow: isDark ? null : SplashDesign.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLocationBadge(),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _locationTitle,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: titleColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _locationMessage,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: subColor,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: mutedSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: border),
                                ),
                                child: Column(
                                  children: [
                                    _buildPermissionRow(
                                      icon: Icons.location_on_rounded,
                                      iconColor: _accent,
                                      title: 'Location Access',
                                      subtitle:
                                          'Verifies office geo-fence at punch-in & out',
                                      statusText: 'Required',
                                      statusColor: _accent,
                                      isDark: isDark,
                                    ),
                                    Divider(
                                      height: 18,
                                      thickness: 1,
                                      color: border,
                                    ),
                                    _buildPermissionRow(
                                      icon: Icons.face_retouching_natural,
                                      iconColor: SplashDesign.primary,
                                      title: 'Camera & Biometrics',
                                      subtitle:
                                          'Used only when punching attendance',
                                      statusText: 'On punch',
                                      statusColor: SplashDesign.primary,
                                      isDark: isDark,
                                    ),
                                    Divider(
                                      height: 18,
                                      thickness: 1,
                                      color: border,
                                    ),
                                    _buildPermissionRow(
                                      icon: Icons.notifications_active_outlined,
                                      iconColor: SplashDesign.present,
                                      title: 'Notifications',
                                      subtitle:
                                          'Shift reminders & leave approvals',
                                      statusText: 'Alerts',
                                      statusColor: SplashDesign.present,
                                      isDark: isDark,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              _buildGradientButton(
                                label: _locationPrimaryLabel,
                                icon: _locationButtonIcon,
                                loading: busy,
                                onPressed:
                                    busy ? null : _locationPrimaryOnPressed,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: SplashDesign.md),
                child: TextButton(
                  onPressed: _locationActionInFlight ? null : _confirmExit,
                  style: TextButton.styleFrom(
                    foregroundColor: SplashDesign.textMuted,
                  ),
                  child: const Text('Exit app', style: SplashDesign.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String statusText,
    required Color statusColor,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : SplashDesign.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : SplashDesign.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ),
      ],
    );
  }

  /// Compact tinted icon badge (accent reflects current status).
  Widget _buildLocationBadge() {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _accent.withOpacity(0.10),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _accentSoft,
              border: Border.all(color: _accentBorder, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: -3,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                _locationIcon,
                key: ValueKey(_locationIcon),
                size: 22,
                color: _accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== SPLASH =====================

  Widget _buildSplash(bool isDark) {
    final isError = !_processing && _statusMessage.startsWith('Error');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0F19) : SplashDesign.bg,
      body: _buildBackdrop(
        isDark: isDark,
        child: SafeArea(
          child: SizedBox.expand(
            child: Column(
              children: [
                const Spacer(flex: 5),
                _buildBrandHeader(isDark: isDark),
                const SizedBox(height: SplashDesign.xl + SplashDesign.md),

                // Progress
                SizedBox(
                  width: 140,
                  height: 3.5,
                  child: _processing
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            backgroundColor: isDark
                                ? const Color(0xFF1E293B)
                                : SplashDesign.primaryLight,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              SplashDesign.primary,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: SplashDesign.md),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Padding(
                    key: ValueKey(_statusMessage),
                    padding: const EdgeInsets.symmetric(
                      horizontal: SplashDesign.xl,
                    ),
                    child: Text(
                      _statusMessage,
                      style: SplashDesign.caption.copyWith(
                        color: isError
                            ? SplashDesign.absent
                            : SplashDesign.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

                if (widget.isFromNotification) ...[
                  const SizedBox(height: SplashDesign.lg),
                  _buildNotificationChip(),
                ],
                if (isError) ...[
                  const SizedBox(height: SplashDesign.lg),
                  SizedBox(
                    width: 180,
                    child: _buildGradientButton(
                      label: 'Retry',
                      icon: Icons.refresh_rounded,
                      loading: false,
                      onPressed: _initializeApp,
                    ),
                  ),
                ],
                const Spacer(flex: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===================== SHARED SMALL WIDGETS =====================

  Widget _buildNotificationChip() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SplashDesign.md,
        vertical: SplashDesign.sm,
      ),
      decoration: BoxDecoration(
        color: SplashDesign.presentSoft,
        borderRadius: BorderRadius.circular(SplashDesign.radiusSm),
        border: Border.all(
          color: SplashDesign.presentBorder,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(
            Icons.notifications_active_rounded,
            color: SplashDesign.present,
            size: 16,
          ),
          SizedBox(width: 6),
          Text(
            'Opened from notification',
            style: TextStyle(
              color: SplashDesign.present,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton({
    required String label,
    required IconData icon,
    required bool loading,
    VoidCallback? onPressed,
  }) {
    final disabled = onPressed == null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: disabled && !loading ? 0.6 : 1,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: SplashDesign.primaryGradient,
          borderRadius: BorderRadius.circular(SplashDesign.radiusMd),
          boxShadow: SplashDesign.primaryGlow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(SplashDesign.radiusMd),
            onTap: onPressed,
            child: Center(
              child: loading
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: Colors.white),
                  const SizedBox(width: SplashDesign.sm),
                  Text(
                    label,
                    style: SplashDesign.button
                        .copyWith(color: Colors.white, fontSize: 14.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}