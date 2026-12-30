import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';

/// The blue header with the page body flat under it: no rounded edge and
/// no overlap, as in the demo.
class HeaderLayout extends StatelessWidget {
  const HeaderLayout({required this.header, required this.body, super.key});

  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.scheme.primary,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(
          child: ColoredBox(color: context.colors.page, child: body),
        ),
      ],
    ),
  );
}
