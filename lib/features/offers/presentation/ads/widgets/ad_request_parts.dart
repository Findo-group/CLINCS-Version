import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/text/bidi_isolate.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/widgets/doctor_parts.dart';
import 'package:urclinic_clinic_app/features/offers/domain/entities/ad_request.dart';
import 'package:urclinic_clinic_app/features/offers/domain/services/ad_check.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/offers/widgets/offer_text.dart';

/// «انرسل الطلب للإدارة» with «طلب جديد» (R50).
class AdRequestSent extends StatelessWidget {
  const AdRequestSent({required this.onAgain, super.key});

  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.successSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s12,
          children: [
            Row(
              spacing: AppSpacing.s8,
              children: [
                Icon(AppIcons.done, color: context.colors.success),
                Expanded(
                  child: Text(
                    'ads_sent'.tr(),
                    style: context.texts.title.copyWith(
                      color: context.colors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                StatusBadge(
                  label: 'ads_status_new'.tr(),
                  tone: StatusTone.info,
                ),
              ],
            ),
            AppButton(
              label: 'ads_new'.tr(),
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.medium,
              onPressed: onAgain,
            ),
          ],
        ),
      ),
    ),
  );
}

class AdRequestCard extends StatelessWidget {
  const AdRequestCard({
    required this.request,
    required this.onAgain,
    super.key,
  });

  final AdRequest request;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final format = AppFormat.of(context);
    final (label, tone) = switch (request.status) {
      AdStatus.pending => ('ads_status_new'.tr(), StatusTone.info),
      AdStatus.booked => ('ads_status_booked'.tr(), StatusTone.success),
      AdStatus.declined => ('ads_status_declined'.tr(), StatusTone.danger),
      AdStatus.unknown => ('ads_status_unknown'.tr(), StatusTone.info),
    };
    final from = request.bookedFrom;
    final to = request.bookedTo;
    final message = request.message;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s6,
          children: [
            Row(
              spacing: AppSpacing.s8,
              children: [
                Expanded(
                  child: Text(
                    request.type == AdType.banner
                        ? 'ads_banner'.tr()
                        : 'ads_most_searched'.tr(),
                    style: texts.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                StatusBadge(label: label, tone: tone),
              ],
            ),
            Text(
              'ads_asked'.tr(
                namedArgs: {
                  'period': dateRange(
                    context,
                    request.start,
                    request.end,
                    withYear: false,
                  ),
                  'weeks': weeksLabel(context, request.weeks),
                },
              ),
              style: texts.caption.copyWith(color: colors.inkSoft),
            ),
            if (request.requestedOn case final sent?)
              Text(
                'ads_requested_on'.tr(namedArgs: {'date': format.date(sent)}),
                style: texts.caption.copyWith(color: colors.muted),
              ),
            if (from != null && to != null)
              Text(
                'ads_booked_period'.tr(
                  namedArgs: {
                    'period': dateRange(context, from, to, withYear: false),
                  },
                ),
                style: texts.caption.copyWith(
                  color: colors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (request.status == AdStatus.declined) ...[
              if (message != null)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'ads_admin_message'.tr(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: ' $message'),
                    ],
                  ),
                  style: texts.caption.copyWith(color: colors.ink),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  label: 'ads_new'.tr(),
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  expand: false,
                  onPressed: onAgain,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// «أسبوع», «أسبوعين», «٣ أسابيع».
String weeksLabel(BuildContext context, int weeks) => 'ads_weeks_count'.plural(
  weeks,
  args: [AppFormat.of(context).number(weeks)],
);

/// «ما يمكن الحجز بهالفترة»: why, and what still can be booked.
class AdBlockedNote extends StatelessWidget {
  const AdBlockedNote({
    required this.places,
    required this.type,
    required this.start,
    required this.weeks,
    super.key,
  });

  final List<AdPlace> places;
  final AdType type;
  final DateTime start;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    final texts = context.texts;
    final danger = context.colors.danger;
    final end = adPeriodEnd(start, weeks);
    DateTime? first;
    DateTime? last;
    for (
      var day = start;
      !day.isAfter(end);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      if (adDayFull(places, type, day)) {
        first ??= day;
        last = day;
      }
    }
    var shorter = weeks - 1;
    while (shorter > 0 &&
        !adSlotFree(places, type, start, adPeriodEnd(start, shorter))) {
      shorter--;
    }
    final name = type == AdType.banner
        ? 'ads_banner'.tr()
        : 'ads_most_searched'.tr();
    final other = type == AdType.banner
        ? 'ads_most_searched'.tr()
        : 'ads_banner'.tr();
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.dangerSoft,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s6,
            children: [
              Text(
                'ads_blocked_title'.tr(),
                style: texts.body.copyWith(
                  color: danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'ads_blocked'.tr(
                  namedArgs: {
                    'from': format.date(first ?? start),
                    'to': format.date(last ?? end),
                    'kind': name,
                  },
                ),
                style: texts.caption.copyWith(color: danger),
              ),
              Text(
                shorter > 0
                    ? 'ads_blocked_shorter'.tr(
                        namedArgs: {
                          'from': format.date(start),
                          'to': format.date(adPeriodEnd(start, shorter)),
                          'weeks': weeksLabel(context, shorter),
                          'other': other,
                        },
                      )
                    : 'ads_blocked_other'.tr(namedArgs: {'other': other}),
                style: texts.caption.copyWith(color: danger),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «اطلب عن طريق الواتساب أو الإيميل», when the server names them.
class AdContactCard extends StatelessWidget {
  const AdContactCard({required this.contact, super.key});

  final AdContact contact;

  @override
  Widget build(BuildContext context) {
    final email = contact.email;
    final phone = contact.phone;
    final shownPhone = phone == null ? '' : AppFormat.of(context).phone(phone);
    final shownEmail = email == null ? '' : BidiIsolate.ltr(email);
    return FormSection(
      title: 'ads_contact'.tr(),
      children: [
        SelectableText(switch ((email, phone)) {
          (null, _) => 'ads_contact_only_phone'.tr(
            namedArgs: {'phone': shownPhone},
          ),
          (_, null) => 'ads_contact_only_email'.tr(
            namedArgs: {'email': shownEmail},
          ),
          _ => 'ads_contact_both'.tr(
            namedArgs: {'email': shownEmail, 'phone': shownPhone},
          ),
        }, style: context.texts.body.copyWith(color: context.colors.inkSoft)),
      ],
    );
  }
}
