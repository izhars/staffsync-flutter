import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:safe_device/safe_device.dart';

/// Result of device integrity verification before attendance punch-in/out.
class DeviceIntegrityResult {
  final bool isTrusted;
  final String? code;
  final String? reason;

  const DeviceIntegrityResult({
    required this.isTrusted,
    this.code,
    this.reason,
  });

  const DeviceIntegrityResult.trusted()
      : isTrusted = true,
        code = null,
        reason = null;

  const DeviceIntegrityResult.blocked({
    required String this.code,
    required String this.reason,
  }) : isTrusted = false;
}

/// Checks device integrity (mock location, root/jailbreak, emulator, Android Developer Options)
/// using `safe_device` before allowing attendance check-in or check-out.
class DeviceIntegrityService {
  DeviceIntegrityService._();

  /// Evaluates whether the current device is safe for attendance marking.
  /// Returns [DeviceIntegrityResult.trusted] on non-mobile platforms (web/desktop).
  static Future<DeviceIntegrityResult> verifyForAttendance({
    Future<bool> Function()? mockLocationCheck,
    Future<bool> Function()? jailBrokenCheck,
    Future<bool> Function()? realDeviceCheck,
    Future<bool> Function()? devModeCheck,
  }) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return const DeviceIntegrityResult.trusted();
    }

    try {
      final results = await Future.wait<bool>([
        (mockLocationCheck ?? () => SafeDevice.isMockLocation)(),
        (jailBrokenCheck ?? () => SafeDevice.isJailBroken)(),
        (realDeviceCheck ?? () => SafeDevice.isRealDevice)(),
        Platform.isAndroid
            ? (devModeCheck ?? () => SafeDevice.isDevelopmentModeEnable)()
            : Future.value(false),
      ]);

      final isMockLocation = results[0];
      final isJailBroken = results[1];
      final isRealDevice = results[2];
      final isDevModeEnabled = results[3];

      if (isMockLocation) {
        return const DeviceIntegrityResult.blocked(
          code: 'MOCK_LOCATION_DETECTED',
          reason:
              'Fake GPS / Mock Location detected. Please disable any mock location app to mark attendance.',
        );
      }

      if (!isRealDevice) {
        return const DeviceIntegrityResult.blocked(
          code: 'EMULATOR_DETECTED',
          reason:
              'Attendance cannot be marked from an emulator or virtual device.',
        );
      }

      if (isJailBroken) {
        return const DeviceIntegrityResult.blocked(
          code: 'ROOTED_DEVICE_DETECTED',
          reason:
              'Rooted or jailbroken devices are not allowed to mark attendance.',
        );
      }

      if (isDevModeEnabled) {
        return const DeviceIntegrityResult.blocked(
          code: 'DEVELOPER_OPTIONS_ENABLED',
          reason:
              'Android Developer Options are enabled. Please turn off Developer Options in Settings to mark attendance.',
        );
      }

      return const DeviceIntegrityResult.trusted();
    } catch (e) {
      // Fail closed if integrity check throws unexpectedly on mobile.
      return DeviceIntegrityResult.blocked(
        code: 'INTEGRITY_CHECK_FAILED',
        reason: 'Unable to verify device integrity: $e',
      );
    }
  }
}
