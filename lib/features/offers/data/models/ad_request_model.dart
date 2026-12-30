import 'package:urclinic_clinic_app/core/error/app_exception.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/offers/domain/entities/ad_request.dart';
import 'package:urclinic_clinic_app/features/offers/domain/services/ad_check.dart';

abstract final class AdRequestModel {
  static Map<String, Object?> toApi(AdSubmission submission) => {
    'type': switch (submission.type) {
      AdType.banner => 'banner',
      AdType.mostSearched => 'most_searched',
    },
    'start': submission.start.toIso8601String().substring(0, 10),
    'duration': submission.weeks,
    'contactEmail': submission.email,
    'contactPhone': submission.phone,
  };

  static ApiException validation(ApiException error) {
    const fields = {
      'type': AdField.type,
      'start': AdField.start,
      'duration': AdField.duration,
      'contactEmail': AdField.email,
      'contactPhone': AdField.phone,
      'image': AdField.image,
    };
    final message = error.message?.toLowerCase() ?? '';
    return ApiException(
      statusCode: error.statusCode,
      message: error.message,
      code: error.code,
      fieldCodes: {
        if (message.contains('image') && message.contains('dimensions'))
          AdField.image.name: ['dimensions'],
        for (final entry in error.fieldCodes.entries)
          if (fields[entry.key] case final field?) field.name: entry.value,
      },
    );
  }

  /// The contract exposes adRequests as an array of objects. Display only
  /// branch-scoped rows with enough detail to identify the request.
  static Map<String, AdHistory> histories(
    Object? raw,
    Iterable<String> branchIds, {
    Object? places,
    Object? contact,
  }) {
    final booked = _places(places);
    final admin = _contact(contact);
    final requests = <String, List<AdRequest>>{};
    final incomplete = <String>{};
    var unscoped = raw is! List<Object?>;
    if (raw case final List<Object?> rows) {
      for (final row in rows) {
        if (row
            case {'branchId': final int branchId} &&
                final Map<String, Object?> fields) {
          final branch = branchId.toString();
          final request = _fromApi(fields);
          if (request == null) {
            incomplete.add(branch);
          } else {
            (requests[branch] ??= []).add(request);
          }
        } else {
          unscoped = true;
        }
      }
    }
    return Map.unmodifiable({
      for (final branch in branchIds)
        branch: AdHistory(
          requests: List.unmodifiable(requests[branch] ?? const <AdRequest>[]),
          incomplete: unscoped || incomplete.contains(branch),
          places: booked,
          contact: admin,
        ),
    });
  }

  static List<AdPlace> _places(Object? raw) => List.unmodifiable([
    if (raw case final List<Object?> rows)
      for (final row in rows)
        if (row
            case {'type': final Object? type, 'slot': final int slot} &&
                final Map<String, Object?> fields)
          if ((_type(type), _date(fields['from']), _date(fields['to'])) case (
            final AdType kind,
            final DateTime from,
            final DateTime to,
          ))
            AdPlace(type: kind, slot: slot, from: from, to: to),
  ]);

  // ASSUMPTION(api): Q-65, `advertContact` is {whatsapp | wa | phone,
  // email}; the server has sent only null.
  static AdContact _contact(Object? raw) {
    if (raw case final Map<String, Object?> fields) {
      return AdContact(
        phone: _text(fields['whatsapp'] ?? fields['wa'] ?? fields['phone']),
        email: _text(fields['email']),
      );
    }
    return const AdContact();
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static AdType? _type(Object? value) => switch (value) {
    'banner' => AdType.banner,
    'most_searched' => AdType.mostSearched,
    _ => null,
  };

  static AdRequest? _fromApi(Map<String, Object?> fields) {
    final id = fields['id'];
    final type = _type(fields['type']);
    final booked = switch (fields['booked']) {
      final Map<String, Object?> period => period,
      _ => const <String, Object?>{},
    };
    final start = _date(fields['start']);
    final duration = fields['duration'] ?? fields['weeks'];
    if (id is! int ||
        type == null ||
        start == null ||
        duration is! int ||
        duration < 1 ||
        duration > AdRequest.maxWeeks) {
      return null;
    }
    return AdRequest(
      id: id.toString(),
      type: type,
      start: start,
      weeks: duration,
      status: switch (fields['status']) {
        'new' || 'pending' => AdStatus.pending,
        'booked' => AdStatus.booked,
        'declined' || 'not_booked' => AdStatus.declined,
        _ => AdStatus.unknown,
      },
      bookedFrom: _date(booked['from']),
      bookedTo: _date(booked['to']),
      message: _text(fields['adminMessage']),
      requestedOn: _date(fields['requestedOn']),
    );
  }

  static DateTime? _date(Object? value) {
    final parsed = value is String ? DateTime.tryParse(value) : null;
    return parsed == null ? null : dateOnly(parsed);
  }
}
