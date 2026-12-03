import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Small colored label for an event status (DRAFT, PUBLISHED, ...).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    String label;
    Color color;

    if (status == 'DRAFT') {
      label = 'Draft';
      color = AppColors.warning;
    } else if (status == 'PUBLISHED') {
      label = 'Published';
      color = AppColors.success;
    } else if (status == 'ACTIVE') {
      label = 'Live';
      color = AppColors.success;
    } else if (status == 'CANCELLED') {
      label = 'Cancelled';
      color = AppColors.error;
    } else if (status == 'INACTIVE') {
      label = 'Inactive';
      color = Colors.grey;
    } else {
      label = status;
      color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}