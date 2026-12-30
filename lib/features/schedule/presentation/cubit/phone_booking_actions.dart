import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';

/// What the «حجز بالتلفون» sheet asks of the screen that opened it
/// (Schedule or «كل المواعيد»). Each returns the failure, or null once
/// saved; `schedule_changed` means the screen moved on under the sheet.
abstract interface class PhoneBookingActions {
  /// Whether a start can be closed without a patient.
  bool get canCloseWithoutBooking;

  Future<Failure?> bookPhone(PhoneBookingRequest request);

  /// «تسكير الوقت بدون حجز».
  Future<Failure?> closeStart(String branchId, String doctorId, DateTime at);
}
