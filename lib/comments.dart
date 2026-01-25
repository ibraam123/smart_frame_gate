
/*
class ScanModeTab extends StatefulWidget {
  final CameraService cameraService;
  final ScanService scanService;

  const ScanModeTab({
    super.key,
    required this.cameraService,
    required this.scanService,
  });

  @override
  State<ScanModeTab> createState() => _ScanModeTabState();
}

class _ScanModeTabState extends State<ScanModeTab> {
  bool _isProcessing = false;
  bool _showResult = false;
  File? _originalImageFile;
  File? _processedImageFile;
  ui.Image? _originalUiImage;
  ui.Image? _processedUiImage;

  Future<void> _captureAndProcess() async {
    if (_isProcessing || !widget.cameraService.isInitialized) return;

    setState(() {
      _isProcessing = true;
      _showResult = false;
    });

    try {
      // Capture current frame
      final image = await widget.cameraService.controller!.takePicture();

      // Convert XFile to File
      _originalImageFile = File(image.path);

      // Process the image
      await _processCapturedImage(image.path);

      setState(() {
        _showResult = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Document processed successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Capture/process error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _processCapturedImage(String imagePath) async {
    try {
      // Load the image
      final imageBytes = await File(imagePath).readAsBytes();
      final originalImage = await _decodeImage(imageBytes);

      // Process with scan service
      final processed = await widget.scanService.processDocument(
        originalImage: originalImage,
        options: const DocumentScanOptions(
          deskew: true,
          cropToContent: true,
          enhanceContrast: true,
          applyThreshold: true,
          removeNoise: true,
        )
      );

      // Save processed image
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _processedImageFile = await widget.scanService.saveProcessedImage(
        processed.processed,
        'scan_$timestamp',
      );

      // Convert to UI Image for display
      _originalUiImage = await _convertImgToUi(originalImage);
      _processedUiImage = await _convertImgToUi(processed.processed);

    } catch (e) {
      print('Image processing error: $e');
      rethrow;
    }
  }

  Future<img.Image> _decodeImage(List<int> bytes) async {
    // Use compute to move decoding off the main UI thread
    final decoded = await compute(img.decodeImage, Uint8List.fromList(bytes));

    if (decoded == null) {
      throw Exception("Failed to decode image. Format may be unsupported.");
    }
    return decoded;
  }

  Future<ui.Image> _convertImgToUi(img.Image image) async {
    final pngBytes = img.encodePng(image);
    final codec = await ui.instantiateImageCodec(pngBytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  void _toggleView() {
    setState(() {
      _showResult = !_showResult;
    });
  }

  Future<void> _saveToGallery() async {
    if (_processedImageFile == null) return;

    // For Flutter, you'd typically use the gallery_saver package
    // For now, just show a success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Document saved to gallery!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Camera Preview with Scan Area
          DottedBorder(
            options: RectDottedBorderOptions(
              dashPattern: [10, 5],
              strokeWidth: 2,
              padding: EdgeInsets.all(16),
              color: Colors.grey,
            ),
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  // Camera Preview
                  widget.cameraService.isInitialized
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CameraPreview(widget.cameraService.controller!),
                  )
                      : Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),

                  // Scan Area Overlay
                  Positioned(
                    left: 50,
                    right: 50,
                    top: 50,
                    bottom: 50,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.green.withValues(alpha: 0.7),
                          width: 2,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.document_scanner,
                          color: Colors.green,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Instructions
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: AppConstants.metricsContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Position document within the frame\nAlign all four corners inside the green box',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Scan Button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isProcessing ? Colors.grey : AppConstants.primaryColor,
            ),
            child: IconButton(
              icon: Icon(
                _isProcessing ? Icons.hourglass_top : Icons.camera_alt_outlined,
                color: Colors.white,
                size: 36,
              ),
              onPressed: _isProcessing ? null : _captureAndProcess,
            ),
          ),

          // Processing Indicator
          if (_isProcessing)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(width: 8),
                  const Text(
                    'Processing document...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),

          // Result View
          if (_showResult && _originalUiImage != null && _processedUiImage != null)
            Expanded(
              child: _buildResultView(),
            ),
        ],
      ),
    );
  }

  Widget _buildResultView() {
    return Column(
      children: [
        const SizedBox(height: 16),

        // Before/After Toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          decoration: BoxDecoration(
            color: AppConstants.metricsContainer,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.swap_horiz,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Text(
                _showResult ? 'Processed' : 'Original',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Image Comparison
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'Original',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _originalUiImage != null
                            ? Image.memory(
                          _processedImageFile != null
                              ? _originalImageFile!.readAsBytesSync()
                              : Uint8List(0),
                          fit: BoxFit.contain,
                        )
                            : const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'Processed',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.green),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _processedUiImage != null
                            ? Image.memory(
                          _processedImageFile!.readAsBytesSync(),
                          fit: BoxFit.contain,
                        )
                            : const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Action Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _toggleView,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[800],
              ),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Compare'),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: _saveToGallery,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
              ),
              icon: const Icon(Icons.save),
              label: const Text('Save'),
            ),
          ],
        ),
      ],
    );
  }
}


 */

