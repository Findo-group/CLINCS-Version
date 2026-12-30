import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/core/result/result.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/cubit/all_appointments_state.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/schedule.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/timetable.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/repositories/appointment_repository.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/repositories/schedule_repository.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/repositories/timetable_repository.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/cubit/phone_booking_actions.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/appointment_actions.dart';

/// «كل المواعيد» for the selected branch: one day as a table of doctors
/// by times, or a range as a list (R12, CM-APPT-08a). Kept while
/// switching tabs; reloads when the branch changes.
class AllAppointmentsCubit extends Cubit<AllAppointmentsState>
    implements AppointmentActions, AttendanceMarker, PhoneBookingActions {
  AllAppointmentsCubit(
    this._timetable,
    this._schedule,
    this._appointments,
    this._clock, {
    this.canCloseWithoutBooking = true,
  }) : super(const AllAppointmentsState());

  final TimetableRepository _timetable;
  final ScheduleRepository _schedule;
  final AppointmentRepository _appointments;
  @override
  final bool canCloseWithoutBooking;
  final Clock _clock;
  int _loadRevision = 0;
  int _requestRevision = 0;

  /// How far back and forward a date may go, counted from today.
  // ASSUMPTION(design): the sources set no limit (STATUS D-037).
  static const reachDays = 90;

  /// Days a new range spans after «من»: «من» plus six.
  static const defaultRangeDays = 6;

  DateTime get now => _clock.now();
  DateTime get today => dateOnly(now);
  DateTime get firstDate => _addDays(today, -reachDays);
  DateTime get lastDate => _addDays(today, reachDays);

  bool _inReach(DateTime d) =>
      !dateOnly(d).isBefore(firstDate) && !dateOnly(d).isAfter(lastDate);

  bool get canGoBack =>
      state.date != null && _inReach(_addDays(state.date!, -1));
  bool get canGoForward =>
      state.date != null && _inReach(_addDays(state.date!, 1));

  static DateTime _addDays(DateTime d, int n) =>
      DateTime(d.year, d.month, d.day + n);

  Future<void> load(String? branchId, {bool fromServer = false}) async {
    if (branchId == null) {
      reset();
      return;
    }
    final revision = ++_loadRevision;
    final request = ++_requestRevision;
    final same = branchId == state.branchId;
    emit(
      AllAppointmentsState(
        branchId: branchId,
        period: same ? state.period : AllPeriod.day,
        date: same ? state.date : today,
        from: same ? state.from : null,
        to: same ? state.to : null,
        speciality: same ? state.speciality : null,
        doctorId: same ? state.doctorId : null,
        doctors: same ? state.doctors : const [],
        revision: state.revision,
      ),
    );
    final doctors = await _schedule.doctors(branchId);
    if (isClosed || revision != _loadRevision) return;
    switch (doctors) {
      case Err(:final failure):
        if (request == _requestRevision) {
          emit(state.copyWith(status: LoadStatus.failure, failure: failure));
        }
      case Ok(:final value):
        emit(state.copyWith(doctors: value));
        await _fetch(fromServer: fromServer);
    }
  }

  Future<void> retry() => state.doctors.isEmpty
      ? load(state.branchId, fromServer: true)
      : _fetch(fromServer: true);

  /// Silent reload after a change made in Today or Schedule.
  Future<void> refresh({bool fromServer = false}) async {
    if (state.branchId == null || state.status != LoadStatus.ready) return;
    await _fetch(silent: true, fromServer: fromServer);
  }

  Future<void> setPeriod(AllPeriod period) async {
    if (period == state.period) return;
    if (period == AllPeriod.range) {
      // From the day that was open, a week on.
      final from = state.from ?? state.date ?? today;
      final end = _addDays(from, defaultRangeDays);
      emit(
        state.copyWith(
          period: period,
          from: from,
          to: state.to ?? (end.isAfter(lastDate) ? lastDate : end),
        ),
      );
    } else {
      emit(state.copyWith(period: period));
    }
    await _fetch();
  }

  /// The arrows beside the date: one day back or forward.
  Future<void> shiftDay(int days) async {
    final date = state.date;
    if (date == null) return;
    final next = _addDays(date, days);
    if (!_inReach(next)) return;
    await setDate(next);
  }

  Future<void> setDate(DateTime date) async {
    if (!_inReach(date)) return;
    emit(state.copyWith(date: dateOnly(date)));
    await _fetch();
  }

  /// A «من» past «إلى» takes «إلى» with it, as in the demo.
  Future<void> setFrom(DateTime date) async {
    if (!_inReach(date)) return;
    final from = dateOnly(date);
    final to = state.to;
    emit(
      state.copyWith(
        from: from,
        to: to != null && to.isBefore(from) ? from : to,
      ),
    );
    await _fetch();
  }

  /// «إلى» cannot be before «من».
  Future<void> setTo(DateTime date) async {
    if (!_inReach(date)) return;
    final from = state.from;
    if (from != null && dateOnly(date).isBefore(from)) return;
    emit(state.copyWith(to: dateOnly(date)));
    await _fetch();
  }

  /// Another speciality drops a doctor who does not have it.
  void setSpeciality(String? speciality) {
    final keep = state.filterDoctors.any(
      (d) =>
          d.id == state.doctorId &&
          (speciality == null ||
              d.specialities.any((s) => s.name.ar == speciality)),
    );
    emit(
      state.copyWith(
        speciality: speciality,
        clearSpeciality: speciality == null,
        clearDoctor: !keep,
      ),
    );
  }

  void setDoctor(String? doctorId) =>
      emit(state.copyWith(doctorId: doctorId, clearDoctor: doctorId == null));

  /// «فتح الوقت» on a closed time of the day (R70). Returns the failure,
  /// if any.
  Future<Failure?> openClosed(ClosedTime time) async {
    final branchId = state.branchId;
    if (branchId == null || !state.closed.contains(time)) {
      return const NotFoundFailure();
    }
    return _change(
      () => _schedule.openClosedSlot(
        branchId,
        time.doctor.id,
        time.at,
        blockId: time.id,
      ),
    );
  }

  @override
  Future<Failure?> bookPhone(PhoneBookingRequest request) async {
    if (request.branchId != state.branchId) {
      return const ConflictFailure(code: 'schedule_changed');
    }
    return _change(() => _schedule.bookPhone(request));
  }

  @override
  Future<Failure?> closeStart(
    String branchId,
    String doctorId,
    DateTime at,
  ) async {
    if (branchId != state.branchId) {
      return const ConflictFailure(code: 'schedule_changed');
    }
    return _change(() => _schedule.closeSlot(branchId, doctorId, at));
  }

  @override
  Future<Failure?> cancel(String id, String reason) =>
      _change(() => _appointments.cancel(id, reason));

  @override
  Future<Failure?> openPhoneSlot(String id) =>
      _change(() => _appointments.openPhoneSlot(id));

  @override
  Future<Failure?> setAttendance(String id, AppointmentStatus status) =>
      _change(() => _appointments.setAttendance(id, status));

  /// One change at a time, then the view is read again. A conflict means
  /// the screen is old, so the server is asked.
  Future<Failure?> _change(Future<Result<Object?>> Function() request) async {
    if (state.busy) return const ConflictFailure(code: 'booking_busy');
    final revision = _loadRevision;
    emit(state.copyWith(busy: true));
    final result = await request();
    final failure = switch (result) {
      Ok() => null,
      Err(:final failure) => failure,
    };
    if (isClosed || revision != _loadRevision) return failure;
    final stale = failure is ConflictFailure;
    if (failure == null || stale) {
      await _fetch(silent: true, fromServer: stale);
    }
    if (!isClosed && revision == _loadRevision) {
      emit(
        state.copyWith(
          busy: false,
          revision: state.revision + (failure == null || stale ? 1 : 0),
        ),
      );
    }
    return failure;
  }

  void reset() => showBranchState(LoadStatus.loading, null);

  void showBranchState(LoadStatus status, Failure? failure) {
    _loadRevision++;
    _requestRevision++;
    emit(AllAppointmentsState(status: status, failure: failure));
  }

  Future<void> _fetch({bool silent = false, bool fromServer = false}) async {
    final branchId = state.branchId;
    if (branchId == null) return;
    final revision = ++_requestRevision;
    if (!silent) emit(state.copyWith(status: LoadStatus.loading));
    final failure = state.period == AllPeriod.day
        ? await _fetchDay(branchId, revision, fromServer)
        : await _fetchRange(branchId, revision, fromServer);
    if (failure != null && !silent && _isCurrent(revision)) {
      emit(state.copyWith(status: LoadStatus.failure, failure: failure));
    }
  }

  /// Each fetch drops its answer when the page moved on while it ran.
  Future<Failure?> _fetchDay(
    String branchId,
    int revision,
    bool refresh,
  ) async {
    final date = state.date ?? today;
    final result = await _timetable.day(branchId, date, refresh: refresh);
    if (!_isCurrent(revision)) return null;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(status: LoadStatus.ready, timetable: value));
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  Future<Failure?> _fetchRange(
    String branchId,
    int revision,
    bool refresh,
  ) async {
    final from = state.from;
    final to = state.to;
    if (from == null || to == null) {
      emit(state.copyWith(status: LoadStatus.ready, items: const []));
      return null;
    }
    final result = await _timetable.range(branchId, from, to, refresh: refresh);
    if (!_isCurrent(revision)) return null;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(status: LoadStatus.ready, items: value));
        return null;
      case Err(:final failure):
        return failure;
    }
  }

  bool _isCurrent(int revision) => !isClosed && revision == _requestRevision;
}
