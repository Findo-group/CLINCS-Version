import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/skeleton.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_parts.dart';

/// The chosen day (the demo): its date with how many times it has, then
/// the starts and the colour key, or the one line saying why there are none.
class ScheduleDaySection extends StatelessWidget {
  const ScheduleDaySection({required this.day, required this.onTap, super.key});

  final DoctorDay day;
  final ValueChanged<Slot> onTap;

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    final colors = context.colors;
    final texts = context.texts;
    final date = format.date(day.date, withWeekday: true);
    final working = day.kind == DayKind.working;
    final times = day.slots.map((slot) => slot.at).toSet().length;
    return Semantics(
      container: true,
      label: 'sched_day_label'.tr(namedArgs: {'date': date}),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s14),
        decoration: BoxDecoration(
          color: context.scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: colors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s10,
          children: [
            Row(
              spacing: AppSpacing.s8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      date,
                      style: texts.title.copyWith(color: colors.navy),
                    ),
                  ),
                ),
                if (working)
                  StatusBadge(
                    label: 'sched_times'.plural(
                      times,
                      args: [format.number(times)],
                    ),
                    tone: StatusTone.neutral,
                  ),
              ],
            ),
            if (working) ...[
              // ASSUMPTION(design): the demo has no word for a day whose
              // availability the contract cannot confirm; kept (STATUS).
              if (!day.availabilityKnown)
                Text(
                  'sched_availability_unknown'.tr(),
                  style: texts.caption.copyWith(color: colors.muted),
                ),
              SlotGrid(slots: day.slots, onTap: onTap),
              SlotLegend(availabilityKnown: day.availabilityKnown),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
                child: Text(
                  day.kind == DayKind.leave
                      ? 'sched_leave_title'.tr()
                      : 'sched_off_title'.tr(),
                  textAlign: TextAlign.center,
                  style: texts.caption.copyWith(color: colors.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ScheduleLoading extends StatelessWidget {
  const ScheduleLoading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'sched_loading'.tr(),
    child: const ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s16,
        children: [
          SkeletonBlock(height: 72),
          SkeletonBlock(height: 64),
          SkeletonBlock(height: 260),
        ],
      ),
    ),
  );
}
