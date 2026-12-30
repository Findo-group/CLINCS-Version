import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/app/shell/branch_scope.dart';
import 'package:urclinic_clinic_app/app/shell/shell_header.dart';
import 'package:urclinic_clinic_app/core/di/service_locator.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';
import 'package:urclinic_clinic_app/features/patients/presentation/cubit/patients_cubit.dart';
import 'package:urclinic_clinic_app/features/patients/presentation/pages/patients_page.dart';

/// «المرضى» for the branch chosen in its own bar (the header's branch is
/// the start; the choice stays on this page).
class ShellPatientsPage extends StatelessWidget {
  const ShellPatientsPage({super.key});

  @override
  Widget build(BuildContext context) => BranchScope(
    provide: (child) => BlocProvider<PatientsCubit>(
      create: (_) => PatientsCubit(sl()),
      child: child,
    ),
    // The page opens on what the server says now; the next branch it is
    // switched to reads the snapshot just loaded.
    load: (context, branchId, opening) => unawaited(
      context.read<PatientsCubit>().load(branchId, fromServer: opening),
    ),
    noBranch: (context, state) => context.read<PatientsCubit>().showBranchState(
      state.status,
      state.failure,
    ),
    builder: (context, branchBar) {
      final branches = context.watch<BranchCubit>();
      return PatientsPage(
        subtitle: ShellHeader.labelOf(context, branches.state),
        top: branchBar,
        onRetry: branches.state.selectedId == null ? branches.load : null,
      );
    },
  );
}
