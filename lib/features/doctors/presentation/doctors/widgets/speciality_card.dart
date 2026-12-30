import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/catalogue.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/widgets/dashed_button.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/shared/widgets/doctor_text.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/widgets/schedule_parts.dart';

/// What the clinic does inside one speciality (canvas Doctors).
abstract interface class SpecialityActions {
  void toggle(Speciality speciality);
  void addService(Speciality speciality);
  void deleteService(Speciality speciality, Service service);
  void addDoctor(Speciality speciality);
  void edit(DoctorProfile doctor);
  void unlink(Speciality speciality, DoctorProfile doctor);
  void delete(DoctorProfile doctor);
  void deleteSpeciality(Speciality speciality);
}

/// One speciality, as in the demo (R23, R25): its name, how many doctors,
/// «+ إضافة طبيب» and «×»; its services; then its doctors with «تعديل»,
/// «شيل من التخصص» and «حذف». Closing it hides the doctors only.
class SpecialityCard extends StatefulWidget {
  const SpecialityCard({
    required this.speciality,
    required this.catalogue,
    required this.expanded,
    required this.actions,
    super.key,
  });

  final Speciality speciality;
  final Catalogue catalogue;
  final bool expanded;
  final SpecialityActions actions;

  @override
  State<SpecialityCard> createState() => _SpecialityCardState();
}

class _SpecialityCardState extends State<SpecialityCard> {
  /// «×» was tapped while doctors are still in the speciality.
  bool _refused = false;

  @override
  Widget build(BuildContext context) {
    final speciality = widget.speciality;
    final actions = widget.actions;
    final colors = context.colors;
    final texts = context.texts;
    final format = AppFormat.of(context);
    final doctors = widget.catalogue.doctorsIn(speciality.id);
    final name = localName(context, speciality.name);
    final divider = BorderSide(color: colors.neutralSoft);
    return Material(
      color: context.scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: widget.expanded,
            hint: 'doctors_expand'.tr(namedArgs: {'name': name}),
            child: InkWell(
              onTap: () => actions.toggle(speciality),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.minTapTarget,
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 4),
                  child: Row(
                    spacing: AppSpacing.s8,
                    children: [
                      Icon(
                        widget.expanded ? AppIcons.expand : AppIcons.forward,
                        size: 18,
                        color: colors.muted,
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
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            child: Row(
              spacing: AppSpacing.s8,
              children: [
                _CountBadge(
                  label: format.number(doctors.length),
                  semanticLabel: 'doctors_count'.plural(
                    doctors.length,
                    args: [format.number(doctors.length)],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: DashedButton(
                      label: 'doctors_add_doctor'.tr(),
                      semanticLabel: 'doctors_link_title'.tr(
                        namedArgs: {'name': name},
                      ),
                      onTap: () => actions.addDoctor(speciality),
                    ),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'doctors_delete_speciality'.tr(),
                  onPressed: () {
                    if (doctors.isEmpty) {
                      actions.deleteSpeciality(speciality);
                    } else {
                      setState(() => _refused = true);
                    }
                  },
                  icon: const Icon(AppIcons.close, size: 14),
                  style: IconButton.styleFrom(
                    foregroundColor: colors.ink,
                    side: BorderSide(color: colors.controlLine),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.badge),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_refused && doctors.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'doctors_delete_speciality_locked'.tr(),
                  style: texts.caption.copyWith(color: colors.danger),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'doctors_services'.tr(),
                  style: texts.caption.copyWith(color: colors.ink),
                ),
                for (final v in speciality.services)
                  _ServiceTag(
                    label: localName(context, v.name),
                    onDelete: () => actions.deleteService(speciality, v),
                  ),
                DashedButton(
                  label: 'doctors_add_service'.tr(),
                  onTap: () => actions.addService(speciality),
                ),
              ],
            ),
          ),
          if (widget.expanded) ...[
            if (doctors.isEmpty)
              DecoratedBox(
                decoration: BoxDecoration(border: Border(top: divider)),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  child: Text('doctors_no_doctors'.tr(), style: texts.caption),
                ),
              ),
            for (final doctor in doctors)
              DecoratedBox(
                decoration: BoxDecoration(border: Border(top: divider)),
                child: _DoctorRow(
                  doctor: doctor,
                  speciality: speciality,
                  actions: actions,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// How many doctors the speciality has.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.label, required this.semanticLabel});

  final String label;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: true,
    child: Container(
      constraints: const BoxConstraints(minWidth: 32, minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      decoration: BoxDecoration(
        color: context.colors.neutralSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(label, style: context.texts.caption),
      ),
    ),
  );
}

class _ServiceTag extends StatelessWidget {
  const _ServiceTag({required this.label, required this.onDelete});

  final String label;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.s12),
      decoration: BoxDecoration(
        border: Border.all(color: colors.controlLine),
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: context.texts.caption.copyWith(color: colors.ink),
            ),
          ),
          IconButton(
            tooltip: 'doctors_delete_service'.tr(namedArgs: {'name': label}),
            onPressed: onDelete,
            icon: Icon(AppIcons.close, size: 12, color: colors.muted),
          ),
        ],
      ),
    );
  }
}

class _DoctorRow extends StatelessWidget {
  const _DoctorRow({
    required this.doctor,
    required this.speciality,
    required this.actions,
  });

  final DoctorProfile doctor;
  final Speciality speciality;
  final SpecialityActions actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    // A doctor's only speciality can't be unlinked: that is «حذف».
    final canUnlink = doctor.memberships.length > 1;
    ButtonStyle outlined(Color text, Color edge) => OutlinedButton.styleFrom(
      foregroundColor: text,
      side: BorderSide(color: edge),
      minimumSize: const Size(0, AppSizes.minTapTarget),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      textStyle: texts.caption.copyWith(fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s10,
        children: [
          Row(
            spacing: AppSpacing.s12,
            children: [
              _Avatar(doctor: doctor),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctorLabel(context, doctor.name),
                      style: texts.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      localName(context, doctor.title),
                      style: texts.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              OutlinedButton(
                onPressed: () => actions.edit(doctor),
                style: outlined(colors.ink, colors.controlLine),
                child: Text('doctors_edit'.tr()),
              ),
              if (canUnlink)
                OutlinedButton(
                  onPressed: () => actions.unlink(speciality, doctor),
                  style: outlined(colors.ink, colors.controlLine),
                  child: Text('doctors_unlink'.tr()),
                ),
              OutlinedButton(
                onPressed: () => actions.delete(doctor),
                style: outlined(colors.danger, colors.danger),
                child: Text('doctors_delete'.tr()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The doctor's photo, or the first letter of their name.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.doctor});

  final DoctorProfile doctor;

  @override
  Widget build(BuildContext context) {
    final initials = doctorInitials(
      Doctor(id: doctor.id, name: doctor.name, specialities: const []),
      context.locale.languageCode,
    );
    final letter = Center(
      child: Text(
        initials.characters.take(1).toString(),
        style: context.texts.bodyLarge.copyWith(
          color: context.colors.navy,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final url = doctor.photoUrl;
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.colors.primarySoft,
          shape: BoxShape.circle,
        ),
        child: url == null || url.isEmpty
            ? letter
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => letter,
              ),
      ),
    );
  }
}
