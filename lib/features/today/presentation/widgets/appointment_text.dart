import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/core/text/bidi_isolate.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';

/// The badge of an appointment (R11, R64): a started one still
/// "Confirmed" reads «تحتاج حضور».
(String, StatusTone) appointmentStatus(Appointment a, DateTime now) =>
    switch (a.status) {
      AppointmentStatus.confirmed when a.needsAttendance(now) => (
        'appt_status_due'.tr(),
        StatusTone.warning,
      ),
      AppointmentStatus.confirmed => (
        'appt_status_confirmed'.tr(),
        StatusTone.info,
      ),
      AppointmentStatus.attended => (
        'appt_status_attended'.tr(),
        StatusTone.success,
      ),
      AppointmentStatus.notAttended => (
        'appt_status_not_attended'.tr(),
        StatusTone.neutral,
      ),
      AppointmentStatus.cancelled => (
        'appt_status_cancelled'.tr(),
        StatusTone.danger,
      ),
    };

/// «د. سارة العنزي، طب الأسنان العام»: the speciality, never a service
/// (R13).
/// In the interface language; each name is isolated, as the clinic may
/// type them in either language.
String doctorLine(Appointment a, AppFormat format) => 'appt_doctor_line'.tr(
  namedArgs: {
    'doctor': BidiIsolate.auto(a.doctorName.of(format.languageCode)),
    'speciality': BidiIsolate.auto(a.speciality.of(format.languageCode)),
  },
);

/// The discount of an offer, «٢٠٪» or «٧٫٥ د.ك»; null when the server
/// sent no figure.
String? offerValue(BookedOffer offer, AppFormat format) {
  if (offer.percent case final percent?) {
    return 'offers_percent'.tr(namedArgs: {'n': format.number(percent)});
  }
  if (offer.amount case final amount?) {
    return 'appt_offer_amount'.tr(namedArgs: {'n': format.decimal(amount)});
  }
  return null;
}

/// «عرض ٢٠٪» beside a booking made with an offer, as on the clinic website.
String offerBadge(BookedOffer offer, AppFormat format) => 'appt_offer_badge'
    .tr(namedArgs: {'value': offerValue(offer, format) ?? ''})
    .trim();

/// One sentence for screen readers: time, name, doctor, status (plan §12).
String appointmentLabel(Appointment a, DateTime now, AppFormat format) {
  final label = 'appt_row_label'.tr(
    namedArgs: {
      'time': format.time(a.at),
      'name': a.patientName,
      'doctor': doctorLine(a, format),
      'status': appointmentStatus(a, now).$1,
    },
  );
  final offer = a.offer;
  return offer == null
      ? label
      : format.list([label, offerBadge(offer, format)]);
}
