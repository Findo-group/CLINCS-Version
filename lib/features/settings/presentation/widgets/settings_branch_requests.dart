import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_toast.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/confirm_sheet.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/status_badge.dart';
import 'package:urclinic_clinic_app/core/error/failure.dart';
import 'package:urclinic_clinic_app/core/l10n/failure_l10n.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_cubit.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/cubit/branch_state.dart';
import 'package:urclinic_clinic_app/features/branches/presentation/widgets/branch_status.dart';

abstract final class SettingsBranchRequests {
  /// Sends one request, then says so (or why not).
  static Future<void> _send(
    BuildContext context,
    Future<Failure?> Function() request,
    String done,
  ) async {
    final failure = await request();
    if (!context.mounted) return;
    AppToast.show(context, message: failure?.localizedMessage ?? done);
  }

  static Future<void> _freeze(BuildContext context, String label) async {
    final cubit = context.read<BranchCubit>();
    final confirmed = await showConfirmSheet(
      context: context,
      title: 'settings_freeze_confirm_title'.tr(namedArgs: {'branch': label}),
      consequences: [
        'settings_freeze_confirm_1'.tr(),
        'settings_freeze_confirm_2'.tr(),
        'settings_freeze_confirm_3'.tr(),
        'settings_freeze_confirm_4'.tr(),
      ],
      confirmLabel: 'settings_freeze_confirm_send'.tr(),
      destructive: false,
    );
    if (!confirmed || !context.mounted) return;
    await _send(context, cubit.requestFreeze, 'settings_freeze_sent'.tr());
  }

  static Future<void> _delete(
    BuildContext context,
    String label, {
    required bool last,
  }) async {
    final cubit = context.read<BranchCubit>();
    final confirmed = await showConfirmSheet(
      context: context,
      title: last
          ? 'settings_delete_last_title'.tr()
          : 'settings_delete_confirm_title'.tr(namedArgs: {'branch': label}),
      consequences: last
          ? [
              'settings_delete_last_1'.tr(),
              'settings_delete_last_2'.tr(),
              'settings_delete_last_3'.tr(),
              'settings_delete_last_4'.tr(),
            ]
          : [
              'settings_delete_confirm_1'.tr(),
              'settings_delete_confirm_2'.tr(),
              'settings_delete_confirm_3'.tr(),
              'settings_delete_confirm_4'.tr(),
            ],
      confirmLabel: 'settings_delete_confirm_send'.tr(),
      warning: last
          ? 'settings_delete_last_warning'.tr(namedArgs: {'branch': label})
          : null,
      acknowledgement: last ? 'settings_delete_last_ack'.tr() : null,
      acknowledgementHint: last ? 'settings_delete_last_hint'.tr() : null,
    );
    if (!confirmed || !context.mounted) return;
    await _send(context, cubit.requestDelete, 'settings_delete_sent'.tr());
  }

  static List<Widget> sections(BuildContext context, BranchState state) {
    final name = state.clinicName;
    final branch = state.selected;
    if (branch == null || branch.isDeleted) return const [];
    final lastBranch =
        state.branches.where((item) => !item.isDeleted).length <= 1;
    final label = name == null
        ? ''
        : branchLabel(name, branch, context.locale.languageCode);
    final cubit = context.read<BranchCubit>();
    return [
      const SizedBox(height: AppSpacing.cardGap),
      _FreezeSection(
        branch: branch,
        label: label,
        onRequest: () => _freeze(context, label),
        onCancel: () => _send(
          context,
          cubit.cancelFreeze,
          'settings_request_cancelled'.tr(),
        ),
        onUnfreeze: () =>
            _send(context, cubit.requestUnfreeze, 'publish_unfreeze_sent'.tr()),
      ),
      const SizedBox(height: AppSpacing.cardGap),
      _DeleteSection(
        branch: branch,
        label: label,
        onRequest: () => _delete(context, label, last: lastBranch),
        onCancel: () => _send(
          context,
          cubit.cancelDelete,
          'settings_request_cancelled'.tr(),
        ),
        onCallOff: () => _send(
          context,
          cubit.requestRestore,
          'settings_delete_call_off_sent'.tr(),
        ),
      ),
    ];
  }
}

/// A section's title with the chip that says where its request stands.
class _RequestTitle extends StatelessWidget {
  const _RequestTitle({required this.title, this.badge, this.tone});

  final String title;
  final String? badge;
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.s8,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: context.texts.headline.copyWith(color: context.colors.ink),
        ),
      ),
      if (badge != null) StatusBadge(label: badge!, tone: tone!),
    ],
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.texts.body.copyWith(
      color: context.colors.inkSoft,
      fontWeight: strong ? FontWeight.w600 : null,
    ),
  );
}

/// The day a request was sent, in words.
String _day(BuildContext context, DateTime? day) =>
    day == null ? '' : AppFormat.of(context).date(day, withWeekday: true);

String _sentNote(BuildContext context, DateTime? day) =>
    'settings_request_sent_note'.tr(namedArgs: {'date': _day(context, day)});

class _FreezeSection extends StatelessWidget {
  const _FreezeSection({
    required this.branch,
    required this.label,
    required this.onRequest,
    required this.onCancel,
    required this.onUnfreeze,
  });

  final Branch branch;
  final String label;
  final VoidCallback onRequest;
  final VoidCallback onCancel;
  final VoidCallback onUnfreeze;

