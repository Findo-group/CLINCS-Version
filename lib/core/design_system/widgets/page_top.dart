import 'package:flutter/material.dart';

/// A page body with something drawn above it (the branch bar of a «المزيد»
/// page). Without [top] the body is returned as it is.
class PageTop extends StatelessWidget {
  const PageTop({required this.top, required this.child, super.key});

  final Widget? top;
  final Widget child;

  @override
  Widget build(BuildContext context) => top == null
      ? child
      : Column(
          children: [
            top!,
            Expanded(child: child),
          ],
        );
}
