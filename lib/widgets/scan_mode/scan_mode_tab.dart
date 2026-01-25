import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:smart_frame_gate/widgets/scan_mode/scan_result_view.dart';

import '../../helpers/custom_snackbar.dart';
import '../../models/document_scan_options.dart';
import '../../services/camera_service.dart';
import '../../helpers/image_processing_isolate.dart';
import '../../services/scan_service.dart';
import 'package:image/image.dart' as img;

import '../camera/cmaera_view_scan_mode.dart';

class ScanModeTab extends StatefulWidget {
  final CameraService cameraService;
  final ScanService scanService;

  const ScanModeTab({
    super.key,
    required this.cameraService,
    required this.scanService,
  });

  @override
  State<ScanModeTab> createState() => ScanModeTabState();
}

class ScanModeTabState extends State<ScanModeTab>
    with AutomaticKeepAliveClientMixin {
  bool _isProcessing = false;
  bool _showResult = false;
  File? _originalImageFile;
  File? _processedImageFile;

  @override
  bool get wantKeepAlive => true;

  Future<void> _captureAndProcess() async {
    if (_isProcessing || !widget.cameraService.cameraManager.
        isInitialized) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _showResult = false;
      _originalImageFile = null;
      _processedImageFile = null;
    });

    try {
      // Properly stop camera stream and clear buffer
      if (widget.cameraService.isStreamActive) {
        await widget.cameraService.stopCaptureSession();
      }

      // Additional wait to ensure buffer is completely cleared
      await Future.delayed(const Duration(milliseconds: 800));

      // Verify camera is ready
      if (!widget.cameraService.
          cameraManager.controller!.value.isInitialized) {
        throw Exception('Camera not ready');
      }

      // Capture the image
      final image = await widget.cameraService.cameraManager
          .controller!.takePicture();

      if (mounted) {
        setState(() {
          _originalImageFile = File(image.path);
        });
      }

      // Process the image in background
      await _processCapturedImage(image.path);

      if (mounted) {
        setState(() => _showResult = true);
        CustomSnackbar.show(
          context,
          'Document processed successfully!',
          backgroundColor: Colors.green,
        );
      }
    } catch (e) {
      print('Capture/process error: $e');
      if (mounted) {
        CustomSnackbar.show(
          context,
          'Failed to process document. Please try again.',
          backgroundColor: Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _processCapturedImage(String imagePath) async {
    try {
      // Load and decode image in isolate
      final imageBytes = await File(imagePath).readAsBytes();
      final originalImage = await _decodeImageInIsolate(imageBytes);

      // Process with optimized settings
      final processed = await compute(processImageIsolate, {
        'image': originalImage,
        'options': const DocumentScanOptions(
          deskew: true,
          cropToContent: true,
          enhanceContrast: true,
          applyThreshold: false,
          removeNoise: false,
        ),
      });

      // Save processed image
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _processedImageFile = await widget.scanService.saveProcessedImage(
        processed,
        'scan_$timestamp',
      );
    } catch (e) {
      print('Image processing error: $e');
      rethrow;
    }
  }

  // Decode image in isolate for better performance
  static Future<img.Image?> _decodeImageInIsolate(List<int> bytes) async {
    return compute(
      (Uint8List data) => img.decodeImage(data),
      Uint8List.fromList(bytes),
    );
  }

  // Process image in isolate
  Future<void> _saveToGallery() async {
    if (_processedImageFile == null) return;

    // Save to gallery code
    if (mounted) {
      CustomSnackbar.show(
        context,
        'Image saved to gallery',
        backgroundColor: Colors.green,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _showResult
            ? ScanResultView(
                originalImageFile: _originalImageFile,
                processedImageFile: _processedImageFile,
                onScanAnother: () {
                  setState(() {
                    _showResult = false;
                    _originalImageFile = null;
                    _processedImageFile = null;
                  });
                },
                onSave: _saveToGallery,
              )
            : CameraViewScanMode(
                cameraService: widget.cameraService,
                isProcessing: _isProcessing,
                captureAndProcess: _captureAndProcess,
              ),
      ),
    );
  }

}














