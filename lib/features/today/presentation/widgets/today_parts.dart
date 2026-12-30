import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_toast.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/appointment_row.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/grouped_card.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/emergency/domain/entities/emergency_request.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_sheet.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_text.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/attendance_actions.dart';

/// A section heading with an optional link at the end (canvas Today).
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    this.color,
    this.dot = false,
    this.linkLabel,
    this.onLink,
    super.key,
  });

  final String title;
  final Color? color;

  /// The red dot before «طوارئ جديدة».
  final bool dot;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.colors.navy;
    return Row(
      spacing: AppSpacing.s8,
      children: [
        if (dot)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
          ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: context.texts.body.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        if (linkLabel != null) TextLink(label: linkLabel!, onTap: onLink!),
      ],
    );
  }
}

/// A short text link with a 44 tap area.
class TextLink extends StatelessWidget {
  const TextLink({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.badge),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.minTapTarget,
          minWidth: AppSizes.minTapTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: context.texts.caption.copyWith(
                color: context.scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The five counters (the demo): three on the first row, two on the
/// second. Each opens its list; zero shows «٠» (R34).
class TodaySummary extends StatelessWidget {
  const TodaySummary({
    required this.booked,
    required this.attendance,
    required this.emergencies,
    required this.cancelled,
    required this.closed,
    required this.onBooked,
    required this.onAttendance,
    required this.onEmergencies,
    required this.onCancelled,
    required this.onClosed,
    super.key,
  });

  final int booked;
  final int attendance;
  final int emergencies;
  final int cancelled;
  final int closed;
  final VoidCallback onBooked;
  final VoidCallback onAttendance;
  final VoidCallback onEmergencies;
  final VoidCallback onCancelled;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final format = AppFormat.of(context);
    Widget row(List<Widget> cards) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          for (final card in cards) Expanded(child: card),
          // The second row has two cards: the third column stays empty.
          for (var i = cards.length; i < 3; i++) const Spacer(),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: 'today_summary_label'.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          row([
            _Counter(
              value: format.number(booked),
              label: 'today_count_booked'.tr(),
              color: colors.navy,
              onTap: onBooked,
            ),
            _Counter(
              value: format.number(attendance),
              label: 'today_count_attendance'.tr(),
              color: colors.warning,
              onTap: onAttendance,
            ),
            _Counter(
              value: format.number(emergencies),
              label: 'today_count_emergencies'.tr(),
              color: colors.danger,
              onTap: onEmergencies,
            ),
          ]),
          row([
            _Counter(
              value: format.number(cancelled),
              label: 'today_cancelled'.tr(),
              color: colors.navy,
              onTap: onCancelled,
            ),
            _Counter(
              value: format.number(closed),
              label: 'today_closed'.tr(),
              color: colors.navy,
              onTap: onClosed,
            ),
          ]),
        ],
      ),
    );
  }
}

/// One framed counter: the number over its label, text at the start.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: context.scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: context.colors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s2,
            children: [
              Text(value, style: context.texts.headline.copyWith(color: color)),
              Text(
                label,
                style: context.texts.caption.copyWith(
                  color: context.colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The first two new emergency requests, newest first (R64), each with
/// "Arrived" / "Did not arrive" (R71).
///
/// Waits for the backend (docs/api/BACKEND_REQUIREMENTS.md, item 5): the
/// demo shows «#number», the phone and the time with a «جديد» badge. Kept
/// as it is until the reply; then only this card changes.
class NewEmergencies extends StatelessWidget {
  const NewEmergencies({
    required this.requests,
    required this.now,
    required this.onOpenAll,
    super.key,
  });

  final List<EmergencyRequest> requests;
  final DateTime now;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final format = AppFormat.of(context);
    final saving = context.select(
      (TodayCubit cubit) => cubit.state.savingEmergency,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s6,
      children: [
        SectionHeading(
          title: 'today_count_emergencies'.tr(),
          color: colors.danger,
          dot: true,
          linkLabel: 'today_emergencies_all'.tr(),
          onLink: onOpenAll,
        ),
        GroupedCard(
          children: [
            for (final r in requests.take(2))
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s14),
                child: Row(
                  spacing: AppSpacing.s8,
                  children: [
                    Expanded(
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.s2,
                          children: [
                            Text(
                              // A dependant's request carries «(تابع)».
                              r.holderName == null
                                  ? r.patientName
                                  : '${r.patientName} '
                                        '${'today_emergency_dependant'.tr()}',
                              style: context.texts.bodyLarge.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'today_emergency_meta'.tr(
                                namedArgs: {
                                  'number': format.number(r.number),
                                  'time': format.time(r.at),
                                },
                              ),
                              style: context.texts.caption,
                            ),
                          ],
                        ),
                      ),
                    ),
                    AppButton(
                      label: 'today_emergency_arrived'.tr(),
                      variant: AppButtonVariant.success,
                      size: AppButtonSize.small,
                      expand: false,
                      disabledReason: saving.contains(r.id)
                          ? 'common_loading'.tr()
                          : null,
                      showDisabledReason: false,
                      onPressed: () =>
                          _mark(context, r, EmergencyStatus.arrived),
                    ),
                    AppButton(
                      label: 'today_emergency_not_arrived'.tr(),
                      variant: AppButtonVariant.neutral,
                      size: AppButtonSize.small,
                      expand: false,
                      disabledReason: saving.contains(r.id)
                          ? 'common_loading'.tr()
                          : null,
                      showDisabledReason: false,
                      onPressed: () =>
                          _mark(context, r, EmergencyStatus.notArrived),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _mark(
    BuildContext context,
    EmergencyRequest request,
    EmergencyStatus status,
  ) async {
    final cubit = context.read<TodayCubit>();
    final failure = await cubit.setEmergency(request.id, status);
    if (!context.mounted) return;
    final name = {'name': request.patientName};
    AppToast.show(
      context,
      message:
          failure?.localizedMessage ??
          (status == EmergencyStatus.arrived
              ? 'today_emergency_marked_arrived'.tr(namedArgs: name)
              : 'today_emergency_marked_not_arrived'.tr(namedArgs: name)),
      // Undo returns it to "new" (canvas Today).
      onUndo: failure == null
          ? () => cubit.setEmergency(request.id, EmergencyStatus.newRequest)
          : null,
    );
  }
}

/// One appointment in a list: tap for details, attendance under it.
class TodayAppointmentRow extends StatelessWidget {
  const TodayAppointmentRow({
    required this.appointment,
    required this.now,
    required this.markedIds,
    this.stretchActions = false,
    this.note,
    super.key,
  });

  final Appointment appointment;
  final DateTime now;
  final Set<String> markedIds;
  final bool stretchActions;

  /// Replaces the phone-booking line (Attendance: when marking opens).
  final String? note;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final format = AppFormat.of(context);
    final (label, tone) = appointmentStatus(a, now);
    return AppointmentRow(
      time: format.clock(a.at),
      period: format.period(a.at),
      name: a.patientName,
      detail: doctorLine(a, format),
      note: note ?? (a.isPhone ? 'appt_phone_booking'.tr() : null),
      noteIsPhone: note == null && a.isPhone,
      statusLabel: label,
      statusTone: tone,
      semanticLabel: appointmentLabel(a, now, format),
      actions: AttendanceActions.maybe(
        appointment: a,
        now: now,
        markedIds: markedIds,
        stretch: stretchActions,
      ),
      onTap: () => openAppointment(context, a, now),
    );
  }
}
