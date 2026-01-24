
import 'package:flutter/material.dart';

class Metric {
  final String title;
  final double value;
  final Color valueColor;
  final double percent;
  final IconData? icon;
  Metric({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.percent,
    this.icon,
  });
}