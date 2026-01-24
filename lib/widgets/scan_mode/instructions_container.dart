import 'package:flutter/material.dart';

import '../../constants.dart';
import '../core/text/instruction_widget.dart';

class InstractionsContainer extends StatelessWidget {
  const InstractionsContainer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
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
          InstructionWidget(
            text: '1. Position document within the green frame',
          ),
          InstructionWidget(text: '2. Ensure all four corners are visible'),
          InstructionWidget(text: '3. Keep the document flat and well-lit'),
          InstructionWidget(text: '4. Tap the scan button below'),
        ],
      ),
    );
  }
}
