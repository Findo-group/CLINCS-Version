import 'package:urclinic_clinic_app/core/error/app_exception.dart';
import 'package:urclinic_clinic_app/core/logging/app_logger.dart';
import 'package:urclinic_clinic_app/core/network/api_session.dart';
import 'package:urclinic_clinic_app/core/network/clinic_api.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/appointments/data/datasources/schedule_remote_data_source.dart';
import 'package:urclinic_clinic_app/features/appointments/data/models/appointment_model.dart';
import 'package:urclinic_clinic_app/features/appointments/data/models/doctor_model.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/catalogue.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/workspace/data/datasources/workspace_remote_data_source.dart';
import 'package:urclinic_clinic_app/features/workspace/domain/clinic_workspace.dart';
import 'package:urclinic_clinic_app/features/workspace/domain/slot_availability.dart';

final class ApiScheduleDataSource implements ScheduleRemoteDataSource {
  const ApiScheduleDataSource(this._workspace, this._clock, this._api);

  final WorkspaceRemoteDataSource _workspace;
  final Clock _clock;
  final ClinicApi _api;

  @override
  Future<List<Doctor>> doctors(String branchId) async =>
      (await _workspace.load()).scheduleDoctorsOf(branchId);

  @override
  Future<List<DoctorDay>> days(
    String branchId,
    String doctorId,
    DateTime from,
    int count,
  ) async {
    if (count <= 0) return const [];
    final workspace = await _workspace.load();
    final doctor = workspace.catalogueOf(branchId).doctor(doctorId);
    if (doctor == null) throw const ApiException(statusCode: 404);

    final dates = [
      for (var offset = 0; offset < count; offset++)
        DateTime(from.year, from.month, from.day + offset),
    ];
    final bookingsByDate = <DateTime, List<Appointment>>{};
    final appointments = workspace.appointmentsOf(
      branchId,
      dates.first,
      dates.last,
    );
    final availability = SlotAvailability(workspace, branchId, appointments);
    for (final booking in appointments) {
      if (booking.doctorId == doctorId &&
          booking.status != AppointmentStatus.cancelled) {
        (bookingsByDate[dateOnly(booking.at)] ??= []).add(booking);
      }
    }

    final now = _clock.now();
    return dates.map((date) {
      final plan = workspace.doctorPlanOn(branchId, doctor, date);
      return plan.onLeave
          ? DoctorDay(date: date, kind: DayKind.leave)
          : _workingDay(
              date: date,
              now: now,
              plan: plan.hours,
              bookings: bookingsByDate[date] ?? const [],
              blocks: availability.blocksOn(doctorId, date),
              availabilityKnown: availability.knownOn(doctorId, date),
            );
    }).toList();
  }

  DoctorDay _workingDay({
    required DateTime date,
    required DateTime now,
    required WeekDay plan,
    required List<Appointment> bookings,
    required Iterable<BlockedStart> blocks,
    required bool availabilityKnown,
  }) {
    final bookingsAt = <DateTime, int>{};
    for (final booking in bookings) {
      bookingsAt.update(booking.at, (count) => count + 1, ifAbsent: () => 1);
    }
    final blocksAt = <DateTime, int>{};
    for (final block in blocks) {
      blocksAt.update(block.at!, (count) => count + 1, ifAbsent: () => 1);
    }
    final slots = <Slot>[
      for (final booking in bookings)
        Slot(
          at: booking.at,
          kind: booking.isPhone ? SlotKind.phone : SlotKind.booked,
          appointment: booking,
        ),
      for (final block in blocks)
        if (block.id != null)
          Slot(at: block.at!, kind: SlotKind.closed, blockId: block.id),
    ];
    if (plan.working) {
      for (final minute in plan.starts) {
        final at = DateTime(date.year, date.month, date.day, 0, minute);
        final slot = SlotAvailability.start(
          at: at,
          now: now,
          capacity: plan.capacityAt(minute),
          bookings: bookingsAt[at] ?? 0,
          blocks: blocksAt[at] ?? 0,
          known: availabilityKnown,
        );
        if (slot != null) slots.add(slot);
      }
    }
    if (slots.isEmpty) return DoctorDay(date: date, kind: DayKind.off);
    return DoctorDay(
      date: date,
      kind: DayKind.working,
      slots: slots..sort((a, b) => a.at.compareTo(b.at)),
      availabilityKnown: availabilityKnown,
    );
  }

