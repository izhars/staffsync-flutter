import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:staffsync/core/device_integrity_service.dart';
import 'package:staffsync/core/location_service.dart';

void main() {
  group('VerifiedLocationResult', () {
    test('rejects mocked position even if coordinates exist', () {
      const result = VerifiedLocationResult(
        location: LatLng(28.4595, 77.0266),
        isMocked: true,
        errorMessage: 'Mock GPS detected',
      );
      expect(result.isValid, isFalse);
    });

    test('accepts non-mocked position with coordinates', () {
      const result = VerifiedLocationResult(
        location: LatLng(28.4595, 77.0266),
        isMocked: false,
      );
      expect(result.isValid, isTrue);
    });

    test('rejects null location', () {
      const result = VerifiedLocationResult(
        location: null,
        isMocked: false,
        errorMessage: 'Timeout',
      );
      expect(result.isValid, isFalse);
    });
  });

  group('DeviceIntegrityService', () {
    test('verifyForAttendance returns trusted on non-mobile host test runner',
        () async {
      final result = await DeviceIntegrityService.verifyForAttendance(
        mockLocationCheck: () async => true,
        jailBrokenCheck: () async => false,
        realDeviceCheck: () async => true,
        devModeCheck: () async => false,
      );
      // On Windows/Linux/macOS test runner, mobile-only checks are skipped.
      expect(result.isTrusted, isTrue);
    });
  });
}
