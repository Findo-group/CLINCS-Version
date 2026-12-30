import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/app/shell/branch_scope.dart';
import 'package:urclinic_clinic_app/core/di/service_locator.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_state.dart';
import 'package:urclinic_clinic_app/features/today/presentation/pages/attendance_page.dart';

/// «الحضور» for the branch chosen in its own bar. It has its own Today
/// data, so marking here does not touch the branch Today shows until this
/// page closes.
class ShellAttendancePage extends StatelessWidget {
  const ShellAttendancePage({super.key});

  @override
  Widget build(BuildContext context) => BranchScope(
    provide: (child) => BlocProvider<TodayCubit>(
      create: (_) => TodayCubit(sl(), sl(), sl())..startClock(),
      child: child,
    ),
    load: (context, branchId, opening) async {
      final cubit = context.read<TodayCubit>();
      await cubit.load(branchId);
      // The page opens on what the server says now.
      if (opening) await cubit.refresh(fromServer: true);
    },
    // A mark changes what Today, Schedule and the other lists show.
    listen: (child, refreshApp) => BlocListener<TodayCubit, TodayState>(
      listenWhen: (before, now) =>
          before.branchId == now.branchId &&
          before.status == LoadStatus.ready &&
          before.appointments != now.appointments,
      listener: (_, _) => refreshApp(),
      child: child,
    ),
    noBranch: (context, state) => context.read<TodayCubit>().showBranchLoading(
      state.status,
      state.failure,
    ),
    builder: (context, branchBar) =>
        AttendancePage(now: sl<Clock>().now, top: branchBar),
  );
}
