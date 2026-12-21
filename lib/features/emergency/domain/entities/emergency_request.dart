import 'package:equatable/equatable.dart';

/// R57, R71: a request is new until the clinic marks the patient arrived
/// or not arrived.
enum EmergencyStatus { newRequest, arrived, notArrived }

final class EmergencyRequest extends Equatable {
  const EmergencyRequest({
    required this.id,
    required this.number,
    required this.branchId,
    required this.at,
    required this.status,
    required this.patientName,
    this.holderName,
    this.holderRelation,
    this.phone,
    this.version,
  });

  final String id;
  final int number;
  final String branchId;

  /// When the request was sent (Kuwait time).
  final DateTime at;
  final EmergencyStatus status;
  final String patientName;
  final String? holderName;
  final String? holderRelation;

  /// The holder's number (R57).
  final String? phone;

  /// The server's revision of the request, sent back with a change.
  final String? version;

  bool get isNew => status == EmergencyStatus.newRequest;

  EmergencyRequest copyWith({EmergencyStatus? status, String? version}) =>
      EmergencyRequest(
        id: id,
        number: number,
        branchId: branchId,
        at: at,
        status: status ?? this.status,
        patientName: patientName,
        holderName: holderName,
        holderRelation: holderRelation,
        phone: phone,
        version: version ?? this.version,
      );

  @override
  List<Object?> get props => [
    id,
    number,
    branchId,
    at,
    status,
    patientName,
    holderName,
    holderRelation,
    phone,
    version,
  ];
}
