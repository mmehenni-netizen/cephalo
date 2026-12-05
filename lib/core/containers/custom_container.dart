import 'package:flutter/material.dart';

class CustomContainer extends StatelessWidget {
  const CustomContainer({
    super.key,
    this.padding,
    this.color,
    this.radius,
    required this.child,
  });

  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius == null ? null : BorderRadius.circular(radius!),
      ),
      child: child,
    );
  }
}
