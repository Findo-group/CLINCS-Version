import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/offers/domain/entities/ad_request.dart';
import 'package:urclinic_clinic_app/features/offers/domain/services/ad_check.dart';

/// The demo's ad calendar: a day is red when every place of [type] is
/// booked on it, green when one is free; the chosen period is navy. Days
/// before [first] cannot be tapped.
class AdCalendar extends StatefulWidget {
  const AdCalendar({
    required this.places,
    required this.type,
    required this.first,
    required this.start,
    required this.end,
    required this.onSelected,
    super.key,
  });

  final List<AdPlace> places;
  final AdType type;
  final DateTime first;
  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateTime> onSelected;

  @override
  State<AdCalendar> createState() => _AdCalendarState();
}

class _AdCalendarState extends State<AdCalendar> {
  late DateTime _month = _monthOf(widget.start ?? widget.first);

  static DateTime _monthOf(DateTime d) => DateTime(d.year, d.month);

  void _move(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    final colors = context.colors;
    final texts = context.texts;
    final title = '${format.month(_month.month)} ${format.number(_month.year)}';
    // Sunday first.
    final lead = _month.weekday % 7;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'date_picker_previous'.tr(),
              onPressed: _month.isAfter(_monthOf(widget.first))
                  ? () => _move(-1)
                  : null,
              icon: const Icon(AppIcons.back, size: 20),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: texts.title.copyWith(color: colors.navy),
              ),
            ),
            IconButton(
              tooltip: 'date_picker_next'.tr(),
              onPressed: () => _move(1),
              icon: const Icon(AppIcons.forward, size: 20),
            ),
          ],
        ),
        Table(
          children: [
            TableRow(
              children: [
                for (final day in [
                  'date_short_sunday',
                  'date_short_monday',
                  'date_short_tuesday',
                  'date_short_wednesday',
                  'date_short_thursday',
                  'date_short_friday',
                  'date_short_saturday',
                ])
                  ExcludeSemantics(
                    child: Text(
                      day.tr(),
                      textAlign: TextAlign.center,
                      style: texts.label.copyWith(color: colors.muted),
                    ),
                  ),
              ],
            ),
            for (var week = 0; week * 7 < lead + days; week++)
              TableRow(
                children: [
                  for (var col = 0; col < 7; col++)
                    _cell(context, week * 7 + col - lead + 1, days),
                ],
              ),
          ],
        ),
        Wrap(
          spacing: AppSpacing.s14,
          runSpacing: AppSpacing.s6,
          children: [
            _Legend(color: colors.dangerSoft, label: 'ads_legend_taken'.tr()),
            _Legend(color: colors.successSoft, label: 'ads_legend_free'.tr()),
            _Legend(color: colors.navy, label: 'ads_legend_yours'.tr()),
          ],
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, int day, int days) {
    if (day < 1 || day > days) return const SizedBox(height: 44);
    final colors = context.colors;
    final format = AppFormat.of(context);
    final date = DateTime(_month.year, _month.month, day);
    final past = date.isBefore(dateOnly(widget.first));
    final full = !past && adDayFull(widget.places, widget.type, date);
    final start = widget.start;
    final end = widget.end;
    final chosen =
        start != null &&
        end != null &&
        !date.isBefore(start) &&
        !date.isAfter(end);
    final (fill, ink) = switch ((past, full, chosen)) {
      (true, _, _) => (Colors.transparent, colors.disabled),
      (_, true, _) => (colors.dangerSoft, colors.danger),
      (_, _, true) => (colors.navy, context.scheme.onPrimary),
      _ => (colors.successSoft, colors.ink),
    };
    final enabled = !past && !full;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: chosen,
        label: [
          format.date(date, withWeekday: true),
          if (full) 'ads_legend_taken'.tr(),
        ].join(' '),
        excludeSemantics: true,
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            // A booked day inside the chosen period.
            side: full && chosen
                ? BorderSide(color: colors.danger, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.control),
            onTap: enabled ? () => widget.onSelected(date) : null,
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text(
                  format.number(day),
                  style: context.texts.body.copyWith(color: ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.s6,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const SizedBox.square(dimension: 14),
      ),
      Text(label, style: context.texts.label),
    ],
  );
}
