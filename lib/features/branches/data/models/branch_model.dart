import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';

/// [fromApi] reads `branches[]` of `/bootstrap` (`clinic-v1.yaml`);
/// [fromJson] reads the mock files.
abstract final class BranchModel {
  /// A contract `Bilingual`.
  // ASSUMPTION(api): Q-13, an empty side shows the other language.
  static LocalizedName bilingual(Object? json) => switch (json) {
    {'ar': final String ar, 'en': final String en} => LocalizedName(
      ar: ar.isEmpty ? en : ar,
      en: en.isEmpty ? ar : en,
    ),
    _ => throw const FormatException('Invalid bilingual name'),
  };

  static Branch fromApi(Object? json) {
    if (json
        case final Map<String, Object?> row &&
            {
              'id': final int id,
              'profile': {'name': final Object? name},
              'state': final String state,
              'published': final bool published,
              'hasUnpublishedChanges': final bool hasChanges,
              'updatedAt': final String version,
            }) {
      final reviewStatus = switch (row['review']) {
        null => null,
        {'status': 'draft'} => BranchReviewStatus.draft,
        {'status': 'pending'} => BranchReviewStatus.pending,
        {'status': 'approved'} => BranchReviewStatus.approved,
        {'status': 'rejected'} => BranchReviewStatus.rejected,
        _ => throw const FormatException('Invalid branch review status'),
      };
      final requests = row['requests'];
      final freeze = _record(requests, 'freeze');
      final approved = state == 'deletion_approved';
      final restore = _record(requests, 'restore');
      // Which request the branch's state can have open or refused.
      final (request, sentOn) = approved
          ? (BranchRequest.deleteApproved, null)
          : switch (state) {
              'deleted' => _sent(
                restore,
                BranchRequest.restorePending,
                BranchRequest.restoreRejected,
              ),
              _ => _firstSent([
                _sent(
                  _record(requests, 'delete'),
                  BranchRequest.deletePending,
                  BranchRequest.deleteRejected,
                ),
                if (state == 'frozen')
                  _sent(
                    _record(requests, 'unfreeze'),
                    BranchRequest.unfreezePending,
                    BranchRequest.unfreezeRejected,
                  ),
              ]),
            };
      return Branch(
        id: id.toString(),
        name: bilingual(name),
        request: request,
        requestedOn: sentOn,
        approval: approved
            ? DeleteApproval(cancelRequested: restore?.pending ?? false)
            : null,
        freeze: switch (freeze?.pending) {
          true => FreezeRequest.pending,
          false => FreezeRequest.rejected,
          null => FreezeRequest.none,
        },
        freezeRequestedOn: freeze?.sentOn,
        reviewStatus: reviewStatus,
        lifecycle: switch (state) {
          'frozen' => BranchLifecycle.frozen,
          'deleted' => BranchLifecycle.deleted,
          'active' || 'deletion_approved' => switch (reviewStatus) {
            BranchReviewStatus.pending => BranchLifecycle.review,
            BranchReviewStatus.rejected => BranchLifecycle.rejected,
            _ when published => BranchLifecycle.published,
            BranchReviewStatus.approved => BranchLifecycle.approved,
            _ => BranchLifecycle.draft,
          },
          _ => throw const FormatException('Invalid clinic branch state'),
        },
        hasChanges: hasChanges,
        emergencyOn: row['emergencyOn'] == true,
        // ASSUMPTION(api): Q-28, the contract sends the saved switch only;
        // patients are taken to see the same until a change this session.
        emergencyLive: row['emergencyOn'] == true,
        version: version,
      );
    }
    throw const FormatException('Invalid clinic branch');
  }

