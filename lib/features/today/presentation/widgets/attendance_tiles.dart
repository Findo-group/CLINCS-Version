import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_state.dart';

/// The four counts of Attendance in two rows of two (the demo's tiles): to
/// mark, attended, not attended, and later today.
class AttendanceTiles extends StatelessWidget {
  const AttendanceTiles({required this.counts, super.key});

  final AttendanceCounts counts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final format = AppFormat.of(context);
    Widget tile(String label, int value, {Color? color}) => Expanded(
      child: _Tile(
        label: label,
        value: format.number(value),
        color: color ?? colors.navy,
      ),
    );
    Widget row(List<Widget> tiles) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: tiles,
      ),
    );
    return Semantics(
      container: true,
      label: 'attendance_tiles_label'.tr(),
      child: Column(
        spacing: AppSpacing.s8,
        children: [
          row([
            tile(
              'attendance_tile_pending'.tr(),
              counts.pending,
              color: colors.warning,
            ),
            tile('appt_status_attended'.tr(), counts.attended),
          ]),
          row([
            tile('appt_status_not_attended'.tr(), counts.notAttended),
            tile('attendance_tile_later'.tr(), counts.later),
          ]),
        ],
      ),
    );
  }
}

/// One count: its label over its number, in a framed card.
class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: context.colors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s2,
          children: [
            Text(
              label,
              style: context.texts.caption.copyWith(
                color: context.colors.muted,
              ),
            ),
            Text(value, style: context.texts.headline.copyWith(color: color)),
          ],
        ),
      ),
    ),
  );
}
