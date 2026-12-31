import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_sheet.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/text/bidi_isolate.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/widgets/all_appointments_parts.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_parts.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_text.dart';

/// «الحجوزات» (the demo's list for a start booked more than once).
/// Resolves to the booking to open.
Future<Appointment?> showTimeBookings(
  BuildContext context, {
  required Doctor doctor,
  required DateTime at,
  required List<Appointment> bookings,
  required int capacity,
}) {
  final format = AppFormat.of(context);
  return showAppSheet<Appointment>(
    context: context,
    title: 'all_bookings_title'.tr(),
    subtitle: 'phone_subtitle'.tr(
      namedArgs: {
        'doctor': doctorTitle(context, doctor),
        'date': format.date(at, withWeekday: true),
        'time': format.time(at),
      },
    ),
    builder: (_) => TimeBookingsBody(bookings: bookings, capacity: capacity),
  );
}

/// Public for goldens.
class TimeBookingsBody extends StatelessWidget {
  const TimeBookingsBody({
    required this.bookings,
    required this.capacity,
    super.key,
  });

  final List<Appointment> bookings;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    final colors = context.colors;
    final texts = context.texts;
    String detail(Appointment a) => format.list([
      if (a.isPhone) ...[
        'appt_phone_booking'.tr(),
        if (a.phone != null) format.phone(a.phone!),
      ] else ...[
        'appt_title'.tr(namedArgs: {'number': format.number(a.number ?? 0)}),
        if (a.civilId != null)
          '${'appt_civil_id'.tr()} '
              '${BidiIsolate.ltr(format.number(a.civilId!))}',
        if (a.offer case final offer?) offerBadge(offer, format),
      ],
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        Text(
          'all_bookings_of'.tr(
            namedArgs: {
              'n': format.number(bookings.length),
              'c': format.number(capacity),
            },
          ),
          style: texts.body.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          'all_bookings_hint'.tr(),
          style: texts.caption.copyWith(color: colors.muted),
        ),
        for (final a in bookings)
          Semantics(
            button: true,
            child: Material(
              color: context.scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                side: BorderSide(color: colors.controlLine),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.control),
                onTap: () => Navigator.of(context).pop(a),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  child: Row(
                    spacing: AppSpacing.s10,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.s2,
                          children: [
                            Text(
                              a.patientName,
                              style: texts.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              detail(a),
                              style: texts.caption.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: appointmentLook(a).label,
                        tone: appointmentLook(a).tone,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
