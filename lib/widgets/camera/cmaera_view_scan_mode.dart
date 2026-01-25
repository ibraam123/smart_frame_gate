import 'package:flutter/material.dart';
import 'package:smart_frame_gate/widgets/camera/scan_area_widget.dart';
import 'package:smart_frame_gate/widgets/core/indicator/processing_message_widget.dart';

import '../../constants.dart';
import '../../services/camera_service.dart';
import 'package:camera/camera.dart';
import '../scan_mode/instructions_container.dart';
class CameraViewScanMode extends StatelessWidget {
  const CameraViewScanMode({
    super.key,
    required this.cameraService,
    required this.isProcessing,
    required this.captureAndProcess,
  });
  final CameraService cameraService;
  final bool isProcessing;
  final VoidCallback captureAndProcess;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      physics: const BouncingScrollPhysics(),
      children: [
        const SizedBox(height: 16),

        // Camera Preview with Scan Area
        Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.35,
            maxWidth: MediaQuery.of(context).size.width * 0.8,
            minHeight: 300,
            minWidth: 300,
          ),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
          child: Stack(
            children: [
              // Camera Preview
              cameraService.cameraManager.isInitialized
                  ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: cameraService
                        .cameraManager
                        .controller!
                        .value
                        .previewSize!
                        .width,
                    height: cameraService
                        .cameraManager
                        .controller!
                        .value
                        .previewSize!
                        .height,
                    child: CameraPreview(cameraService.cameraManager.controller!),
                  ),
                ),
              )
                  : Container(
                color: Colors.black,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),

              // Scan Area Overlay
              ScanAreaWidget(),
            ],
          ),
        ),
        const SizedBox(height: 20),
        InstractionsContainer(),
        const SizedBox(height: 24),

        // Scan Button Section
        Column(
          children: [
            if (isProcessing) ProcessingMessageWidget(),

            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isProcessing ? Colors.grey : AppConstants.primaryColor,
              ),
              child: IconButton(
                iconSize: 40,
                padding: const EdgeInsets.all(20),
                icon: Icon(
                  isProcessing ? Icons.hourglass_top : Icons.document_scanner,
                  color: Colors.white,
                  size: 36,
                ),
                onPressed: isProcessing ? null : captureAndProcess,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tap to Scan Document',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 14,
              ),
            ),
          ],
        ),

        const SizedBox(height: 40),
      ],
    );
  }
}
