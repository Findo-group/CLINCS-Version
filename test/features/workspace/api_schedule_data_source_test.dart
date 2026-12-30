import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/core/error/app_exception.dart';
import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/core/result/result.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/appointments/data/repositories/schedule_repository_impl.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/catalogue.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/workspace/data/datasources/api_schedule_data_source.dart';
import 'package:urclinic_clinic_app/features/workspace/data/datasources/workspace_remote_data_source.dart';

import '../../helpers/fake_http.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ApiScheduleDataSource source;
  late FakeHttpAdapter adapter;

  PhoneBookingRequest request(String key, {DateTime? at}) =>
      PhoneBookingRequest(
        branchId: '1',
        doctorId: '7',
        at: at ?? DateTime(2027, 1, 3, 11),
        speciality: const Speciality(
          id: '4',
          name: LocalizedName(ar: 'تقويم الأسنان', en: 'Orthodontics'),
        ),
        patientName: 'Phone patient',
        birthDate: DateTime(1990, 4, 12),
        phone: '50001234',
        civilId: '012345678901',
        idempotencyKey: key,
      );

  setUp(() async {
    adapter = FakeHttpAdapter((request) {
      expect(request.method, 'GET');
      expect(request.path, '/bootstrap');
      return jsonResponse(200, _bootstrap);
    });
    final (api, session) = await signedInApi(adapter);
    source = ApiScheduleDataSource(
      WorkspaceRemoteDataSource(api, session),
      const _Clock(),
      api,
    );
  });

  test('reads doctors once per branch with their speciality names', () async {
    final doctors = await source.doctors('1');
    expect(doctors.map((doctor) => doctor.id), ['7', '8']);
    expect(doctors.first.specialities.map((item) => item.name.en), [
      'Dentistry',
      'Orthodontics',
    ]);
    expect((await source.doctors('2')).map((doctor) => doctor.id), ['9']);
    expect(adapter.paths, ['/bootstrap']);
  });

  test(
    'projects a fortnight and keeps unconfirmed times separate from bookings',
    () async {
      final days = await source.days('1', '7', DateTime(2027, 1, 3), 14);
      final sunday = days.first;
      expect(days, hasLength(14));
      expect(sunday.date, DateTime(2027, 1, 3));
      expect(sunday.kind, DayKind.working);
      expect(sunday.availabilityKnown, isFalse);
      expect(sunday.freeCount, 0);
      expect(sunday.slots.map((slot) => slot.at.hour), [8, 10, 10, 10, 11, 22]);
      expect(sunday.slots.map((slot) => slot.kind), [
        SlotKind.past,
        SlotKind.booked,
        SlotKind.booked,
        SlotKind.unverified,
        SlotKind.unverified,
        SlotKind.unverified,
      ]);
      expect(
        sunday.slots.map((slot) => slot.appointment?.id).whereType<String>(),
        unorderedEquals(['1', '2']),
      );
      expect(days[1].kind, DayKind.off);
      expect(days[7].kind, DayKind.leave);
      expect(days[7].slots, isEmpty);

      final later = await source.days('1', '7', DateTime(2027, 1, 24), 1);
      expect(later, hasLength(1));
      expect(later.single.slots.single.at, DateTime(2027, 1, 24, 15, 30));
      expect(later.single.slots.single.kind, SlotKind.free);
      expect(adapter.paths, ['/bootstrap']);
    },
  );

  test('the fourth booking fills the 22:00 capacity in the snapshot', () async {
    final date = DateTime(2027, 1, 3);
    final start = DateTime(2027, 1, 3, 22);
    final receipt = {..._receipt, 'time': '22:00'};
    Map<String, Object?> block(int id, {String? name}) => {
      ...receipt,
      'id': id,
      if (name != null) 'patient': {'name': name},
    };
    var booked = false;
    adapter.respond = (request) {
      if (request.path == '/bootstrap') {
        return jsonResponse(200, {
          ..._bootstrap,
          'appointments': [
            _booking(30, time: '22:00'),
            _booking(31, time: '22:00', status: 'cancelled'),
            _booking(32, time: '22:00', doctorId: 8),
          ],
          'blocked': [
            block(30, name: 'Caller A'),
            block(90),
            if (booked) block(6, name: 'Caller B'),
          ],
        });
      }
      expect(request.method, 'POST');
      expect(request.path, '/phone-bookings');
      expect((request.data as Map<String, Object?>)['time'], '22:00');
      booked = true;
      return jsonResponse(201, receipt);
    };

    final before = (await source.days('1', '7', date, 1)).single;
    final open = before.slots.singleWhere(
      (slot) => slot.at == start && slot.kind == SlotKind.free,
    );
    expect(before.availabilityKnown, isTrue);
    expect(open.remainingCapacity, 1);
    expect(before.slots.any((slot) => slot.blockId == '90'), isTrue);

    await source.bookPhone(request('last-place', at: start));
    final after = (await source.days('1', '7', date, 1)).single;
    final full = after.slots.where((slot) => slot.at == start);
    expect(full, hasLength(4));
    expect(full.any((slot) => slot.kind == SlotKind.free), isFalse);
    expect(
      after.slots.singleWhere((slot) => slot.at.hour == 11).remainingCapacity,
      1,
    );
  });

  test(
    'keeps the confirmed booking when the bootstrap refresh fails',
    () async {
      var fetched = false;
      adapter.respond = (request) {
        if (request.path == '/bootstrap') {
          if (fetched) return jsonResponse(503, {'message': 'unavailable'});
          fetched = true;
          return jsonResponse(200, _bootstrap);
        }
        expect(request.method, 'POST');
        expect(request.path, '/phone-bookings');
        expect(request.headers['Idempotency-Key'], 'attempt-a');
        expect(request.data, {
          'branchId': 1,
          'doctorId': 7,
          'day': '2027-01-03',
          'time': '11:00',
          'specialityId': 4,
          'dependantId': null,
          'name': 'Phone patient',
          'birthDate': '1990-04-12',
          'civilId': '012345678901',
          'phone': '50001234',
        });
        return jsonResponse(201, _receipt);
      };

      final appointment = await source.bookPhone(request('attempt-a'));
      expect(appointment.isPhone, isTrue);
      expect(appointment.id, 'phone:6');
      final day = (await source.days('1', '7', DateTime(2027, 1, 3), 1)).single;
      expect(
        day.slots
            .where((slot) => slot.kind == SlotKind.phone)
            .single
            .appointment,
        appointment,
      );
      expect(adapter.paths, ['/bootstrap', '/phone-bookings', '/bootstrap']);
    },
  );

  test('one of two attempts on the same slot receives slot_taken', () async {
    var reserved = false;
    adapter.respond = (request) {
      if (request.path == '/bootstrap') {
        return jsonResponse(200, {
          ..._bootstrap,
          if (reserved)
            'blocked': [
              {
                ..._receipt,
                'patient': {'name': 'Phone patient', 'specialityId': 4},
              },
            ],
        });
      }
      expect(request.path, '/phone-bookings');
      if (reserved) return jsonResponse(409, {'message': 'slot_taken'});
      reserved = true;
      return jsonResponse(201, _receipt);
    };

    final first = source.bookPhone(request('attempt-a'));
    final second = source.bookPhone(request('attempt-b'));
    await expectLater(
      second,
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'slot_taken',
        ),
      ),
    );
    expect((await first).id, 'phone:6');
    final day = (await source.days('1', '7', DateTime(2027, 1, 3), 1)).single;
    expect(
      day.slots.where((slot) => slot.kind == SlotKind.phone),
      hasLength(1),
    );
  });

  // The clinic website closes a time with POST /phone-bookings and
  // {branchId, doctorId, day, time, reason}, no patient (seen 2026-12-30).
  // `clinic-v1.yaml` does not have that body yet (gate ب٢).
  group('a time closed without a patient', () {
    final at = DateTime(2027, 1, 3, 11);

    Future<List<Slot>> slotsAt11() async {
      final day = (await source.days('1', '7', DateTime(2027, 1, 3), 1)).single;
      return day.slots.where((slot) => slot.at == at).toList();
    }

    // Answers with the closed time in the snapshot, and [delete] on opening.
    List<String> withClosedTime(ResponseBody Function() delete) {
      final sent = <String>[];
      adapter.respond = (request) {
        if (request.path == '/bootstrap') {
          return jsonResponse(200, {
            ..._bootstrap,
            'blocked': [_closedTime],
          });
        }
        sent.add('${request.method} ${request.path}');
        return delete();
      };
      return sent;
    }

    test(
      'closing sends the clinic site\'s request, then reads again',
      () async {
        final sent = <String>[];
        adapter.respond = (request) {
          sent.add('${request.method} ${request.path}');
          return request.path == '/bootstrap'
              ? jsonResponse(200, _bootstrap)
              : jsonResponse(201, {
                  'id': 9,
                  'branchId': 1,
                  'doctorId': 7,
                  'day': '2027-01-03',
                  'time': '11:00',
                });
        };
        final result = await ScheduleRepositoryImpl(
          source,
        ).closeSlot('1', '7', at);
        expect(result, isA<Ok<void>>());
        expect(sent.first, 'POST /phone-bookings');
        expect(sent, contains('GET /bootstrap'));
      },
    );

    test('it shows as closed, takes the place and is no booking', () async {
      withClosedTime(emptyResponse);
      final slot = (await slotsAt11()).single;
      expect(slot.kind, SlotKind.closed);
      expect(slot.blockId, '55');
      expect(slot.appointment, isNull);
    });

    test('opening it deletes the record and frees the time', () async {
      final sent = withClosedTime(emptyResponse);
      final result = await ScheduleRepositoryImpl(
        source,
      ).openClosedSlot('1', '7', at, blockId: '55');
      expect(result, isA<Ok<void>>());
      expect(sent, ['DELETE /phone-bookings/55']);
      expect((await slotsAt11()).single.kind, SlotKind.free);
    });

    test('a time already opened on the website ends up open here', () async {
      var openedOnWebsite = false;
      final sent = <String>[];
      adapter.respond = (request) {
        sent.add('${request.method} ${request.path}');
        if (request.path == '/bootstrap') {
          return jsonResponse(200, {
            ..._bootstrap,
            'blocked': [if (!openedOnWebsite) _closedTime],
          });
        }
        return jsonResponse(404, {'message': 'not_found'});
      };
      expect((await slotsAt11()).single.kind, SlotKind.closed);
      openedOnWebsite = true;

      final result = await ScheduleRepositoryImpl(
        source,
      ).openClosedSlot('1', '7', at, blockId: '55');
      expect(result, isA<Ok<void>>());
      expect(sent, [
        'GET /bootstrap',
        'DELETE /phone-bookings/55',
        'GET /bootstrap',
      ]);
      expect((await slotsAt11()).single.kind, SlotKind.free);
    });

    test('a time gone from the snapshot counts as open, unsent', () async {
      expect((await source.days('1', '7', at, 1)).single.freeCount, 0);
      final result = await ScheduleRepositoryImpl(
        source,
      ).openClosedSlot('1', '7', at, blockId: '55');
      expect(result, isA<Ok<void>>());
      expect(adapter.paths, ['/bootstrap']);
    });

    for (final (name, answer, failure) in [
      (
        'a 404',
        () => jsonResponse(404, {'message': 'refused'}),
        isA<NotFoundFailure>(),
      ),
      (
        'a 409',
        () => jsonResponse(409, {'message': 'refused'}),
        isA<ConflictFailure>(),
      ),
      (
        'a 500',
        () => jsonResponse(500, {'message': 'refused'}),
        isA<ServerFailure>(),
      ),
      (
        'no connection',
        () => throw const SocketException('offline'),
        isA<NetworkFailure>(),
      ),
    ]) {
      test('$name on opening is a failure and it stays closed', () async {
        final sent = withClosedTime(answer);
        final result = await ScheduleRepositoryImpl(
          source,
        ).openClosedSlot('1', '7', at, blockId: '55');
        expect((result as Err<void>).failure, failure);
        expect(sent, hasLength(1));
        expect((await slotsAt11()).single.kind, SlotKind.closed);
      });
    }
  });
}

