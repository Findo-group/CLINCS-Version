import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:urclinic_clinic_app/app/router/app_routes.dart';
import 'package:urclinic_clinic_app/app/shell/shell_header.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/picker_field.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/cubit/all_appointments_cubit.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_state.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/widgets/branch_picker_sheet.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctors/cubit/doctors_cubit.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/times/cubit/times_cubit.dart';
import 'package:urclinic_clinic_app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:urclinic_clinic_app/features/offers/presentation/offers/cubit/offers_cubit.dart';
import 'package:urclinic_clinic_app/features/patients/presentation/cubit/patients_cubit.dart';
import 'package:urclinic_clinic_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:urclinic_clinic_app/features/schedule/presentation/cubit/schedule_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_cubit.dart';

/// A page of «المزيد» with a branch of its own (the demo's «الفرع» bar).
///
/// The branch chosen here changes only this page: it has its own
/// `BranchCubit` and its own data cubits, so the header's branch, Today,
/// Schedule and the other pages keep theirs. It starts on the header's
/// branch (or [initialBranchId]), and leaving the page drops the choice.
///
/// What the page changes on a branch is shared data: the page's
/// `BranchCubit` tells the app's one at once, and [listen] gets a
/// `refreshApp` to call when the page's own data changed, so the app's views
/// read again (as the app does when the catalogue changes).
///
/// Pages below read `BranchCubit` and their data cubits from the context as
/// usual; these are the page's own.
class BranchScope extends StatefulWidget {
  const BranchScope({
    required this.provide,
    required this.load,
    required this.builder,
    this.listen,
    this.noBranch,
    this.initialBranchId,
    super.key,
  });

  /// Wraps [child] in the page's own cubits (`BlocProvider`s), created once
  /// with the page.
  final Widget Function(Widget child) provide;

  /// Loads the page's data for [branchId]; called at the start ([opening],
  /// where the server is asked) and on every choice in the bar. [context]
  /// sits under [provide].
  final void Function(BuildContext context, String branchId, bool opening) load;

  /// The page, given the bar to draw first in its body.
  final Widget Function(BuildContext context, Widget branchBar) builder;

  /// Wraps [child] in listeners on the page's cubits, for what the app does
  /// when they change: marking a branch as edited, or [refreshApp].
  final Widget Function(Widget child, VoidCallback refreshApp)? listen;

  /// Called while the page has no branch (the list is loading or failed),
  /// so its cubit can show that instead of waiting.
  final void Function(BuildContext context, BranchState state)? noBranch;

  /// The branch to start on, when it is not the header's.
  final String? initialBranchId;

  @override
  State<BranchScope> createState() => _BranchScopeState();
}

class _BranchScopeState extends State<BranchScope> {
  late final BranchCubit _branches;
  late final _AppCubits _app;

  @override
  void initState() {
    super.initState();
    final header = context.read<BranchCubit>();
    _app = _AppCubits.of(context);
    _branches = header.forPage();
    if (widget.initialBranchId case final id?) _branches.select(id);
    // The header's list is shared; a page opened while it still loads reads
    // it too. After a failure the page's «Try again» reads it.
    if (header.state.status == LoadStatus.loading) unawaited(_branches.load());
  }

  @override
  void dispose() {
    unawaited(_branches.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider<BranchCubit>.value(
    value: _branches,
    child: widget.provide(
      MultiBlocListener(
        listeners: [
          BlocListener<BranchCubit, BranchState>(
            listenWhen: (before, now) =>
                before.selectedId != now.selectedId && now.selectedId != null,
            listener: (context, state) =>
                widget.load(context, state.selectedId!, false),
          ),
          BlocListener<BranchCubit, BranchState>(
            listenWhen: (before, now) =>
                now.selectedId == null &&
                (before.selectedId != now.selectedId ||
                    before.status != now.status ||
                    before.failure != now.failure),
            listener: (context, state) => widget.noBranch?.call(context, state),
          ),
        ],
        child: (widget.listen ?? (child, _) => child)(
          _FirstLoad(
            load: widget.load,
            noBranch: widget.noBranch,
            child: Builder(
              builder: (context) => widget.builder(
                context,
                const Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.screenGutter,
                    AppSpacing.s16,
                    AppSpacing.screenGutter,
                    0,
                  ),
                  child: BranchBar(),
                ),
              ),
            ),
          ),
          _app.refresh,
        ),
      ),
    ),
  );
}

/// The app's own cubits, held to read them again when a page changed the
/// data they show (the same as the app does when the catalogue changes).
class _AppCubits {
  const _AppCubits({
    required this.today,
    required this.schedule,
    required this.patients,
    required this.all,
    required this.doctors,
    required this.times,
    required this.profile,
    required this.offers,
  });

  factory _AppCubits.of(BuildContext context) => _AppCubits(
    today: context.read<TodayCubit>(),
    schedule: context.read<ScheduleCubit>(),
    patients: context.read<PatientsCubit>(),
    all: context.read<AllAppointmentsCubit>(),
    doctors: context.read<DoctorsCubit>(),
    times: context.read<TimesCubit>(),
    profile: context.read<ProfileCubit>(),
    offers: context.read<OffersCubit>(),
  );

  final TodayCubit today;
  final ScheduleCubit schedule;
  final PatientsCubit patients;
  final AllAppointmentsCubit all;
  final DoctorsCubit doctors;
  final TimesCubit times;
  final ProfileCubit profile;
  final OffersCubit offers;

  void refresh() {
    unawaited(doctors.refresh());
    unawaited(times.refresh());
    unawaited(profile.refresh());
    unawaited(offers.refresh());
    unawaited(today.refresh());
    unawaited(patients.refresh());
    if (all.state.branchId case final id?) unawaited(all.load(id));
    if (schedule.state.branchId case final id?) unawaited(schedule.load(id));
  }
}

/// Loads the page for the branch it starts on, or says it has none.
class _FirstLoad extends StatefulWidget {
  const _FirstLoad({
    required this.load,
    required this.noBranch,
    required this.child,
  });

  final void Function(BuildContext context, String branchId, bool opening) load;
  final void Function(BuildContext context, BranchState state)? noBranch;
  final Widget child;

  @override
  State<_FirstLoad> createState() => _FirstLoadState();
}

class _FirstLoadState extends State<_FirstLoad> {
  @override
  void initState() {
    super.initState();
    final state = context.read<BranchCubit>().state;
    if (state.selectedId case final id?) {
      widget.load(context, id, true);
    } else {
      widget.noBranch?.call(context, state);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// «الفرع» and the branch it shows; opens the branch list. Reads the
/// page's own `BranchCubit`.
class BranchBar extends StatelessWidget {
  const BranchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BranchCubit>().state;
    return PickerField(
      label: 'branch_picker_title'.tr(),
      value: ShellHeader.labelOf(context, state),
      onTap: () => _pick(context),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<BranchCubit>();
    final notifications = context.read<NotificationsCubit>();
    final tab = GoRouterState.of(context).uri.pathSegments.firstOrNull;
    final choice = await showBranchPicker(
      context,
      unreadFor: notifications.state.unreadFor,
    );
    if (!context.mounted) return;
    switch (choice) {
      case PickedBranch(:final branch):
        cubit.select(branch.id);
      case AddBranch() when tab != null:
        await context.push(
          '/$tab/${AppRoutes.newBranch}?${AppRoutes.createQuery}=1',
        );
      case AddBranch() || null:
        break;
    }
  }
}
