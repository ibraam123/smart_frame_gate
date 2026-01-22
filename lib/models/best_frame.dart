import 'frame_metrics.dart';
import 'package:camera/camera.dart';

class BestFrame {
  final FrameMetrics metrics;
  final CameraImage image;
  final DateTime timestamp;

  BestFrame({
    required this.metrics,
    required this.image,
    required this.timestamp,
  });
}