  @override
  Widget build(BuildContext context) {
    final frozen = branch.lifecycle == BranchLifecycle.frozen;
    final pending = !frozen && branch.freeze == FreezeRequest.pending;
    final rejected = !frozen && branch.freeze == FreezeRequest.rejected;
    final unfreezing = branch.request == BranchRequest.unfreezePending;
    // D-060: only a published branch, with no approved delete, can freeze.
    final allowed =
        branch.lifecycle == BranchLifecycle.published &&
        branch.request != BranchRequest.deleteApproved;
    return _Card(
      children: [
        _RequestTitle(
          title: 'settings_freeze'.tr(namedArgs: {'branch': label}),
          badge: unfreezing && frozen
              ? 'settings_unfreeze_pending'.tr()
              : pending
              ? 'settings_freeze_pending'.tr()
              : rejected
              ? 'settings_request_rejected'.tr()
              : null,
          tone: rejected ? StatusTone.danger : StatusTone.warning,
        ),
        if (frozen) ...[
          _Note('settings_frozen'.tr(), strong: true),
          _Note('settings_frozen_note'.tr()),
          if (!unfreezing)
            AppButton(
              label: 'settings_unfreeze_action'.tr(),
              variant: AppButtonVariant.tertiary,
              size: AppButtonSize.small,
              expand: false,
              onPressed: onUnfreeze,
            ),
        ] else if (pending) ...[
          _Note(_sentNote(context, branch.freezeRequestedOn), strong: true),
          AppButton(
            label: 'settings_request_cancel'.tr(),
            variant: AppButtonVariant.neutral,
            size: AppButtonSize.small,
            expand: false,
            onPressed: onCancel,
          ),
        ] else ...[
          _Note('settings_freeze_desc'.tr()),
          if (rejected)
            _Note(
              'settings_freeze_rejected_note'.tr(
                namedArgs: {'date': _day(context, branch.freezeRequestedOn)},
              ),
              strong: true,
            ),
          AppButton(
            label: rejected
                ? 'settings_request_again'.tr()
                : 'settings_freeze_action'.tr(),
            variant: AppButtonVariant.tertiary,
            size: AppButtonSize.small,
            expand: false,
            onPressed: onRequest,
            disabledReason: allowed ? null : 'settings_freeze_desc'.tr(),
            showDisabledReason: false,
          ),
        ],
      ],
    );
  }
}

class _DeleteSection extends StatelessWidget {
  const _DeleteSection({
    required this.branch,
    required this.label,
    required this.onRequest,
    required this.onCancel,
    required this.onCallOff,
  });

  final Branch branch;
  final String label;
  final VoidCallback onRequest;
  final VoidCallback onCancel;
  final VoidCallback onCallOff;

  @override
  Widget build(BuildContext context) {
    final request = branch.request;
    final pending = request == BranchRequest.deletePending;
    final rejected = request == BranchRequest.deleteRejected;
    final approved = request == BranchRequest.deleteApproved;
    final approval = branch.approval;
    final callingOff = approval?.cancelRequested ?? false;
    final last = approval?.last;
    final format = AppFormat.of(context);
    return _Card(
      children: [
        _RequestTitle(
          title: 'settings_delete'.tr(namedArgs: {'branch': label}),
          badge: approved
              ? 'settings_delete_approved'.tr()
              : pending
              ? 'settings_delete_pending'.tr()
              : rejected
              ? 'settings_request_rejected'.tr()
              : null,
          tone: pending ? StatusTone.warning : StatusTone.danger,
        ),
        if (approved) ...[
          _Note('settings_delete_approved_note'.tr()),
          if (approval != null && approval.remaining > 0 && last != null)
            Column(
              spacing: AppSpacing.s6,
              children: [
                _Fact(
                  'settings_delete_remaining'.tr(),
                  'settings_delete_remaining_count'.plural(
                    approval.remaining,
                    args: [format.number(approval.remaining)],
                  ),
                ),
                _Fact(
                  'settings_delete_last'.tr(),
                  'settings_delete_last_value'.tr(
                    namedArgs: {
                      'date': format.date(last, withWeekday: true),
                      'time': format.time(last),
                    },
                  ),
                ),
              ],
            ),
          _Note('settings_delete_approved_after'.tr()),
          if (callingOff)
            StatusBadge(
              label: 'settings_delete_call_off_pending'.tr(),
              tone: StatusTone.warning,
            )
          else ...[
            AppButton(
              label: 'settings_delete_call_off'.tr(),
              variant: AppButtonVariant.neutral,
              size: AppButtonSize.small,
              expand: false,
              onPressed: onCallOff,
            ),
            _Note('settings_delete_call_off_hint'.tr()),
          ],
        ] else if (pending) ...[
          _Note(_sentNote(context, branch.requestedOn), strong: true),
          AppButton(
            label: 'settings_request_cancel'.tr(),
            variant: AppButtonVariant.neutral,
            size: AppButtonSize.small,
            expand: false,
            onPressed: onCancel,
          ),
        ] else ...[
          _Note('settings_delete_desc'.tr()),
          if (rejected)
            _Note(
              'settings_delete_rejected_note'.tr(
                namedArgs: {'date': _day(context, branch.requestedOn)},
              ),
              strong: true,
            ),
          AppButton(
            label: rejected
                ? 'settings_request_again'.tr()
                : 'settings_delete_action'.tr(),
            variant: AppButtonVariant.destructive,
            size: AppButtonSize.small,
            expand: false,
            onPressed: onRequest,
          ),
        ],
      ],
    );
  }
}

/// The white card of one request section.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.scheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    padding: const EdgeInsets.all(AppSpacing.cardPadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: children,
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.s12,
    children: [
      Text(
        label,
        style: context.texts.body.copyWith(color: context.colors.inkSoft),
      ),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: context.texts.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}
