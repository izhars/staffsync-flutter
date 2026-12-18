import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum LivenessChallenge { blink, turnLeft, turnRight, smile }

class LivenessTracker {
  LivenessChallenge? _challenge;
  DateTime? _startedAt;
  bool _sawClosed = false;
  bool _sawNeutral = false;
  double? _neutralNoseRatio;
  static const _window = Duration(seconds: 5);
  final _rand = Random();

  LivenessChallenge start() {
    _challenge = LivenessChallenge.values[_rand.nextInt(LivenessChallenge.values.length)];
    _startedAt = DateTime.now();
    _sawClosed = false;
    _sawNeutral = false;
    _neutralNoseRatio = null;
    return _challenge!;
  }

  LivenessChallenge? get current => _challenge;

  bool get expired =>
      _startedAt != null && DateTime.now().difference(_startedAt!) > _window;

  double? _noseEyeRatio(Face face) {
    final le = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final re = face.landmarks[FaceLandmarkType.rightEye]?.position;
    final nose = face.landmarks[FaceLandmarkType.noseBase]?.position;
    if (le == null || re == null || nose == null) return null;
    final eyeSpan = (re.x - le.x).abs();
    if (eyeSpan < 8) return null;
    final midX = (le.x + re.x) * 0.5;
    return (nose.x - midX) / eyeSpan;
  }

  /// Feed a frame's [Face]. Returns true once the current challenge transitions naturally.
  bool feed(Face face) {
    final c = _challenge;
    if (c == null || _startedAt == null) return false;
    if (expired) return false;

    final yaw = face.headEulerAngleY ?? 0.0;
    final ratio = _noseEyeRatio(face);

    switch (c) {
      case LivenessChallenge.blink:
        final closed = (face.leftEyeOpenProbability ?? 1) < 0.22 &&
            (face.rightEyeOpenProbability ?? 1) < 0.22;
        final open = (face.leftEyeOpenProbability ?? 0) > 0.68 &&
            (face.rightEyeOpenProbability ?? 0) > 0.68;
        if (closed) _sawClosed = true;
        return _sawClosed && open;

      case LivenessChallenge.turnLeft:
        if (yaw.abs() < 9.0) {
          _sawNeutral = true;
          _neutralNoseRatio ??= ratio;
        }
        if (!_sawNeutral || yaw <= 12.0) return false;
        // 3D parallax check: turning head shifts nose relative to eye midpoint.
        if (_neutralNoseRatio != null && ratio != null) {
          return (ratio - _neutralNoseRatio!).abs() > 0.06;
        }
        return true;

      case LivenessChallenge.turnRight:
        if (yaw.abs() < 9.0) {
          _sawNeutral = true;
          _neutralNoseRatio ??= ratio;
        }
        if (!_sawNeutral || yaw >= -12.0) return false;
        if (_neutralNoseRatio != null && ratio != null) {
          return (ratio - _neutralNoseRatio!).abs() > 0.06;
        }
        return true;

      case LivenessChallenge.smile:
        final smileProb = face.smilingProbability ?? 0.0;
        if (smileProb < 0.35) _sawNeutral = true;
        return _sawNeutral && smileProb > 0.72;
    }
  }

  String get prompt {
    switch (_challenge) {
      case LivenessChallenge.blink:
        return 'Blink both eyes naturally';
      case LivenessChallenge.turnLeft:
        return 'Look straight, then turn head slightly left';
      case LivenessChallenge.turnRight:
        return 'Look straight, then turn head slightly right';
      case LivenessChallenge.smile:
        return 'Relax, then give a natural smile';
      case null:
        return '';
    }
  }

  void reset() {
    _challenge = null;
    _startedAt = null;
    _sawClosed = false;
    _sawNeutral = false;
    _neutralNoseRatio = null;
  }
}
