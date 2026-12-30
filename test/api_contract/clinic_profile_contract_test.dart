import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What «ملف العيادة» (the demo's `vBranch`) needs from the backend, checked
/// against the backend's own contract file, `clinic-v1.yaml`. No network.
///
/// - "available": must hold, or the page has nothing to read or send.
/// - "open": asked in docs/api/BACKEND_QUESTIONS.md and not in the contract
///   yet. These pass while it is missing. When the backend adds it, the test
///   fails with what to build; then flip it into an "available" check.
///
/// What only a real answer can show (the pictures' addresses and size) is in
/// clinic_profile_live_test.dart.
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

  /// The lines under the first `key:` inside [block].
  List<String> inside(List<String> block, String key) {
    final header = block.where((line) => line.trim() == '$key:').firstOrNull;
    return header == null ? const [] : under(block, header);
  }

  bool hasKey(List<String> block, String key) =>
      block.any((line) => line.trim() == '$key:');

  bool hasLine(List<String> block, String text) =>
      block.any((line) => line.trim() == text);

  List<String> path(String name) => under(contract, '  $name:');

  const media = '/branches/{id}/media/{kind}';

  /// The JSON request of the upload path, not the JSON of its responses.
  List<String> reorderBody() => inside(
    inside(inside(path(media), 'post'), 'requestBody'),
    'application/json',
  );

  group('available: the page can read and send', () {
    test('a branch in /bootstrap carries its pictures and insurers', () {
      final branches = inside(path('/bootstrap'), 'branches');
      for (final key in [
        'profile',
        'logo',
        'photo',
        'insidePhotos',
        'insuranceIds',
      ]) {
        expect(hasKey(branches, key), isTrue, reason: 'branches[].$key');
      }
      final inner = inside(branches, 'insidePhotos');
      for (final key in ['id', 'url']) {
        expect(hasKey(inner, key), isTrue, reason: 'insidePhotos[].$key');
      }
      expect(hasKey(inside(path('/bootstrap'), 'account'), 'logo'), isTrue);
    });

    test('the profile and the insurers can be saved', () {
      final profile = path('/branches/{id}/profile');
      expect(hasKey(profile, 'put'), isTrue);
      for (final key in [
        'name',
        'address',
        'governorateId',
        'areaId',
        'phone',
        'mapsUrl',
        'hours',
      ]) {
        expect(hasKey(profile, key), isTrue, reason: 'profile.$key');
      }
      expect(hasKey(path('/branches/{id}/insurance'), 'put'), isTrue);
    });

    test('logo, branch and gallery pictures can be sent and removed', () {
      final block = path(media);
      for (final kind in ['- logo', '- branch', '- gallery']) {
        expect(hasLine(block, kind), isTrue, reason: kind);
      }
      final upload = inside(inside(block, 'post'), 'multipart/form-data');
      expect(hasKey(upload, 'image'), isTrue);
      expect(hasKey(upload, 'updatedAt'), isTrue);
      expect(hasKey(block, 'delete'), isTrue);
    });

    test('a gallery picture moves one place up or down', () {
      final reorder = reorderBody();
      expect(hasKey(reorder, 'photoId'), isTrue);
      final by = inside(reorder, 'by');
      expect(hasLine(by, '- -1'), isTrue);
      expect(hasLine(by, '- 1'), isTrue);
    });

    test('one upload takes one picture: several are sent one by one', () {
      final upload = inside(inside(path(media), 'post'), 'multipart/form-data');
      expect(hasKey(upload, 'images'), isFalse);
      expect(hasLine(inside(upload, 'image'), 'type: string'), isTrue);
    });
  });

  group('open: asked, not in the contract yet', () {
    test('Q-55: a picture url says nothing about being a full address', () {
      final url = inside(
        inside(inside(path('/bootstrap'), 'branches'), 'insidePhotos'),
        'url',
      );
      expect(
        url.map((line) => line.trim()),
        ['type: string'],
        reason:
            'The contract now describes insidePhotos[].url ($url): update '
            'how the app reads picture addresses, then check it here.',
      );
    });

    test('Q-56: no picture size rule is written', () {
      final rules = [
        for (final line in path(media))
          if (RegExp('2:1|ratio|dimension|width|height').hasMatch(line)) line,
      ];
      expect(
        rules,
        isEmpty,
        reason:
            'The contract now has a size rule $rules: match the picker and '
            'its error to it, then check it here.',
      );
    });

    test('Q-57: there is no path for the account logo', () {
      expect(
        path('/account/logo'),
        isEmpty,
        reason:
            'The account logo has its own path now: send «الشعار» there '
            'unless the branch has its own logo.',
      );
    });

    test('Q-30: a saved map link comes back without its place', () {
      final found = [
        for (final key in ['mapsResolved', 'lat', 'lng'])
          if (hasKey(contract, key)) key,
      ];
      expect(
        found,
        isEmpty,
        reason: 'The backend now sends $found: show «تم تحديد الموقع» by it.',
      );
    });

    test('Q-32: the gallery order cannot be sent in one request', () {
      final reorder = reorderBody();
      expect(hasKey(reorder, 'photoId'), isTrue);
      final found = [
        for (final key in ['ids', 'order', 'photoIds'])
          if (hasKey(reorder, key)) key,
      ];
      expect(
        found,
        isEmpty,
        reason: 'The order can be sent at once ($found): replace the moves.',
      );
    });
  });
}
