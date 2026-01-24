/*

import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import '../camera_config.dart';
import '../camera_errors.dart';
import '../camera_state.dart';
import '../frame_analyzer.dart';
import '../frame_selector.dart';
import '../image_coonverter.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';

class CameraService {
  final CameraServiceConfig config;
  final ImageConverter imageConverter;
  final FrameAnalyzer frameAnalyzer;
  final FrameSelector frameSelector;

  CameraController? _controller;
  List<CameraDescription>? _cameras;
  CameraServiceState _state = CameraServiceState.uninitialized;

  // Streams
  final _metricsController = StreamController<FrameMetrics>.broadcast();
  final _bestFramesController = StreamController<List<BestFrame>>.broadcast();
  final _acceptedFramesController = StreamController<List<BestFrame>>.broadcast();
  final _stateController = StreamController<CameraServiceStateChange>.broadcast();

  // State management
  Timer? _captureTimer;
  bool _isBufferOverload = false;
  late var _processingLock = Completer<void>()..complete();

  CameraService({
    CameraServiceConfig? config,
    ImageConverter? imageConverter,
    FrameAnalyzer? frameAnalyzer,
  })  : config = config ?? const CameraServiceConfig(),
        imageConverter = imageConverter ?? PlatformImageConverter(),
        frameAnalyzer = frameAnalyzer ?? FrameAnalyzer(config: config ?? const CameraServiceConfig()),
        frameSelector = FrameSelector(
          maxFrames: config?.maxBestFrames ?? 10,
        ) {
    this.config.validate();
  }

  // Getters
  Stream<FrameMetrics> get metricsStream => _metricsController.stream;
  Stream<List<BestFrame>> get bestFramesStream => _bestFramesController.stream;
  Stream<List<BestFrame>> get acceptedFramesStream => _acceptedFramesController.stream;
  Stream<CameraServiceStateChange> get stateStream => _stateController.stream;

  List<BestFrame> get bestFrames => frameSelector.bestFrames;
  List<BestFrame> get acceptedFrames => frameSelector.acceptedFrames;
  bool get isInitialized => _state == CameraServiceState.ready;
  CameraServiceState get state => _state;
  CameraController? get controller => _controller;

  /// Initialize camera with specified lens direction
  Future<void> initialize({
    CameraLensDirection preferredLens = CameraLensDirection.back,
  }) async {
    await _transitionState(CameraServiceState.initializing);

    try {
      _cameras ??= await availableCameras();

      if (_cameras?.isEmpty ?? true) {
        throw CameraInitializationError('No cameras found');
      }

      final camera = _cameras!.firstWhere(
            (c) => c.lensDirection == preferredLens,
        orElse: () => _cameras!.first,
      );

      _controller = CameraController(
        camera,
        config.resolutionPreset,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.yuv420
            : ImageFormatGroup.bgra8888,
        enableAudio: false,
      );

      await _controller!.initialize();
      await _transitionState(CameraServiceState.ready);
    } catch (e, stackTrace) {
      await _transitionState(
        CameraServiceState.error,
        reason: 'Initialization failed: ${e.toString()}',
      );

      if (e is CameraServiceError) rethrow;

      throw CameraInitializationError(
        'Failed to initialize camera: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }

  /// Start capturing frames for analysis
  Future<void> startCaptureSession() async {
    if (_state == CameraServiceState.streaming) {
      return; // Already streaming
    }

    if (_state == CameraServiceState.disposed) {
      throw StateError('Camera service has been disposed');
    }

    // Ensure initialized
    if (_state != CameraServiceState.ready) {
      await initialize();
    }

    await _transitionState(CameraServiceState.streaming);

    try {
      // Reset state
      frameSelector.clear();
      frameAnalyzer.dispose();
      _isBufferOverload = false;

      // Set up auto-stop timer
      _captureTimer?.cancel();
      _captureTimer = Timer(config.captureDuration, () {
        _safeStopCaptureSession();
      });

      // Start image stream
      await _startImageStream();

    } catch (e) {
      await _transitionState(
        CameraServiceState.error,
        reason: 'Failed to start capture: ${e.toString()}',
      );

      await _safeStopCaptureSession();
      rethrow;
    }
  }

  Future<void> _startImageStream() async {
    // Ensure controller is not already streaming
    if (_controller?.value.isStreamingImages ?? false) {
      await _controller!.stopImageStream();
      await Future.delayed(config.frameProcessingDelay);
    }

    await _controller!.startImageStream(_onImageFrame);
  }

  Future<void> _onImageFrame(CameraImage image) async {
    // Skip if not streaming or buffer overloaded
    if (_state != CameraServiceState.streaming || _isBufferOverload) {
      return;
    }

    try {
      // Use lock to prevent concurrent processing
      await _processingLock.future;
      final newLock = Completer<void>();
      _processingLock = newLock;

      await _transitionState(CameraServiceState.processing);

      // Convert and analyze frame
      final convertedImage = await imageConverter.convert(image);
      if (convertedImage == null) return;

      final metrics = await frameAnalyzer.analyze(convertedImage);

      // Add to selector
      final isAccepted = metrics.isAccepted;
      final bestFrame = BestFrame(
        metrics: metrics,
        image: image,
        timestamp: DateTime.now(),
      );

      frameSelector.addFrame(bestFrame, isAccepted);

      // Emit metrics
      if (!_metricsController.isClosed) {
        _metricsController.add(metrics);
      }

      // Emit frame updates
      _emitFrameUpdates();

      await _transitionState(CameraServiceState.streaming);
      newLock.complete();

    } on BufferOverloadError {
      _isBufferOverload = true;
      await _recoverFromBufferOverload();
    } catch (e) {
      print('Error processing frame: $e');
      // Release lock to allow further processing
      if (!_processingLock.isCompleted) {
        _processingLock.complete();
      }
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
    print('Recovering from buffer overload...');

    await _safeStopCaptureSession();
    await Future.delayed(const Duration(seconds: 1));

    _isBufferOverload = false;

    // Optionally restart session
    if (_state == CameraServiceState.ready) {
      await startCaptureSession();
    }
  }

  /// Stop capture session and save frames
  Future<void> stopCaptureSession() async {
    await _safeStopCaptureSession();
  }

  Future<void> _safeStopCaptureSession() async {
    if (_state != CameraServiceState.streaming &&
        _state != CameraServiceState.processing) {
      return;
    }

    await _transitionState(CameraServiceState.stopping);

    _captureTimer?.cancel();
    _captureTimer = null;

    try {
      // Stop image stream if active
      if (_controller?.value.isStreamingImages ?? false) {
        await _controller!.stopImageStream();
        await Future.delayed(config.frameProcessingDelay);
      }
    } catch (e) {
      print('Error stopping image stream: $e');
    }

    // Release any processing lock
    if (!_processingLock.isCompleted) {
      _processingLock.complete();
    }

    _emitFrameUpdates();
    await _transitionState(CameraServiceState.ready);
  }

  Future<void> _transitionState(
      CameraServiceState newState, {
        String? reason,
      }) async {
    if (_state == newState) return;

    final previousState = _state;
    _state = newState;

    if (!_stateController.isClosed) {
      _stateController.add(CameraServiceStateChange(
        previousState: previousState,
        currentState: newState,
        reason: reason,
      ));
    }

    print('Camera state: $previousState -> $newState ${reason ?? ''}');
  }

  /// Clean up all resources
  Future<void> dispose() async {
    if (_state == CameraServiceState.disposed) return;

    await _transitionState(CameraServiceState.disposed);

    // Stop everything first
    await _safeStopCaptureSession();

    // Close streams
    await _metricsController.close();
    await _bestFramesController.close();
    await _acceptedFramesController.close();
    await _stateController.close();

    // Dispose dependencies
    frameAnalyzer.dispose();
    await _controller?.dispose();
    _controller = null;

    print('Camera service disposed');
  }
}
*/

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription>? _cameras;


  bool _isBufferOverload = false;


  // Frame analysis
  img.Image? _previousImage;
  final List<BestFrame> _bestFrames = [];
  final List<BestFrame> _acceptedFrames = [];

  // Streams
  final _metricsController = StreamController<FrameMetrics>.broadcast();
  final _bestFramesController = StreamController<List<BestFrame>>.broadcast();
  final _acceptedFramesController = StreamController<List<BestFrame>>.broadcast();

  // Constants
  static const int _maxBestFrames = 10;
  static const Duration _captureDuration = Duration(seconds: 15);

  // State management
  Timer? _captureTimer;
  bool _isProcessing = false;
  bool _isStreamActive = false;
  bool _isInitialized = false;

  // Getters
  Stream<FrameMetrics> get metricsStream => _metricsController.stream;
  Stream<List<BestFrame>> get bestFramesStream => _bestFramesController.stream;
  Stream<List<BestFrame>> get acceptedFramesStream => _acceptedFramesController.stream;
  List<BestFrame> get bestFrames => List.unmodifiable(_bestFrames);
  List<BestFrame> get acceptedFrames => List.unmodifiable(_acceptedFrames);
  bool get isInitialized => _isInitialized;
  CameraController? get controller => _controller;
  bool get isStreamActive => _isStreamActive;



  Future<void> _onImageFrame(CameraImage image) async {
    // Skip if not active or already processing
    if (!_isStreamActive || _isProcessing || _isBufferOverload) {
      return;
    }

    _isProcessing = true;

    try {
      final metrics = await _analyzeFrame(image);
      if (metrics != null) {
        // Add to stream if we have listeners and stream is open
        if (!_metricsController.isClosed && _isStreamActive) {
          _metricsController.add(metrics);
        }

        if (_isStreamActive) {
          _updateBestFrames(metrics, image);

          // Check if frame is accepted and add to accepted frames
          if (metrics.isAccepted) {
            _updateAcceptedFrames(metrics, image);
          }
        }
      }
    } catch (e) {
      print('Error processing frame: $e');
      // Set buffer overload flag
      _isBufferOverload = true;
      // Try to recover
      await _recoverFromBufferOverload();
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _recoverFromBufferOverload() async {
    print('Recovering from buffer overload...');
    await _safeStopCaptureSession();
    await Future.delayed(const Duration(seconds: 1));
    _isBufferOverload = false;
  }

// Also update the convertImage method to be more efficient:
  Future<img.Image?> _convertImage(CameraImage image) async {
    try {
      if (!_isStreamActive) return null;

      // Add rate limiting - don't process every frame
      if (DateTime.now().millisecondsSinceEpoch % 2 != 0) {
        return null;
      }

      if (Platform.isAndroid && image.format.group == ImageFormatGroup.yuv420) {
        return _convertYUV420(image);
      } else if (Platform.isIOS && image.format.group == ImageFormatGroup.bgra8888) {
        return _convertBGRA8888(image);
      }
      return null;
    } catch (e) {
      print('Error converting image: $e');
      return null;
    }
  }

  /// Initialize camera with back camera by default
  Future<void> initialize() async {
    try {

      _cameras ??= await availableCameras();

      if (_cameras?.isEmpty ?? true) {
        throw Exception('No cameras found');
      }

      final backCamera = _cameras!.firstWhere(
            (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.medium, // Reduced resolution for better performance
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.yuv420
            : ImageFormatGroup.bgra8888,
        enableAudio: false,
      );

      await _controller!.initialize();
      _isInitialized = true;

      print('Camera initialized successfully');
    } catch (e) {
      _isInitialized = false;
      print('Camera initialization error: $e');
      rethrow;
    }
  }

  /// Start capturing frames for analysis
  Future<void> startCaptureSession() async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_controller != null && _controller!.value.isStreamingImages) {
      print('Already streaming images');
      return;
    }

    if (_isStreamActive) {
      print('Stream is already active');
      return;
    }

    // Reset state
    _bestFrames.clear();
    _acceptedFrames.clear();
    _previousImage = null;
    _isStreamActive = true;

    // Auto-stop after duration
    _captureTimer?.cancel();
    _captureTimer = Timer(_captureDuration, () async {
      await _safeStopCaptureSession();
    });

    try {

      await Future.delayed(const Duration(milliseconds: 100));

      // Clear any existing stream first
      if (_controller!.value.isStreamingImages) {
        await _controller!.stopImageStream();
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Start analyzing frames
      await _controller!.startImageStream(_onImageFrame);
      print('Image stream started');
    } catch (e) {
      _isStreamActive = false;
      print('Error starting image stream: $e');
      rethrow;
    }
  }


  /// Analyze frame and calculate quality metrics - Optimized version
  Future<FrameMetrics?> _analyzeFrame(CameraImage image) async {
    try {
      // Skip if not active
      if (!_isStreamActive) return null;

      final convertedImage = await _convertImage(image);
      if (convertedImage == null) return null;

      // Use a more efficient approach - sample instead of full analysis
      final sharpness = _calculateSharpnessSampled(convertedImage);
      final exposure = _calculateExposureSampled(convertedImage);
      final motion = _calculateMotionSampled(convertedImage);

      // Weighted score: sharpness 40%, exposure 30%, low motion 30%
      final overallScore =
          (sharpness * 0.4) + (exposure * 0.3) + ((100 - motion) * 0.3);

      return FrameMetrics(
        sharpness: sharpness,
        exposure: exposure,
        motion: motion,
        overallScore: overallScore,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      print('Error analyzing frame: $e');
      return null;
    }
  }

  /// Faster sharpness calculation using sampling
  double _calculateSharpnessSampled(img.Image image) {
    // Sample points instead of analyzing every pixel
    const int sampleCount = 500;
    final width = image.width;
    final height = image.height;

    if (width <= 2 || height <= 2) return 0.0;

    final gray = img.grayscale(image);
    double totalGradient = 0.0;
    final random = math.Random();

    for (int i = 0; i < sampleCount; i++) {
      final x = random.nextInt(width - 2) + 1;
      final y = random.nextInt(height - 2) + 1;

      final center = gray.getPixel(x, y).r.toDouble();
      final right = gray.getPixel(x + 1, y).r.toDouble();
      final down = gray.getPixel(x, y + 1).r.toDouble();

      final horizontalGradient = (center - right).abs();
      final verticalGradient = (center - down).abs();

      totalGradient += (horizontalGradient + verticalGradient) / 2.0;
    }

    final avgGradient = totalGradient / sampleCount;
    // Normalize gradient to 0-100 scale
    final normalized = (avgGradient / 10.0 * 100.0).clamp(0.0, 100.0);
    return normalized;
  }

  /// Faster exposure calculation using sampling
  double _calculateExposureSampled(img.Image image) {
    const int sampleCount = 500;
    final bytes = image.getBytes();
    final pixelCount = bytes.length ~/ 4;

    if (pixelCount == 0) return 0.0;

    final random = math.Random();
    double totalLuminance = 0.0;

    for (int i = 0; i < sampleCount; i++) {
      final index = random.nextInt(pixelCount) * 4;
      final r = bytes[index];
      final g = bytes[index + 1];
      final b = bytes[index + 2];
      totalLuminance += (0.299 * r + 0.587 * g + 0.114 * b);
    }

    final avgLuminance = totalLuminance / sampleCount;

    // Ideal range is 128 ± 50
    final deviation = (avgLuminance - 128.0).abs();
    final score = 100.0 - (deviation / 128.0 * 100.0);

    return score.clamp(0.0, 100.0);
  }

  /// Faster motion calculation using sampling
  double _calculateMotionSampled(img.Image image) {
    if (_previousImage == null) {
      _previousImage = image; // Don't copy, just reference for sampling
      return 0.0;
    }

    const int sampleCount = 200;
    final bytes1 = image.getBytes();
    final bytes2 = _previousImage!.getBytes();
    final pixelCount = math.min(bytes1.length, bytes2.length) ~/ 4;

    if (pixelCount == 0) return 0.0;

    final random = math.Random();
    double totalDiff = 0.0;

    for (int i = 0; i < sampleCount; i++) {
      final index = random.nextInt(pixelCount) * 4;
      final diff = ((bytes1[index] - bytes2[index]).abs() +
          (bytes1[index + 1] - bytes2[index + 1]).abs() +
          (bytes1[index + 2] - bytes2[index + 2]).abs()) / 3.0;
      totalDiff += diff;
    }

    _previousImage = image;

    final avgDiff = totalDiff / sampleCount;
    final motionScore = (avgDiff / 2.55).clamp(0.0, 100.0);
    return motionScore;
  }

  /// Update best frames list with new frame
  void _updateBestFrames(FrameMetrics metrics, CameraImage image) {
    final bestFrame = BestFrame(
      metrics: metrics,
      image: image,
      timestamp: DateTime.now(),
    );

    if (_bestFrames.length < _maxBestFrames) {
      _bestFrames.add(bestFrame);
    } else {
      final worstIndex = _findWorstFrameIndex();
      if (_bestFrames[worstIndex].metrics.overallScore < metrics.overallScore) {
        _bestFrames[worstIndex] = bestFrame;
      }
    }

    _bestFrames.sort((a, b) =>
        b.metrics.overallScore.compareTo(a.metrics.overallScore));

    if (!_bestFramesController.isClosed) {
      _bestFramesController.add(List.unmodifiable(_bestFrames));
    }
  }

  /// Update accepted frames list with new accepted frame
  void _updateAcceptedFrames(FrameMetrics metrics, CameraImage image) {
    final acceptedFrame = BestFrame(
      metrics: metrics,
      image: image,
      timestamp: DateTime.now(),
    );

    if (_acceptedFrames.length < _maxBestFrames) {
      _acceptedFrames.add(acceptedFrame);
    } else {
      // Replace the worst accepted frame if current is better
      final worstIndex = _findWorstAcceptedFrameIndex();
      if (_acceptedFrames[worstIndex].metrics.overallScore < metrics.overallScore) {
        _acceptedFrames[worstIndex] = acceptedFrame;
      }
    }

    _acceptedFrames.sort((a, b) =>
        b.metrics.overallScore.compareTo(a.metrics.overallScore));

    if (!_acceptedFramesController.isClosed) {
      _acceptedFramesController.add(List.unmodifiable(_acceptedFrames));
    }
  }

  /// Find index of worst scoring frame
  int _findWorstFrameIndex() {
    if (_bestFrames.isEmpty) return 0;

    int worstIndex = 0;
    double worstScore = _bestFrames[0].metrics.overallScore;

    for (int i = 1; i < _bestFrames.length; i++) {
      if (_bestFrames[i].metrics.overallScore < worstScore) {
        worstScore = _bestFrames[i].metrics.overallScore;
        worstIndex = i;
      }
    }

    return worstIndex;
  }

  /// Find index of worst scoring accepted frame
  int _findWorstAcceptedFrameIndex() {
    if (_acceptedFrames.isEmpty) return 0;

    int worstIndex = 0;
    double worstScore = _acceptedFrames[0].metrics.overallScore;

    for (int i = 1; i < _acceptedFrames.length; i++) {
      if (_acceptedFrames[i].metrics.overallScore < worstScore) {
        worstScore = _acceptedFrames[i].metrics.overallScore;
        worstIndex = i;
      }
    }

    return worstIndex;
  }


  /// Convert YUV420 format to RGB
  img.Image _convertYUV420(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0].bytes;
    final uPlane = image.planes[1].bytes;
    final vPlane = image.planes[2].bytes;

    final converted = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yValue = yPlane[y * width + x];
        final uvIndex = (y ~/ 2) * (width ~/ 2) + (x ~/ 2);
        final uValue = uPlane[uvIndex];
        final vValue = vPlane[uvIndex];

        final r = (yValue + 1.402 * (vValue - 128)).clamp(0, 255).toInt();
        final g = (yValue - 0.344136 * (uValue - 128) -
            0.714136 * (vValue - 128)).clamp(0, 255).toInt();
        final b = (yValue + 1.772 * (uValue - 128)).clamp(0, 255).toInt();

        converted.setPixel(x, y, img.ColorRgb8(r, g, b));
      }
    }

    return converted;
  }

  /// Convert BGRA8888 format to RGB
  img.Image _convertBGRA8888(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final bytes = image.planes[0].bytes;

    final converted = img.Image(width: width, height: height);

    for (int i = 0; i < bytes.length; i += 4) {
      final idx = i ~/ 4;
      final x = idx % width;
      final y = idx ~/ width;

      final b = bytes[i];
      final g = bytes[i + 1];
      final r = bytes[i + 2];

      converted.setPixel(x, y, img.ColorRgb8(r, g, b));
    }

    return converted;
  }

  /// Safe stop capture session
  Future<void> _safeStopCaptureSession() async {
    if (!_isStreamActive) {
      return;
    }

    _isStreamActive = false;
    _isProcessing = false;
    _isBufferOverload = false;

    // Cancel timer first
    _captureTimer?.cancel();
    _captureTimer = null;

    try {
      // Check if controller exists and is streaming
      if (_controller != null) {
        // Multiple attempts to stop the stream
        for (int i = 0; i < 3; i++) {
          if (_controller!.value.isStreamingImages) {
            await _controller!.stopImageStream();
            await Future.delayed(const Duration(milliseconds: 50));
          } else {
            break;
          }
        }
        print('Image stream stopped safely');
      }
    } catch (e) {
      print('Error stopping image stream: $e');
    }

    _previousImage = null;

    // Clear any pending frames
    await Future.delayed(const Duration(milliseconds: 100));

    // Save frames
    await _saveBestFrames();

    // Notify listeners
    if (!_bestFramesController.isClosed) {
      _bestFramesController.add(List.unmodifiable(_bestFrames));
    }
    if (!_acceptedFramesController.isClosed) {
      _acceptedFramesController.add(List.unmodifiable(_acceptedFrames));
    }
  }


  // Add this method to the CameraService class to properly handle camera state before taking pictures

  /// Prepare camera for photo capture (stops stream to avoid buffer issues)
  Future<void> prepareForCapture() async {
    if (_isStreamActive) {
      _isStreamActive = false;
      _isProcessing = false;

      try {
        // Stop image stream if active
        if (_controller != null && _controller!.value.isStreamingImages) {
          await _controller!.stopImageStream();

          // Wait for buffer to clear
          await Future.delayed(const Duration(milliseconds: 500));
        }

        print('Camera prepared for capture');
      } catch (e) {
        print('Error preparing camera: $e');
      }
    }
  }

  /// Resume streaming after capture
  Future<void> resumeAfterCapture() async {
    // Optional: Resume streaming if needed
    // Currently not needed as we don't auto-resume
    print('Camera ready for next operation');
  }

  /// Stop capture session and save frames
  Future<void> stopCaptureSession() async {
    await _safeStopCaptureSession();
  }

  /// Save best frames to temporary storage
  Future<void> _saveBestFrames() async {
    try {
      if (_acceptedFrames.isEmpty) {
        print('No accepted frames to save');
        return;
      }

      final directory = await getTemporaryDirectory();
      final framesDir = Directory('${directory.path}/best_frames');

      if (await framesDir.exists()) {
        await framesDir.delete(recursive: true);
      }
      await framesDir.create();

      // Save only accepted frames
      for (int i = 0; i < _acceptedFrames.length; i++) {
        final frame = _acceptedFrames[i];
        final image = await _convertImage(frame.image);

        if (image != null) {
          final pngBytes = img.encodePng(image);
          final score = frame.metrics.overallScore.toStringAsFixed(1);
          final file = File('${framesDir.path}/accepted_frame_${i + 1}_score_$score.png');
          await file.writeAsBytes(pngBytes);
          print('Saved frame ${i + 1} with score $score');
        }
      }
      print('Saved ${_acceptedFrames.length} frames to ${framesDir.path}');
    } catch (e) {
      print('Error saving frames: $e');
    }
  }

  /// Clean up resources
  Future<void> dispose() async {
    // Stop any active capture first
    await _safeStopCaptureSession();

    // Close streams
    await _metricsController.close();
    await _bestFramesController.close();
    await _acceptedFramesController.close();

    // Dispose controller
    await _controller?.dispose();
    _controller = null;
    _isInitialized = false;

    print('Camera service disposed');
  }
}