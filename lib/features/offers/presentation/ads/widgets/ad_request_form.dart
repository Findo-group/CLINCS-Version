import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_text_field.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_toast.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/segmented_control.dart';
import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/widgets/doctor_parts.dart';
import 'package:urclinic_clinic_app/features/offers/domain/entities/ad_request.dart';
import 'package:urclinic_clinic_app/features/offers/domain/services/ad_check.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/ads/cubit/ads_cubit.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/ads/cubit/ads_state.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/ads/widgets/ad_calendar.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/ads/widgets/ad_request_parts.dart';

class AdRequestForm extends StatefulWidget {
  const AdRequestForm({required this.state, super.key});

  final AdsState state;

  @override
  State<AdRequestForm> createState() => _AdRequestFormState();
}

class _AdRequestFormState extends State<AdRequestForm> {
  late final _email = TextEditingController(text: widget.state.email);
  late final _phone = TextEditingController(text: widget.state.phone);
  bool _picking = false;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final cubit = context.read<AdsCubit>();
    if (_picking || cubit.state.sending) return;
    final failure = await cubit.send();
    if (!mounted ||
        failure == null ||
        failure is ValidationFailure && cubit.state.gaps.isNotEmpty) {
      return;
    }
    AppToast.show(context, message: failure.localizedMessage);
  }

  Future<void> _pickImage() async {
    final cubit = context.read<AdsCubit>();
    if (_picking || cubit.state.sending) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      cubit.setImage((name: file.name, bytes: bytes, mimeType: file.mimeType));
    } on Exception {
      if (mounted) {
        AppToast.show(context, message: 'profile_logo_pick_error'.tr());
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdsCubit>();
    final state = widget.state;
    final format = AppFormat.of(context);
    final colors = context.colors;
    final texts = context.texts;
    final caption = texts.label.copyWith(color: colors.muted);
    final busy = state.sending || _picking;
    final disabled = busy ? 'common_loading'.tr() : null;
    final startError = switch (state.gaps[AdField.start]) {
      AdGap.required => 'ads_error_start'.tr(),
      AdGap.invalid => 'ads_start_hint'.tr(),
      AdGap.taken => 'ads_error_taken'.tr(),
      _ => null,
    };
    final weeksError = state.gaps.containsKey(AdField.duration)
        ? 'ads_error_weeks'.tr()
        : null;
    final imageError = switch (state.gaps[AdField.image]) {
      AdGap.required => 'ads_error_image_format'.tr(),
      AdGap.imageDimensions => 'ads_error_image_dimensions'.tr(),
      AdGap.imageSize => 'ads_error_image_size'.tr(),
      AdGap.imageFormat => 'ads_error_image_format'.tr(),
      _ => null,
    };
    final start = state.start;
    final end = state.end;
    final weeks = state.weeks;
    final phone = state.contact.phone;
    String kind(AdType type) =>
        type == AdType.banner ? 'ads_banner'.tr() : 'ads_most_searched'.tr();
    return FormSection(
      title: 'ads_new'.tr(),
      spacing: AppSpacing.s16,
      children: [
        Text(
          [
            if (phone == null)
              'ads_price_plain'.tr()
            else
              'ads_price'.tr(namedArgs: {'phone': format.phone(phone)}),
            'ads_invoice'.tr(),
          ].join(' '),
          style: texts.body.copyWith(color: colors.inkSoft),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s6,
          children: [
            FieldLabel(label: 'ads_type'.tr(), required: true),
            Semantics(
              container: true,
              label: 'ads_type'.tr(),
              child: Column(
                spacing: AppSpacing.s8,
                children: [
                  for (final (type, caption) in [
                    (AdType.banner, 'ads_banner_hint'.tr()),
                    (AdType.mostSearched, 'ads_most_searched_hint'.tr()),
                  ])
                    IgnorePointer(
                      ignoring: busy,
                      child: ChoiceTile(
                        label: kind(type),
                        caption: caption,
                        selected: state.type == type,
                        onTap: () => cubit.setType(type),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s6,
          children: [
            FieldLabel(label: 'ads_start'.tr(), required: true),
            Text('ads_calendar_hint'.tr(), style: caption),
            IgnorePointer(
              ignoring: busy,
              child: AdCalendar(
                key: ValueKey(state.type),
                places: state.places,
                type: state.type,
                first: cubit.tomorrow,
                start: start,
                end: end,
                onSelected: cubit.setStart,
              ),
            ),
            if (startError != null) FieldError(startError),
          ],
        ),
        if (start != null && end != null && weeks != null) ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s6,
            children: [
              FieldLabel(label: 'ads_weeks'.tr(), required: true),
              Text('ads_weeks_hint'.tr(), style: caption),
              IgnorePointer(
                ignoring: busy,
                child: SegmentedControl<int>(
                  semanticLabel: 'ads_weeks'.tr(),
                  options: [
                    for (var w = 1; w <= AdRequest.formWeeks; w++)
                      (w, weeksLabel(context, w)),
                  ],
                  selected: weeks,
                  onChanged: cubit.setWeeks,
                ),
              ),
              if (weeksError != null) FieldError(weeksError),
            ],
          ),
          Text(
            'ads_period'.tr(
              namedArgs: {
                'from': format.date(start),
                'to': format.date(end),
                'weeks': weeksLabel(context, weeks),
                'kind': kind(state.type),
              },
            ),
            style: texts.body.copyWith(
              color: colors.navy,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (state.blocked)
            AdBlockedNote(
              places: state.places,
              type: state.type,
              start: start,
              weeks: weeks,
            ),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s6,
          children: [
            FieldLabel(
              label: '${'ads_image'.tr()} ${'ads_image_optional'.tr()}',
            ),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                AppButton(
                  label: _picking ? 'common_loading'.tr() : 'ads_upload'.tr(),
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.medium,
                  expand: false,
                  disabledReason: disabled,
                  showDisabledReason: false,
                  onPressed: _pickImage,
                ),
                if (state.image != null)
                  AppButton(
                    label: 'ads_image_remove'.tr(),
                    variant: AppButtonVariant.neutral,
                    size: AppButtonSize.medium,
                    expand: false,
                    disabledReason: disabled,
                    showDisabledReason: false,
                    onPressed: cubit.removeImage,
                  ),
              ],
            ),
            if (state.image case final image?) Text(image.name, style: caption),
            if (imageError != null) FieldError(imageError),
            Text('ads_image_hint'.tr(), style: caption),
            Text('ads_image_other_way'.tr(), style: caption),
          ],
        ),
        AppTextField(
          label: 'ads_contact_email'.tr(),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          readOnly: busy,
          onChanged: cubit.setEmail,
          errorText: switch (state.gaps[AdField.email]) {
            AdGap.contactRequired => 'ads_error_contact'.tr(),
            AdGap.invalid => 'ads_error_email'.tr(),
            _ => null,
          },
        ),
        AppTextField(
          label: 'ads_contact_phone'.tr(),
          controller: _phone,
          prefixText: '+965',
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          readOnly: busy,
          onChanged: cubit.setPhone,
          errorText: state.gaps.containsKey(AdField.phone)
              ? 'ads_error_contact_phone'.tr()
              : null,
        ),
        Text('ads_contact_hint'.tr(), style: caption),
        AppButton(
          label: state.sending ? 'common_loading'.tr() : 'ads_send'.tr(),
          disabledReason:
              disabled ?? (state.blocked ? 'ads_error_taken'.tr() : null),
          showDisabledReason: false,
          onPressed: _send,
        ),
      ],
    );
  }
}
