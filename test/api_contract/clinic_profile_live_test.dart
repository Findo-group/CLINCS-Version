import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Q-55 and Q-56 (docs/api/BACKEND_QUESTIONS.md) asked of the real server:
/// what address each picture has, whether it opens, and its size.
///
/// Skipped unless an account is given. It signs in, reads `/bootstrap` and
/// the pictures, and signs out. It changes nothing. Use a test account.
///
/// ```powershell
/// $env:CLINIC_TEST_EMAIL = '…'
/// $env:CLINIC_TEST_PASSWORD = '…'
/// flutter test test/api_contract/clinic_profile_live_test.dart -r expanded
/// ```
///
/// The server is `CLINIC_TEST_BASE_URL`, else `env/prod.json`.
///
/// No `TestWidgetsFlutterBinding` here: it would block real requests.
void main() {
  final email = Platform.environment['CLINIC_TEST_EMAIL'] ?? '';
  final password = Platform.environment['CLINIC_TEST_PASSWORD'] ?? '';
  final skip = email.isEmpty || password.isEmpty
      ? 'Set CLINIC_TEST_EMAIL and CLINIC_TEST_PASSWORD to run.'
      : null;

  group('the real server', skip: skip, () {
    late Dio api;
    late String baseUrl;
    String? token;

    /// Where each picture is named in `/bootstrap` → what it says.
    final pictures = <String, String>{};

    setUpAll(() async {
      baseUrl =
          Platform.environment['CLINIC_TEST_BASE_URL'] ??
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
      final body = (await api.get<Map<String, Object?>>(
        '/bootstrap',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      )).data!;

      void keep(String where, Object? url) {
        if (url is String && url.isNotEmpty) pictures[where] = url;
      }

      keep('account.logo', (body['account']! as Map)['logo']);
      for (final branch in body['branches']! as List) {
        final row = branch as Map;
        final id = row['id'];
        keep('branch $id logo', row['logo']);
        keep('branch $id photo', row['photo']);
        for (final photo in (row['insidePhotos'] as List?) ?? const []) {
          keep('branch $id insidePhotos ${(photo as Map)['id']}', photo['url']);
        }
      }
      for (final insurer in (body['insurance'] as List?) ?? const []) {
        keep('insurance ${(insurer as Map)['id']} logo', insurer['logo']);
      }
      for (final MapEntry(:key, :value) in pictures.entries) {
        printOnFailure('$key → $value');
        // ignore: avoid_print
        print('$key → $value');
      }
    });

    tearDownAll(() async {
      if (token == null) return;
      await api.post<void>(
        '/logout',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    });

    /// The picture's bytes, asked without the token, as `Image.network` does.
    Future<Uint8List?> open(String url) async {
      final response = await Dio().getUri<List<int>>(
        Uri.parse(baseUrl).resolve(url),
        options: Options(
          responseType: ResponseType.bytes,
          validateStatus: (_) => true,
        ),
      );
      return response.statusCode == 200
          ? Uint8List.fromList(response.data!)
          : null;
    }

    test('the account has pictures to check', () {
      expect(
        pictures,
        isNotEmpty,
        reason: 'Add a logo and pictures on the clinic website first.',
      );
    });

    // Answered 2026-12-30: the server sends «/storage/…», on its own host.
    test('Q-55: every picture url is https or a /storage/ path', () {
      final other = {
        for (final MapEntry(:key, :value) in pictures.entries)
          if (!value.startsWith('https://') && !value.startsWith('/storage/'))
            key: value,
      };
      expect(
        other,
        isEmpty,
        reason: 'A new kind of address: check how the app reads it.',
      );
    });

    test('Q-55: every picture opens without signing in', () async {
      final closed = <String, String>{};
      for (final MapEntry(:key, :value) in pictures.entries) {
        if (await open(value) == null) closed[key] = value;
      }
      expect(closed, isEmpty);
    });

    test('Q-56: branch and gallery pictures are 2:1', () async {
      final other = <String, String>{};
      for (final MapEntry(:key, :value) in pictures.entries) {
        if (!key.contains('photo') && !key.contains('insidePhotos')) continue;
        final bytes = await open(value);
        if (bytes == null) continue;
        final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        final image = await ui.ImageDescriptor.encoded(buffer);
        final ratio = image.width / image.height;
        if ((ratio - 2).abs() > 0.02) {
          other[key] = '${image.width}×${image.height}';
        }
        image.dispose();
        buffer.dispose();
      }
      expect(other, isEmpty);
    });
  });
}
