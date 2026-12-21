import 'package:urclinic_clinic_app/core/network/clinic_api.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/emergency/data/datasources/emergency_remote_data_source.dart';
import 'package:urclinic_clinic_app/features/emergency/data/models/emergency_model.dart';
import 'package:urclinic_clinic_app/features/emergency/domain/entities/emergency_request.dart';
import 'package:urclinic_clinic_app/features/workspace/data/datasources/workspace_remote_data_source.dart';

/// Today's emergency requests from the `/bootstrap` snapshot, and the
/// «وصل» / «ما وصل» marks the clinic saves on them (docs/api/emergency.md).
/// Each change is written back to the snapshot, so every view sees it.
final class BootstrapEmergencyDataSource implements EmergencyRemoteDataSource {
  const BootstrapEmergencyDataSource(this._api, this._workspace, this._clock);

  final ClinicApi _api;
  final WorkspaceRemoteDataSource _workspace;
  final Clock _clock;

  @override
  Future<List<EmergencyRequest>> today(String branchId) async =>
      (await _workspace.load()).emergenciesOf(branchId, _clock.now());

  @override
  Future<EmergencyRequest> setStatus(String id, EmergencyStatus status) async {
    final credential = _workspace.credential;
    final current = await _workspace.emergency(id);
    final response = await _api.request<Map<String, Object?>>(
      '/emergency-requests/$id',
      method: 'PUT',
      data: {
        'updatedAt': current.version,
        'status': EmergencyModel.statusValue(status),
      },
    );
    // ASSUMPTION(api): Q-51, the answer is empty (204), so the new revision
    // is read from `/bootstrap`; it carries one when the server sends it.
    final saved = switch (response) {
      {'updatedAt': final String version} => current.copyWith(
        status: status,
        version: version,
      ),
      _ => await _reload(current, status),
    };
    if (identical(credential, _workspace.credential)) {
      _workspace.replaceEmergency(saved);
    }
    return saved;
  }

  /// The saved request as the server now holds it. The change is already
  /// saved, so a failed read keeps the status sent.
  Future<EmergencyRequest> _reload(
    EmergencyRequest current,
    EmergencyStatus status,
  ) async {
    try {
      return await _workspace.emergency(current.id, refresh: true);
    } on Object {
      return current.copyWith(status: status);
    }
  }
}
