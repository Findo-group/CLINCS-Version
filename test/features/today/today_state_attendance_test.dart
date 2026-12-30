import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_state.dart';

/// What Attendance counts and lists, from Today's appointments.
void main() {
  final now = DateTime(2026, 12, 6, 14, 20);
  const name = LocalizedName(ar: 'س', en: 'S');

  Appointment appointment(
    String id, {
    required int hour,
    required AppointmentStatus status,
    AppointmentSource source = AppointmentSource.app,
  }) => Appointment(
    id: id,
    branchId: 'hawalli',
    at: DateTime(2026, 12, 6, hour),
    status: status,
    source: source,
    patientName: id,
    doctorName: name,
    speciality: name,
  );

  final state = TodayState(
    appointments: [
      // Started, still to mark.
      appointment('due-1', hour: 9, status: AppointmentStatus.confirmed),
      appointment('due-2', hour: 10, status: AppointmentStatus.confirmed),
      appointment('came', hour: 11, status: AppointmentStatus.attended),
      appointment('came-2', hour: 12, status: AppointmentStatus.attended),
      appointment('missed', hour: 13, status: AppointmentStatus.notAttended),
      // Not started yet.
      appointment('later-1', hour: 16, status: AppointmentStatus.confirmed),
      appointment('later-2', hour: 17, status: AppointmentStatus.confirmed),
      appointment('later-3', hour: 18, status: AppointmentStatus.confirmed),
      // Cancelled leave every count.
      appointment('gone', hour: 15, status: AppointmentStatus.cancelled),
      // A phone booking has no attendance.
      appointment(
        'caller',
        hour: 9,
        status: AppointmentStatus.attended,
        source: AppointmentSource.phone,
      ),
      appointment(
        'caller-later',
        hour: 19,
        status: AppointmentStatus.confirmed,
        source: AppointmentSource.phone,
      ),
    ],
  );

  test('the four counts follow the appointments that can be marked', () {
    expect(state.attendanceCounts(now), (
      pending: 2,
      attended: 2,
      notAttended: 1,
      later: 3,
    ));
  });

  test('«تمت» lists the marked ones, without cancelled or phone', () {
    expect(state.attendanceMarked.map((a) => a.id), [
      'came',
      'came-2',
      'missed',
    ]);
  });

  test('the counts move with the clock', () {
    // At 5:30 pm two of the "later" ones have started and need marking.
    final late = DateTime(2026, 12, 6, 17, 30);
    expect(state.attendanceCounts(late), (
      pending: 4,
      attended: 2,
      notAttended: 1,
      later: 1,
    ));
  });

  test('a day with nothing counts zero', () {
    expect(const TodayState().attendanceCounts(now), (
      pending: 0,
      attended: 0,
      notAttended: 0,
      later: 0,
    ));
    expect(const TodayState().attendanceMarked, isEmpty);
  });
}
