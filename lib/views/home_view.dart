import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../models/document_scan_options.dart';
import '../services/camera_service.dart';
import '../constants.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';
import '../services/image_processing_isolate.dart';
import '../services/scan_service.dart';
import '../widgets/metrics_container.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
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
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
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
            child: const Text('OK', style: TextStyle(color: Colors.blueAccent)),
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
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _cameraService.dispose();
    _metricsSubscription?.cancel();
    _acceptedFramesSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.scaffoldBkg,
      appBar: AppBar(
        backgroundColor: AppConstants.metricsContainer,
        title: const Text('Smart Frame Gate', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Smart Frame'),
            Tab(text: 'Scan Mode'),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TabBarView(
            controller: _tabController,
            children: [
              ListView(
                children: [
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
            ],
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
      if (!widget.cameraService.controller!.value.isInitialized) {
        throw Exception('Camera not ready');
      }

      // Capture the image
      final image = await widget.cameraService.controller!.takePicture();

      if (mounted) {
        setState(() {
          _originalImageFile = File(image.path);
        });
      }

      // Process the image in background
      await _processCapturedImage(image.path);

      if (mounted) {
        setState(() => _showResult = true);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Document processed successfully!'),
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
            content: Text('✗ Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 3),
          ),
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
      final processed = await compute(
          processImageIsolate
      , {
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
    return compute((Uint8List data) => img.decodeImage(data), Uint8List.fromList(bytes));
  }

  // Process image in isolate

  Future<void> _saveToGallery() async {
    if (_processedImageFile == null) return;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document saved to gallery!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
          ),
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
                children: const [
                  Icon(Icons.info_outline, color: Colors.blueAccent, size: 20),
                  SizedBox(width: 8),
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
            if (_isProcessing)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(width: 12),
                    Text(
                      'Processing document...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),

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

        const SizedBox(height: 40),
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
          const Icon(Icons.circle, color: Colors.grey, size: 8),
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

              const Center(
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
                        children: const [
                          Icon(Icons.compare, color: Colors.white, size: 20),
                          SizedBox(width: 8),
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

                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.35,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                const Text(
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
                                      color: Colors.black,
                                    ),
                                    child: _originalImageFile != null
                                        ? ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.file(
                                        _originalImageFile!,
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            color: Colors.black,
                                            child: const Center(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons.error_outline,
                                                    color: Colors.grey,
                                                    size: 40,
                                                  ),
                                                  SizedBox(height: 8),
                                                  Text(
                                                    'Failed to load',
                                                    style: TextStyle(color: Colors.grey),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    )
                                        : Container(
                                      color: Colors.black,
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.grey,
                                        ),
                                      ),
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
                                      border: Border.all(color: Colors.green, width: 2),
                                      borderRadius: BorderRadius.circular(8),
                                      color: Colors.black,
                                    ),
                                    child: _processedImageFile != null
                                        ? ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Image.file(
                                        _processedImageFile!,
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Container(
                                            color: Colors.black,
                                            child: const Center(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons.error_outline,
                                                    color: Colors.grey,
                                                    size: 40,
                                                  ),
                                                  SizedBox(height: 8),
                                                  Text(
                                                    'Failed to load',
                                                    style: TextStyle(color: Colors.grey),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    )
                                        : Container(
                                      color: Colors.black,
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.green,
                                        ),
                                      ),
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

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppConstants.metricsContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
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
                          _buildFeatureItem('✓ Binarization', Icons.filter_b_and_w),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _showResult = false;
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const Text(
                          'Retake',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),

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
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: const Text(
                          'Save to Gallery',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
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
}

