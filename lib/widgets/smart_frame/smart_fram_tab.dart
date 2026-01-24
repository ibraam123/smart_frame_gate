import 'package:flutter/material.dart';
import 'package:smart_frame_gate/widgets/core/containers/status_container.dart';

import '../../models/frame_metrics.dart';
import '../../services/camera_service.dart';
import '../camera/camera_preview.dart';
import '../core/buttons/capture_button.dart';
import 'frame_counter.dart';
import 'metrics_container.dart';

class SmartFrameTab extends StatelessWidget {
  const SmartFrameTab({super.key , required this.cameraService, required this.isCapturing, required this.currentMetrics, required this.acceptedFramesCount, required this.startCapture, required this.stopCapture});
  final CameraService cameraService;
  final bool isCapturing;
  final FrameMetrics? currentMetrics;
  final int acceptedFramesCount;
  final VoidCallback startCapture;
  final VoidCallback stopCapture;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 16),

        // Camera Preview
        CustomCameraPreview(
          cameraService: cameraService,
          height: 300,
        ),

        const SizedBox(height: 16),
        CaptureButton(
          isCapturing: isCapturing,
          onPressed: isCapturing ? stopCapture : startCapture,
        ),
        const SizedBox(height: 16),
        if (currentMetrics != null)
          MetricsContainer(
            sharpness: currentMetrics!.sharpness,
            exposure: currentMetrics!.exposure,
            motion: currentMetrics!.motion,
            fps: currentMetrics!.overallScore,
          ),
        const SizedBox(height: 16),
        StatusContainer(
          isAccepted: currentMetrics?.isAccepted ?? false,
        ),
        const SizedBox(height: 16),
        FrameCounter(
          currentFrames: acceptedFramesCount,
          totalFrames: 10,
        ),
      ],
    );
  }
}

