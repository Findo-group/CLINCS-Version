import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_sheet.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_text_field.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_toast.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/text/bidi_isolate.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/appointment_actions.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_text.dart';

/// What closed the details sheet.
enum AppointmentSheetResult {
  cancelled,
  slotOpened,
  attended,
  notAttended,
  attendanceUndone,
}

/// «الأحد ١ نوفمبر، ٧:٣٠ مساءً» in the app language.
String appointmentWhen(Appointment a, AppFormat format) => 'appt_when'.tr(
  namedArgs: {
    'date': format.date(a.at, withWeekday: true),
    'time': format.time(a.at),
  },
);

/// Opens an appointment (the demo's «موعد #N»; «حجز بالتلفون» for a phone
/// booking) and shows the toast for what was done in it. [actions] default
/// to Today's.
Future<void> openAppointment(
  BuildContext context,
  Appointment appointment,
  DateTime now, {
  AppointmentActions? actions,
  bool showActions = true,
}) async {
  final cubit = actions ?? context.read<TodayCubit>();
  final format = AppFormat.of(context);
  final branchName = context
      .read<BranchCubit>()
      .state
      .branches
      .where((branch) => branch.id == appointment.branchId)
      .firstOrNull
      ?.name;
  final result = await showAppSheet<AppointmentSheetResult>(
    context: context,
    title: appointment.isPhone
        ? 'appt_phone_booking'.tr()
        // ASSUMPTION(api): Q-3, the number is the booking's id until the
        // backend sends one of its own (gate ب٤).
        : 'appt_title'.tr(
            namedArgs: {'number': format.number(appointment.number ?? 0)},
          ),
    builder: (_) => RepositoryProvider<AppointmentActions>.value(
      value: cubit,
      child: AppointmentDetails(
        appointment: appointment,
        now: now,
        showActions: showActions,
        branchName: branchName,
      ),
    ),
  );
  if (!context.mounted || result == null) return;
  final name = {'name': appointment.patientName};
  AppToast.show(
    context,
    message: switch (result) {
      AppointmentSheetResult.cancelled => 'cancel_done'.tr(),
      AppointmentSheetResult.slotOpened => 'appt_slot_opened'.tr(),
      AppointmentSheetResult.attended => 'today_marked_attended'.tr(
        namedArgs: name,
      ),
      AppointmentSheetResult.notAttended => 'today_marked_not_attended'.tr(
        namedArgs: name,
      ),
      // ASSUMPTION(design): the demo shows no line after «تراجع».
      AppointmentSheetResult.attendanceUndone => 'all_attendance_undone'.tr(),
    },
  );
}

/// The inside of the sheet (the demo's `shAppt` and `shBlk`): the facts,
/// then the medical file for an app booking, then «إلغاء الموعد» (only for
/// one still to come) or «فتح الوقت» for a phone booking. Public for
/// goldens.
class AppointmentDetails extends StatefulWidget {
  const AppointmentDetails({
    required this.appointment,
    required this.now,
    this.showActions = true,
    this.branchName,
    super.key,
  });

  final Appointment appointment;
  final DateTime now;
  final bool showActions;
  final LocalizedName? branchName;

  @override
  State<AppointmentDetails> createState() => _AppointmentDetailsState();
}

class _AppointmentDetailsState extends State<AppointmentDetails> {
  final _reason = TextEditingController();
  bool _asking = false;
  bool _missing = false;
  bool _busy = false;

  Appointment get _a => widget.appointment;

  /// The demo cancels an appointment that is still to come, not one that
  /// has started (D-027 closed).
  bool get _canCancel =>
      widget.showActions &&
      !_a.isPhone &&
      _a.status == AppointmentStatus.confirmed &&
      !_a.hasStarted(widget.now);

