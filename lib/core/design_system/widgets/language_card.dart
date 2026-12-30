import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';

/// «اللغة» with the two languages; the chosen one is navy with white text.
class LanguageCard extends StatelessWidget {
  const LanguageCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final code = context.locale.languageCode;
    Widget option(String languageCode, String label) {
      final selected = code == languageCode;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          excludeSemantics: true,
          label: label,
          child: Material(
            color: selected ? colors.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.control),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: selected
                  ? null
                  : () => context.setLocale(Locale(languageCode)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.minTapTarget,
                ),
                child: Center(
                  child: Text(
                    label,
                    style: context.texts.body.copyWith(
                      color: selected ? context.scheme.onPrimary : colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s10,
          children: [
            Semantics(
              header: true,
              child: Text(
                'auth_language_label'.tr(),
                style: context.texts.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Row(
              spacing: AppSpacing.s8,
              children: [
                option('ar', 'language_arabic'.tr()),
                option('en', 'language_english'.tr()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
