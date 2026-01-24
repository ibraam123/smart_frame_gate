
/*
import 'test_codes/camera_config.dart';
import 'package:image/image.dart' as img;
import 'dart:math' as math;

import 'camera_errors.dart';
import 'models/frame_metrics.dart';
class FrameAnalyzer {
  final CameraServiceConfig config;
  img.Image? _previousImage;
  final math.Random _random = math.Random();

  FrameAnalyzer({required this.config});

  Future<FrameMetrics> analyze(img.Image image) async {
    try {
      final sharpness = _calculateSharpness(image);
      final exposure = _calculateExposure(image);
      final motion = _calculateMotion(image);

      final overallScore = _calculateOverallScore(
        sharpness: sharpness,
        exposure: exposure,
        motion: motion,
      );

      return FrameMetrics(
        sharpness: sharpness,
        exposure: exposure,
        motion: motion,
        overallScore: overallScore,
        timestamp: DateTime.now(),
      );
    } catch (e, stackTrace) {
      throw ImageProcessingError(
        'Frame analysis failed: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }

  double _calculateSharpness(img.Image image) {
    const int sampleCount = 500;
    final width = image.width;
    final height = image.height;

    if (width <= 2 || height <= 2) return 0.0;

    final gray = img.grayscale(image);
    double totalGradient = 0.0;

    for (int i = 0; i < sampleCount; i++) {
      final x = _random.nextInt(width - 2) + 1;
      final y = _random.nextInt(height - 2) + 1;

      final center = gray.getPixel(x, y).r.toDouble();
      final right = gray.getPixel(x + 1, y).r.toDouble();
      final down = gray.getPixel(x, y + 1).r.toDouble();

      final horizontalGradient = (center - right).abs();
      final verticalGradient = (center - down).abs();

      totalGradient += (horizontalGradient + verticalGradient) / 2.0;
    }

    final avgGradient = totalGradient / sampleCount;
    final normalized = (avgGradient / 10.0 * 100.0).clamp(0.0, 100.0);
    return normalized;
  }

  double _calculateExposure(img.Image image) {
    const int sampleCount = 500;
    final bytes = image.getBytes();
    final pixelCount = bytes.length ~/ 4;

    if (pixelCount == 0) return 0.0;

    double totalLuminance = 0.0;

    for (int i = 0; i < sampleCount; i++) {
      final index = _random.nextInt(pixelCount) * 4;
      final r = bytes[index];
      final g = bytes[index + 1];
      final b = bytes[index + 2];
      totalLuminance += (0.299 * r + 0.587 * g + 0.114 * b);
    }

    final avgLuminance = totalLuminance / sampleCount;
    final deviation = (avgLuminance - 128.0).abs();
    final score = 100.0 - (deviation / 128.0 * 100.0);

    return score.clamp(0.0, 100.0);
  }

  double _calculateMotion(img.Image image) {
    if (_previousImage == null) {
      _previousImage = img.Image.from(image); // Copy, don't reference
      return 0.0;
    }

    const int sampleCount = 200;
    final bytes1 = image.getBytes();
    final bytes2 = _previousImage!.getBytes();
    final pixelCount = math.min(bytes1.length, bytes2.length) ~/ 4;

    if (pixelCount == 0) return 0.0;

    double totalDiff = 0.0;

    for (int i = 0; i < sampleCount; i++) {
      final index = _random.nextInt(pixelCount) * 4;
      final diff = ((bytes1[index] - bytes2[index]).abs() +
          (bytes1[index + 1] - bytes2[index + 1]).abs() +
          (bytes1[index + 2] - bytes2[index + 2]).abs()) / 3.0;
      totalDiff += diff;
    }

    // Update previous image with a copy
    _previousImage = img.Image.from(image);

    final avgDiff = totalDiff / sampleCount;
    final motionScore = (avgDiff / 2.55).clamp(0.0, 100.0);
    return motionScore;
  }

  double _calculateOverallScore({
    required double sharpness,
    required double exposure,
    required double motion,
  }) {
    return (sharpness * config.sharpnessWeight) +
        (exposure * config.exposureWeight) +
        ((100 - motion) * config.motionWeight);
  }

  void dispose() {
    _previousImage = null;
  }
}*/