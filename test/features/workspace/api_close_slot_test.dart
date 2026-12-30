import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/core/error/app_exception.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/workspace/data/datasources/api_schedule_data_source.dart';
import 'package:urclinic_clinic_app/features/workspace/data/datasources/workspace_remote_data_source.dart';

import '../../helpers/fake_http.dart';

/// «تسكير الوقت بدون حجز»: the request the clinic site sends to close a
/// time without a patient (`POST /phone-bookings` with a reason and no
/// patient). The real server is not called; a fake adapter answers.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHttpAdapter adapter;
  late ApiScheduleDataSource source;
  final requests = <({String method, String path, Object? body})>[];

  setUp(() async {
    requests.clear();
    adapter = FakeHttpAdapter((request) {
      requests.add((
        method: request.method,
        path: request.path,
        body: request.data,
      ));
      if (request.path == '/bootstrap') {
        // The refresh after a change; it must not change the outcome.
        return jsonResponse(500, {'message': 'unavailable'});
      }
      return jsonResponse(201, {
        'id': 9,
        'branchId': 1,
        'doctorId': 2,
        'day': '2026-12-30',
        'time': '20:00',
      });
    });
    final (api, session) = await signedInApi(adapter);
    source = ApiScheduleDataSource(
      WorkspaceRemoteDataSource(api, session),
      const _Clock(),
      api,
    );
  });

  test('closing a time sends the branch, doctor, day, time and a reason', () {
    return source.closeSlot('1', '2', DateTime(2026, 12, 30, 20)).then((_) {
      final close = requests.first;
      expect(close.method, 'POST');
      expect(close.path, '/phone-bookings');
      expect(close.body, {
        'branchId': 1,
        'doctorId': 2,
        'day': '2026-12-30',
        'time': '20:00',
        'reason': ApiScheduleDataSource.closeReason,
      });
    });
  });

  test('closing carries no patient: no name, phone or civil ID', () async {
    await source.closeSlot('1', '2', DateTime(2026, 12, 30, 20));
    final body = requests.first.body! as Map<String, Object?>;
    for (final key in ['name', 'phone', 'civilId', 'birthDate']) {
      expect(body.containsKey(key), isFalse, reason: key);
    }
  });

  test('the schedule is read again after the time is closed', () async {
    await source.closeSlot('1', '2', DateTime(2026, 12, 30, 20));
    expect(requests.map((r) => r.path), ['/phone-bookings', '/bootstrap']);
  });

  test('a time booked first is refused with its 409', () async {
    adapter.respond = (request) => jsonResponse(409, {'message': 'slot_taken'});
    await expectLater(
      source.closeSlot('1', '2', DateTime(2026, 12, 30, 20)),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
    );
  });
}

class _Clock implements Clock {
  const _Clock();

  @override
  DateTime now() => DateTime(2026, 12, 30, 9);
}