  // ASSUMPTION(api): Q-16, each entry of `requests` is
  // `{status: pending|rejected, sentOn: yyyy-mm-dd…}`.
  static ({bool pending, DateTime? sentOn})? _record(
    Object? requests,
    String type,
  ) {
    if (requests is! Map<String, Object?>) return null;
    final record = requests[type];
    if (record is! Map<String, Object?>) return null;
    final status = record['status'];
    if (status != 'pending' && status != 'rejected') return null;
    final sentOn = record['sentOn'];
    return (
      pending: status == 'pending',
      sentOn: sentOn is String && sentOn.length >= 10
          ? DateTime.tryParse(sentOn.substring(0, 10))
          : null,
    );
  }

  static (BranchRequest, DateTime?) _sent(
    ({bool pending, DateTime? sentOn})? record,
    BranchRequest pending,
    BranchRequest rejected,
  ) => record == null
      ? (BranchRequest.none, null)
      : (record.pending ? pending : rejected, record.sentOn);

  static (BranchRequest, DateTime?) _firstSent(
    List<(BranchRequest, DateTime?)> sent,
  ) => sent.firstWhere(
    (entry) => entry.$1 != BranchRequest.none,
    orElse: () => (BranchRequest.none, null),
  );

  /// `account` of `/bootstrap` with its branches.
  static ClinicBranches clinicFromApi(
    Object? account,
    List<Object?> branches,
  ) => switch (account) {
    {'name': final Object? name, 'updatedAt': final String version} =>
      ClinicBranches(
        clinicName: bilingual(name),
        version: version,
        branches: List.unmodifiable(branches.map(fromApi)),
      ),
    _ => throw const FormatException('Invalid clinic account'),
  };

  // ASSUMPTION(api): the mock's field names and values are ours
  // (docs/api/branches.md).
  static LocalizedName name(Object? json) {
    final map = json! as Map<String, Object?>;
    return LocalizedName(ar: map['ar']! as String, en: map['en']! as String);
  }

  static Branch fromJson(Map<String, Object?> json) => Branch(
    id: json['id']! as String,
    name: name(json['name']),
    lifecycle: BranchLifecycle.values.byName(json['lifecycle']! as String),
    reviewStatus: switch (json['lifecycle']) {
      'draft' => BranchReviewStatus.draft,
      'review' => BranchReviewStatus.pending,
      'approved' => BranchReviewStatus.approved,
      'rejected' => BranchReviewStatus.rejected,
      _ => null,
    },
    request: _request(json['request'] as String?),
    hasChanges: json['has_changes'] as bool? ?? false,
    restoreDaysLeft: json['restore_days_left'] as int?,
    emergencyOn: json['emergency_on'] as bool? ?? false,
    emergencyLive: json['emergency_live'] as bool? ?? false,
    requestedOn: _day(json['requested_on']),
    freeze: switch (json['freeze']) {
      'pending' => FreezeRequest.pending,
      'rejected' => FreezeRequest.rejected,
      _ => FreezeRequest.none,
    },
    freezeRequestedOn: _day(json['freeze_requested_on']),
    approval: switch (json['approval']) {
      final Map<String, Object?> a => DeleteApproval(
        remaining: a['remaining']! as int,
        last: DateTime.parse(a['last']! as String),
        cancelRequested: a['cancel_requested'] as bool? ?? false,
      ),
      _ => null,
    },
  );

  static DateTime? _day(Object? raw) =>
      raw is String ? DateTime.parse(raw) : null;

  static BranchRequest _request(String? raw) => switch (raw) {
    'unfreeze_pending' => BranchRequest.unfreezePending,
    'unfreeze_rejected' => BranchRequest.unfreezeRejected,
    'delete_pending' => BranchRequest.deletePending,
    'delete_approved' => BranchRequest.deleteApproved,
    'delete_rejected' => BranchRequest.deleteRejected,
    'restore_pending' => BranchRequest.restorePending,
    'restore_rejected' => BranchRequest.restoreRejected,
    _ => BranchRequest.none,
  };

  static ClinicBranches clinicFromJson(Map<String, Object?> json) =>
      ClinicBranches(
        clinicName: name(json['clinic']),
        branches: [
          for (final raw in json['branches']! as List<Object?>)
            fromJson(raw! as Map<String, Object?>),
        ],
      );
}
