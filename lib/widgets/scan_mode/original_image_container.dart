import 'dart:io';

import 'package:flutter/material.dart';

class OriginalImageContainer extends StatelessWidget {
  const OriginalImageContainer({super.key, required this.originalImageFile});
  final File? originalImageFile;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          const Text(
            'Original',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
                color: Colors.black,
              ),
              child: originalImageFile != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.file(
                  originalImageFile!,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.black,
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.grey,
                              size: 40,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Failed to load',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              )
                  : Container(
                color: Colors.black,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.grey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
