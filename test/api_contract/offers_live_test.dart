// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Q-58 to Q-63 (docs/api/BACKEND_QUESTIONS.md) asked of the real server.
///
/// Skipped unless an account is given. Use a test account. The first group
/// only reads. The second adds draft offers to one branch, dated far ahead,
/// and deletes them; it never publishes. It runs only when
/// `CLINIC_TEST_WRITE` and `CLINIC_TEST_BRANCH_ID` are set.
///
/// ```powershell
/// $env:CLINIC_TEST_EMAIL = '…'
/// $env:CLINIC_TEST_PASSWORD = '…'
/// $env:CLINIC_TEST_WRITE = '1'
/// $env:CLINIC_TEST_BRANCH_ID = '…'
/// flutter test test/api_contract/offers_live_test.dart -r expanded
/// ```
///
/// The server is `CLINIC_TEST_BASE_URL`, else `env/prod.json`.
///
/// No `TestWidgetsFlutterBinding` here: it would block real requests.
void main() {
  final env = Platform.environment;
  final email = env['CLINIC_TEST_EMAIL'] ?? '';
  final password = env['CLINIC_TEST_PASSWORD'] ?? '';
  final branchId = int.tryParse(env['CLINIC_TEST_BRANCH_ID'] ?? '');
  final skip = email.isEmpty || password.isEmpty
      ? 'Set CLINIC_TEST_EMAIL and CLINIC_TEST_PASSWORD to run.'
      : null;
  final skipWrites = env['CLINIC_TEST_WRITE'] != '1' || branchId == null
      ? 'Set CLINIC_TEST_WRITE=1 and CLINIC_TEST_BRANCH_ID to run.'
      : null;

  group('the real server', skip: skip, () {
    late Dio api;
    String? token;

    Options auth() => Options(
      headers: {'Authorization': 'Bearer $token'},
      validateStatus: (_) => true,
    );

    Future<Map<String, Object?>> bootstrap() async {
      final response = await api.get<Map<String, Object?>>(
        '/bootstrap',
        options: auth(),
      );
      expect(response.statusCode, 200);
      return response.data!;
    }

    List<Map<String, Object?>> rows(Object? list) =>
        (list as List? ?? const []).cast<Map<String, Object?>>();

    setUpAll(() async {
      final baseUrl =
          env['CLINIC_TEST_BASE_URL'] ??
          (jsonDecode(File('env/prod.json').readAsStringSync())
                  as Map<String, Object?>)['BASE_URL']!
              as String;
      api = Dio(
        BaseOptions(baseUrl: baseUrl, headers: {'Accept': 'application/json'}),
      );
      final login = await api.post<Map<String, Object?>>(
        '/login',
        data: {'email': email, 'password': password},
      );
      token = login.data!['token']! as String;
    });

    tearDownAll(() async {
      if (token == null) return;
      await api.post<void>('/logout', options: auth());
    });

    group('reading', () {
      test('Q-58, Q-59, Q-60: what an offer carries', () async {
        final offers = rows((await bootstrap())['offers']);
        for (final offer in offers) {
          print(jsonEncode(offer));
        }
        if (offers.isEmpty) {
          markTestSkipped('No offers: add one on the clinic website first.');
          return;
        }
        const written = {
          'id',
          'branchId',
          'specialityId',
          'text',
          'discount',
          'serviceIds',
          'booked',
          'paused',
          'from',
          'to',
          // Sent since 2026-12-30, not in the contract (Q-58, Q-64).
          'discountType',
          'adminReason',
        };
        final extra = {for (final offer in offers) ...offer.keys}
          ..removeAll(written);
        expect(extra, isEmpty, reason: 'The server sends more: read it.');
        expect(
          {for (final offer in offers) offer['discountType']},
          {'percent'},
          reason: 'Q-64: the app shows every discount as a percentage.',
        );
      });
    });

    group('writing drafts', skip: skipWrites, () {
      final created = <int>{};

      Future<Map<String, Object?>> branch() async => rows(
        (await bootstrap())['branches'],
      ).firstWhere((row) => row['id'] == branchId);

      Future<Map<String, Object?>?> read(int id) async => rows(
        (await bootstrap())['offers'],
      ).where((row) => row['id'] == id).firstOrNull;

      Future<Response<Map<String, Object?>>> send(
        String method,
        String path,
        Map<String, Object?> data,
      ) async => api.request<Map<String, Object?>>(
        '/branches/$branchId/offers$path',
        data: {...data, 'updatedAt': (await branch())['updatedAt']},
        options: auth().copyWith(method: method),
      );

      String day(int ahead) => DateTime.now()
          .toUtc()
          .add(Duration(days: ahead))
          .toIso8601String()
          .substring(0, 10);

      Map<String, Object?> other(String text) => {
        'discount': 1,
        'specialityId': null,
        'serviceIds': <int>[],
        'text': text,
        'from': day(300),
        'to': day(301),
      };

      Future<int> create() async {
        final response = await send('POST', '', other('API test'));
        expect(response.statusCode, 200, reason: '${response.data}');
        final id = response.data!['id']! as int;
        created.add(id);
        return id;
      }

      tearDownAll(() async {
        for (final id in created) {
          final response = await send('DELETE', '/$id', const {});
          if (response.statusCode != 200) {
            print('Delete offer $id by hand: ${response.data}');
          }
        }
      });

      test('Q-62: a new offer is read back before publishing', () async {
        final id = await create();
        expect(await read(id), isNotNull, reason: '/bootstrap hides drafts');
        print(
          'hasUnpublishedChanges: '
          '${(await branch())['hasUnpublishedChanges']}',
        );
      });

      test('Q-61: leaving «أخرى» without `text` clears it', () async {
        final departments = rows(
          ((await branch())['profile']! as Map)['departments'],
        );
        final department = departments
            .where((row) => rows(row['services']).isNotEmpty)
            .firstOrNull;
        if (department == null) {
          markTestSkipped('The branch has no speciality with a service.');
          return;
        }
        final id = await create();
        final response = await send('PUT', '/$id', {
          'discount': 1,
          'specialityId': department['id'],
          'serviceIds': [rows(department['services']).first['id']],
          'from': day(300),
          'to': day(301),
        });
        expect(response.statusCode, 200, reason: '${response.data}');
        final saved = await read(id);
        print(jsonEncode(saved));
        expect(saved?['text'], isNull, reason: 'The old text stays.');
      });

      test('Q-63: a refused offer names its fields', () async {
        final response = await send('POST', '', {
          'discount': 0,
          'specialityId': null,
          'serviceIds': <int>[],
          'from': day(301),
          'to': day(300),
        });
        if (response.data?['id'] case final int id) created.add(id);
        print('${response.statusCode} ${jsonEncode(response.data)}');
        expect(response.statusCode, 422, reason: 'The server accepted it.');
        final errors = response.data!['errors']! as Map;
        final names = {for (final key in errors.keys) '$key'.split('.').first};
        const read = {
          'discount',
          'specialityId',
          'serviceIds',
          'text',
          'from',
          'to',
        };
        expect(
          names.difference(read),
          isEmpty,
          reason: 'The app does not mark these fields.',
        );
      });
    });
  });
}
