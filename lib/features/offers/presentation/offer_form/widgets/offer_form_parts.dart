import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/offer_form/cubit/offer_form_state.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/offers/widgets/offer_text.dart';

class OfferFormCard extends StatelessWidget {
  const OfferFormCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.scheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s16,
        children: children,
      ),
    ),
  );
}

/// «كذا يطلع في برنامج المرضى»: «خصم ٢٠٪ على …» and until when.
class OfferFormPreview extends StatelessWidget {
  const OfferFormPreview({
    super.key,
    required this.department,
    required this.name,
    required this.percent,
    required this.until,
  });

  /// The speciality, as the card's title; none for «أخرى».
  final String? department;
  final String name;
  final int? percent;
  final DateTime? until;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final end = until;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s2,
          children: [
            if (department case final title?)
              Text(
                title,
                style: texts.title.copyWith(color: context.colors.navy),
              ),
            Text(
              'offers_preview_title'.tr(
                namedArgs: {
                  'percent': percentLabel(context, percent ?? 0),
                  'name': name,
                },
              ),
              style: texts.body.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              'offers_preview_until'.tr(
                namedArgs: {
                  'date': end == null ? '—' : AppFormat.of(context).date(end),
                },
              ),
              style: texts.caption.copyWith(color: context.colors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class OfferFormFooter extends StatelessWidget {
  const OfferFormFooter({super.key, required this.state, required this.onSave});

  final OfferFormState state;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.scheme.surface,
      border: Border(top: BorderSide(color: context.colors.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s6,
          children: [
            AppButton(
              label: state.saving ? 'common_loading'.tr() : 'offers_save'.tr(),
              disabledReason: state.saving ? 'common_loading'.tr() : null,
              showDisabledReason: false,
              onPressed: onSave,
            ),
            AppButton(
              label: 'offers_cancel'.tr(),
              variant: AppButtonVariant.neutral,
              size: AppButtonSize.medium,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    ),
  );
}
