import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';

class CameraManager {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;

  final StreamController<CameraImage> _frameController =
  StreamController<CameraImage>.broadcast();

  Stream<CameraImage> get frameStream => _frameController.stream;
  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;

  Future<void> initialize({
    CameraLensDirection preferredLens = CameraLensDirection.back,
    ResolutionPreset resolution = ResolutionPreset.medium,
  }) async {
    try {
      _cameras ??= await availableCameras();

      if (_cameras?.isEmpty ?? true) {
        throw Exception('No cameras found');
      }

      final camera = _cameras!.firstWhere(
            (c) => c.lensDirection == preferredLens,
        orElse: () => _cameras!.first,
      );

      _controller = CameraController(
        camera,
        resolution,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.yuv420
            : ImageFormatGroup.bgra8888,
        enableAudio: false,
      );

      await _controller!.initialize();
      _isInitialized = true;
    } catch (e) {
      _isInitialized = false;
      rethrow;
    }
  }

  Future<void> startStreaming() async {
    if (!_isInitialized) {
      throw StateError('Camera not initialized');
    }

    if (_controller!.value.isStreamingImages) {
      return;
    }

    await _controller!.startImageStream((image) {
      if (!_frameController.isClosed) {
        _frameController.add(image);
      }
    });
  }

  Future<void> stopStreaming() async {
    if (_controller?.value.isStreamingImages ?? false) {
      await _controller!.stopImageStream();
    }
  }

  Future<void> dispose() async {
    await stopStreaming();
    await _frameController.close();
    await _controller?.dispose();
    _controller = null;
    _isInitialized = false;
  }
}