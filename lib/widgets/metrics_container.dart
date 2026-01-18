import 'package:flutter/material.dart';

import '../constants.dart';
import 'one_metric.dart';

class MetricsContainer extends StatefulWidget {
  const MetricsContainer({super.key});

  @override
  State<MetricsContainer> createState() => _MetricsContainerState();
}

class _MetricsContainerState extends State<MetricsContainer> {
  double sharpness = 72.5;
  double exposure = 18.2;
  double motion = 8.0;
  double fps = 27.3;
  bool isAccepted = false;
  int captured = 3;

  double _percentFromValue(double v) {
    // normalize assuming a 0-100 scale (clamp to safe range)
    return (v.clamp(0, 100)) / 100;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isNarrow = constraints.maxWidth < 420;
      final itemWidth = isNarrow ? constraints.maxWidth : (constraints.maxWidth - 60) / 2;

      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: isNarrow ? 14 : 20,
          vertical: isNarrow ? 12 : 20,
        ),
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppConstants.metricsContainer,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row with captured count and accept badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.photo_camera, size: 18, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(
                      'Captured: $captured',
                      style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => setState(() => isAccepted = !isAccepted),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isAccepted ? AppConstants.primaryColor : Colors.transparent,
                      border: Border.all(color: AppConstants.primaryColor),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(isAccepted ? Icons.check_circle : Icons.check_circle_outline,
                            size: 16, color: isAccepted ? Colors.white : AppConstants.primaryColor),
                        const SizedBox(width: 6),
                        Text(
                          isAccepted ? 'Accepted' : 'Accept',
                          style: TextStyle(
                            color: isAccepted ? Colors.white : AppConstants.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              ],
            ),
            const SizedBox(height: 14),

            // Responsive grid using Wrap with fixed child width
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    title: 'Sharpness',
                    value: sharpness,
                    valueColor: Colors.red,
                    icon: Icons.shutter_speed,
                    percent: _percentFromValue(sharpness),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    title: 'Exposure',
                    value: exposure,
                    valueColor: Colors.lightBlue,
                    icon: Icons.exposure,
                    percent: _percentFromValue(exposure),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    title: 'Motion',
                    value: motion,
                    valueColor: Colors.orangeAccent,
                    icon: Icons.motion_photos_on,
                    percent: _percentFromValue(motion),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    title: 'FPS',
                    value: fps,
                    valueColor: Colors.greenAccent,
                    icon: Icons.speed,
                    percent: _percentFromValue(fps),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

