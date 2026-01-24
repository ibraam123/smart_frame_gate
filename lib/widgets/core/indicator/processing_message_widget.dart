import 'package:flutter/material.dart';

class ProcessingMessageWidget extends StatelessWidget {
  const ProcessingMessageWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(width: 12),
          Text('Processing document...', style: TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}
