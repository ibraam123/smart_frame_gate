import 'package:flutter/material.dart';
import 'package:smart_frame_gate/models/metric.dart';

class OneMetric extends StatelessWidget {
  const OneMetric({
    super.key,
    required this.metric,
  });
  final Metric metric;



  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.transparent,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Row(
          children: [
            if (metric.icon != null)
              Container(
                decoration: BoxDecoration(
                  color: metric.valueColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(metric.icon, color: metric.valueColor, size: 20),
              ),
            if (metric.icon != null) const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metric.title,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: metric.value),
                    duration: const Duration(milliseconds: 600),
                    builder: (context, animatedValue, _) {
                      return Text(
                        animatedValue.toStringAsFixed(2),
                        style: TextStyle(
                          color: metric.valueColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: metric.percent.clamp(0.0, 1.0),
                      minHeight: 6,
                      color: metric.valueColor,
                      backgroundColor: metric.valueColor.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
