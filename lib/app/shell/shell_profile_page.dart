import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:urclinic_clinic_app/app/router/app_routes.dart';
import 'package:urclinic_clinic_app/app/shell/branch_scope.dart';
import 'package:urclinic_clinic_app/app/shell/shell_header.dart';
import 'package:urclinic_clinic_app/core/di/service_locator.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/widgets/branch_status_bar.dart';
import 'package:urclinic_clinic_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:urclinic_clinic_app/features/profile/presentation/cubit/profile_state.dart';
import 'package:urclinic_clinic_app/features/profile/presentation/pages/profile_page.dart';

/// The selected branch's status bar inside the tab at [root]. A publish
/// refused for missing fields opens «ملف العيادة» with the list (R62).
class ShellStatusBar extends StatelessWidget {
  const ShellStatusBar({required this.root, this.onProfile = false, super.key});

  final String root;

  /// Already on «ملف العيادة»: the list shows here, nothing opens.
  final bool onProfile;

  @override
  Widget build(BuildContext context) {
    void push(String page) => context.push('$root/$page');
    return BranchStatusBar(
      onOpenClinicProfile: () {
        if (!onProfile) push(AppRoutes.clinicProfile);
      },
      onOpenNewBranch: () => push(AppRoutes.newBranch),
      onOpenSettings: () => push(AppRoutes.settings),
      onIncomplete: (fieldCodes) {
        context.read<ProfileCubit>().showMissing(fieldCodes);
        if (!onProfile) push(AppRoutes.clinicProfile);
      },
    );
  }
}

/// «ملف العيادة» for the branch chosen in its own bar, inside the tab at
/// [root].
class ShellProfilePage extends StatelessWidget {
  const ShellProfilePage({required this.root, super.key});

  final String root;

  @override
  Widget build(BuildContext context) {
    final app = context.read<ProfileCubit>().state;
    final missing = app.publishTried ? app.serverGaps : null;
    final missingBranch = app.branchId;
    return _scope(context, missing, missingBranch);
  }

  Widget _scope(
    BuildContext context,
    Map<String, List<String>>? missing,
    String? missingBranch,
  ) => BranchScope(
    provide: (child) => BlocProvider<ProfileCubit>(
      create: (_) => ProfileCubit(sl(), sl(), readSize: sl()),
      child: child,
    ),
    load: (context, branchId, opening) async {
      final cubit = context.read<ProfileCubit>();
      await cubit.load(branchId);
      // A refused «حدّث وانشر» elsewhere sent here with what is missing.
      if (opening && missing != null && branchId == missingBranch) {
        cubit.showMissing(missing);
      }
    },
    // A saved profile waits for «حدّث وانشر» too, and names the branch in
    // the header and the branch picker.
    listen: (child, _) => BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (before, now) => before.drafts != now.drafts,
      listener: (context, state) =>
          context.read<BranchCubit>().markChanged(name: state.saved.name),
      child: child,
    ),
    builder: (context, branchBar) {
      final branches = context.watch<BranchCubit>();
      return ProfilePage(
        subtitle: ShellHeader.labelOf(context, branches.state),
        top: Column(
          children: [
            branchBar,
            ShellStatusBar(root: root, onProfile: true),
          ],
        ),
        // The doctors page opens on this page's branch.
        onOpenDoctors: () => context.go(
          '${AppRoutes.more}/${AppRoutes.doctors}',
          extra: branches.state.selectedId,
        ),
      );
    },
  );
}
