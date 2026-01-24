import 'package:flutter/material.dart';

import '../../constants.dart';

class BeforeAndAfterWidget extends StatelessWidget {
  const BeforeAndAfterWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
    );
  }
}
