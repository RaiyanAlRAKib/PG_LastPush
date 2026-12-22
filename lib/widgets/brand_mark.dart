import 'package:flutter/material.dart';

import '../app_theme.dart';

class BrandMark extends StatelessWidget {
  final double size;
  final bool showName;
  final bool inverted; // white version for dark backgrounds

  const BrandMark({
    super.key,
    this.size = 36,
    this.showName = true,
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: inverted ? Colors.white : AppColors.primary,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(
            Icons.menu_book_rounded,
            size: size * 0.56,
            color: inverted ? AppColors.primary : Colors.white,
          ),
        ),
        if (showName) ...[
          SizedBox(width: size * 0.3),
          Text(
            'PathshalaGo',
            style: TextStyle(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: inverted ? Colors.white : AppColors.textDark,
            ),
          ),
        ],
      ],
    );
  }
}