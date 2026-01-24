import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../models/metric.dart';
import '../core/indicator/one_metric.dart';

class MetricsContainer extends StatelessWidget {
  final double sharpness;
  final double exposure;
  final double motion;
  final double fps;

  const MetricsContainer({
    super.key,
    required this.sharpness,
    required this.exposure,
    required this.motion,
    required this.fps,
  });

  double _percentFromValue(double v) {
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
        width: double.infinity,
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
            const SizedBox(height: 14),
            Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    metric: Metric(
                      title: 'Sharpness',
                      value: sharpness,
                      valueColor: Colors.red,
                      icon: Icons.shutter_speed,
                      percent: _percentFromValue(sharpness),
                    )
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    metric: Metric(
                      title: 'Exposure',
                      value: exposure,
                      valueColor: Colors.lightBlue,
                      icon: Icons.exposure,
                      percent: _percentFromValue(exposure),
                    )
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    metric : Metric (
                      title: 'Motion',
                      value: motion,
                      valueColor: Colors.orangeAccent,
                      icon: Icons.motion_photos_on,
                      percent: _percentFromValue(motion),
                    )
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: OneMetric(
                    metric: Metric(
                      title: 'FPS',
                      value: fps,
                      valueColor: Colors.greenAccent,
                      icon: Icons.speed,
                      percent: _percentFromValue(fps),
                    )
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