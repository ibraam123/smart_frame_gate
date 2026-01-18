import 'package:flutter/material.dart';
import 'package:smart_frame_gate/views/home_view.dart';

void main() {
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