  @override
  Future<Appointment> bookPhone(PhoneBookingRequest request) async {
    final credential = _workspace.credential;
    final workspace = await _workspace.load();
    final doctor = workspace
        .catalogueOf(request.branchId)
        .doctor(request.doctorId);
    if (doctor == null) throw const ApiException(statusCode: 404);
    if (!identical(credential, _workspace.credential)) {
      throw const ApiException(statusCode: 401);
    }
    final branchId = int.parse(request.branchId);
    final doctorId = int.parse(request.doctorId);
    final day = DoctorModel.dateToApi(request.at);
    final time = request.at.toIso8601String().substring(11, 16);
    final speciality = request.speciality;
    final Map<String, Object?>? receipt;
    try {
      receipt = await _api.request<Map<String, Object?>>(
        '/phone-bookings',
        method: 'POST',
        idempotencyKey: request.idempotencyKey,
        data: {
          'branchId': branchId,
          'doctorId': doctorId,
          'day': day,
          'time': time,
          'specialityId': speciality == null ? null : int.parse(speciality.id),
          'dependantId': null,
          'name': request.patientName,
          'birthDate': DoctorModel.dateToApi(request.birthDate),
          'civilId': request.civilId,
          'phone': request.phone,
        },
      );
    } on ApiException catch (error) {
      if (error.statusCode == 409 &&
          (error.code == 'slot_taken' || error.message == 'slot_taken')) {
        await _refreshWorkspace(credential);
      }
      rethrow;
    }
    if (receipt
        case {
          'id': final int id,
          'branchId': final int savedBranch,
          'doctorId': final int savedDoctor,
          'day': final String savedDay,
          'time': final String savedTime,
        }
        when savedBranch == branchId &&
            savedDoctor == doctorId &&
            savedDay == day &&
            savedTime == time) {
      final booking = Appointment(
        id: AppointmentModel.phoneBookingKey(id),
        branchId: request.branchId,
        doctorId: request.doctorId,
        doctorName: doctor.name,
        at: request.at,
        status: AppointmentStatus.confirmed,
        source: AppointmentSource.phone,
        patientName: request.patientName,
        speciality: speciality?.name ?? const LocalizedName(ar: '', en: ''),
        birthDate: request.birthDate,
        phone: request.phone,
      );
      await _refreshWorkspace(credential);
      return identical(credential, _workspace.credential)
          ? _workspace.recordPhoneBooking(booking)
          : booking;
    }
    throw const FormatException('Invalid phone booking receipt');
  }

  Future<void> _refreshWorkspace(ApiCredential? credential) async {
    if (!identical(credential, _workspace.credential)) return;
    try {
      await _workspace.load(refresh: true);
    } catch (_) {
      // The refresh must not change the outcome of the booking request.
      AppLogger.warning(
        'Could not refresh the schedule after a booking request.',
      );
    }
  }

  /// «تسكير الوقت بدون حجز»: the clinic site closes a time with
  /// `POST /phone-bookings` carrying `{branchId, doctorId, day, time,
  /// reason}` and no patient.
  ///
  /// ASSUMPTION(api): Q-54 — `clinic-v1.yaml` does not list this body and
  /// the answers (Q-42) say there is no such path; the site does it, so the
  /// same body is sent here. Whether `reason` is required, what it may hold
  /// and whether the mobile API accepts it are unconfirmed.
  @override
  Future<void> closeSlot(String branchId, String doctorId, DateTime at) async {
    final credential = _workspace.credential;
    await _api.request<Object?>(
      '/phone-bookings',
      method: 'POST',
      data: {
        'branchId': int.parse(branchId),
        'doctorId': int.parse(doctorId),
        'day': DoctorModel.dateToApi(at),
        'time': at.toIso8601String().substring(11, 16),
        'reason': closeReason,
      },
    );
    await _refreshWorkspace(credential);
  }

  /// What the clinic gave for closing a time. The demo asks for none.
  static const closeReason = 'clinic_closed';

  @override
  Future<void> openClosedSlot(
    String branchId,
    String doctorId,
    DateTime at, {
    String? blockId,
  }) async {
    final credential = _workspace.credential;
    final workspace = await _workspace.load();
    final matches = workspace.blocked.where(
      (block) =>
          block.branchId == branchId &&
          block.doctorId == doctorId &&
          block.at == at &&
          block.id != null &&
          (blockId == null || block.id == blockId),
    );
    if (matches.length != 1) {
      // The screen may be older than the snapshot: the time was opened
      // elsewhere and its record is already gone.
      final known =
          blockId == null ||
          workspace.blocked.any((block) => block.id == blockId) ||
          workspace.phoneBookings.any(
            (booking) =>
                AppointmentModel.phoneBookingId(booking.id).toString() ==
                blockId,
          );
      if (known) throw const ApiException(statusCode: 404);
      return;
    }
    final id = matches.single.id!;
    try {
      await _api.request<void>('/phone-bookings/$id', method: 'DELETE');
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
      // The time may have been opened elsewhere (the clinic website) since
      // the last read: the server decides whether it is still closed.
      await _refreshWorkspace(credential);
      if (!identical(credential, _workspace.credential)) rethrow;
      final current = await _workspace.load();
      final stillClosed = current.blocked.any(
        (block) => block.branchId == branchId && block.id == id,
      );
      if (stillClosed) rethrow;
      return;
    }
    if (identical(credential, _workspace.credential)) {
      _workspace.removeBlockedStart(branchId, id);
    }
  }
}
