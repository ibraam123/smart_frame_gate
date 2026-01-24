import 'package:flutter/material.dart';

import '../../constants.dart';
import '../core/text/feature_item_text.dart';

class FeaturesContainer extends StatelessWidget {
  const FeaturesContainer({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
          FeatureItemText(
            text: '✓ Document Crop',
            icon: Icons.crop,
          ),
          FeatureItemText(
            text: '✓ Perspective Fix',
            icon: Icons.transform,
          ),
          FeatureItemText(
            text: '✓ Contrast Boost',
            icon: Icons.contrast,
          ),
          FeatureItemText(
            text: '✓ Binarization',
            icon: Icons.filter_b_and_w,
          ),
        ],
      ),
    );
  }
}
