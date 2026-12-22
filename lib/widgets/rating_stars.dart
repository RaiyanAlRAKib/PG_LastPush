import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Read-only row of stars, used for an average rating or a single review.
class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  final Color? color;

  const RatingStars({
    super.key,
    required this.rating,
    this.size = 18,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final starColor = color ?? AppColors.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = rating >= i + 1;
        final half = !filled && rating > i && rating < i + 1;
        return Icon(
          half ? Icons.star_half : (filled ? Icons.star : Icons.star_border),
          size: size,
          color: starColor,
        );
      }),
    );
  }
}

/// Tappable 1-5 star picker a student uses to write their review.
class RatingInput extends StatelessWidget {
  final int rating;
  final ValueChanged<int> onChanged;
  final double size;

  const RatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = rating >= i + 1;
        return IconButton(
          onPressed: () => onChanged(i + 1),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          splashRadius: size,
          icon: Icon(
            filled ? Icons.star : Icons.star_border,
            color: AppColors.accent,
            size: size,
          ),
        );
      }),
    );
  }
}