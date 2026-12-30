import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_select.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_toast.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/empty_state.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/header_layout.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/nested_header.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/page_top.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/segmented_control.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/skeleton.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/cubit/all_appointments_cubit.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/cubit/all_appointments_state.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/widgets/all_appointments_parts.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/widgets/closed_times_sheet.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/widgets/range_list.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/widgets/time_bookings_sheet.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/widgets/timetable_view.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/phone_booking_sheet.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_parts.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_sheets.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_sheet.dart';

/// «كل المواعيد» (canvas AllAppointments, R12, CM-APPT-08a): the whole
/// branch, one day as a table of doctors by times or a range as a list,
/// filtered by speciality and doctor. As in the demo, a booking opens its
/// details, a free start books by phone and a closed one can be opened.
class AllAppointmentsPage extends StatefulWidget {
  const AllAppointmentsPage({
    required this.subtitle,
    this.top,
    this.onRetry,
    this.canBook = true,
    super.key,
  });

  /// "[clinic] – [branch]".
  final String subtitle;

  /// The branch bar, drawn first.
  final Widget? top;
  final VoidCallback? onRetry;

  /// Whether patients can book the branch; a free start books by phone
  /// only then.
  final bool canBook;

  @override
  State<AllAppointmentsPage> createState() => _AllAppointmentsPageState();
}

class _AllAppointmentsPageState extends State<AllAppointmentsPage> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<AllAppointmentsCubit>().refresh(fromServer: true));
  }

  @override
  Widget build(BuildContext context) => HeaderLayout(
    header: NestedHeader(
      title: 'shell_all_appointments'.tr(),
      subtitle: widget.subtitle,
    ),
    body: PageTop(
      top: widget.top,
      child: BlocBuilder<AllAppointmentsCubit, AllAppointmentsState>(
        builder: (context, state) => _Content(
          state: state,
          canBook: widget.canBook,
          onRetry: widget.onRetry ?? context.read<AllAppointmentsCubit>().retry,
        ),
      ),
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.canBook,
    required this.onRetry,
  });

  final AllAppointmentsState state;
  final bool canBook;
  final VoidCallback onRetry;

  /// Stands for «كل …» in a filter: a choice has to be a value.
  static const _all = '';

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AllAppointmentsCubit>();
    final code = context.locale.languageCode;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        SegmentedControl<AllPeriod>(
          semanticLabel: 'all_period_label'.tr(),
          options: [
            (AllPeriod.day, 'all_period_day'.tr()),
            (AllPeriod.range, 'all_period_range'.tr()),
          ],
          selected: state.period,
          onChanged: cubit.setPeriod,
        ),
        const SizedBox(height: AppSpacing.s12),
        if (state.period == AllPeriod.day)
          DayNavigator(
            date: state.date ?? cubit.today,
            today: cubit.today,
            canGoBack: cubit.canGoBack,
            canGoForward: cubit.canGoForward,
            onBack: () => cubit.shiftDay(-1),
            onForward: () => cubit.shiftDay(1),
            onPick: () async {
              final picked = await _pickDate(context, state.date);
              if (picked != null) await cubit.setDate(picked);
            },
          )
        else
          _RangeFields(state: state),
        const SizedBox(height: AppSpacing.s12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s8,
          children: [
            Expanded(
              child: AppSelect<String>(
                placeholder: 'all_speciality'.tr(),
                caption: 'all_speciality'.tr(),
                options: [
                  (_all, 'all_speciality_all'.tr()),
                  for (final s in state.specialities) (s.ar, s.of(code)),
                ],
                value: state.speciality ?? _all,
                onChanged: (v) => cubit.setSpeciality(v == _all ? null : v),
              ),
            ),
            Expanded(
              child: AppSelect<String>(
                placeholder: 'all_doctor'.tr(),
                caption: 'all_doctor'.tr(),
                options: [
                  (_all, 'all_doctor_all'.tr()),
                  for (final d in state.doctorOptions)
                    (d.id, doctorTitle(context, d)),
                ],
                value: state.doctorId ?? _all,
                onChanged: (v) => cubit.setDoctor(v == _all ? null : v),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s14),
        if (state.status == LoadStatus.loading)
          const SkeletonList()
        else if (state.status == LoadStatus.failure)
          EmptyState(
            icon: AppIcons.alert,
            title: state.failure.messageOrUnknown,
            actionLabel: 'common_retry'.tr(),
            onAction: onRetry,
          )
        else if (state.filterDoctors.isEmpty)
          EmptyState(icon: AppIcons.date, title: 'all_no_doctors'.tr())
        else if (state.period == AllPeriod.day)
          _DayResult(state: state, canBook: canBook)
        else
          _RangeResult(state: state),
      ],
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? selected) {
    final cubit = context.read<AllAppointmentsCubit>();
    return showDayPicker(
      context,
      first: cubit.firstDate,
      last: cubit.lastDate,
      today: cubit.today,
      selected: selected,
    );
  }
}

class _RangeFields extends StatelessWidget {
  const _RangeFields({required this.state});

