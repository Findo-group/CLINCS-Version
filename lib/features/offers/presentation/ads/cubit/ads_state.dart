import 'package:equatable/equatable.dart';
import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/core/media/image_upload.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/features/offers/domain/entities/ad_request.dart';
import 'package:urclinic_clinic_app/features/offers/domain/services/ad_check.dart';

final class AdsState extends Equatable {
  const AdsState({
    this.status = LoadStatus.loading,
    this.branchId,
    this.requests = const [],
    this.type = AdType.banner,
    this.start,
    this.weeks,
    this.email = '',
    this.phone = '',
    this.image,
    this.gaps = const {},
    this.historyIncomplete = false,
    this.places = const [],
    this.contact = const AdContact(),
    this.formRevision = 0,
    this.sending = false,
    this.sent = false,
    this.failure,
  });

  final LoadStatus status;
  final String? branchId;

  /// «طلباتي», newest first.
  final List<AdRequest> requests;
  final AdType type;
  final DateTime? start;
  final int? weeks;
  final String email;
  final String phone;
  final ImageUpload? image;
  final Map<AdField, AdGap> gaps;
  final bool historyIncomplete;

  /// Every booked place, for the calendar.
  final List<AdPlace> places;
  final AdContact contact;
  final int formRevision;
  final bool sending;

  /// «انرسل الطلب للإدارة» shows in place of the form until «طلب جديد».
  final bool sent;
  final Failure? failure;

  /// The last day of the period asked for.
  DateTime? get end {
    final s = start;
    final w = weeks;
    if (s == null || w == null) return null;
    return adPeriodEnd(s, w);
  }

  /// No place of this kind is free for the chosen period.
  bool get blocked {
    final s = start;
    final e = end;
    return s != null && e != null && !adSlotFree(places, type, s, e);
  }

  AdsState copyWith({
    LoadStatus? status,
    List<AdRequest>? requests,
    AdType? type,
    DateTime? start,
    int? weeks,
    bool clearPeriod = false,
    String? email,
    String? phone,
    ImageUpload? image,
    bool clearImage = false,
    Map<AdField, AdGap>? gaps,
    bool? historyIncomplete,
    List<AdPlace>? places,
    AdContact? contact,
    bool? sending,
    bool? sent,
    Failure? failure,
  }) => AdsState(
    status: status ?? this.status,
    branchId: branchId,
    requests: requests ?? this.requests,
    type: type ?? this.type,
    start: clearPeriod ? null : start ?? this.start,
    weeks: clearPeriod ? null : weeks ?? this.weeks,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    image: clearImage ? null : image ?? this.image,
    gaps: gaps ?? this.gaps,
    historyIncomplete: historyIncomplete ?? this.historyIncomplete,
    places: places ?? this.places,
    contact: contact ?? this.contact,
    formRevision: formRevision,
    sending: sending ?? this.sending,
    sent: sent ?? this.sent,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [
    status,
    branchId,
    requests,
    type,
    start,
    weeks,
    email,
    phone,
    image,
    gaps,
    historyIncomplete,
    places,
    contact,
    formRevision,
    sending,
    sent,
    failure,
  ];
}
