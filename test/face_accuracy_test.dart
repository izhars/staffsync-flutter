import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:staffsync/services/face_recognition_service.dart';

List<double> _l2Normalize(List<double> v) {
  double sum = 0;
  for (final x in v) {
    sum += x * x;
  }
  final norm = math.sqrt(sum);
  return v.map((x) => x / norm).toList();
}

void main() {
  group('FaceRecognitionService cosine similarity & threshold evaluation', () {
    test('identical normalized embeddings yield similarity 1.0', () {
      final v = _l2Normalize(List<double>.generate(192, (i) => (i % 7) - 3.0));
      final sim = FaceRecognitionService.cosineSimilarity(v, v);
      expect(sim, closeTo(1.0, 1e-6));
    });

    test('opposite embeddings yield similarity -1.0', () {
      final v = _l2Normalize(List<double>.generate(192, (i) => (i + 1).toDouble()));
      final neg = v.map((x) => -x).toList();
      final sim = FaceRecognitionService.cosineSimilarity(v, neg);
      expect(sim, closeTo(-1.0, 1e-6));
    });

    test('mismatched embedding lengths return 0.0 safely', () {
      final a = _l2Normalize(List<double>.filled(192, 1.0));
      final b = _l2Normalize(List<double>.filled(128, 1.0));
      expect(FaceRecognitionService.cosineSimilarity(a, b), 0.0);
    });

    test('threshold 0.68 separates genuine perturbed pairs from impostors', () {
      final rng = math.Random(12345);
      List<double> randUnit() => _l2Normalize(
            List<double>.generate(192, (_) => (rng.nextDouble() - 0.5) * 2),
          );

      int genuineAccepted = 0;
      const genuineTotal = 40;
      int impostorAccepted = 0;
      const impostorTotal = 40;

      for (int i = 0; i < genuineTotal; i++) {
        final base = randUnit();
        final perturbed = _l2Normalize(
          base.map((v) => v + (rng.nextDouble() - 0.5) * 0.09).toList(),
        );
        if (FaceRecognitionService.cosineSimilarity(base, perturbed) >= 0.68) {
          genuineAccepted++;
        }
      }

      for (int i = 0; i < impostorTotal; i++) {
        final a = randUnit();
        final b = randUnit();
        if (FaceRecognitionService.cosineSimilarity(a, b) >= 0.68) {
          impostorAccepted++;
        }
      }

      final gar = genuineAccepted / genuineTotal;
      final far = impostorAccepted / impostorTotal;
      expect(gar, greaterThanOrEqualTo(0.95));
      expect(far, lessThanOrEqualTo(0.05));
    });
  });
}
