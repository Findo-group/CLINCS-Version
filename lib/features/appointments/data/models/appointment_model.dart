import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/branches/data/models/branch_model.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';

/// `Appointment` of `clinic-v1.yaml` as `/bootstrap` sends it
/// (docs/api/appointments.md). Open points are in
/// docs/api/BACKEND_QUESTIONS.md.
abstract final class AppointmentModel {
  static const _phonePrefix = 'phone:';

  /// [doctors] by id and [specialities] by (branch id, department id) name
  /// the appointment's doctor and speciality.
  static Appointment fromApi(
    Object? json, {
    required Map<int, LocalizedName> doctors,
    required Map<(int, int), LocalizedName> specialities,
  }) {
    if (json
        case final Map<String, Object?> row &&
            {
              'id': final int id,
              'branchId': final int branchId,
              'day': final String day,
              'time': final String time,
              'status': final String status,
              'patient': final Map<String, Object?> patient,
            }) {
      final doctorId = row['doctorId'] as int?;
      return Appointment(
        id: id.toString(),
        // ASSUMPTION(api): Q-3, the booking number is the id.
        number: id,
        branchId: branchId.toString(),
        // Kuwait wall-clock values, sent as a separate date and time (R2).
        at:
            DateTime.tryParse('${day}T$time') ??
            (throw const FormatException('Invalid appointment time')),
        // Phone bookings in bootstrap are read separately from blocked.
        source: AppointmentSource.app,
        // ASSUMPTION(api): Q-12, Arabic when given, else English.
        patientName: switch (patient['name']) {
          {'ar': final String ar} when ar.trim().isNotEmpty => ar.trim(),
          {'en': final String en} => en.trim(),
          _ => '',
        },
        patientId: _patientKey(patient),
        doctorId: doctorId?.toString(),
        doctorName: doctors[doctorId] ?? _none,
        speciality: specialities[(branchId, row['specialityId'])] ?? _none,
        phone: switch (patient['phone']) {
          final String phone => phone.trim(),
          _ => null,
        },
        civilId: switch (patient['civilId']) {
          final String id when id.trim().isNotEmpty => id.trim(),
          _ => null,
        },
        birthDate: switch (patient['birthDate']) {
          final String date => DateTime.tryParse(date),
          _ => null,
        },
        gender: switch (patient['gender']) {
          'male' => Gender.male,
          'female' => Gender.female,
          _ => null,
        },
        // ASSUMPTION(api): Q-4, the holder and relation are not sent.
        answers: List.unmodifiable([
          for (final item in _list(patient['medical']))
            if (item case {
              'question': final Object? question,
              'answer': final bool answer,
            })
              MedicalAnswer(
                question: BranchModel.bilingual(question).ar,
                yes: answer,
              ),
        ]),
        reports: List.unmodifiable([
          for (final item in _list(patient['reports']))
            if (item case {'name': final String name})
              MedicalReport(title: name, kind: _kind(name)),
        ]),
        cancelReason: switch (row['cancellation']) {
          {'reason': final String reason} => reason,
          _ => null,
        },
        offer: _offer(row['offer']),
        status: _status(status),
        version: row['updatedAt'] as String?,
      );
    }
    throw const FormatException('Invalid clinic appointment');
  }

  /// A phone booking in bootstrap's blocked list carries a patient.
  static Appointment? phoneBookingFromApi(
    Object? json, {
    required Map<int, LocalizedName> doctors,
    required Map<(int, int), LocalizedName> specialities,
  }) {
    if (json case {
      'id': final int id,
      'branchId': final int branchId,
      'doctorId': final int doctorId,
      'day': final String day,
      'time': final String time,
      'patient':
          final Map<String, Object?> patient && {'name': final String name},
    }) {
      final at = DateTime.tryParse('${day}T$time');
      if (at == null) return null;
      return Appointment(
        // Phone and app bookings can have the same numeric id.
        id: phoneBookingKey(id),
        branchId: branchId.toString(),
        doctorId: doctorId.toString(),
        at: at,
        status: AppointmentStatus.confirmed,
        source: AppointmentSource.phone,
        patientName: name,
        doctorName: doctors[doctorId] ?? _none,
        speciality: specialities[(branchId, patient['specialityId'])] ?? _none,
        phone: switch (patient['phone']) {
          final String phone => phone,
          _ => null,
        },
        birthDate: switch (patient['birthDate']) {
          final String date => DateTime.tryParse(date),
          _ => null,
        },
      );
    }
    return null;
  }

  static String phoneBookingKey(int id) => '$_phonePrefix$id';

  static int? phoneBookingId(String id) => id.startsWith(_phonePrefix)
      ? int.tryParse(id.substring(_phonePrefix.length))
      : null;

  /// The contract value of an attendance [status].
  static String statusValue(AppointmentStatus status) => switch (status) {
    AppointmentStatus.confirmed => 'confirmed',
    AppointmentStatus.attended => 'attended',
    AppointmentStatus.notAttended => 'not_attended',
    AppointmentStatus.cancelled => 'cancelled',
  };

  static AppointmentStatus _status(String value) => switch (value) {
    'confirmed' => AppointmentStatus.confirmed,
    'attended' => AppointmentStatus.attended,
    'not_attended' => AppointmentStatus.notAttended,
    'cancelled' => AppointmentStatus.cancelled,
    _ => throw const FormatException('Invalid appointment status'),
  };

  /// Holders and dependants are numbered apart by the server, so the id
  /// alone would merge two people.
  static String? _patientKey(Map<String, Object?> patient) =>
      switch (patient['id']) {
        final int id when id > 0 =>
          patient['isSelf'] == false ? 'dependant:$id' : '$id',
        _ => null,
      };

  /// Null for no offer, or one the app cannot read: the appointment still
  /// loads.
  static BookedOffer? _offer(Object? json) {
    if (json
        case final Map<String, Object?> offer &&
            {'from': final String from, 'to': final String to}) {
      final start = DateTime.tryParse(from);
      final end = DateTime.tryParse(to);
      final title = switch (offer) {
        {'speciality': {'name': final Object? name}} => BranchModel.bilingual(
          name,
        ),
        {'text': final String text} => LocalizedName(ar: text, en: text),
        _ => null,
      };
      if (start == null || end == null || title == null) return null;
      return BookedOffer(
        title: title,
        percent: switch (offer) {
          {'discountType': 'amount'} => null,
          {'discount': final num discount} => discount.toInt(),
          _ => null,
        },
        amount: switch (offer) {
          {'discountType': 'amount', 'discount': final num discount} =>
            discount,
          _ => null,
        },
        services: List.unmodifiable([
          for (final service in _list(offer['services']))
            if (service case {'name': final Object? name})
              BranchModel.bilingual(name),
        ]),
        from: start,
        to: end,
      );
    }
    return null;
  }

  // ASSUMPTION(api): Q-5, the file type is the name's extension.
  static String _kind(String name) {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toUpperCase();
  }

  static List<Object?> _list(Object? value) =>
      value is List<Object?> ? value : const [];

  static const _none = LocalizedName(ar: '', en: '');
}