  /// The demo marks a booking from the app once it has started (R16); a
  /// phone booking has no attendance (Q-15).
  bool get _canMark =>
      widget.showActions &&
      !_a.isPhone &&
      _a.status != AppointmentStatus.cancelled &&
      _a.hasStarted(widget.now);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    final format = AppFormat.of(context);
    final busy = _busy ? 'common_loading'.tr() : null;
    final actions = context.read<AppointmentActions>();
    final marker = switch (actions) {
      final AttendanceMarker m when _canMark => m,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        _Facts(
          rows: [
            ('appt_patient'.tr(), a.patientName),
            // Gate ب٣: shown when the backend sends the holder.
            if (a.isDependant)
              (
                'appt_dependant_of'.tr(),
                'appt_holder'.tr(
                  namedArgs: {
                    'holder': a.holderName!,
                    'relation': a.holderRelation ?? '',
                  },
                ),
              ),
            if (!a.isPhone)
              (
                'appt_civil_id'.tr(),
                a.civilId == null
                    ? '—'
                    : BidiIsolate.ltr(format.number(a.civilId!)),
              ),
            (
              'appt_birth_date'.tr(),
              a.birthDate == null
                  ? '—'
                  : format.date(a.birthDate!, withYear: true),
            ),
            ('appt_phone'.tr(), a.phone == null ? '—' : format.phone(a.phone!)),
            if (!a.isPhone) ('appt_doctor'.tr(), appointmentDoctor(a, format)),
            ('appt_when_label'.tr(), appointmentWhen(a, format)),
            if (widget.branchName case final branch?)
              (
                'appt_branch'.tr(),
                BidiIsolate.auto(branch.of(format.languageCode)),
              ),
            if (a.speciality.of(format.languageCode).isNotEmpty)
              ('appt_department'.tr(), a.speciality.of(format.languageCode)),
            if (a.offer case final offer?)
              ('appt_offer_services'.tr(), _offerServices(offer, format)),
          ],
          discount: switch (a.offer) {
            null => null,
            final offer => switch (offerValue(offer, format)) {
              null => null,
              final value => ('appt_offer_discount'.tr(), value),
            },
          },
        ),
        if (!a.isPhone) _MedicalFile(appointment: a),
        if (a.status == AppointmentStatus.cancelled)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(
              label: 'appt_status_cancelled'.tr(),
              tone: StatusTone.danger,
            ),
          ),
        if (marker != null) ...[
          if (a.status != AppointmentStatus.attended)
            AppButton(
              label: 'appt_mark_attended'.tr(),
              variant: AppButtonVariant.success,
              disabledReason: busy,
              showDisabledReason: false,
              onPressed: () => _mark(marker, AppointmentStatus.attended),
            ),
          if (a.status != AppointmentStatus.notAttended)
            AppButton(
              label: 'appt_mark_not_attended'.tr(),
              variant: AppButtonVariant.neutral,
              disabledReason: busy,
              showDisabledReason: false,
              onPressed: () => _mark(marker, AppointmentStatus.notAttended),
            ),
          if (a.isMarked)
            AppButton(
              label: 'common_undo'.tr(),
              variant: AppButtonVariant.tertiary,
              disabledReason: busy,
              showDisabledReason: false,
              onPressed: () => _mark(marker, AppointmentStatus.confirmed),
            ),
        ],
        if (a.isPhone && widget.showActions)
          AppButton(
            label: 'appt_open_slot'.tr(),
            variant: AppButtonVariant.destructiveOutlined,
            disabledReason: busy,
            showDisabledReason: false,
            onPressed: _openSlot,
          ),
        if (_canCancel && !_asking)
          AppButton(
            label: 'appt_cancel'.tr(),
            variant: AppButtonVariant.destructiveOutlined,
            onPressed: () => setState(() => _asking = true),
          ),
        if (_canCancel && _asking) ...[
          AppTextField(
            label: 'cancel_reason_label'.tr(),
            controller: _reason,
            required: true,
            maxLines: 3,
            errorText: _missing ? 'cancel_reason_missing'.tr() : null,
            onChanged: (_) {
              if (_missing) setState(() => _missing = false);
            },
          ),
          AppButton(
            label: 'appt_cancel'.tr(),
            variant: AppButtonVariant.destructiveFilled,
            disabledReason: busy,
            showDisabledReason: false,
            onPressed: _confirmCancel,
          ),
        ],
      ],
    );
  }

  Future<void> _confirmCancel() async {
    if (_reason.text.trim().isEmpty) {
      setState(() => _missing = true);
      return;
    }
    setState(() => _busy = true);
    final failure = await context.read<AppointmentActions>().cancel(
      _a.id,
      _reason.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      AppToast.show(context, message: failure.localizedMessage);
      return;
    }
    Navigator.of(context).pop(AppointmentSheetResult.cancelled);
  }

  Future<void> _mark(AttendanceMarker marker, AppointmentStatus status) async {
    if (_busy) return;
    setState(() => _busy = true);
    final failure = await marker.setAttendance(_a.id, status);
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      AppToast.show(
        context,
        message: failure is ConflictFailure
            ? 'attendance_conflict'.tr()
            : failure.localizedMessage,
      );
      return;
    }
    Navigator.of(context).pop(switch (status) {
      AppointmentStatus.attended => AppointmentSheetResult.attended,
      AppointmentStatus.notAttended => AppointmentSheetResult.notAttended,
      _ => AppointmentSheetResult.attendanceUndone,
    });
  }

  Future<void> _openSlot() async {
    setState(() => _busy = true);
    final failure = await context.read<AppointmentActions>().openPhoneSlot(
      _a.id,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      AppToast.show(context, message: failure.localizedMessage);
      return;
    }
    Navigator.of(context).pop(AppointmentSheetResult.slotOpened);
  }
}

