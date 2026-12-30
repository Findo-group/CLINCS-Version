import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_select.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_switch.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/catalogue.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/week_guard.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/widgets/doctor_text.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/widgets/week_editor.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/times/cubit/times_cubit.dart';

/// «أوقات الأسبوع» on the times page, as the demo draws it: a switch per
/// day, the starts with their number of bookings, and an editor that opens
/// inside the day to choose the time and the number.
class WeekPlanEditor extends StatefulWidget {
  const WeekPlanEditor({
    required this.week,
    required this.cubit,
    required this.onCopied,
    super.key,
  });

  final Week week;
  final TimesCubit cubit;
  final VoidCallback onCopied;

  @override
  State<WeekPlanEditor> createState() => _WeekPlanEditorState();
}

/// The open editor: [from] is null while adding.
typedef _Open = ({int day, int? from});

class _WeekPlanEditorState extends State<WeekPlanEditor> {
  _Open? _open;
  int? _minute;
  int _capacity = 1;
  String? _error;

  void _edit(int day, {int? from}) => setState(() {
    _open = (day: day, from: from);
    _minute = from;
    _capacity = from == null ? 1 : widget.week[day].capacityAt(from);
    _error = null;
  });

  void _close() => setState(() {
    _open = null;
    _error = null;
  });

  void _refused(WeekRefusal refusal) => WeekEditor.refused(context, refusal);

  void _submit() {
    final open = _open;
    if (open == null) return;
    final minute = _minute;
    final error = minute == null
        ? 'times_time_placeholder'.tr()
        : minute != open.from && widget.week[open.day].starts.contains(minute)
        ? 'times_time_exists'.tr()
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final refusal = widget.cubit.saveStart(
      open.day,
      from: open.from,
      minute: minute!,
      capacity: _capacity,
    );
    if (refusal != null) {
      _refused(refusal);
    } else {
      _close();
    }
  }

  void _remove(int day, int minute) {
    final refusal = widget.cubit.removeStart(day, minute);
    if (refusal != null) {
      _refused(refusal);
    } else if (_open == (day: day, from: minute)) {
      _close();
    }
  }

  void _setWorking(int day, {required bool working}) {
    final refusal = widget.cubit.setWorking(day, working: working);
    if (refusal != null) {
      _refused(refusal);
    } else if (working) {
      _edit(day);
    } else if (_open?.day == day) {
      _close();
    }
  }

  void _copySunday() {
    final refusal = widget.cubit.copySunday();
    if (refusal != null) {
      _refused(refusal);
    } else {
      _close();
      widget.onCopied();
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.s8,
    children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppButton(
          label: 'doctor_form_copy_sunday'.tr(),
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.small,
          expand: false,
          onPressed: _copySunday,
        ),
      ),
      for (var day = 0; day < widget.week.length; day++) _day(context, day),
    ],
  );

  Widget _day(BuildContext context, int day) {
    final colors = context.colors;
    final texts = context.texts;
    final value = widget.week[day];
    final name = weekDayName(context, day);
    final open = _open?.day == day ? _open : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.neutralSoft)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s8,
          children: [
            Row(
              spacing: AppSpacing.s10,
              children: [
                AppSwitch(
                  value: value.working,
                  label: 'week_times_works'.tr(namedArgs: {'day': name}),
                  onChanged: (on) => _setWorking(day, working: on),
                ),
                Expanded(
                  child: Text(
                    name,
                    style: texts.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (!value.working)
              Text(
                'week_times_off'.tr(),
                style: texts.caption.copyWith(color: colors.muted),
              )
            else
              Wrap(
                spacing: AppSpacing.s6,
                runSpacing: AppSpacing.s6,
                children: [
                  for (final minute in value.starts)
                    if (open?.from != minute)
                      _Start(
                        time: startLabel(context, minute),
                        capacity: value.capacityAt(minute),
                        onTap: () => _edit(day, from: minute),
                        onDelete: () => _remove(day, minute),
                      ),
                  if (open == null || open.from != null)
                    _AddStart(onTap: () => _edit(day)),
                ],
              ),
            if (value.working && open != null) _editor(context, open),
          ],
        ),
      ),
    );
  }

  Widget _editor(BuildContext context, _Open open) {
    final colors = context.colors;
    final format = AppFormat.of(context);
    // Every quarter hour, and the start being changed if it is off that grid.
    final minutes = <int>{
      for (var m = 0; m < Duration.minutesPerDay; m += 15) m,
      ?open.from,
    }.toList()..sort();
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: context.scheme.primary),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s8,
          children: [
            AppSelect<int>(
              placeholder: 'times_time_placeholder'.tr(),
              options: [for (final m in minutes) (m, startLabel(context, m))],
              value: _minute,
              hasError: _error != null,
              onChanged: (m) => setState(() {
                _minute = m;
                _error = null;
              }),
            ),
            AppSelect<int>(
              placeholder: 'times_capacity'.tr(),
              caption: 'times_capacity'.tr(),
              options: [for (var n = 1; n <= 10; n++) (n, format.number(n))],
              value: _capacity,
              onChanged: (n) => setState(() => _capacity = n),
            ),
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: context.texts.caption.copyWith(color: colors.danger),
                ),
              ),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s6,
              children: [
                AppButton(
                  label: open.from == null
                      ? 'doctors_add'.tr()
                      : 'times_edit_save'.tr(),
                  size: AppButtonSize.small,
                  expand: false,
                  onPressed: _submit,
                ),
                AppButton(
                  label: 'times_edit_cancel'.tr(),
                  variant: AppButtonVariant.neutral,
                  size: AppButtonSize.small,
                  expand: false,
                  onPressed: _close,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One start: tap to change it, × to delete it. The number of bookings
/// shows when it is more than one.
class _Start extends StatelessWidget {
  const _Start({
    required this.time,
    required this.capacity,
    required this.onTap,
    required this.onDelete,
  });

  final String time;
  final int capacity;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: context.scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.badge),
        side: BorderSide(color: colors.controlLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.minTapTarget,
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.s10,
                    end: AppSpacing.s2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.s6,
                    children: [
                      Flexible(
                        child: Text(
                          time,
                          style: context.texts.caption.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                      if (capacity > 1)
                        Flexible(
                          child: StatusBadge(
                            label: 'times_capacity_badge'.plural(
                              capacity,
                              args: [AppFormat.of(context).number(capacity)],
                            ),
                            tone: StatusTone.info,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            container: true,
            button: true,
            label: 'week_times_delete'.tr(),
            child: InkWell(
              onTap: onDelete,
              child: SizedBox(
                width: 32,
                height: AppSizes.minTapTarget,
                child: Icon(AppIcons.close, size: 12, color: colors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «+ إضافة وقت» with the demo's dashed edge.
class _AddStart extends StatelessWidget {
  const _AddStart({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.scheme.primary;
    return CustomPaint(
      foregroundPainter: _DashedEdge(primary),
      child: Material(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.badge),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.badge),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              child: Center(
                widthFactor: 1,
                child: Text(
                  'week_times_add'.tr(),
                  style: context.texts.caption.copyWith(
                    color: primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedEdge extends CustomPainter {
  const _DashedEdge(this.color);

  final Color color;

  static const _dash = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(AppRadius.badge),
        ),
      );
    for (final metric in edge.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash * 2) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdge old) => old.color != color;
}
