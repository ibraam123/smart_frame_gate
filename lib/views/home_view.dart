import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smart_frame_gate/helpers/custom_snackbar.dart';
import '../services/camera_service.dart';
import '../constants.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';
import '../services/scan_service.dart';
import '../services/smart_frame_service/camera_manger.dart';
import '../services/smart_frame_service/frame_analyzer.dart';
import '../services/smart_frame_service/frame_selector.dart';
import '../services/smart_frame_service/image_converter.dart';
import '../widgets/scan_mode/scan_mode_tab.dart';
import '../widgets/smart_frame/smart_fram_tab.dart';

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
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _initializeCameraService();

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _initializeCamera(),
    );
  }

  void _initializeCameraService() {
    final cameraManager = CameraManager();
    final imageConverter = ImageConverter();
    final frameAnalyzer = FrameAnalyzer();
    final frameSelector = FrameSelector(maxBestFrames: 10);

    _cameraService = CameraService(
      cameraManager: cameraManager,
      imageConverter: imageConverter,
      frameAnalyzer: frameAnalyzer,
      frameSelector: frameSelector,
      captureDuration: const Duration(seconds: 15),
      acceptanceThreshold: 70.0,
    );
  }

  Future<void> _initializeCamera() async {
    try {
      await _cameraService.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        CustomSnackbar.show(context, 'Camera initialization failed: ${e.toString()}',backgroundColor: Colors.red );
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
        CustomSnackbar.show(context, 'Error starting capture: ${e.toString()}',backgroundColor: Colors.red );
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
        CustomSnackbar.show(context, 'Error stopping capture: ${e.toString()}',backgroundColor: Colors.red );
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
              SmartFrameTab(
                cameraService: _cameraService,
                isCapturing: _isCapturing,
                currentMetrics: _currentMetrics,
                acceptedFramesCount: _acceptedFramesCount,
                startCapture: _startCapture,
                stopCapture: _stopCapture,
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

}




