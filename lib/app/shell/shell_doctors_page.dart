import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:urclinic_clinic_app/app/router/app_routes.dart';
import 'package:urclinic_clinic_app/app/shell/branch_scope.dart';
import 'package:urclinic_clinic_app/app/shell/shell_header.dart';
import 'package:urclinic_clinic_app/core/di/service_locator.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/catalogue.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/repositories/catalogue_repository.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/delete_doctor/cubit/delete_doctor_cubit.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctor_form/cubit/doctor_form_cubit.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctor_form/pages/doctor_form_args.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctor_form/pages/doctor_form_page.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctors/cubit/doctors_cubit.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctors/cubit/doctors_state.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/doctors/pages/doctors_page.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/times/cubit/times_cubit.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/times/cubit/times_state.dart';
import 'package:urclinic_clinic_app/features/doctors/presentation/times/pages/times_page.dart';

/// «التخصصات والأطباء» under the selected branch's name. «ملف الطبيب»
/// opens in the current flow, either More or the new-branch steps.
class ShellDoctorsPage extends StatelessWidget {
  const ShellDoctorsPage({
    this.formPath = _defaultFormPath,
    this.returnAfterAdding = false,
    super.key,
  });

  static const _defaultFormPath =
      '${AppRoutes.more}/${AppRoutes.doctors}/${AppRoutes.doctorForm}';

  final String formPath;
  final bool returnAfterAdding;

  @override
  Widget build(BuildContext context) =>
      returnAfterAdding ? _flow(context) : _scoped(context);

  /// The new-branch steps work on the one branch being built, with the
  /// app's own cubits: no bar, no branch of its own.
  Widget _flow(BuildContext context) => DoctorsPage(
    subtitle: ShellHeader.labelOf(context, context.watch<BranchCubit>().state),
    openForm: (args) => context.push<DoctorProfile>(formPath, extra: args),
    onDoctorAdded: () {
      if (ModalRoute.isCurrentOf(context) == true) Navigator.of(context).pop();
    },
    deleteCubit: () => sl<DeleteDoctorCubit>(),
  );

  Widget _scoped(BuildContext context) => BranchScope(
    // «ملف العيادة» sends here for its own branch.
    initialBranchId: GoRouterState.of(context).extra is String
        ? GoRouterState.of(context).extra! as String
        : null,
    provide: (child) => BlocProvider<DoctorsCubit>(
      create: (_) => DoctorsCubit(sl()),
      child: child,
    ),
    load: (context, branchId, _) => context.read<DoctorsCubit>().load(branchId),
    listen: (child, refreshApp) => MultiBlocListener(
      listeners: [
        // An addition or an edit waits for «حدّث وانشر» (R71).
        BlocListener<DoctorsCubit, DoctorsState>(
          listenWhen: (before, now) => before.drafts != now.drafts,
          listener: (context, _) => context.read<BranchCubit>().markChanged(),
        ),
        // Doctors, specialities or bookings changed: every view reloads.
        BlocListener<DoctorsCubit, DoctorsState>(
          listenWhen: (before, now) => before.revision != now.revision,
          listener: (_, _) => refreshApp(),
        ),
      ],
      child: child,
    ),
    builder: (context, branchBar) => DoctorsPage(
      subtitle: ShellHeader.labelOf(
        context,
        context.watch<BranchCubit>().state,
      ),
      top: branchBar,
      openForm: (args) => context.push<DoctorProfile>(formPath, extra: args),
      deleteCubit: () => sl<DeleteDoctorCubit>(),
    ),
  );
}

/// «ملف الطبيب» with its own cubit, for a new or an existing doctor.
class ShellDoctorFormPage extends StatelessWidget {
  const ShellDoctorFormPage({required this.args, super.key});

  final DoctorFormArgs args;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) {
      final repository = sl<CatalogueRepository>();
      final doctor = args.doctor;
      return (doctor == null
            ? DoctorFormCubit.create(
                repository,
                branchId: args.branchId,
                catalogue: args.catalogue,
                specialityId: args.specialityId!,
              )
            : DoctorFormCubit.edit(
                repository,
                branchId: args.branchId,
                catalogue: args.catalogue,
                doctor: doctor,
              ))
        ..load();
    },
    child: DoctorFormPage(savedName: args.doctor?.name),
  );
}

/// «أوقات المواعيد» for the branch chosen in its own bar.
class ShellTimesPage extends StatelessWidget {
  const ShellTimesPage({this.inFlow = false, super.key});

  /// The new-branch steps work on one branch: no bar.
  final bool inFlow;

  @override
  Widget build(BuildContext context) =>
      inFlow ? _flow(context) : _scoped(context);

  /// The new-branch steps use the app's own cubits: no bar.
  Widget _flow(BuildContext context) => TimesPage(
    subtitle: ShellHeader.labelOf(context, context.watch<BranchCubit>().state),
  );

  Widget _scoped(BuildContext context) => BranchScope(
    provide: (child) => BlocProvider<TimesCubit>(
      create: (_) => TimesCubit(sl(), sl(), sl()),
      child: child,
    ),
    load: (context, branchId, _) => context.read<TimesCubit>().load(branchId),
    listen: (child, refreshApp) => MultiBlocListener(
      listeners: [
        BlocListener<TimesCubit, TimesState>(
          listenWhen: (before, now) => before.drafts != now.drafts,
          listener: (context, _) => context.read<BranchCubit>().markChanged(),
        ),
        // The week or a leave changed: every view reloads.
        BlocListener<TimesCubit, TimesState>(
          listenWhen: (before, now) => before.revision != now.revision,
          listener: (_, _) => refreshApp(),
        ),
      ],
      child: child,
    ),
    builder: (context, branchBar) => TimesPage(
      subtitle: ShellHeader.labelOf(
        context,
        context.watch<BranchCubit>().state,
      ),
      top: branchBar,
    ),
  );
}
