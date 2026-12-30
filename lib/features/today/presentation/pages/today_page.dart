import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/empty_state.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/grouped_card.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/page_title.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/skeleton.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/state/load_status.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_state.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/today_parts.dart';

/// Today (R64, the demo's Today, TodayEmpty, TodayLoading): the title, the
/// counters, new emergencies and today's appointments, all
/// for the selected branch.
class TodayPage extends StatelessWidget {
  const TodayPage({
    required this.now,
    required this.top,
    required this.onOpenSchedule,
    required this.onOpenAttendance,
    required this.onOpenEmergency,
    required this.onOpenAllAppointments,
    this.closedMessage,
    this.emptyMessage,
    this.onRetry,
    super.key,
  });

  final DateTime Function() now;

  /// The branch status bar, drawn first.
  final Widget top;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenEmergency;
  final VoidCallback onOpenAllAppointments;

  /// The branch takes no appointments (not published, a draft, deleted):
  /// Today shows only this, under «ما في مواعيد اليوم».
  final String? closedMessage;

  /// Replaces the usual empty-day text (a frozen branch).
  final String? emptyMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => BlocBuilder<TodayCubit, TodayState>(
    builder: (context, state) {
      final children = switch (state.status) {
        LoadStatus.loading => [const _Loading()],
        LoadStatus.failure => [
          EmptyState(
            icon: AppIcons.alert,
            title: state.failure.messageOrUnknown,
            actionLabel: 'common_retry'.tr(),
            onAction: onRetry ?? () => context.read<TodayCubit>().retry(),
          ),
        ],
        LoadStatus.ready => _ready(context, state, now()),
      };
      return ListView(
        padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s24),
        children: [
          top,
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.s16),
                PageTitle(
                  title: 'shell_tab_today'.tr(),
                  subtitle: 'today_subtitle'.tr(
                    namedArgs: {
                      'date': AppFormat.of(
                        context,
                      ).date(now(), withWeekday: true),
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                ...children,
              ],
            ),
          ),
        ],
      );
    },
  );

  List<Widget> _ready(BuildContext context, TodayState state, DateTime now) {
    final empty = EmptyState(
      icon: AppIcons.date,
      title: 'today_empty_title'.tr(),
      message: closedMessage ?? emptyMessage ?? 'today_empty_body'.tr(),
      actionLabel: closedMessage == null ? 'today_empty_action'.tr() : null,
      onAction: closedMessage == null ? onOpenSchedule : null,
    );
    if (closedMessage != null) return [empty];

    final due = state.needingAttendance(now);
    final listed = state.listed;
    final newRequests = state.newEmergencies;
    const gap = SizedBox(height: AppSpacing.sectionGap);

    return [
      TodaySummary(
        booked: state.bookedCount,
        attendance: due.length,
        emergencies: newRequests.length,
        cancelled: state.cancelledCount,
        closed: state.closedSlots,
        onBooked: onOpenSchedule,
        onAttendance: onOpenAttendance,
        onEmergencies: onOpenEmergency,
        onCancelled: onOpenAllAppointments,
        onClosed: onOpenSchedule,
      ),
      if (newRequests.isNotEmpty) ...[
        gap,
        NewEmergencies(
          requests: newRequests,
          now: now,
          onOpenAll: onOpenEmergency,
        ),
      ],
      gap,
      SectionHeading(title: 'today_list_title'.tr()),
      const SizedBox(height: AppSpacing.s6),
      if (listed.isEmpty)
        empty
      else
        GroupedCard(
          children: [
            for (final a in listed) ...[
              TodayAppointmentRow(
                key: ValueKey(a.id),
                appointment: a,
                now: now,
                markedIds: state.marked.keys.toSet(),
                stretchActions: true,
              ),
            ],
          ],
        ),
    ];
  }
}

/// Grey blocks in the shape of the counters and the list (TodayLoading);
/// nothing pulses (plan §9).
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'today_loading'.tr(),
    child: const ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s16,
        children: [
          SkeletonBlock(height: 76),
          SkeletonBlock(height: 14, widthFactor: 0.3),
          SkeletonList(),
        ],
      ),
    ),
  );
}