// ASSUMPTION(api): the website's closed time comes back in `blocked[]` with
// the fields it was sent with and no `patient`; the answer was not captured.
const _closedTime = {
  'id': 55,
  'branchId': 1,
  'doctorId': 7,
  'day': '2027-01-03',
  'time': '11:00',
  'reason': 'test',
};

const _receipt = {
  'id': 6,
  'branchId': 1,
  'doctorId': 7,
  'day': '2027-01-03',
  'time': '11:00',
};

class _Clock implements Clock {
  const _Clock();

  @override
  DateTime now() => DateTime(2027, 1, 3, 9);
}

Map<String, Object?> _name(String value) => {'ar': value, 'en': value};

Map<String, Object?> _branch(int id) => {
  'id': id,
  'state': 'active',
  'published': true,
  'hasUnpublishedChanges': false,
  'updatedAt': 'branch-v1',
  'profile': {
    'name': _name('Branch $id'),
    'departments': [
      {'id': 3, 'name': _name('Dentistry'), 'services': <Object?>[]},
      {'id': 4, 'name': _name('Orthodontics'), 'services': <Object?>[]},
    ],
  },
};

Map<String, Object?> _doctor(int id, int branchId) => {
  'id': id,
  'branchId': branchId,
  'name': _name('Doctor $id'),
  'specialities': [3, 4],
  'weekly': [
    {
      'enabled': true,
      'times': ['11:00', '08:00', '10:00', '10:00', '22:00'],
      'capacity': {'22:00': 4},
    },
    for (var index = 1; index < 7; index++)
      {'enabled': false, 'times': <String>[]},
  ],
};

