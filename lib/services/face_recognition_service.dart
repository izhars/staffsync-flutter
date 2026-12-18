import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Quality metrics for a single captured face crop.
class FaceQualityReport {
  final bool isAcceptable;
  final String? rejectionReason;
  final double sharpness;
  final double brightness;
  final double contrast;
  final double rollAngle;
  final double yawAngle;
  final double pitchAngle;
  final double qualityScore; // 0..1

  const FaceQualityReport({
    required this.isAcceptable,
    this.rejectionReason,
    required this.sharpness,
    required this.brightness,
    required this.contrast,
    required this.rollAngle,
    required this.yawAngle,
    required this.pitchAngle,
    required this.qualityScore,
  });
}

/// One captured frame: identity embedding + anti-spoof + quality telemetry.
class FaceSample {
  final List<double> embedding;

  /// Probability that the face is a real, live face (0..1).
  /// Combines MiniFASNet (when present) with passive texture/glare heuristics.
  final double? liveScore;

  final FaceQualityReport quality;
  final int inferenceMs;

  const FaceSample({
    required this.embedding,
    required this.liveScore,
    required this.quality,
    required this.inferenceMs,
  });
}

class FaceRecognitionService {
  static Interpreter? _cachedInterpreter;
  static Interpreter? _cachedSpoofInterpreter;
  static bool _staticLoaded = false;
  static int _inputSize = 112;
  static int _embeddingSize = 192;

