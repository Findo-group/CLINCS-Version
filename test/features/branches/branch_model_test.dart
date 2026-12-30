import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/features/branches/data/models/branch_model.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';

void main() {
  test('open and refused requests are read with their day (Q-16)', () {
    Map<String, Object?> row(String state, Map<String, Object?> requests) => {
      'id': 1,
      'profile': {
        'name': {'ar': 'حولي', 'en': 'Hawalli'},
      },
      'state': state,
      'published': true,
      'hasUnpublishedChanges': false,
      'updatedAt': 'v1',
      'requests': requests,
    };
    const pending = {'status': 'pending', 'sentOn': '2026-12-01'};
    const rejected = {'status': 'rejected', 'sentOn': '2026-11-03'};

    final active = BranchModel.fromApi(
      row('active', {'freeze': pending, 'delete': rejected}),
    );
    expect(active.freeze, FreezeRequest.pending);
    expect(active.freezeRequestedOn, DateTime(2026, 12));
    expect(active.request, BranchRequest.deleteRejected);
    expect(active.requestedOn, DateTime(2026, 11, 3));

    expect(
      BranchModel.fromApi(row('frozen', {'unfreeze': pending})).request,
      BranchRequest.unfreezePending,
    );
    expect(
      BranchModel.fromApi(row('deleted', {'restore': rejected})).request,
      BranchRequest.restoreRejected,
    );

    final approved = BranchModel.fromApi(
      row('deletion_approved', {'restore': pending}),
    );
    expect(approved.request, BranchRequest.deleteApproved);
    expect(approved.approval!.cancelRequested, isTrue);
  });

  Map<String, Object?> branch({
    String state = 'active',
    bool published = true,
  }) => {
    'id': 4,
    'state': state,
    'published': published,
    'hasUnpublishedChanges': true,
    'updatedAt': 'v7',
    'profile': {
      'name': {'ar': 'حولي', 'en': 'Hawalli'},
    },
  };

  test('a contract branch keeps its revision', () {
    expect(
      BranchModel.fromApi(branch()),
      const Branch(
        id: '4',
        name: LocalizedName(ar: 'حولي', en: 'Hawalli'),
        lifecycle: BranchLifecycle.published,
        hasChanges: true,
        version: 'v7',
      ),
    );
  });

  test('state and published give the lifecycle', () {
    BranchLifecycle of(String state, {bool published = true}) =>
        BranchModel.fromApi(
          branch(state: state, published: published),
        ).lifecycle;
    expect(of('active', published: false), BranchLifecycle.draft);
    expect(of('deletion_approved'), BranchLifecycle.published);
    expect(of('frozen'), BranchLifecycle.frozen);
    expect(of('deleted'), BranchLifecycle.deleted);
    expect(() => of('lost'), throwsFormatException);
  });

  test(
    'null review publishes directly and review status survives local writes',
    () {
      final first = BranchModel.fromApi({
        ...branch(published: false),
        'review': null,
      });
      expect(first.submission, BranchSubmission.publish);
      final pending = BranchModel.fromApi({
        ...branch(published: false),
        'review': {'status': 'pending'},
      }).copyWith(version: 'v8', hasChanges: false);
      expect(pending.reviewStatus, BranchReviewStatus.pending);
      expect(pending.lifecycle, BranchLifecycle.review);
      expect(pending.submission, isNull);
    },
  );

  test('a bilingual name with an empty side shows the other (Q-13)', () {
    expect(
      BranchModel.bilingual({'ar': '', 'en': 'Dentistry'}),
      const LocalizedName(ar: 'Dentistry', en: 'Dentistry'),
    );
    expect(() => BranchModel.bilingual('name'), throwsFormatException);
  });
}
