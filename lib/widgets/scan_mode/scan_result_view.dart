import 'dart:io';

import 'package:flutter/material.dart';
import 'package:smart_frame_gate/widgets/scan_mode/processed_image_container.dart';

import '../../constants.dart';
import 'before_and_after.dart';
import '../core/buttons/custom_button.dart';
import '../smart_frame/features_container.dart';
import 'original_image_container.dart';

class ScanResultView extends StatelessWidget {
  final File? originalImageFile;
  final File? processedImageFile;
  final VoidCallback onScanAnother;
  final VoidCallback onSave;

  const ScanResultView({
    super.key,
    required this.originalImageFile,
    required this.processedImageFile,
    required this.onScanAnother,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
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
                    const BeforeAndAfterWidget(),
                    const SizedBox(height: 20),

                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight:
                        MediaQuery.of(context).size.height * 0.35,
                      ),
                      child: Row(
                        children: [
                          OriginalImageContainer(
                            originalImageFile: originalImageFile,
                          ),

                          const SizedBox(width: 16),

                          if (processedImageFile != null)
                            ProcessedImageContainer(
                              processedImageFile: processedImageFile!,
                            )
                          else
                            const CircularProgressIndicator(),

                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    const FeaturesContainer(),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    CustomButton(
                      onPressed: onScanAnother,
                      label: 'Scan Another',
                      icon:
                      const Icon(Icons.camera_alt, color: Colors.white),
                    ),

                    const SizedBox(width: 16),

                    CustomButton(
                      onPressed: onSave,
                      label: 'Save to Gallery',
                      icon: const Icon(Icons.save, color: Colors.white),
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
}
