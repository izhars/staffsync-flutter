import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLockGate extends StatefulWidget {
  final Widget child;
  const AppLockGate({super.key, required this.child});

  static final ValueNotifier<bool> lockEnabledNotifier =
      ValueNotifier<bool>(false);

  static void setLockEnabled(bool value) {
    lockEnabledNotifier.value = value;
  }

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  static const Color _primary = Color(0xFF0F766E);

  final LocalAuthentication _auth = LocalAuthentication();

  /// How long the app can be in the background before re-locking on resume.
  static const Duration _backgroundGracePeriod = Duration(minutes: 5);

  bool _lockEnabled = false;
  bool _isLocked = false;
  bool _authenticating = false;
  bool _initialized = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLockGate.lockEnabledNotifier.addListener(_onLockSettingChanged);
    _bootstrap();
  }

  void _onLockSettingChanged() {
    final next = AppLockGate.lockEnabledNotifier.value;
    if (!mounted) return;
    setState(() {
      _lockEnabled = next;
      if (!next) {
        _isLocked = false;
        _pausedAt = null;
      }
    });
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('app_lock_enabled') ?? false;
    AppLockGate.lockEnabledNotifier.value = enabled;

    if (!mounted) return;
    setState(() {
      _lockEnabled = enabled;
      _initialized = true;
      _isLocked = enabled;
    });

    if (enabled) {
      await _authenticate();
    }
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('app_lock_enabled') ?? _lockEnabled;
    if (enabled != _lockEnabled && mounted) {
      setState(() {
        _lockEnabled = enabled;
        if (!enabled) {
          _isLocked = false;
          _pausedAt = null;
        }
      });
    }

    if (!enabled) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      // Don't record a pause while the auth dialog itself is showing
      if (!_authenticating && _pausedAt == null) {
        _pausedAt = DateTime.now();
      }
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (_authenticating) return;
      if (_isLocked) {
        _pausedAt = null;
        await _authenticate();
        return;
      }
      if (_pausedAt == null) return;
      final away = DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      if (away >= _backgroundGracePeriod && mounted) {
        setState(() => _isLocked = true);
        await _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    if (_authenticating) return;
    if (mounted) {
      setState(() => _authenticating = true);
    } else {
      _authenticating = true;
    }

    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('app_lock_enabled', false);
        AppLockGate.setLockEnabled(false);
        if (mounted) {
          setState(() {
            _lockEnabled = false;
            _isLocked = false;
          });
        }
        return;
      }

      final success = await _auth.authenticate(
        localizedReason: 'Please authenticate to unlock SCAIL HRMS',
        options: const AuthenticationOptions(
          biometricOnly: false, // allow PIN / pattern / passcode fallback
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      if (!mounted) return;
      if (success) {
        setState(() => _isLocked = false);
      }
    } on PlatformException catch (e) {
      if (e.code == 'NotAvailable' ||
          e.code == 'NotEnrolled' ||
          e.code == 'PasscodeNotSet') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('app_lock_enabled', false);
        AppLockGate.setLockEnabled(false);
        if (mounted) {
          setState(() {
            _lockEnabled = false;
            _isLocked = false;
          });
        }
      }
    } catch (_) {
      // Stay locked on transient cancellation/errors so user can retry.
    } finally {
      if (mounted) {
        setState(() => _authenticating = false);
      } else {
        _authenticating = false;
      }
    }
  }

  @override
  void dispose() {
    AppLockGate.lockEnabledNotifier.removeListener(_onLockSettingChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF6F7FB);
    final surface = isDark ? const Color(0xFF111827) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFEAECEF);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1D26);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);

    if (!_initialized) {
      return Scaffold(
        backgroundColor: bg,
        body: const Center(
          child: CircularProgressIndicator(color: _primary),
        ),
      );
    }

    if (!_lockEnabled || !_isLocked) {
      return widget.child;
    }

    // Locked screen: block back button so the app cannot be dismissed.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
      },
      child: Scaffold(
        backgroundColor: bg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 380),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: _primary.withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      size: 32,
                      color: _primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'SCAIL HRMS is Locked',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verify with your device PIN, pattern, or biometrics to continue.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _authenticating ? null : _authenticate,
                      icon: _authenticating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.fingerprint_rounded, size: 20),
                      label: Text(
                        _authenticating ? 'Authenticating...' : 'Unlock',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => SystemNavigator.pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: textSecondary,
                    ),
                    child: const Text(
                      'Exit App',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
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
