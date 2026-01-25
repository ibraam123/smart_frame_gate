class FrameMetrics {
  final double sharpness;
  final double exposure;
  final double motion;
  final double overallScore;
  final DateTime timestamp;
  final double acceptanceThreshold;

  FrameMetrics({
    required this.sharpness,
    required this.exposure,
    required this.motion,
    required this.overallScore,
    required this.timestamp,
    this.acceptanceThreshold = 70.0, // Default threshold
  });

  // Use overall score for acceptance
  bool get isAccepted {
    return overallScore >= acceptanceThreshold;
  }

  // Optional: Keep the individual metrics check as a separate getter
  bool get meetsIndividualThresholds {
    return sharpness >= 30 &&
        exposure >= 30 &&
        motion <= 30;
  }
}