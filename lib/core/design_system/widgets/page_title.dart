import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';

/// The title of a main tab with one line under it (the demo's h1 and
/// sub line).
class PageTitle extends StatelessWidget {
  const PageTitle({required this.title, required this.subtitle, super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.s2,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: context.texts.headline),
      ),
      Text(
        subtitle,
        style: context.texts.caption.copyWith(color: context.colors.muted),
      ),
    ],
  );
}
