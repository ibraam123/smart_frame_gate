import 'dart:async';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../camera_service.dart';
import '../constants.dart';
import '../models/best_frame.dart';
import '../models/frame_metrics.dart';
import '../widgets/metrics_container.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final CameraService _cameraService;
  bool _isCapturing = false;
  int _acceptedFramesCount = 0;
  FrameMetrics? _currentMetrics;
  StreamSubscription<FrameMetrics>? _metricsSubscription;
  StreamSubscription<List<BestFrame>>? _acceptedFramesSubscription;

  @override
  void initState() {
    super.initState();
    _cameraService = CameraService();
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
  void dispose() {
    _cameraService.dispose();
    _metricsSubscription?.cancel();
    _acceptedFramesSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppConstants.scaffoldBkg,
        appBar: AppBar(
          backgroundColor: AppConstants.metricsContainer,
          title: const Text('Smart Frame Gate' , style: TextStyle(color: Colors.white)),
          centerTitle: true,
          bottom: const TabBar(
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

            tabs: [
              Tab(text: 'Smart Frame' ),
              Tab(text: 'Scan Mode'),
            ],
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TabBarView(
              children:[
                ListView(
                  children: [
                  // const ChoicesModes(),
                  const SizedBox(height: 16),

                  // Camera Preview
                  _buildCameraPreview(),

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
                const ScanMode(),
              ]
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (!_cameraService.isInitialized) {
      return Container(
        height: 300,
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


class ScanMode extends StatelessWidget {
  const ScanMode({super.key});

  @override
  Widget build(BuildContext context) {
    return Container();
  }
}
