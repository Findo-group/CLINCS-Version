import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';

/// «د. فهد الرشيدي» in the app language.
String doctorTitle(BuildContext context, Doctor doctor) => 'sched_doctor_name'
    .tr(namedArgs: {'name': doctor.name.of(context.locale.languageCode)});

String availableSlotLabel(BuildContext context, Slot slot) {
  final remaining = slot.remainingCapacity ?? 1;
  return remaining > 1
      ? 'sched_slot_remaining'.tr(
          namedArgs: {'count': AppFormat.of(context).number(remaining)},
        )
      : 'sched_slot_free'.tr();
}

/// «تقويم الأسنان، طب الأسنان التجميلي».
String doctorSpecialities(BuildContext context, Doctor doctor) => AppFormat.of(
  context,
).list(doctor.specialities.map((s) => s.name.of(context.locale.languageCode)));

/// Two letters for the doctor's circle: the first letter of the first two
/// words, «ال» skipped (canvas «ط١»).
String doctorInitials(Doctor doctor, String languageCode) {
  final words = doctor.name
      .of(languageCode)
      .split(' ')
      .where((w) => w.isNotEmpty);
  String first(String w) {
    final bare = w.startsWith(_article) && w.length > 2 ? w.substring(2) : w;
    return bare.characters.first.toUpperCase();
  }

  return words.take(2).map(first).join();
}

/// The Arabic article, from code points so no Arabic sits in source.
final _article = String.fromCharCodes(const [0x0627, 0x0644]);

/// Fourteen days from today, the day's name over its number (the demo).
/// A date further on is chosen in the field under it (R66).
class DayStrip extends StatelessWidget {
  const DayStrip({
    required this.days,
    required this.selected,
    required this.today,
    required this.onSelect,
    super.key,
  });