  final AllAppointmentsState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AllAppointmentsCubit>();
    Future<DateTime?> pick(DateTime? selected, {DateTime? first}) =>
        showDayPicker(
          context,
          first: first ?? cubit.firstDate,
          last: cubit.lastDate,
          today: cubit.today,
          selected: selected,
        );
    return Row(
      spacing: AppSpacing.s8,
      children: [
        Expanded(
          child: DateField(
            caption: 'all_from'.tr(),
            date: state.from,
            onTap: () async {
              final d = await pick(state.from);
              if (d != null) await cubit.setFrom(d);
            },
          ),
        ),
        Expanded(
          child: DateField(
            caption: 'all_to'.tr(),
            date: state.to,
            // The calendar starts at «من», as in the demo.
            onTap: () async {
              final d = await pick(state.to, first: state.from);
              if (d != null) await cubit.setTo(d);
            },
          ),
        ),
      ],
    );
  }
}

class _DayResult extends StatelessWidget {
  const _DayResult({required this.state, required this.canBook});

  final AllAppointmentsState state;
  final bool canBook;

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    final rows = state.visibleRows;
    final closed = state.closed.length;
    if (rows.isEmpty) {
      return EmptyState(icon: AppIcons.date, title: 'all_empty_day'.tr());
    }
    final bookings = state.dayBookings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        Row(
          spacing: AppSpacing.s8,
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'all_summary_day'.tr(
                    namedArgs: {
                      'bookings': 'all_bookings'.plural(
                        bookings,
                        args: [format.number(bookings)],
                      ),
                    },
                  ),
                  style: context.texts.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (closed > 0)
              TextButton(
                onPressed: () => showClosedTimes(context),
                child: Text(
                  'all_closed_link'.tr(
                    namedArgs: {'count': format.number(closed)},
                  ),
                ),
              ),
          ],
        ),
        const TimetableLegend(),
        Text(
          'all_hint'.tr(),
          style: context.texts.micro.copyWith(color: context.colors.muted),
        ),
        TimetableView(
          doctors: state.visibleDoctors,
          rows: rows,
          bookingsOf: state.rowBookings,
          canBook: canBook,
          onSlot: (doctor, slot) => _onSlot(context, doctor, slot),
          onGroup: (doctor, at, items, capacity) async {
            final picked = await showTimeBookings(
              context,
              doctor: doctor,
              at: at,
              bookings: items,
              capacity: capacity,
            );
            if (picked != null && context.mounted) {
              await _open(context, picked);
            }
          },
        ),
      ],
    );
  }
}

/// The sheet of one booking, acting through this page's cubit.
Future<void> _open(BuildContext context, Appointment appointment) {
  final cubit = context.read<AllAppointmentsCubit>();
  return openAppointment(context, appointment, cubit.now, actions: cubit);
}

Future<void> _onSlot(BuildContext context, Doctor doctor, Slot slot) async {
  final cubit = context.read<AllAppointmentsCubit>();
  final state = cubit.state;
  final branchId = state.branchId;
  if (branchId == null || state.busy) return;
  switch (slot.kind) {
    case SlotKind.past:
      return;
    case SlotKind.free || SlotKind.unverified:
      // Another time is picked on the table itself, so a taken start keeps
      // no draft.
      await showPhoneBooking(
        context,
        actions: cubit,
        now: () => cubit.now,
        args: PhoneBookingArgs(
          branchId: branchId,
          doctor: doctor,
          at: slot.at,
          availabilityKnown: slot.kind == SlotKind.free,
        ),
      );
    case SlotKind.app || SlotKind.phone || SlotKind.booked:
      await _open(context, slot.appointment!);
    case SlotKind.closed:
      final time = state.closed
          .where((c) => c.doctor.id == doctor.id && c.at == slot.at)
          .firstOrNull;
      // A closed start the server gave no ID cannot be opened.
      if (time == null) return;
      final opened = await showClosedSlot(
        context,
        at: time.at,
        doctor: doctor,
        onOpen: () async {
          final failure = await cubit.openClosed(time);
          if (failure != null && context.mounted) {
            AppToast.show(context, message: failure.localizedMessage);
          }
          return failure == null;
        },
      );
      if (opened && context.mounted) {
        AppToast.show(context, message: 'appt_slot_opened'.tr());
      }
  }
}

class _RangeResult extends StatelessWidget {
  const _RangeResult({required this.state});

  final AllAppointmentsState state;

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    final groups = state.groups;
    if (groups.isEmpty) {
      return EmptyState(icon: AppIcons.date, title: 'all_empty_range'.tr());
    }
    final bookings = state.rangeBookings;
    final days = state.rangeDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            'all_summary_range'.tr(
              namedArgs: {
                'bookings': 'all_bookings'.plural(
                  bookings,
                  args: [format.number(bookings)],
                ),
                'days': 'all_days'.plural(days, args: [format.number(days)]),
              },
            ),
            style: context.texts.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        RangeList(
          groups: groups,
          today: context.read<AllAppointmentsCubit>().today,
          onOpen: (a) => _open(context, a),
        ),
      ],
    );
  }
}
