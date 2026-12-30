import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the Schedule screens (the demo's Schedule, phone booking, closed
/// time, appointment details) need from the backend, checked against the
/// backend's own contract file, `clinic-v1.yaml`. No network.
///
/// - "available": must hold, or the screen has nothing to read or send.
/// - "gaps": the demo needs it and the contract does not have it yet
///   (docs/api/BACKEND_REQUIREMENTS.md). These pass while it is missing.
///   When the backend adds it, the test fails with the item to build; then
///   flip it into an "available" check.
///
/// The contract is replaced by the backend's newer file when it sends one;
/// run this test again then.
void main() {
  late final List<String> contract;

  setUpAll(() {
    final file = File('clinic-v1.yaml');
    expect(file.existsSync(), isTrue, reason: 'clinic-v1.yaml is missing');
    contract = file.readAsLinesSync();
  });

  /// The lines under [header] (an exact line, its indent included) up to
  /// the next line at the same indent or less.
  List<String> under(List<String> from, String header) {
    final start = from.indexWhere((line) => line == header);
    if (start < 0) return const [];
    final indent = header.length - header.trimLeft().length;
    final out = <String>[];
    for (var i = start + 1; i < from.length; i++) {
      final line = from[i];
      if (line.trim().isEmpty) continue;
      if (line.length - line.trimLeft().length <= indent) break;
      out.add(line);
    }
    return out;
  }

  bool hasKey(List<String> block, String key) =>
      block.any((line) => line.trim() == '$key:');

  bool isRequired(List<String> block, String key) =>
      block.any((line) => line.trim() == '- $key');

  List<String> path(String name) => under(contract, '  $name:');
  List<String> schema(String name) => under(contract, '    $name:');

  group('available: the Schedule screens can read and send', () {
    test('GET /bootstrap carries appointments, blocked and doctors', () {
      final bootstrap = path('/bootstrap');
      expect(hasKey(bootstrap, 'get'), isTrue);
      for (final key in ['appointments', 'blocked', 'doctors']) {
        expect(hasKey(bootstrap, key), isTrue, reason: '/bootstrap.$key');
      }
    });

    test('an appointment has its day, time, doctor, status and patient', () {
      final appointment = schema('Appointment');
      expect(appointment, isNotEmpty);
      for (final key in [
        'day',
        'time',
        'doctorId',
        'specialityId',
        'status',
        'updatedAt',
        'patient',
        'cancellation',
      ]) {
        expect(hasKey(appointment, key), isTrue, reason: 'Appointment.$key');
      }
      for (final key in [
        'name',
        'civilId',
        'birthDate',
        'phone',
        'medical',
        'reports',
      ]) {
        expect(
          hasKey(appointment, key),
          isTrue,
          reason: 'Appointment.patient.$key',
        );
      }
    });

    test('a doctor has specialities, a weekly plan and exceptions', () {
      final doctor = schema('Doctor');
      for (final key in ['specialities', 'weekly', 'exceptions']) {
        expect(hasKey(doctor, key), isTrue, reason: 'Doctor.$key');
      }
    });

    test('the weekly plan and a leave can be saved; capacity is sent', () {
      final weekly = path('/branches/{branchId}/doctors/{id}/weekly');
      expect(hasKey(weekly, 'put'), isTrue);
      expect(hasKey(weekly, 'capacity'), isTrue);
      final exceptions = path('/branches/{branchId}/doctors/{id}/exceptions');
      expect(hasKey(exceptions, 'post'), isTrue);
    });

    test('a phone booking is created, and its place can be released', () {
      final create = path('/phone-bookings');
      expect(hasKey(create, 'post'), isTrue);
      for (final key in [
        'branchId',
        'doctorId',
        'day',
        'time',
        'specialityId',
        'name',
        'birthDate',
        'phone',
      ]) {
        expect(isRequired(create, key), isTrue, reason: 'body.$key');
      }
      // «هالوقت انحجز، اختر وقت ثاني».
      expect(create.any((l) => l.trim() == "'409':"), isTrue);
      expect(hasKey(path('/phone-bookings/{id}'), 'delete'), isTrue);
    });

    test('an appointment can be cancelled', () {
      expect(hasKey(path('/appointments/cancel'), 'post'), isTrue);
    });
  });

  group('gaps: the demo needs it, the contract does not have it yet', () {
    test('gate ب١: the civil ID is still required for a phone booking', () {
      expect(
        isRequired(path('/phone-bookings'), 'civilId'),
        isTrue,
        reason:
            'The backend made civilId optional: drop the field from the '
            'phone form (gate ب١), then turn this into an available check.',
      );
    });

    test(
      'gate ب٢: there is still no way to close a time without a patient',
      () {
        final closing = [
          for (final line in contract)
            if (RegExp(r'^  /\S*(block|clos)\S*:$').hasMatch(line)) line,
        ];
        final bookingBody = path('/phone-bookings');
        final hasFlag = [
          'closed',
          'withoutPatient',
          'blocked',
          // The clinic website already sends {branchId, doctorId, day, time,
          // reason} and no patient (seen 2026-12-30).
          'reason',
        ].any((key) => hasKey(bookingBody, key));
        expect(
          closing.isEmpty && !hasFlag && isRequired(bookingBody, 'name'),
          isTrue,
          reason:
              'The backend can now close a time without a patient '
              '(${closing.join(', ')}): enable «تسكير الوقت بدون حجز» '
              '(gate ب٢), then turn this into an available check.',
        );
      },
    );

    test('gate ب٣: an appointment still has no holder of a dependant', () {
      final appointment = schema('Appointment');
      final found = [
        for (final key in ['holder', 'holderName', 'relation', 'dependant'])
          if (hasKey(appointment, key)) key,
      ];
      expect(
        found,
        isEmpty,
        reason:
            'The backend now sends $found on an appointment: show «تابع لـ» '
            '(gate ب٣), then turn this into an available check.',
      );
    });

    test('gate ب٤: an appointment still has no number of its own', () {
      final appointment = schema('Appointment');
      final found = [
        for (final key in ['no', 'number', 'reference'])
          if (hasKey(appointment, key)) key,
      ];
      expect(
        found,
        isEmpty,
        reason:
            'The backend now sends $found on an appointment: use it in '
            '«موعد #» (gate ب٤), then turn this into an available check.',
      );
    });
  });
}
