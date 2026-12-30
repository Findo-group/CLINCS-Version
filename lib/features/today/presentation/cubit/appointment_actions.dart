import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';

/// What the appointment sheet can do to a booking, whichever screen opened
/// it (Today or Schedule). Each returns the failure, or null once saved.
abstract interface class AppointmentActions {
  /// With the reason the holder will read (R17).
  Future<Failure?> cancel(String id, String reason);

  /// Frees a phone booking's time (R70).
  Future<Failure?> openPhoneSlot(String id);
}

/// A screen whose appointment sheet also marks attendance (the demo's
/// «كل المواعيد»). Today and Schedule mark from their rows instead.
abstract interface class AttendanceMarker {
  /// Attended, not attended, or back to confirmed (R16).
  Future<Failure?> setAttendance(String id, AppointmentStatus status);
}
