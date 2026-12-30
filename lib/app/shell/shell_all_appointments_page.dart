import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/app/shell/branch_scope.dart';
import 'package:urclinic_clinic_app/app/shell/shell_header.dart';
import 'package:urclinic_clinic_app/core/di/service_locator.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/cubit/all_appointments_cubit.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/cubit/all_appointments_state.dart';
import 'package:urclinic_clinic_app/features/all_appointments/presentation/pages/all_appointments_page.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';

/// «كل المواعيد» for the branch chosen in its own bar.
class ShellAllAppointmentsPage extends StatelessWidget {
  const ShellAllAppointmentsPage({super.key});

  @override
  Widget build(BuildContext context) => BranchScope(
    provide: (child) => BlocProvider<AllAppointmentsCubit>(
      create: (_) => AllAppointmentsCubit(sl(), sl(), sl(), sl()),
      child: child,
    ),
    load: (context, branchId, opening) => unawaited(
      context.read<AllAppointmentsCubit>().load(branchId, fromServer: opening),
    ),
    // Opening a closed time changes what Today and Schedule show.
    listen: (child, refreshApp) =>
        BlocListener<AllAppointmentsCubit, AllAppointmentsState>(
          listenWhen: (before, now) => before.revision != now.revision,
          listener: (_, _) => refreshApp(),
          child: child,
        ),
    noBranch: (context, state) => context
        .read<AllAppointmentsCubit>()
        .showBranchState(state.status, state.failure),
    builder: (context, branchBar) {
      final branches = context.watch<BranchCubit>();
      return AllAppointmentsPage(
        subtitle: ShellHeader.labelOf(context, branches.state),
        top: branchBar,
        // Frozen and unpublished branches take no new bookings (R44).
        canBook:
            branches.state.selected?.lifecycle == BranchLifecycle.published,
        onRetry: branches.state.selectedId == null ? branches.load : null,
      );
    },
  );
}
