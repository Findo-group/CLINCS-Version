import 'package:equatable/equatable.dart';
import 'package:urclinic_clinic_app/core/media/image_upload.dart';

/// R50: a banner, or a place in «الأكثر بحثًا».
enum AdType { banner, mostSearched }

/// R50: only the admin moves a request on.
enum AdStatus { pending, booked, declined, unknown }

typedef AdSubmission = ({
  AdType type,
  DateTime start,
  int weeks,
  String email,
  String phone,
  ImageUpload? image,
});

/// A place of one kind the admin has booked, both days included.
final class AdPlace extends Equatable {
  const AdPlace({
    required this.type,
    required this.slot,
    required this.from,
    required this.to,
  });

  final AdType type;
  final int slot;
  final DateTime from;
  final DateTime to;

  @override
  List<Object?> get props => [type, slot, from, to];
}

/// How the admin is reached about ads; either may be missing.
final class AdContact extends Equatable {
  const AdContact({this.phone, this.email});

  final String? phone;
  final String? email;

  bool get isEmpty => phone == null && email == null;

  @override
  List<Object?> get props => [phone, email];
}

/// What «اطلب إعلان» reads: the branch's requests, every booked place and
/// the admin's contacts.
final class AdHistory extends Equatable {
  const AdHistory({
    this.requests = const [],
    this.incomplete = false,
    this.places = const [],
    this.contact = const AdContact(),
  });

  final List<AdRequest> requests;
  final bool incomplete;
  final List<AdPlace> places;
  final AdContact contact;

  @override
  List<Object?> get props => [requests, incomplete, places, contact];
}

/// A request for an ad for one branch (R50): weeks of seven days from
/// [start]. The admin books it, maybe for another period, or declines it
/// with a message.
final class AdRequest extends Equatable {
  const AdRequest({
    required this.id,
    required this.type,
    required this.start,
    required this.weeks,
    this.status = AdStatus.pending,
    this.bookedFrom,
    this.bookedTo,
    this.message,
    this.requestedOn,
  });

  /// R50: the server takes 1 to 12.
  static const maxWeeks = 12;

  /// The form offers 1 to 4, as the demo.
  static const formWeeks = 4;

  final String id;
  final AdType type;
  final DateTime start;
  final int weeks;
  final AdStatus status;

  /// The period the admin booked, when it differs from the one asked.
  final DateTime? bookedFrom;
  final DateTime? bookedTo;

  /// Why it was declined.
  final String? message;

  /// The day it was sent.
  final DateTime? requestedOn;

  int get days => weeks * DateTime.daysPerWeek;

  /// The last day asked for.
  DateTime get end => DateTime(start.year, start.month, start.day + days - 1);

  @override
  List<Object?> get props => [
    id,
    type,
    start,
    weeks,
    status,
    bookedFrom,
    bookedTo,
    message,
    requestedOn,
  ];
}
