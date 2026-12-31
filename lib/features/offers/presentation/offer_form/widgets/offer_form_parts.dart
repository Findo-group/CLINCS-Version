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

/// The offer as the patient app shows it: the discount, the department,
/// the branch and the last day.
class OfferFormPreview extends StatelessWidget {
  const OfferFormPreview({
    super.key,
    required this.title,
    required this.branchLabel,
    required this.discount,
    required this.isAmount,
    required this.until,
  });

  /// The department, or the clinic's own text for «أخرى».
  final String title;
  final String branchLabel;

  /// Null or not above zero while nothing valid is typed.
  final num? discount;
  final bool isAmount;
  final DateTime? until;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final end = until;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: colors.warningSoft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 72),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.s10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          discountLabel(
                            AppFormat.of(context),
                            switch (discount) {
                              final value? when value > 0 => value,
                              _ => 0,
                            },
                            isAmount: isAmount,
                          ),
                          style: texts.title.copyWith(
                            color: colors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'offers_badge'.tr(),
                          style: texts.label.copyWith(color: colors.warning),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.s2,
                    children: [
                      Text(
                        title,
                        style: texts.title.copyWith(
                          color: colors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        branchLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.caption.copyWith(color: colors.inkSoft),
                      ),
                      if (end != null)
                        Text(
                          'offers_preview_until'.tr(
                            namedArgs: {
                              'date': AppFormat.of(context).date(end),
                            },
                          ),
                          style: texts.caption.copyWith(color: colors.muted),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