Map<String, Object?> _booking(
  int id, {
  int branchId = 1,
  int doctorId = 7,
  String time = '10:00',
  String status = 'confirmed',
}) => {
  'id': id,
  'branchId': branchId,
  'doctorId': doctorId,
  'day': '2027-01-03',
  'time': time,
  'status': status,
  'patient': {'name': _name('Patient $id')},
};

final _bootstrap = {
  'account': {'name': _name('Clinic'), 'updatedAt': 'account-v1'},
  'branches': [_branch(1), _branch(2)],
  'doctors': [
    {
      ..._doctor(7, 1),
      'exceptions': [
        {'id': 1, 'kind': 'leave', 'from': '2027-01-10', 'to': '2027-01-10'},
        {
          'kind': 'times',
          'day': '2027-01-10',
          'times': ['16:00'],
        },
        {
          'kind': 'times',
          'day': '2027-01-24',
          'times': ['15:30', '15:30'],
        },
      ],
    },
    _doctor(8, 1),
    _doctor(9, 2),
  ],
  'appointments': [
    _booking(1),
    _booking(2),
    _booking(3, time: '11:00', status: 'cancelled'),
    _booking(4, time: '12:00', doctorId: 8),
    _booking(5, time: '13:00', branchId: 2, doctorId: 9),
  ],
  'blocked': [
    {'branchId': 1, 'day': '2027-01-03'},
  ],
};
