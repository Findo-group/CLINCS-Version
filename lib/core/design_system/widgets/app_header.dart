import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:urclinic_clinic_app/core/design_system/app_spacing.dart';
import 'package:urclinic_clinic_app/core/design_system/app_theme_context.dart';
import 'package:urclinic_clinic_app/core/design_system/icons/app_icons.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/header_button.dart';
import 'package:urclinic_clinic_app/core/text/app_format.dart';

/// Padding of the blue header (canvas: 14 top, 16 sides, 38 bottom so the
/// body can rise 24 over it).
const headerPadding = EdgeInsetsDirectional.fromSTEB(
  AppSpacing.s16,
  AppSpacing.s14,
  AppSpacing.s16,
  38,
);

/// Header of the four main screens (the demo's top bar): the branch box
/// opens "Choose branch", the bell shows the unread total and hides the
/// number at zero (R54).
class AppHeader extends StatelessWidget {
  const AppHeader({
    required this.branchName,
    required this.dateLabel,
    required this.unreadCount,
    required this.onBranchTap,
    required this.onNotificationsTap,
    this.countLabel,
    super.key,
  });

  final String branchName;

  /// Today's date, already formatted for the language.
  final String dateLabel;

  final int unreadCount;
  final VoidCallback onBranchTap;
  final VoidCallback onNotificationsTap;

  /// Formats the unread count in the interface language.
  final String Function(int count)? countLabel;

  @override
  Widget build(BuildContext context) {
    final onPrimary = context.scheme.onPrimary;
    // The demo: the branch sits in a framed box next to the bell, and the
    // date runs under both.
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: headerPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s10,
          children: [
            Row(
              spacing: AppSpacing.s10,
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'header_change_branch'.tr(),
                    excludeSemantics: true,
                    child: Material(
                      color: context.colors.headerControl,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        side: BorderSide(
                          color: onPrimary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: InkWell(
                        onTap: onBranchTap,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppSizes.minTapTarget,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s10,
                            ),
                            child: Row(
                              spacing: AppSpacing.s6,
                              children: [
                                Expanded(
                                  child: Text(
                                    branchName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.texts.body.copyWith(
                                      color: onPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  AppIcons.expand,
                                  size: 18,
                                  color: onPrimary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                HeaderIconButton(
                  icon: AppIcons.notifications,
                  semanticLabel: 'header_notifications'.tr(),
                  onPressed: onNotificationsTap,
                  badge: unreadCount > 0
                      ? _UnreadBadge(
                          text: (countLabel ?? AppFormat.of(context).number)(
                            unreadCount,
                          ),
                        )
                      : null,
                ),
              ],
            ),
            Text(
              dateLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.caption.copyWith(
                color: context.colors.onHeaderMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Canvas: 20 high, pill, red with a 2 px ring in the header blue.
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.text});

  final String text;

  static const _size = 20.0;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colors.danger,
      borderRadius: BorderRadius.circular(AppRadius.control),
      border: Border.all(color: context.scheme.primary, width: 2),
    ),
    child: Text(
      text,
      style: context.texts.micro.copyWith(
        color: context.scheme.onPrimary,
        height: 1,
      ),
    ),
  );
}
