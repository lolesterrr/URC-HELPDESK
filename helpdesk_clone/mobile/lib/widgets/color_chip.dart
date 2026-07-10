import 'package:flutter/material.dart';

import '../theme.dart';

class ColorChip extends StatelessWidget {
  final String label;
  final String hexColor;

  const ColorChip({super.key, required this.label, required this.hexColor});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(hexColor);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
