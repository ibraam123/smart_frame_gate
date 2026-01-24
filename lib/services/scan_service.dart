import 'dart:io';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';

import '../models/document_rect.dart';
import '../models/document_scan_options.dart';
import '../models/processed_image.dart';

class ScanService {
  /// Process image for document scanning with optimized performance
  Future<ProcessedImage> processDocument({
    required img.Image originalImage,
    required DocumentScanOptions options,
  }) async {
    try {
      // Create a copy for processing to avoid modifying original
      var processedImage = img.Image.from(originalImage);

      // Step 1: Convert to grayscale for edge detection
      final grayscaleCmd = img.Command()
        ..image(processedImage)
        ..grayscale();

      final grayscale = await grayscaleCmd.getImage();
      if (grayscale == null) {
        throw Exception('Failed to convert to grayscale');
      }

      // Step 2: Detect document edges
      final documentRect = await _detectDocumentEdgesOptimized(grayscale);

      // Step 3: Process the original image
      final processingCmd = img.Command()..image(originalImage);

      // Crop to document if detected and option enabled
      if (options.cropToContent && documentRect != null) {
        processingCmd.copyCrop(
          x: documentRect.left,
          y: documentRect.top,
          width: documentRect.width,
          height: documentRect.height,
        );
      }

      // Convert to grayscale for document scanning
      processingCmd.grayscale();

      // Enhance contrast
      if (options.enhanceContrast) {
        processingCmd.contrast(contrast: 1.8); // Increased for better document clarity
      }

      // Apply adaptive threshold for better text clarity
      if (options.applyThreshold) {
        processingCmd.luminanceThreshold(threshold: 0.5);
      }

      // Sharpen for clearer text
      processingCmd.convolution(filter: [
        0, -1, 0,
        -1, 5, -1,
        0, -1, 0,
      ]);

      final processed = await processingCmd.getImage();
      if (processed == null) {
        throw Exception('Failed to process image');
      }

      return ProcessedImage(
        original: originalImage,
        processed: processed,
        documentRect: documentRect,
      );
    } catch (e) {
      debugPrint('Document processing error: $e');
      throw Exception('Failed to process document: $e');
    }
  }

  /// Optimized edge detection using sampling for better performance
  Future<DocumentRect?> _detectDocumentEdgesOptimized(img.Image image) async {
    try {
      // Apply Gaussian blur and edge detection
      final cmd = img.Command()
        ..image(image)
        ..gaussianBlur(radius: 3)
        ..sobel();

      final edgeImage = await cmd.getImage();
      if (edgeImage == null) return null;

      // Find bounding box with sampling for performance
      int minX = edgeImage.width;
      int minY = edgeImage.height;
      int maxX = 0;
      int maxY = 0;
      int edgeCount = 0;

      // Sample every 2 pixels for faster processing
      for (int y = 0; y < edgeImage.height; y += 2) {
        for (int x = 0; x < edgeImage.width; x += 2) {
          final pixel = edgeImage.getPixel(x, y);

          // Check if pixel is an edge (brightness threshold)
          if (pixel.r > 30) { // Lowered threshold for better detection
            edgeCount++;
            if (x < minX) minX = x;
            if (y < minY) minY = y;
            if (x > maxX) maxX = x;
            if (y > maxY) maxY = y;
          }
        }
      }

      // Validate that we found enough edges
      if (edgeCount < 100 || minX >= maxX || minY >= maxY) {
        debugPrint('Insufficient edges detected, using full image');
        return null;
      }

      // Add padding (5% on each side)
      final paddingX = ((maxX - minX) * 0.05).toInt();
      final paddingY = ((maxY - minY) * 0.05).toInt();

      minX = (minX - paddingX).clamp(0, edgeImage.width - 1);
      minY = (minY - paddingY).clamp(0, edgeImage.height - 1);
      maxX = (maxX + paddingX).clamp(0, edgeImage.width - 1);
      maxY = (maxY + paddingY).clamp(0, edgeImage.height - 1);

      final width = maxX - minX;
      final height = maxY - minY;

      // Validate dimensions
      if (width < 50 || height < 50) {
        debugPrint('Detected area too small, using full image');
        return null;
      }

      return DocumentRect(
        left: minX,
        top: minY,
        width: width,
        height: height,
      );
    } catch (e) {
      debugPrint('Edge detection error: $e');
      return null;
    }
  }

  /// Save processed image to storage
  Future<File> saveProcessedImage(img.Image image, String fileName) async {
    try {
      final directory = await getTemporaryDirectory();
      final scansDir = Directory('${directory.path}/scans');

      // Create directory if it doesn't exist
      if (!await scansDir.exists()) {
        await scansDir.create(recursive: true);
      }

      final file = File('${scansDir.path}/$fileName.png');

      // Encode as PNG with compression
      final pngBytes = img.encodePng(image, level: 6);
      await file.writeAsBytes(pngBytes);

      debugPrint('Saved processed image: ${file.path}');
      return file;
    } catch (e) {
      debugPrint('Error saving image: $e');
      throw Exception('Failed to save image: $e');
    }
  }

  /// Convert ui.Image to img.Image efficiently
  Future<img.Image> convertUiImageToImg(ui.Image uiImage) async {
    try {
      // Use rawRgba for faster conversion
      final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) {
        throw Exception("Failed to convert UI image to bytes");
      }

      return img.Image.fromBytes(
        width: uiImage.width,
        height: uiImage.height,
        bytes: byteData.buffer,
        numChannels: 4,
      );
    } catch (e) {
      debugPrint('UI image conversion error: $e');
      throw Exception('Failed to convert UI image: $e');
    }
  }

  /// Clean up old scan files
  Future<void> cleanupOldScans({int keepLatest = 10}) async {
    try {
      final directory = await getTemporaryDirectory();
      final scansDir = Directory('${directory.path}/scans');

      if (!await scansDir.exists()) return;

      final files = scansDir.listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .toList();

      if (files.length <= keepLatest) return;

      // Sort by modification time
      files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

      // Delete old files
      for (var i = keepLatest; i < files.length; i++) {
        await files[i].delete();
        debugPrint('Deleted old scan: ${files[i].path}');
      }
    } catch (e) {
      debugPrint('Cleanup error: $e');
    }
  }
}