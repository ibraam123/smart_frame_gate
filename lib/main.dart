import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:smart_frame_gate/views/home_view.dart';


List<CameraDescription> cameras = [];


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    cameras = await availableCameras();
  } catch (e) {
    print('Error: $e');
  }

  runApp(const MyApp());
}

// My App Widget Have MaterialApp Design widgets
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeView(),
    );
  }
}

