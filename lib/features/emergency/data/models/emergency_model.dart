import 'package:urclinic_clinic_app/features/emergency/domain/entities/emergency_request.dart';

/// An item of `emergencies[]` as `/bootstrap` sends it
/// (docs/api/emergency.md). Open points are in
/// docs/api/BACKEND_QUESTIONS.md.
abstract final class EmergencyModel {
  /// The request, or null for an item the app cannot read, so one bad item
  /// does not stop the whole snapshot.
  static EmergencyRequest? fromApi(Object? json) {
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
      final at = DateTime.tryParse('${day}T$time');
      final parsed = _status(status);
      if (at == null || parsed == null) return null;
      final holder = switch (patient['holder']) {
        final Map<String, Object?> holder => holder,
        _ => const <String, Object?>{},
      };
      return EmergencyRequest(
        id: id.toString(),
        // ASSUMPTION(api): Q-49, the request number is the id.
        number: id,
        branchId: branchId.toString(),
        // Kuwait wall-clock values, sent as a separate date and time (R2).
        at: at,
        status: parsed,
        patientName: _name(patient['name']) ?? '',
        // ASSUMPTION(api): Q-50, the holder is `patient.holder` and the
        // relationship shows as the server sends it.
        holderName: _name(holder['name']),
        holderRelation: _text(holder['relationship']),
        // ASSUMPTION(api): Q-50, a dependant has no phone of its own, so the
        // holder's number is the contact (R57).
        phone: _text(patient['phone']) ?? _text(holder['phone']),
        version: _text(row['updatedAt']),
      );
    }
    return null;
  }

  /// The contract value of a [status].
  static String statusValue(EmergencyStatus status) => switch (status) {
    EmergencyStatus.newRequest => 'new',
    EmergencyStatus.arrived => 'arrived',
    EmergencyStatus.notArrived => 'not_arrived',
  };

  static EmergencyStatus? _status(String value) => switch (value) {
    'new' => EmergencyStatus.newRequest,
    'arrived' => EmergencyStatus.arrived,
    'not_arrived' => EmergencyStatus.notArrived,
    _ => null,
  };

  // ASSUMPTION(api): Q-12, Arabic when given, else English.
  static String? _name(Object? value) => switch (value) {
    {'ar': final String ar} when ar.trim().isNotEmpty => ar.trim(),
    {'en': final String en} when en.trim().isNotEmpty => en.trim(),
    _ => null,
  };

  static String? _text(Object? value) => switch (value) {
    final String text when text.trim().isNotEmpty => text.trim(),
    _ => null,
  };
}
