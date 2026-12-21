import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/text/bidi_isolate.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/patient.dart';

/// One patient of «المرضى» (canvas Patients): the name, who they depend on,
/// then a grid of labelled facts: birth date, phone, how many appointments
/// and the last one (R58). A dependant's line is purple, as in Today.
class PatientCard extends StatelessWidget {
  const PatientCard({required this.patient, super.key});

  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final format = AppFormat.of(context);
    final holder = {
      'holder': BidiIsolate.auto(patient.holderName ?? ''),
      'relation': patient.holderRelation ?? '',
    };
    // Two to a row; a fact the patient has no value for is left out.
    final facts = [
      if (patient.birthDate != null)
        (
          label: 'appt_birth_date'.tr(),
          value: format.date(patient.birthDate!, withYear: true),
        ),
      if (patient.phone.isNotEmpty)
        (label: 'patients_phone'.tr(), value: format.phone(patient.phone)),
      (label: 'patients_bookings'.tr(), value: format.number(patient.bookings)),
      (
        label: 'patients_last'.tr(),
        value: format.date(patient.lastAt, withWeekday: true),
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s2,
              children: [
                Text(
                  patient.name,
                  style: texts.bodyLarge.copyWith(
                    color: colors.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (patient.isDependant)
                  Text(
                    patient.gender == Gender.female
                        ? 'patients_dependant_female'.tr(namedArgs: holder)
                        : 'patients_dependant_male'.tr(namedArgs: holder),
                    style: texts.caption.copyWith(color: colors.phone),
                  ),
              ],
            ),
            for (var i = 0; i < facts.length; i += 2)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s12,
                children: [
                  Expanded(child: _Fact(facts[i])),
                  Expanded(
                    child: i + 1 < facts.length
                        ? _Fact(facts[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// A small muted label over its value.
class _Fact extends StatelessWidget {
  const _Fact(this.fact);

  final ({String label, String value}) fact;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s2,
        children: [
          Text(
            fact.label,
            style: texts.caption.copyWith(color: context.colors.muted),
          ),
          Text(fact.value, style: texts.body),
        ],
      ),
    );
  }
}
