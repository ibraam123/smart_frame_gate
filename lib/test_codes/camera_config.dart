
/*
import 'package:camera/camera.dart';

class CameraServiceConfig {
  final int maxBestFrames;
  final Duration captureDuration;
  final int frameSampleCount;
  final double sharpnessWeight;
  final double exposureWeight;
  final double motionWeight;
  final ResolutionPreset resolutionPreset;
  final Duration frameProcessingDelay;

  const CameraServiceConfig({
    this.maxBestFrames = 10,
    this.captureDuration = const Duration(seconds: 15),
    this.frameSampleCount = 500,
    this.sharpnessWeight = 0.4,
    this.exposureWeight = 0.3,
    this.motionWeight = 0.3,
    this.resolutionPreset = ResolutionPreset.medium,
    this.frameProcessingDelay = const Duration(milliseconds: 100),
  });

  /// Validates configuration values
  void validate() {
    assert(maxBestFrames > 0, 'maxBestFrames must be positive');
    assert(captureDuration > Duration.zero, 'captureDuration must be positive');
    assert(frameSampleCount > 0, 'frameSampleCount must be positive');
    assert(
    (sharpnessWeight + exposureWeight + motionWeight - 1.0).abs() < 0.001,
    'Weights must sum to 1.0',
    );
  }
}*/