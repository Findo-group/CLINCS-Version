import 'package:urclinic_clinic_app/core/media/image_upload.dart';
import 'package:urclinic_clinic_app/features/auth/domain/services/auth_validators.dart';
import 'package:urclinic_clinic_app/features/offers/domain/entities/ad_request.dart';

enum AdField { type, start, duration, email, phone, image }

enum AdGap {
  required,
  taken,
  invalid,
  contactRequired,
  imageFormat,
  imageSize,
  imageDimensions,
}

Map<AdField, AdGap> adGaps({
  required AdType? type,
  required DateTime? start,
  required DateTime tomorrow,
  required int? weeks,
  required String email,
  required String phone,
  required ImageUpload? image,
  List<AdPlace> places = const [],
}) => {
  if (type == null) AdField.type: AdGap.required,
  if (start == null)
    AdField.start: AdGap.required
  else if (start.isBefore(tomorrow))
    AdField.start: AdGap.invalid
  else if (type != null &&
      weeks != null &&
      !adSlotFree(places, type, start, adPeriodEnd(start, weeks)))
    AdField.start: AdGap.taken,
  if (weeks == null)
    AdField.duration: AdGap.required
  else if (weeks < 1 || weeks > AdRequest.maxWeeks)
    AdField.duration: AdGap.invalid,
  if (email.trim().isEmpty && phone.isEmpty)
    AdField.email: AdGap.contactRequired
  else if (email.trim().isNotEmpty && !AuthValidators.isEmail(email))
    AdField.email: AdGap.invalid,
  if (phone.isNotEmpty && phone.length != adPhoneDigits)
    AdField.phone: AdGap.invalid,
  if (image != null) AdField.image: ?adImageGap(image),
};

/// A Kuwaiti number without its country code.
const adPhoneDigits = 8;

/// How many places each kind has.
// ASSUMPTION(api): Q-66, as the demo counts them; the server does not say.
int adSlots(AdType type) => type == AdType.banner ? 7 : 8;

/// The last day of [weeks] weeks from [start].
DateTime adPeriodEnd(DateTime start, int weeks) => DateTime(
  start.year,
  start.month,
  start.day + weeks * DateTime.daysPerWeek - 1,
);

Iterable<int> _taken(
  List<AdPlace> places,
  AdType type,
  DateTime from,
  DateTime to,
) => {
  for (final p in places)
    if (p.type == type && !p.from.isAfter(to) && !p.to.isBefore(from)) p.slot,
};

/// Every place of the kind is booked on [day].
bool adDayFull(List<AdPlace> places, AdType type, DateTime day) =>
    _taken(places, type, day, day).length >= adSlots(type);

/// One place of the kind is free for the whole period.
bool adSlotFree(
  List<AdPlace> places,
  AdType type,
  DateTime from,
  DateTime to,
) => _taken(places, type, from, to).length < adSlots(type);

AdGap? adImageGap(ImageUpload image) {
  const formats = {'jpg', 'jpeg', 'png', 'webp'};
  final format = image.name.split('.').last.toLowerCase();
  if (image.bytes.isEmpty || !formats.contains(format)) {
    return AdGap.imageFormat;
  }
  if (image.bytes.lengthInBytes > 8192 * 1024) return AdGap.imageSize;
  return null;
}