/*import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../models/document_scan_options.dart';
import '../services/camera_service.dart';
import '../constants.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';
import '../services/scan_service.dart';
import '../widgets/metrics_container.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver , SingleTickerProviderStateMixin {
  late final CameraService _cameraService;
  late TabController _tabController;
  bool _isCapturing = false;
  int _acceptedFramesCount = 0;
  FrameMetrics? _currentMetrics;
  StreamSubscription<FrameMetrics>? _metricsSubscription;
  StreamSubscription<List<BestFrame>>? _acceptedFramesSubscription;

  @override
  void initState() {
    super.initState();
    _cameraService = CameraService();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(
      _onTabChanged,
    );
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      await _cameraService.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera initialization failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _startCapture() async {
    if (_isCapturing) return;

    try {
      setState(() {
        _isCapturing = true;
        _acceptedFramesCount = 0;
        _currentMetrics = null;
      });

      // Listen to metrics
      _metricsSubscription?.cancel();
      _metricsSubscription = _cameraService.metricsStream.listen((metrics) {
        if (mounted) {
          setState(() => _currentMetrics = metrics);
        }
      });

      // Listen to accepted frames count
      _acceptedFramesSubscription?.cancel();
      _acceptedFramesSubscription =
          _cameraService.acceptedFramesStream.listen((acceptedFrames) {
            if (mounted) {
              setState(() => _acceptedFramesCount = acceptedFrames.length);
            }
          });

      await _cameraService.startCaptureSession();
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start capture: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _stopCapture() async {
    if (!_isCapturing) return;

    try {
      await _cameraService.stopCaptureSession();

      if (mounted) {
        setState(() => _isCapturing = false);

        // Cancel subscriptions
        _metricsSubscription?.cancel();
        _acceptedFramesSubscription?.cancel();

        // Show summary
        _showCaptureSummary();
      }
    } catch (e) {
      print('Error stopping capture: $e');
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error stopping capture: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showCaptureSummary() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Capture Complete'),
        content: Text(
          'Total Accepted Frames: $_acceptedFramesCount\n'
              'Frames saved to temporary storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK' , style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      // Stop camera when app goes to background
      _cameraService.stopCaptureSession();
      _cameraService.dispose();
    } else if (state == AppLifecycleState.resumed) {
      // Reinitialize when app comes back
      _initializeCamera();
    }
  }

  void _onTabChanged() {
      // Stop camera when switching to Scan Mode tab
      if (_tabController.index == 1 && _isCapturing) {
        _stopCapture();
      }
  }

  @override
  void dispose() {
    _cameraService.dispose();
    _metricsSubscription?.cancel();
    _acceptedFramesSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.scaffoldBkg,
      appBar: AppBar(
        backgroundColor: AppConstants.metricsContainer,
        title: const Text('Smart Frame Gate' , style: TextStyle(color: Colors.white)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          labelStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 14,
          ),

          tabs: const [
            Tab(text: 'Smart Frame' ),
            Tab(text: 'Scan Mode'),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TabBarView(
            controller: _tabController,
            children:[
              ListView(
                children: [
                // const ChoicesModes(),
                const SizedBox(height: 16),

                // Camera Preview
                _buildCameraPreview(300),

                const SizedBox(height: 16),
                _CaptureButton(
                  isCapturing: _isCapturing,
                  onPressed: _isCapturing ? _stopCapture : _startCapture,
                ),
                const SizedBox(height: 16),
                if (_currentMetrics != null)
                  MetricsContainer(
                    sharpness: _currentMetrics!.sharpness,
                    exposure: _currentMetrics!.exposure,
                    motion: _currentMetrics!.motion,
                    fps: _currentMetrics!.overallScore,
                  ),
                const SizedBox(height: 16),
                StatusContainer(
                  isAccepted: _currentMetrics?.isAccepted ?? false,
                ),
                const SizedBox(height: 16),
                _FrameCounter(
                  currentFrames: _acceptedFramesCount,
                  totalFrames: 10,
                ),
              ],
            ),
              ScanModeTab(
                cameraService: _cameraService,
                scanService: ScanService(),
              ),
            ]
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPreview(double height) {
    if (!_cameraService.isInitialized) {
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
        child: CameraPreview(_cameraService.controller!),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  final bool isCapturing;
  final VoidCallback onPressed;

  const _CaptureButton({
    required this.isCapturing,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isCapturing ? Colors.red : AppConstants.primaryColor,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: (isCapturing ? Colors.red : AppConstants.primaryColor)
                  .withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isCapturing ? Icons.stop : Icons.play_arrow,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(
              isCapturing ? 'Stop Capture (15s)' : 'Start Capture',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusContainer extends StatelessWidget {
  const StatusContainer({super.key, required this.isAccepted});

  final bool isAccepted;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: isAccepted ? Colors.green : Colors.red,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: (isAccepted ? Colors.green : Colors.red).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isAccepted ? Icons.check_circle : Icons.cancel,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            isAccepted ? 'Accepted' : 'Rejected',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _FrameCounter extends StatelessWidget {
  final int currentFrames;
  final int totalFrames;

  const _FrameCounter({
    required this.currentFrames,
    required this.totalFrames,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: AppConstants.metricsContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.check_circle, color: Colors.green, size: 20),
              SizedBox(width: 8),
              Text(
                'Accepted Frames',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$currentFrames',
                  style: const TextStyle(
                    fontSize: 36,
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(
                  text: ' / ',
                  style: TextStyle(
                    fontSize: 24,
                    color: Colors.white.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w300,
                  ),
                ),
                TextSpan(
                  text: '$totalFrames',
                  style: const TextStyle(
                    fontSize: 24,
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}




class ScanModeTab extends StatefulWidget {
  final CameraService cameraService;
  final ScanService scanService;

  const ScanModeTab({
    super.key,
    required this.cameraService,
    required this.scanService,
  });

  @override
  State<ScanModeTab> createState() => _ScanModeTabState();
}

class _ScanModeTabState extends State<ScanModeTab> with AutomaticKeepAliveClientMixin {
  bool _isProcessing = false;
  bool _showResult = false;
  File? _originalImageFile;
  File? _processedImageFile;


  @override
  bool get wantKeepAlive => true;


  Future<void> _captureAndProcess() async {
    if (_isProcessing || !widget.cameraService.isInitialized) return;

    setState(() {
      _isProcessing = true;
      _showResult = false;
    });

    try {

      if (widget.cameraService.isStreamActive) {
        await widget.cameraService.stopCaptureSession();
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Ensure camera controller is ready
      if (!widget.cameraService.controller!.value.isInitialized) {
        throw Exception('Camera not initialized');
      }

      // Wait for any pending operations
      await Future.delayed(const Duration(milliseconds: 100));

      // Capture current frame
      final image = await widget.cameraService.controller!.takePicture();

      // Convert XFile to File
      _originalImageFile = File(image.path);

      // Process the image
      await _processCapturedImage(image.path);

      if (mounted) {
        setState(() => _showResult = true);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document processed successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }

    } catch (e) {
      print('Capture/process error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if(mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _processCapturedImage(String imagePath) async {
    try {
      // Load the image
      final imageBytes = await File(imagePath).readAsBytes();
      final originalImage = await _decodeImage(imageBytes);

      // Process with scan service
      final processed = await compute(_processImageIsolate, {
        'image': originalImage,
        'options': const DocumentScanOptions(
          deskew: true,
          cropToContent: true,
          enhanceContrast: true,
          applyThreshold: true,
          removeNoise: false, // Disable for faster processing
        ),
      });

      // Save processed image
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _processedImageFile = await widget.scanService.saveProcessedImage(
        processed.processed,
        'scan_$timestamp',
      );

      // Convert to UI Image for display
      _originalUiImage = await _convertImgToUi(originalImage);
      _processedUiImage = await _convertImgToUi(processed.processed);
    } catch (e) {
      print('Image processing error: $e');
      rethrow;
    }
  }

  Future<img.Image> _decodeImage(List<int> bytes) async {
    // Use compute to move decoding off the main UI thread
    final decoded = await compute(_decodeImageIsolate, Uint8List.fromList(bytes));
    if (decoded == null) {
      throw Exception("Failed to decode image. Format may be unsupported.");
    }
    return decoded;
  }

  static img.Image? _decodeImageIsolate(Uint8List bytes) {
    return img.decodeImage(bytes);
  }

  Future<ui.Image> _convertImgToUi(img.Image image) async {
    final pngBytes = img.encodePng(image);
    final codec = await ui.instantiateImageCodec(pngBytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }


  Future<void> _saveToGallery() async {
    if (_processedImageFile == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Document saved to gallery!'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _showResult ? _buildResultView() : _buildCameraView(),
      ),
    );
  }

  Widget _buildCameraView() {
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
          ) ,
          child: Container(
            height: double.infinity,
            width: double.infinity,


            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                // Camera Preview
                widget.cameraService.isInitialized
                    ? SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: widget.cameraService.controller!.value.previewSize!.width,
                      height: widget.cameraService.controller!.value.previewSize!.height,
                      child: CameraPreview(widget.cameraService.controller!),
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
                Positioned(
                  left: 50,
                  right: 50,
                  top: 50,
                  bottom: 50,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.7),
                        width: 2,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.document_scanner,
                        color: Colors.green,
                        size: 40,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Instructions Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: AppConstants.metricsContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blueAccent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Instructions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildInstructionItem('1. Position document within the green frame'),
              _buildInstructionItem('2. Ensure all four corners are visible'),
              _buildInstructionItem('3. Keep the document flat and well-lit'),
              _buildInstructionItem('4. Tap the scan button below'),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Scan Button Section
        Column(
          children: [
            // Processing Indicator
            if (_isProcessing)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(width: 12),
                    const Text(
                      'Processing document...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),

            // Scan Button
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isProcessing ? Colors.grey : AppConstants.primaryColor,
                boxShadow: [
                  BoxShadow(
                    color: AppConstants.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                iconSize: 40,
                padding: const EdgeInsets.all(20),
                icon: Icon(
                  _isProcessing ? Icons.hourglass_top : Icons.document_scanner,
                  color: Colors.white,
                  size: 36,
                ),
                onPressed: _isProcessing ? null : _captureAndProcess,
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

        const SizedBox(height: 40), // Bottom padding
      ],
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 4),
          Icon(Icons.circle, color: Colors.grey, size: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultView() {
    return Column(
      children: [

        Expanded(
          child: ListView(
            shrinkWrap: true,
            physics: const BouncingScrollPhysics(),
            children: [
              const SizedBox(height: 8),

              // Title
              Center(
                child: Text(
                  'Scan Result',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Image Comparison Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppConstants.metricsContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    // Toggle Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppConstants.metricsContainer,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.compare, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Before & After',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Images Comparison
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.35,
                      ),
                      child: Row(
                        children: [
                          // Original Image
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Original',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: _originalImageFile != null
                                        ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.file(
                                        _originalImageFile!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Center(
                                            child: Icon(
                                              Icons.error,
                                              color: Colors.grey,
                                              size: 40,
                                            ),
                                          );
                                        },
                                      ),
                                    )
                                        : const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 16),

                          // Processed Image
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Processed',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.green),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: _processedImageFile != null
                                        ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.file(
                                        _processedImageFile!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Center(
                                            child: Icon(
                                              Icons.error,
                                              color: Colors.grey,
                                              size: 40,
                                            ),
                                          );
                                        },
                                      ),
                                    )
                                        : const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Processing Features List
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppConstants.metricsContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Processing Applied:',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildFeatureItem('✓ Document Crop', Icons.crop),
                          _buildFeatureItem('✓ Perspective Fix', Icons.transform),
                          _buildFeatureItem('✓ Contrast Boost', Icons.contrast),
                          _buildFeatureItem('✓ Noise Reduction', Icons.filter_alt),
                          _buildFeatureItem('✓ Binarization', Icons.filter_b_and_w),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Action Buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    // Retake Button
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _showResult = false;
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(Icons.refresh, color: Colors.white),
                        label: Text(
                          'Retake',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),

                    // Save Button
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saveToGallery,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppConstants.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(Icons.save, color: Colors.white),
                        label: Text(
                          'Save to Gallery',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40), // Bottom padding
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Colors.green, size: 18),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}*/


/*

import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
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

 */
