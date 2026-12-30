import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_toast.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/empty_state.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/page_title.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/skeleton.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/cubit/schedule_cubit.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/cubit/schedule_state.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/pages/phone_booking_page.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_day_section.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_parts.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_sheets.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_sheet.dart';

/// Why the branch has no schedule (canvas Proto): a title and a line.
typedef ScheduleNotice = ({String title, String text});

/// «الجدول» (canvas Schedule, R66–R70): fourteen days, the doctor, and
/// the chosen day's starts with their colour key. A free start books a
/// caller; the others open what they hold.
class SchedulePage extends StatefulWidget {
  const SchedulePage({
    required this.now,
    required this.onOpenPhoneBooking,
    required this.top,
    this.notice,
    super.key,
  });

  final DateTime Function() now;

  /// The branch status bar, drawn first.
  final Widget top;

  /// Opens the phone form for a free start.
  final Future<PhoneBookingResult?> Function(PhoneBookingArgs args)
  onOpenPhoneBooking;

  /// The branch takes no bookings: shown instead of the schedule.
  final ScheduleNotice? notice;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  /// The caller's details after «اختار وقت ثاني» (R69).
  ({String branchId, PhoneDraft draft})? _draft;

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    return BlocConsumer<ScheduleCubit, ScheduleState>(
      listenWhen: (previous, next) => previous.branchId != next.branchId,
      listener: (_, _) => _draft = null,
      builder: (context, state) {
        final children = notice != null
            ? [
                _padded(
                  EmptyState(
                    icon: AppIcons.date,
                    title: notice.title,
                    message: notice.text,
                  ),
                ),
              ]
            : _body(context, state);
        return ListView(
          padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s24),
          children: [
            widget.top,
            _padded(
              PageTitle(
                title: 'shell_tab_schedule'.tr(),
                subtitle: 'sched_subtitle'.tr(),
              ),
            ),
            ...children,
          ],
        );
      },
    );
  }

  static Widget _padded(Widget child, {double top = AppSpacing.s16}) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(
      AppSpacing.screenGutter,
      top,
      AppSpacing.screenGutter,
      0,
    ),
    child: child,
  );

  List<Widget> _body(BuildContext context, ScheduleState state) {
    final cubit = context.read<ScheduleCubit>();
    final firstLoad = state.status == LoadStatus.loading && state.strip.isEmpty;
    if (firstLoad) return [_padded(const ScheduleLoading())];
    if (state.status == LoadStatus.failure) {
      return [
        _padded(
          EmptyState(
            icon: AppIcons.alert,
            title: 'sched_error_title'.tr(),
            message: 'sched_error_text'.tr(),
            actionLabel: 'common_retry'.tr(),
            onAction: cubit.retry,
          ),
        ),
      ];
    }
    final doctor = state.doctor;
    if (doctor == null) {
      return [
        _padded(
          EmptyState(icon: AppIcons.date, title: 'sched_no_doctors'.tr()),
        ),
      ];
    }
    final day = state.day;
    final noTimes =
        day?.kind == DayKind.off &&
        state.strip.every((d) => d.kind == DayKind.off);
    return [
      const SizedBox(height: AppSpacing.s14),
      DayStrip(
        days: state.strip,
        selected: state.date,
        today: cubit.today,
        onSelect: cubit.selectDate,
      ),
      _padded(
        PickerField(
          label: 'sched_pick_date'.tr(),
          value: AppFormat.of(
            context,
          ).date(state.date ?? cubit.today, withWeekday: true, withYear: true),
          onTap: () => _pickDate(context, state),
        ),
        top: AppSpacing.s14,
      ),
      _padded(
        PickerField(
          label: 'sched_doctor'.tr(),
          value: doctorTitle(context, doctor),
          onTap: () => _pickDoctor(context, state),
        ),
        top: AppSpacing.s14,
      ),
      if (day == null || state.status == LoadStatus.loading)
        _padded(const SkeletonBlock(height: 220), top: AppSpacing.s14)
      else if (noTimes)
        _padded(
          EmptyState(
            icon: AppIcons.time,
            title: 'sched_no_times_title'.tr(),
            message: 'sched_no_times_text'.tr(),
          ),
          top: AppSpacing.s14,
        )
      else
        _padded(
          ScheduleDaySection(day: day, onTap: _onSlot),
          top: AppSpacing.s14,
        ),
    ];
  }

  Future<void> _pickDate(BuildContext context, ScheduleState state) async {
    final cubit = context.read<ScheduleCubit>();
    final date = await showSchedulePicker(
      context,
      today: cubit.today,
      selected: state.date,
      maxDays: ScheduleCubit.maxDays,
    );
    if (date != null) await cubit.selectDate(date);
  }

  Future<void> _pickDoctor(BuildContext context, ScheduleState state) async {
    final cubit = context.read<ScheduleCubit>();
    final id = await showDoctorPicker(
      context,
      doctors: state.doctors,
      selectedId: state.doctorId,
    );
    if (id != null) await cubit.selectDoctor(id);
  }

  Future<void> _onSlot(Slot slot) async {
    final cubit = context.read<ScheduleCubit>();
    final doctor = cubit.state.doctor;
    final branchId = cubit.state.branchId;
    if (doctor == null || branchId == null || cubit.state.busy) return;
    switch (slot.kind) {
      case SlotKind.past:
        return;
      case SlotKind.free || SlotKind.unverified:
        final kept = _draft;
        final result = await widget.onOpenPhoneBooking(
          PhoneBookingArgs(
            branchId: branchId,
            doctor: doctor,
            at: slot.at,
            availabilityKnown: slot.kind == SlotKind.free,
            draft: kept?.branchId == branchId ? kept?.draft : null,
          ),
        );
        if (mounted && cubit.state.branchId == branchId) {
          setState(() {
            final draft = result?.draft;
            _draft = draft == null ? null : (branchId: branchId, draft: draft);
          });
        }
      case SlotKind.app || SlotKind.phone || SlotKind.booked:
        await openAppointment(
          context,
          slot.appointment!,
          widget.now(),
          actions: cubit,
          showActions: slot.kind != SlotKind.booked,
        );
      case SlotKind.closed:
        final opened = await showClosedSlot(
          context,
          at: slot.at,
          doctor: doctor,
          onOpen: () async {
            final failure = await cubit.openClosedSlot(
              slot.at,
              blockId: slot.blockId,
            );
            if (failure != null && mounted) {
              AppToast.show(context, message: failure.localizedMessage);
            }
            return failure == null;
          },
        );
        if (opened && mounted) {
          AppToast.show(context, message: 'appt_slot_opened'.tr());
        }
    }
  }
}

/// The chosen day: its name, how many starts are free, then the starts
/// and the key, or why the doctor has none.
