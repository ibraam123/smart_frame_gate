import 'dart:async';
import 'package:camera/camera.dart';
import 'package:smart_frame_gate/services/smart_frame_service/camera_manger.dart';
import 'package:smart_frame_gate/services/smart_frame_service/frame_selector.dart';
import 'package:smart_frame_gate/services/smart_frame_service/image_converter.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';
import 'smart_frame_service/frame_analyzer.dart';

class CameraService {
  final CameraManager cameraManager;
  final ImageConverter imageConverter;
  final FrameAnalyzer frameAnalyzer;
  final FrameSelector frameSelector;

  final Duration captureDuration;
  final double acceptanceThreshold;

  bool _isStreamActive = false;
  bool _isProcessing = false;
  bool _isBufferOverload = false;
  Timer? _captureTimer;

  // Add this public getter
  bool get isStreamActive => _isStreamActive;

  // Streams
  final _metricsController = StreamController<FrameMetrics>.broadcast();
  final _bestFramesController = StreamController<List<BestFrame>>.broadcast();
  final _acceptedFramesController = StreamController<List<BestFrame>>.broadcast();

  CameraService({
    required this.cameraManager,
    this.captureDuration = const Duration(seconds: 15),
    this.acceptanceThreshold = 70.0,
    ImageConverter? imageConverter,
    FrameAnalyzer? frameAnalyzer,
    FrameSelector? frameSelector,
  }) : imageConverter = imageConverter ?? ImageConverter(),
        frameAnalyzer = frameAnalyzer ?? FrameAnalyzer(),
        frameSelector = frameSelector ?? FrameSelector();

  // Getters
  Stream<FrameMetrics> get metricsStream => _metricsController.stream;
  Stream<List<BestFrame>> get bestFramesStream => _bestFramesController.stream;
  Stream<List<BestFrame>> get acceptedFramesStream => _acceptedFramesController.stream;
  List<BestFrame> get bestFrames => frameSelector.bestFrames;
  List<BestFrame> get acceptedFrames => frameSelector.acceptedFrames;

  Future<void> initialize() async {
    await cameraManager.initialize();
  }

  Future<void> startCaptureSession() async {
    if (!cameraManager.isInitialized) {
      await initialize();
    }

    if (_isStreamActive) {
      return;
    }

    _resetState();
    _isStreamActive = true;

    _captureTimer = Timer(captureDuration, () {
      _safeStopCaptureSession();
    });

    cameraManager.frameStream.listen(
      _processFrame,
      onError: (error) => _handleStreamError(error),
    );

    await cameraManager.startStreaming();
  }

  Future<void> _processFrame(CameraImage image) async {
    if (!_isStreamActive || _isProcessing || _isBufferOverload) {
      return;
    }

    _isProcessing = true;

    try {
      final converted = await imageConverter.convert(image);
      if (converted == null) return;

      final metrics = await frameAnalyzer.analyze(converted , acceptanceThreshold: acceptanceThreshold );

      if (!_metricsController.isClosed) {
        _metricsController.add(metrics);
      }

      final bestFrame = BestFrame(
        metrics: metrics,
        image: image,
        timestamp: DateTime.now(),
      );

      frameSelector.addFrame(bestFrame, metrics.isAccepted);

      _emitFrameUpdates();
    } catch (e) {
      print('Error processing frame: $e');
      _isBufferOverload = true;
      await _recoverFromBufferOverload();
    } finally {
      _isProcessing = false;
    }
  }

  void _emitFrameUpdates() {
    if (!_bestFramesController.isClosed) {
      _bestFramesController.add(bestFrames);
    }

    if (!_acceptedFramesController.isClosed) {
      _acceptedFramesController.add(acceptedFrames);
    }
  }

  Future<void> _recoverFromBufferOverload() async {
    await _safeStopCaptureSession();
    await Future.delayed(const Duration(seconds: 1));
    _isBufferOverload = false;
  }

  void _handleStreamError(dynamic error) {
    print('Camera stream error: $error');
    _safeStopCaptureSession();
  }

  Future<void> stopCaptureSession() async {
    await _safeStopCaptureSession();
  }

  Future<void> _safeStopCaptureSession() async {
    if (!_isStreamActive) return;

    _isStreamActive = false;
    _captureTimer?.cancel();
    _captureTimer = null;

    await cameraManager.stopStreaming();

    _emitFrameUpdates();
    await _saveFramesIfNeeded();
  }

  Future<void> _saveFramesIfNeeded() async {
    if (acceptedFrames.isNotEmpty) {
      print('Captured ${acceptedFrames.length} accepted frames');
    }
  }

  void _resetState() {
    frameSelector.clear();
    frameAnalyzer.dispose();
    _isBufferOverload = false;
    _isProcessing = false;
  }

  Future<void> dispose() async {
    await _safeStopCaptureSession();

    await _metricsController.close();
    await _bestFramesController.close();
    await _acceptedFramesController.close();

    await cameraManager.dispose();
    frameAnalyzer.dispose();
  }
}