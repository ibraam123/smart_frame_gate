class FrameMetrics {
  final double sharpness; // 0-100
  final double exposure;  // 0-100
  final double motion;    // 0-100 (lower is better)
  final double overallScore;
  final DateTime timestamp;

  FrameMetrics({
    required this.sharpness,
    required this.exposure,
    required this.motion,
    required this.overallScore,
    required this.timestamp,
  });

  bool get isAccepted {
    return sharpness >= 30 &&
        exposure >= 30 &&
        motion <= 30;
  }
}