/// The services the offer covers, or the clinic's own words when it has
/// none.
String _offerServices(BookedOffer offer, AppFormat format) {
  final names = offer.services.isEmpty ? [offer.title] : offer.services;
  return format.list([
    for (final name in names) BidiIsolate.auto(name.of(format.languageCode)),
  ]);
}

/// «د. سارة العنزي» for the facts list.
String appointmentDoctor(Appointment a, AppFormat format) =>
    'sched_doctor_name'.tr(
      namedArgs: {
        'name': BidiIsolate.auto(a.doctorName.of(format.languageCode)),
      },
    );

/// The demo's `kv` grid: a muted label, then the value in bold.
class _Facts extends StatelessWidget {
  const _Facts({required this.rows, this.discount});

  final List<(String, String)> rows;

  /// The offer's discount, the last row, in green.
  final (String, String)? discount;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final colors = context.colors;
    TableRow row(String label, String value, {Color? color}) => TableRow(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            end: AppSpacing.s14,
            bottom: AppSpacing.s8,
          ),
          child: Text(
            label,
            style: texts.body.copyWith(color: color ?? colors.muted),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s8),
          child: Text(
            value,
            style: texts.body.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
    return Table(
      columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (final (label, value) in rows) row(label, value),
        if (discount case (final label, final value)?)
          row(label, value, color: colors.success),
      ],
    );
  }
}

/// «الملف الطبي» and «التقارير المرفوعة» in the demo's grey box.
class _MedicalFile extends StatelessWidget {
  const _MedicalFile({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(
        text,
        style: texts.body.copyWith(
          color: colors.navy,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final dash = Text('—', style: texts.caption);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: colors.neutralSoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s6,
        children: [
          heading('appt_medical_title'.tr()),
          if (appointment.answers.isEmpty) dash,
          for (final answer in appointment.answers)
            MergeSemantics(
              child: Row(
                spacing: AppSpacing.s10,
                children: [
                  Expanded(
                    child: Text(
                      answer.question,
                      style: texts.caption.copyWith(color: colors.muted),
                    ),
                  ),
                  Text(
                    answer.yes ? 'appt_answer_yes'.tr() : 'appt_answer_no'.tr(),
                    style: texts.caption.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          heading('appt_reports_title'.tr()),
          if (appointment.reports.isEmpty) dash,
          // ASSUMPTION(design): «فتح» has no target yet, so a report shows
          // by name only, as in the demo (STATUS D-024).
          for (final report in appointment.reports)
            Text(report.title, style: texts.caption),
          Text(
            'appt_medical_note'.tr(),
            style: texts.caption.copyWith(color: colors.muted),
          ),
        ],
      ),
    );
  }
}