  final List<DoctorDay> days;
  final DateTime? selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final format = AppFormat.of(context);
    return Semantics(
      container: true,
      label: 'sched_days_label'.tr(),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.screenGutter,
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [
              for (final day in days)
                _DayChip(
                  label: isSameDay(day.date, today)
                      ? 'sched_today'.tr()
                      : format.weekday(day.date),
                  number: format.number(day.date.day),
                  selected: selected != null && isSameDay(day.date, selected!),
                  semantics: format.date(day.date, withWeekday: true),
                  onTap: () => onSelect(day.date),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.number,
    required this.selected,
    required this.semantics,
    required this.onTap,
  });

  final String label;
  final String number;
  final bool selected;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Semantics(
      button: true,
      selected: selected,
      label: semantics,
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.navy : context.scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: BorderSide(color: selected ? colors.navy : colors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 58, minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s6,
                vertical: AppSpacing.s6,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.s2,
                children: [
                  Text(
                    label,
                    style: texts.micro.copyWith(
                      color: selected ? colors.logoAccent : colors.muted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Text(
                    number,
                    style: texts.title.copyWith(
                      color: selected ? context.scheme.onPrimary : colors.ink,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A label over a framed button that shows the choice and opens its list
/// (the demo's date and doctor fields).
class PickerField extends StatelessWidget {
  const PickerField({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s6,
      children: [
        Text(label, style: texts.caption.copyWith(color: colors.muted)),
        Semantics(
          button: true,
          label: '$label: $value',
          excludeSemantics: true,
          child: Material(
            color: context.scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              side: BorderSide(color: colors.controlLine),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.field),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s14,
                    vertical: AppSpacing.s10,
                  ),
                  child: Row(
                    spacing: AppSpacing.s8,
                    children: [
                      Expanded(
                        child: Text(
                          value,
                          style: texts.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(AppIcons.expand, size: 18, color: colors.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The doctor's initials in a soft blue circle.
class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar({required this.doctor, super.key});

  final Doctor doctor;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        doctorInitials(doctor, context.locale.languageCode),
        style: context.texts.bodyLarge.copyWith(
          color: context.colors.navy,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// The chosen day's starts in three columns, then the colour key
/// (canvas Schedule, R68). Each tile has a word, never colour alone.
class SlotGrid extends StatelessWidget {
  const SlotGrid({required this.slots, required this.onTap, super.key});

  final List<Slot> slots;
  final ValueChanged<Slot> onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.s8;
      final width = (constraints.maxWidth - gap * 2) / 3;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final slot in slots)
            SizedBox(
              width: width,
              child: SlotTile(slot: slot, onTap: () => onTap(slot)),
            ),
        ],
      );
    },
  );
}

/// One start with its booking or availability.
class SlotTile extends StatelessWidget {
  const SlotTile({required this.slot, required this.onTap, super.key});

  final Slot slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final format = AppFormat.of(context);
    final (fill, ink, word) = switch (slot.kind) {
      SlotKind.free => (
        context.scheme.surface,
        colors.success,
        availableSlotLabel(context, slot),
      ),
      SlotKind.past => (
        context.scheme.surface,
        colors.muted,
        'sched_slot_past'.tr(),
      ),
      SlotKind.app || SlotKind.booked => (
        colors.primarySoft,
        context.scheme.primary,
        slot.appointment!.patientName,
      ),
      SlotKind.phone => (
        colors.phoneSoft,
        colors.phone,
        slot.appointment!.patientName,
      ),
      SlotKind.closed => (
        colors.neutralSoft,
        colors.muted,
        'sched_slot_closed'.tr(),
      ),
      SlotKind.unverified => (
        colors.neutralSoft,
        colors.muted,
        'sched_slot_unverified'.tr(),
      ),
    };
    final kindWord = switch (slot.kind) {
      SlotKind.app => 'sched_slot_app'.tr(),
      SlotKind.phone => 'sched_slot_phone'.tr(),
      SlotKind.booked => 'sched_slot_booked'.tr(),
      _ => word,
    };
    final past = slot.kind == SlotKind.past;
    final interactive = !past;
    final tile = Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s6,
        vertical: AppSpacing.s6,
      ),
      decoration: BoxDecoration(
        // A closed tile's fill comes with its stripes.
        color: slot.kind == SlotKind.closed ? null : fill,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: switch (slot.kind) {
          SlotKind.free => Border.all(color: colors.successPulse),
          SlotKind.past => Border.all(color: colors.line),
          _ => null,
        },
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            format.clock(slot.at),
            style: context.texts.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            word,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.micro.copyWith(
              color: ink,
              fontWeight: slot.kind == SlotKind.free
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: interactive,
      enabled: interactive,
      label: 'sched_slot_label'.tr(
        namedArgs: {
          'time': format.time(slot.at),
          'state': slot.appointment == null
              ? kindWord
              : format.list([kindWord, word]),
        },
      ),
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: interactive ? onTap : null,
          child: switch (slot.kind) {
            SlotKind.closed => CustomPaint(
              painter: Stripes(colors.track, colors.neutralSoft),
              child: tile,
            ),
            // The demo fades a start that has passed.
            SlotKind.past => Opacity(opacity: 0.5, child: tile),
            _ => tile,
          },
        ),
      ),
    );
  }
}

/// Diagonal stripes for a closed start, inside its rounded tile.
class Stripes extends CustomPainter {
  const Stripes(this.color, this.background);

  final Color color;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.shortestSide < 20 ? 3 : AppRadius.control),
        ),
      );
    canvas.drawColor(background, BlendMode.src);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 6;
    for (var x = -size.height; x < size.width + size.height; x += 12) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Stripes old) =>
      old.color != color || old.background != background;
}

/// The colour key under the starts: four kinds, as in the demo.
class SlotLegend extends StatelessWidget {
  const SlotLegend({this.availabilityKnown = true, super.key});

  final bool availabilityKnown;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget item(
      String label, {
      Color? fill,
      Color? edge,
      bool striped = false,
    }) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        CustomPaint(
          painter: striped ? Stripes(colors.track, colors.neutralSoft) : null,
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: striped ? null : fill,
              borderRadius: BorderRadius.circular(3),
              border: edge == null ? null : Border.all(color: edge),
            ),
          ),
        ),
        Text(
          label,
          style: context.texts.micro.copyWith(
            color: colors.muted,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpacing.s12,
        runSpacing: AppSpacing.s6,
        children: [
          if (availabilityKnown) ...[
            item('sched_legend_free'.tr(), edge: colors.successPulse),
            item('sched_slot_app'.tr(), fill: colors.primarySoft),
            item('sched_slot_phone'.tr(), fill: colors.phoneSoft),
            item('sched_slot_closed'.tr(), striped: true),
          ] else
            item('sched_slot_booked'.tr(), fill: colors.primarySoft),
        ],
      ),
    );
  }
}
