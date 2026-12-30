import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What «العروض» (the demo's `vOffers`) needs from the backend, checked
/// against the backend's own contract file, `clinic-v1.yaml`. No network.
///
/// - "available": must hold, or the page has nothing to read or send.
/// - "open": asked in docs/api/BACKEND_QUESTIONS.md and not in the contract
///   yet. These pass while it is missing. When the backend adds it, the test
///   fails with what to build; then flip it into an "available" check.
///
/// What only a real answer can show is in offers_live_test.dart.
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

  List<String> trimmed(List<String> block) => [
    for (final line in block) line.trim(),
  ];

  List<String> path(String name) => under(contract, '  $name:');

  const offers = '/branches/{branchId}/offers';
  const offer = '/branches/{branchId}/offers/{id}';

  /// The `Offer` item of `/bootstrap`.
  List<String> schema() => under(contract, '    Offer:');

  group('available: the page can read and send', () {
    test('/bootstrap carries the offers with what the card shows', () {
      expect(hasKey(path('/bootstrap'), 'offers'), isTrue);
      for (final key in [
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
      ]) {
        expect(hasKey(schema(), key), isTrue, reason: 'Offer.$key');
      }
    });

    test('an offer can be added, edited, paused and deleted', () {
      final add = inside(path(offers), 'post');
      for (final key in [
        'updatedAt',
        'discount',
        'specialityId',
        'serviceIds',
        'text',
        'from',
        'to',
      ]) {
        expect(hasKey(inside(add, 'requestBody'), key), isTrue, reason: key);
      }
      expect(hasKey(inside(path(offer), 'put'), 'paused'), isTrue);
      expect(hasKey(path(offer), 'delete'), isTrue);
    });
  });

  group('open: asked, not in the contract yet', () {
    test('Q-58: nothing says the admin stopped an offer', () {
      final found = [
        for (final key in ['stoppedByAdmin', 'stoppedAt', 'status'])
          if (hasKey(schema(), key)) key,
      ];
      expect(
        found,
        isEmpty,
        reason: 'The backend now sends $found: show «موقوف من الإدارة».',
      );
    });

    test('Q-59: how `booked` is counted is not written', () {
      expect(trimmed(inside(schema(), 'booked')), [
        'type: integer',
      ], reason: 'The contract now describes `booked`: check the card by it.');
    });

    test('Q-60: an offer carries no creation time to sort by', () {
      expect(
        hasKey(schema(), 'createdAt'),
        isFalse,
        reason: 'Sort the list newest first, as the demo does.',
      );
    });

    test('Q-61: an edit cannot clear the text with null', () {
      final text = trimmed(inside(inside(path(offer), 'put'), 'text'));
      expect(text, contains('type: string'));
      expect(
        text,
        isNot(contains('nullable: true')),
        reason: 'Send "text": null when the offer is no longer «أخرى».',
      );
    });

    test('Q-63: the 422 field names of an offer are not written', () {
      for (final block in [path(offers), path(offer)]) {
        expect(
          trimmed(block).where((line) => line.startsWith('discount.')),
          isEmpty,
          reason: 'Map the documented names in ApiOfferDataSource.',
        );
        expect(
          trimmed(inside(block, '\'422\'')),
          contains(r"$ref: '#/components/schemas/Error'"),
          reason: 'The 422 now has its own shape: check the field names.',
        );
      }
    });
  });
}
