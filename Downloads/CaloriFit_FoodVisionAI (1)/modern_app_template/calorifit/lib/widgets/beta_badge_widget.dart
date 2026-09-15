import 'package:flutter/material.dart';
import '../utils/theme.dart';

class BetaBadgeWidget extends StatelessWidget {
  final double fontSize;
  final EdgeInsets padding;
  
  const BetaBadgeWidget({
    super.key,
    this.fontSize = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.15),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'BETA',
        style: TextStyle(
          color: AppColors.danger,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
