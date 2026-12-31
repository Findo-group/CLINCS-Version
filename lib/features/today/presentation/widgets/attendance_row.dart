import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/text/bidi_isolate.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_sheet.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_text.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/attendance_actions.dart';

/// One appointment on Attendance, as in the demo: its time, the patient
/// (and who they depend on), the doctor and speciality, then what can be
/// done: the two buttons once it has started, its status with «تراجع» after
/// a mark made here, or its status and when the buttons come.
class AttendanceRow extends StatelessWidget {
  const AttendanceRow({
    required this.appointment,
    required this.now,
    required this.markedIds,
    super.key,
  });

  final Appointment appointment;
  final DateTime now;

  /// Marked on this screen, so they can be undone.
  final Set<String> markedIds;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final format = AppFormat.of(context);
    final texts = context.texts;
    final colors = context.colors;
    final name = a.isDependant
        ? 'attendance_dependant_line'.tr(
            namedArgs: {
              'name': a.patientName,
              'holder': BidiIsolate.auto(a.holderName!),
            },
          )
        : a.patientName;
    final actions = AttendanceActions.maybe(
      appointment: a,
      now: now,
      // Every marked appointment can be undone (the demo), not only the
      // ones marked on this visit.
      markedIds: a.isMarked && !a.isPhone ? {...markedIds, a.id} : markedIds,
      stretch: true,
      inline: true,
    );
    return Semantics(
      label: appointmentLabel(a, now, format),
      button: true,
      excludeSemantics: true,
      onTap: () => openAppointment(context, a, now),
      child: InkWell(
        onTap: () => openAppointment(context, a, now),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s14,
            vertical: AppSpacing.s12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s10,
            children: [
              Text(
                format.time(a.at),
                textAlign: TextAlign.center,
                style: texts.body.copyWith(
                  color: colors.navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s2,
                children: [
                  Text(
                    name,
                    style: texts.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    doctorLine(a, format),
                    style: texts.caption.copyWith(color: colors.muted),
                  ),
                  if (a.offer case final offer?)
                    StatusBadge(
                      label: offerBadge(offer, format),
                      tone: StatusTone.info,
                    ),
                ],
              ),
              if (actions != null && actions.due)
                actions
              else
                _Status(appointment: a, now: now, undo: actions),
            ],
          ),
        ),
      ),
    );
  }
}

/// The badge of an appointment that is not waiting for a mark, then
/// «تراجع» if it was marked here, or when the buttons come.
class _Status extends StatelessWidget {
  const _Status({
    required this.appointment,
    required this.now,
    required this.undo,
  });

  final Appointment appointment;
  final DateTime now;
  final AttendanceActions? undo;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final (label, tone) = a.isPhone
        ? ('appt_phone_booking'.tr(), StatusTone.phone)
        : appointmentStatus(a, now);
    final waiting = !a.isPhone && a.status == AppointmentStatus.confirmed;
    return Wrap(
      spacing: AppSpacing.s10,
      runSpacing: AppSpacing.s6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatusBadge(label: label, tone: tone, dot: true),
        if (waiting)
          Text(
            'attendance_opens_hint'.tr(),
            style: context.texts.caption.copyWith(color: context.colors.muted),
          ),
        ?undo,
      ],
    );
  }
}
