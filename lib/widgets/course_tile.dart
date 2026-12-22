import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/course.dart';

/// Course card used on the Explore tab.
/// compact = true: horizontal row (phones). false: card with a big thumbnail (grid).
class CourseTile extends StatelessWidget {
  final Course course;
  final bool isEnrolled;
  final bool compact;
  final VoidCallback onTap;

  const CourseTile({
    super.key,
    required this.course,
    required this.isEnrolled,
    required this.onTap,
    this.compact = false,
  });

  String get _priceText =>
      course.price <= 0 ? 'Free' : '৳${course.price.toStringAsFixed(0)}';

  String get _summary => course.description.replaceAll('*', '').replaceAll('\n', ' ').trim();

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFEDE9E0),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: AppColors.textMuted),
    );
  }

  Widget _thumbnail() {
    final url = course.thumbnailUrl;
    if (url == null || url.isEmpty) return _placeholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _enrolledChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, size: 13, color: AppColors.primary),
          SizedBox(width: 4),
          Text(
            'Enrolled',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _price() {
    return Text(
      _priceText,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: compact ? _buildCompact() : _buildCard(),
      ),
    );
  }

  Widget _buildCompact() {
    return SizedBox(
      height: 108,
      child: Row(
        children: [
          SizedBox(width: 118, height: double.infinity, child: _thumbnail()),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  isEnrolled
                      ? Align(alignment: Alignment.centerLeft, child: _enrolledChip())
                      : _price(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _thumbnail(),
              if (isEnrolled)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: _enrolledChip(),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                course.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (isEnrolled)
                    const Text(
                      'Continue learning',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    )
                  else
                    _price(),
                  const Spacer(),
                  const Icon(Icons.arrow_forward, size: 18, color: AppColors.textMuted),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}