  Interpreter get _interpreter => _cachedInterpreter!;
  Interpreter? get _spoofInterpreter => _cachedSpoofInterpreter;

  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: true,
      enableClassification: true,
      enableTracking: true,
      minFaceSize: 0.15,
    ),
  );

  bool get isLoaded => _staticLoaded;
  int get embeddingSize => _embeddingSize;

  // --- Anti-spoof (Silent-Face MiniFASNet, optional) -------------------------
  static const String _spoofAsset = 'assets/models/anti_spoof.tflite';
  static const int _spoofSize = 80;
  static const double _spoofCropScale = 2.7;
  static const int _spoofRealIndex = 1;

  // --- Quality thresholds ----------------------------------------------------
  static const double minSharpness = 18.0; // Laplacian variance on 112x112 luma
  static const double minBrightness = 42.0; // 0..255
  static const double maxBrightness = 228.0; // 0..255
  static const double minContrast = 18.0; // luma std dev

  // Canonical ArcFace / MobileFaceNet 112x112 landmark targets (in pixels)
  static const double _refLeftEyeX = 38.2946;
  static const double _refLeftEyeY = 51.6963;
  static const double _refRightEyeX = 73.5318;
  static const double _refRightEyeY = 51.5014;

  bool get antiSpoofAvailable => _cachedSpoofInterpreter != null;

  Future<void> loadModel() async {
    if (_staticLoaded && _cachedInterpreter != null) return;

    final options = InterpreterOptions()..threads = Platform.isAndroid ? 2 : 2;
    _cachedInterpreter = await Interpreter.fromAsset(
      'assets/models/mobilefacenet.tflite',
      options: options,
    );
    _staticLoaded = true;

    final inTensor = _cachedInterpreter!.getInputTensor(0);
    final outTensor = _cachedInterpreter!.getOutputTensor(0);
    if (inTensor.shape.length >= 3 && inTensor.shape[1] > 0) {
      _inputSize = inTensor.shape[1];
    }
    if (outTensor.shape.isNotEmpty && outTensor.shape.last > 0) {
      _embeddingSize = outTensor.shape.last;
    }

    if (kDebugMode) {
      debugPrint(
        'MOBILEFACENET INPUT: shape=${inTensor.shape} type=${inTensor.type}',
      );
      debugPrint(
        'MOBILEFACENET OUTPUT: shape=${outTensor.shape} type=${outTensor.type}',
      );
    }

    await _loadSpoofModel();
  }

  Future<void> _loadSpoofModel() async {
    if (_cachedSpoofInterpreter != null) return;
    try {
      final options = InterpreterOptions()..threads = 2;
      _cachedSpoofInterpreter = await Interpreter.fromAsset(
        _spoofAsset,
        options: options,
      );
    } catch (_) {
      _cachedSpoofInterpreter = null;
    }
  }

  /// Detect the largest face from an ML Kit [InputImage].
  Future<Face?> detectFace(InputImage inputImage) async {
    final faces = await _detector.processImage(inputImage);
    if (faces.isEmpty) return null;

    faces.sort(
      (a, b) => (b.boundingBox.width * b.boundingBox.height)
          .compareTo(a.boundingBox.width * a.boundingBox.height),
    );
    return faces.first;
  }

  /// Validates that required facial landmarks exist and head roll/tilt is within bounds.
  FaceQualityReport evaluatePoseAndLandmarks(
    Face face, {
    double maxYaw = 20.0,
    double maxPitch = 18.0,
    double maxRoll = 15.0,
  }) {
    final yaw = (face.headEulerAngleY ?? 0.0).toDouble();
    final pitch = (face.headEulerAngleX ?? 0.0).toDouble();
    final roll = (face.headEulerAngleZ ?? 0.0).toDouble();

    final leftEye = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final rightEye = face.landmarks[FaceLandmarkType.rightEye]?.position;
    final nose = face.landmarks[FaceLandmarkType.noseBase]?.position;

    if (leftEye == null || rightEye == null || nose == null) {
      return FaceQualityReport(
        isAcceptable: false,
        rejectionReason: 'Keep your full face clearly visible',
        sharpness: 0,
        brightness: 0,
        contrast: 0,
        rollAngle: roll,
        yawAngle: yaw,
        pitchAngle: pitch,
        qualityScore: 0,
      );
    }

    if (roll.abs() > maxRoll) {
      return FaceQualityReport(
        isAcceptable: false,
        rejectionReason: 'Keep your head level (avoid tilting)',
        sharpness: 0,
        brightness: 0,
        contrast: 0,
        rollAngle: roll,
        yawAngle: yaw,
        pitchAngle: pitch,
        qualityScore: 0,
      );
    }

    if (yaw.abs() > maxYaw || pitch.abs() > maxPitch) {
      return FaceQualityReport(
        isAcceptable: false,
        rejectionReason: 'Look straight at the camera',
        sharpness: 0,
        brightness: 0,
        contrast: 0,
        rollAngle: roll,
        yawAngle: yaw,
        pitchAngle: pitch,
        qualityScore: 0,
      );
    }

    return FaceQualityReport(
      isAcceptable: true,
      sharpness: 0,
      brightness: 0,
      contrast: 0,
      rollAngle: roll,
      yawAngle: yaw,
      pitchAngle: pitch,
      qualityScore: 1,
    );
  }

  /// Embedding only (used by punch-in / quick verify).
  Future<List<double>> extractEmbedding(
    CameraImage cameraImage,
    Face face,
    InputImageRotation rotation,
    CameraLensDirection lensDirection,
  ) async {
    final sample = await extractSample(
      cameraImage,
      face,
      rotation,
      lensDirection,
      enforceQuality: false,
    );
    return sample.embedding;
  }

  /// Landmark-aligned embedding + quality metrics + anti-spoof score from one frame.
  Future<FaceSample> extractSample(
    CameraImage cameraImage,
    Face face,
    InputImageRotation rotation,
    CameraLensDirection lensDirection, {
    bool enforceQuality = true,
  }) async {
    final sw = Stopwatch()..start();
    final frame = _convertCameraImageRoi(
      cameraImage,
      face,
      rotation,
    );

    final aligned = _alignAndCropFace(frame.image, face, frame.offsetX, frame.offsetY);
    final quality = _assessImageQuality(aligned, face);

    if (enforceQuality && !quality.isAcceptable) {
      sw.stop();
      throw StateError(quality.rejectionReason ?? 'Low face image quality');
    }

    final embedding = _runMobileFaceNet(aligned);
    final spoofScore = _realScore(frame.image, face, frame.offsetX, frame.offsetY);
    final passiveScore = _passiveLiveScore(aligned);
    final combinedLive = spoofScore ?? passiveScore;

    sw.stop();
    if (kDebugMode) {
      debugPrint(
        'FACE_PIPE ms=${sw.elapsedMilliseconds} sharp=${quality.sharpness.toStringAsFixed(1)} '
        'luma=${quality.brightness.toStringAsFixed(1)} std=${quality.contrast.toStringAsFixed(1)} '
        'live=${combinedLive.toStringAsFixed(2)}',
      );
    }

    return FaceSample(
      embedding: embedding,
      liveScore: combinedLive,
      quality: quality,
      inferenceMs: sw.elapsedMilliseconds,
    );
  }

  /// Run MobileFaceNet directly on a pre-decoded RGB [img.Image] (used by testing/benchmarking).
  List<double> extractEmbeddingFromImage(img.Image uprightImage, Face face) {
    final aligned = _alignAndCropFace(uprightImage, face, 0, 0);
    return _runMobileFaceNet(aligned);
  }

  /// Extract full [FaceSample] (embedding + quality + passive liveness + inference ms)
  /// from an upright [img.Image] and detected [Face] for on-device QA & calibration.
  FaceSample extractSampleFromImage(img.Image uprightImage, Face face) {
    final sw = Stopwatch()..start();
    final aligned = _alignAndCropFace(uprightImage, face, 0, 0);
    final quality = _assessImageQuality(aligned, face);
    final embedding = _runMobileFaceNet(aligned);
    final spoofScore = _realScore(uprightImage, face, 0, 0);
    final passiveScore = _passiveLiveScore(aligned);
    sw.stop();
    return FaceSample(
      embedding: embedding,
      liveScore: spoofScore ?? passiveScore,
      quality: quality,
      inferenceMs: sw.elapsedMilliseconds,
    );
  }

  /// Runs MobileFaceNet inference on an already-aligned [_inputSize]x[_inputSize] RGB crop.
  List<double> _runMobileFaceNet(img.Image aligned) {
    final input = _imageToFloat32(aligned).reshape([1, _inputSize, _inputSize, 3]);
    final output = List.filled(_embeddingSize, 0.0).reshape([1, _embeddingSize]);
    _interpreter.run(input, output);
    final raw = List<double>.from(output[0]);
    return _l2Normalize(raw);
  }

  /// Similarity-transform alignment using eye landmarks mapped to canonical 112x112 positions.
  /// Falls back to a centered square crop only if eye landmarks are missing.
  img.Image _alignAndCropFace(
    img.Image src,
    Face face,
    double offsetX,
    double offsetY,
  ) {
    final leftEyePos = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final rightEyePos = face.landmarks[FaceLandmarkType.rightEye]?.position;

    if (leftEyePos != null && rightEyePos != null) {
      // Convert ML Kit upright coordinates into local ROI coordinates.
      double lx = leftEyePos.x.toDouble() - offsetX;
      double ly = leftEyePos.y.toDouble() - offsetY;
      double rx = rightEyePos.x.toDouble() - offsetX;
      double ry = rightEyePos.y.toDouble() - offsetY;

      // Ensure left eye is to the left of right eye in image space.
      if (lx > rx) {
        final tx = lx;
        final ty = ly;
        lx = rx;
        ly = ry;
        rx = tx;
        ry = ty;
      }

      final dx = rx - lx;
      final dy = ry - ly;
      final eyeDist = sqrt(dx * dx + dy * dy);

      if (eyeDist >= 10.0) {
        const refDx = _refRightEyeX - _refLeftEyeX;
        const refDy = _refRightEyeY - _refLeftEyeY;
        final refDist = sqrt(refDx * refDx + refDy * refDy);

        // Scale from target (112x112) to source coordinates
        final scaleToSrc = eyeDist / refDist;
        final angle = atan2(dy, dx) - atan2(refDy, refDx);
        final cosA = cos(angle) * scaleToSrc;
        final sinA = sin(angle) * scaleToSrc;

        // Reference eye midpoint -> source eye midpoint
        const refMidX = (_refLeftEyeX + _refRightEyeX) * 0.5;
        const refMidY = (_refLeftEyeY + _refRightEyeY) * 0.5;
        final srcMidX = (lx + rx) * 0.5;
        final srcMidY = (ly + ry) * 0.5;

        final out = img.Image(width: _inputSize, height: _inputSize);
        final w = src.width;
        final h = src.height;

        for (int ty = 0; ty < _inputSize; ty++) {
          final dyRef = ty - refMidY;
          for (int tx = 0; tx < _inputSize; tx++) {
            final dxRef = tx - refMidX;
            final sx = srcMidX + cosA * dxRef - sinA * dyRef;
            final sy = srcMidY + sinA * dxRef + cosA * dyRef;

            final x0 = sx.floor().clamp(0, w - 1);
            final y0 = sy.floor().clamp(0, h - 1);
            final x1 = (x0 + 1).clamp(0, w - 1);
            final y1 = (y0 + 1).clamp(0, h - 1);
            final fx = (sx - x0).clamp(0.0, 1.0);
            final fy = (sy - y0).clamp(0.0, 1.0);

            final p00 = src.getPixel(x0, y0);
            final p10 = src.getPixel(x1, y0);
            final p01 = src.getPixel(x0, y1);
            final p11 = src.getPixel(x1, y1);

            final r = ((p00.r * (1 - fx) + p10.r * fx) * (1 - fy) +
                    (p01.r * (1 - fx) + p11.r * fx) * fy)
                .round()
                .clamp(0, 255);
            final g = ((p00.g * (1 - fx) + p10.g * fx) * (1 - fy) +
                    (p01.g * (1 - fx) + p11.g * fx) * fy)
                .round()
                .clamp(0, 255);
            final b = ((p00.b * (1 - fx) + p10.b * fx) * (1 - fy) +
                    (p01.b * (1 - fx) + p11.b * fx) * fy)
                .round()
                .clamp(0, 255);

            out.setPixelRgb(tx, ty, r, g, b);
          }
        }
        return out;
      }
    }

    // Fallback: canonical square crop centered on bounding box
    final box = face.boundingBox;
    final cx = (box.left + box.width / 2.0) - offsetX;
    final cy = (box.top + box.height / 2.0) - offsetY;
    final faceSize = max(box.width, box.height) * 1.25;
    final half = faceSize / 2.0;

    int left = (cx - half).round().clamp(0, max(0, src.width - 1));
    int top = (cy - half).round().clamp(0, max(0, src.height - 1));
    int size = faceSize.round();
    if (left + size > src.width) size = src.width - left;
    if (top + size > src.height) size = src.height - top;
    if (size <= 0) throw StateError('Invalid face crop region');

    final cropped = img.copyCrop(src, x: left, y: top, width: size, height: size);
    return img.copyResize(
      cropped,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );
  }

  /// Assesses sharpness (Laplacian variance), brightness, and contrast on the 112x112 crop.
  FaceQualityReport _assessImageQuality(img.Image crop, Face face) {
    final w = crop.width;
    final h = crop.height;
    final n = w * h;
    final luma = Float32List(n);

    double sum = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = crop.getPixel(x, y);
        final yVal = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        luma[y * w + x] = yVal;
        sum += yVal;
      }
    }

    final mean = sum / n;
    double varSum = 0;
    for (int i = 0; i < n; i++) {
      final d = luma[i] - mean;
      varSum += d * d;
    }
    final stdDev = sqrt(varSum / n);

    // 4-neighbor discrete Laplacian variance on interior pixels
    double lapSum = 0;
    double lapSqSum = 0;
    int lapCount = 0;
    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        final idx = y * w + x;
        final lap = luma[idx - 1] +
            luma[idx + 1] +
            luma[idx - w] +
            luma[idx + w] -
            4.0 * luma[idx];
        lapSum += lap;
        lapSqSum += lap * lap;
        lapCount++;
      }
    }
    final lapMean = lapCount > 0 ? lapSum / lapCount : 0.0;
    final sharpness =
        lapCount > 0 ? (lapSqSum / lapCount) - (lapMean * lapMean) : 0.0;

    final yaw = (face.headEulerAngleY ?? 0.0).toDouble();
    final pitch = (face.headEulerAngleX ?? 0.0).toDouble();
    final roll = (face.headEulerAngleZ ?? 0.0).toDouble();

    String? rejection;
    if (mean < minBrightness) {
      rejection = 'Lighting too dark — move to brighter light';
    } else if (mean > maxBrightness) {
      rejection = 'Too bright / overexposed — avoid harsh backlight';
    } else if (stdDev < minContrast) {
      rejection = 'Low contrast — face lighting is too flat';
    } else if (sharpness < minSharpness) {
      rejection = 'Image is blurry — hold phone steady';
    }

    final sharpNorm = (sharpness / 80.0).clamp(0.0, 1.0);
    final contrastNorm = (stdDev / 55.0).clamp(0.0, 1.0);
    final posePenalty = ((yaw.abs() + pitch.abs() + roll.abs()) / 60.0).clamp(0.0, 0.5);
    final score = ((0.5 * sharpNorm + 0.5 * contrastNorm) - posePenalty).clamp(0.0, 1.0);

    return FaceQualityReport(
      isAcceptable: rejection == null,
      rejectionReason: rejection,
      sharpness: sharpness,
      brightness: mean,
      contrast: stdDev,
      rollAngle: roll,
      yawAngle: yaw,
      pitchAngle: pitch,
      qualityScore: score,
    );
  }

  /// Passive texture + highlight-clipping heuristic (0..1) used when MiniFASNet isn't bundled.
  /// Screens & glossy printouts tend to exhibit excessive saturated glare or flat/moiré chroma.
  double _passiveLiveScore(img.Image crop) {
    final w = crop.width;
    final h = crop.height;
    int saturated = 0;
    double chromaSum = 0;
    final total = w * h;

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = crop.getPixel(x, y);
        if (p.r >= 252 && p.g >= 252 && p.b >= 252) saturated++;
        final maxC = max(p.r, max(p.g, p.b));
        final minC = min(p.r, min(p.g, p.b));
        chromaSum += (maxC - minC);
      }
    }

    final glareRatio = saturated / total;
    final meanChroma = chromaSum / total;

    double score = 0.85;
    if (glareRatio > 0.12) score -= 0.45; // strong screen reflection / glare
    if (meanChroma < 8.0) score -= 0.25; // desaturated / grayscale printout
    return score.clamp(0.0, 1.0);
  }

  /// Quick liveness check from ML Kit's eye-open probability.
  bool isLikelyLive(Face face) {
    final leftOpen = face.leftEyeOpenProbability ?? 1.0;
    final rightOpen = face.rightEyeOpenProbability ?? 1.0;
    return leftOpen > 0.15 && rightOpen > 0.15;
  }

  // ───────────────────────── anti-spoof ─────────────────────────

  /// Returns P(real face) from MiniFASNet if bundled, else null.
  double? _realScore(
    img.Image frame,
    Face face,
    double offsetX,
    double offsetY,
  ) {
    final interp = _spoofInterpreter;
    if (interp == null) return null;

    try {
      final box = face.boundingBox;
      var side = max(box.width, box.height) * _spoofCropScale;
      side = min(side, min(frame.width, frame.height).toDouble());

      final cx = box.center.dx - offsetX;
      final cy = box.center.dy - offsetY;
      final left = (cx - side / 2).clamp(0.0, frame.width - side).round();
      final top = (cy - side / 2).clamp(0.0, frame.height - side).round();
      final s = side.round();
      if (s <= 0) return null;

      final crop = img.copyCrop(frame, x: left, y: top, width: s, height: s);
      final resized = img.copyResize(crop, width: _spoofSize, height: _spoofSize);

      final bytes = resized.getBytes(order: img.ChannelOrder.bgr);
      final hw = _spoofSize * _spoofSize;
      final shape = interp.getInputTensor(0).shape;
      final nchw = shape.length == 4 && shape[1] == 3;

      final buf = Float32List(hw * 3);
      if (nchw) {
        for (int c = 0; c < 3; c++) {
          for (int i = 0; i < hw; i++) {
            buf[c * hw + i] = bytes[i * 3 + c].toDouble();
          }
        }
      } else {
        for (int i = 0; i < buf.length; i++) {
          buf[i] = bytes[i].toDouble();
        }
      }
      final input = nchw
          ? buf.reshape([1, 3, _spoofSize, _spoofSize])
          : buf.reshape([1, _spoofSize, _spoofSize, 3]);

      final n = interp.getOutputTensor(0).shape.last;
      final out = List.filled(n, 0.0).reshape([1, n]);
      interp.run(input, out);

      final raw = List<double>.from(out[0]);
      final sum = raw.fold<double>(0, (a, b) => a + b);
      final isProb =
          raw.every((v) => v >= 0 && v <= 1) && (sum - 1).abs() < 0.01;
      final probs = isProb ? raw : _softmax(raw);
      return probs[_spoofRealIndex.clamp(0, n - 1)];
    } catch (_) {
      return null;
    }
  }

  List<double> _softmax(List<double> v) {
    final m = v.reduce(max);
    final exps = v.map((x) => exp(x - m)).toList();
    final sum = exps.reduce((a, b) => a + b);
    return exps.map((x) => x / sum).toList();
  }

  // ─────────────────────── fast ROI conversion ──────────────────────

  /// Converts ONLY the padded face ROI (plus rotation) instead of the entire camera frame.
  ({img.Image image, double offsetX, double offsetY}) _convertCameraImageRoi(
    CameraImage image,
    Face face,
    InputImageRotation rotation,
  ) {
    final deg = _rotationToDegrees(rotation);
    final isRot90 = deg == 90 || deg == 270;
    final uprightW = isRot90 ? image.height : image.width;
    final uprightH = isRot90 ? image.width : image.height;

    final box = face.boundingBox;
    final pad = max(box.width, box.height) * 0.55;
    final rx0 = (box.left - pad).floor().clamp(0, uprightW - 1);
    final ry0 = (box.top - pad).floor().clamp(0, uprightH - 1);
    final rx1 = (box.right + pad).ceil().clamp(rx0 + 1, uprightW);
    final ry1 = (box.bottom + pad).ceil().clamp(ry0 + 1, uprightH);
    final roiW = rx1 - rx0;
    final roiH = ry1 - ry0;

    final out = img.Image(width: roiW, height: roiH);
    final srcW = image.width;
    final srcH = image.height;

    if (image.format.group == ImageFormatGroup.bgra8888) {
      final bytes = image.planes[0].bytes;
      final stride = image.planes[0].bytesPerRow;
      for (int y = 0; y < roiH; y++) {
        final uy = ry0 + y;
        for (int x = 0; x < roiW; x++) {
          final ux = rx0 + x;
          final (sx, sy) = _unrotate(ux, uy, srcW, srcH, deg);
          final idx = sy * stride + sx * 4;
          out.setPixelRgb(x, y, bytes[idx + 2], bytes[idx + 1], bytes[idx]);
        }
      }
    } else if (image.format.group == ImageFormatGroup.nv21) {
      final bytes = image.planes[0].bytes;
      final yRowStride = image.planes[0].bytesPerRow;
      final frameSize = yRowStride * srcH;
      for (int y = 0; y < roiH; y++) {
        final uy = ry0 + y;
        for (int x = 0; x < roiW; x++) {
          final ux = rx0 + x;
          final (sx, sy) = _unrotate(ux, uy, srcW, srcH, deg);
          final yIdx = sy * yRowStride + sx;
          final uvIdx = frameSize + (sy >> 1) * yRowStride + (sx & ~1);
          if (yIdx >= bytes.length || uvIdx + 1 >= bytes.length) continue;
          final yVal = bytes[yIdx];
          final vVal = bytes[uvIdx] - 128;
          final uVal = bytes[uvIdx + 1] - 128;
          final r = (yVal + 1.402 * vVal).round().clamp(0, 255);
          final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).round().clamp(0, 255);
          final b = (yVal + 1.772 * uVal).round().clamp(0, 255);
          out.setPixelRgb(x, y, r, g, b);
        }
      }
    } else {
      final planeY = image.planes[0];
      final planeU = image.planes[1];
      final planeV = image.planes[2];
      final yStride = planeY.bytesPerRow;
      final uvStride = planeU.bytesPerRow;
      final uvPixelStride = planeU.bytesPerPixel ?? 1;
      for (int y = 0; y < roiH; y++) {
        final uy = ry0 + y;
        for (int x = 0; x < roiW; x++) {
          final ux = rx0 + x;
          final (sx, sy) = _unrotate(ux, uy, srcW, srcH, deg);
          final yIdx = sy * yStride + sx;
          final uvIdx = uvPixelStride * (sx >> 1) + uvStride * (sy >> 1);
          final yVal = planeY.bytes[yIdx];
          final uVal = planeU.bytes[uvIdx] - 128;
          final vVal = planeV.bytes[uvIdx] - 128;
          final r = (yVal + 1.402 * vVal).round().clamp(0, 255);
          final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).round().clamp(0, 255);
          final b = (yVal + 1.772 * uVal).round().clamp(0, 255);
          out.setPixelRgb(x, y, r, g, b);
        }
      }
    }

    return (image: out, offsetX: rx0.toDouble(), offsetY: ry0.toDouble());
  }

  /// Maps upright coordinates (ux, uy) back to raw sensor coordinates (sx, sy).
  (int, int) _unrotate(int ux, int uy, int srcW, int srcH, int deg) {
    switch (deg) {
      case 90:
        return (uy.clamp(0, srcW - 1), (srcH - 1 - ux).clamp(0, srcH - 1));
      case 180:
        return ((srcW - 1 - ux).clamp(0, srcW - 1), (srcH - 1 - uy).clamp(0, srcH - 1));
      case 270:
        return ((srcW - 1 - uy).clamp(0, srcW - 1), ux.clamp(0, srcH - 1));
      default:
        return (ux.clamp(0, srcW - 1), uy.clamp(0, srcH - 1));
    }
  }

  int _rotationToDegrees(InputImageRotation r) {
    switch (r) {
      case InputImageRotation.rotation90deg:
        return 90;
      case InputImageRotation.rotation180deg:
        return 180;
      case InputImageRotation.rotation270deg:
        return 270;
      case InputImageRotation.rotation0deg:
        return 0;
    }
  }

  Float32List _imageToFloat32(img.Image image) {
    final bytes = image.getBytes(order: img.ChannelOrder.rgb);
    final buffer = Float32List(image.width * image.height * 3);
    int i = 0;
    for (final b in bytes) {
      buffer[i++] = (b - 127.5) / 127.5;
    }
    return buffer;
  }

  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0.0;
    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = sqrt(normA) * sqrt(normB);
    if (denom == 0) return 0.0;
    return dot / denom;
  }

  List<double> _l2Normalize(List<double> v) {
    double sum = 0;
    for (final x in v) {
      sum += x * x;
    }
    final n = sqrt(sum);
    if (n == 0) return v;
    return v.map((x) => x / n).toList();
  }

  void dispose() {
    _detector.close();
  }
}
