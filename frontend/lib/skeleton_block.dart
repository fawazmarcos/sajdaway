import 'package:flutter/material.dart';

class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock(this.height, {super.key, this.width, this.radius = 8});
  final double height, radius;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: width,
    decoration: BoxDecoration(
      color: const Color(0xffe4ebe6),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
