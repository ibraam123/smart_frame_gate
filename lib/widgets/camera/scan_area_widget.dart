import 'package:flutter/material.dart';

class ScanAreaWidget extends StatelessWidget {
  const ScanAreaWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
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
          child: Icon(Icons.document_scanner, color: Colors.green, size: 40),
        ),
      ),
    );
  }
}
