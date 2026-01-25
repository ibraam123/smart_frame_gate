import 'package:flutter/material.dart';

import '../../services/camera_service.dart';
import 'package:camera/camera.dart';

class CustomCameraPreview extends StatelessWidget {
  const CustomCameraPreview({super.key , required this.cameraService, required this.height});
  final CameraService cameraService;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (!cameraService.cameraManager.isInitialized) {
      return Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 300,
        width: double.infinity,
        child: CameraPreview(cameraService.cameraManager.controller!),
      ),
    );
  }
}
