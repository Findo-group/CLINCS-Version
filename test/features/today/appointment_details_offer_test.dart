import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:urclinic_clinic_app/features/appointments/domain/entities/appointment.dart';
import 'package:urclinic_clinic_app/features/branches/domain/entities/branch.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/appointment_actions.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/appointment_sheet.dart';

import '../../helpers/pump_app.dart';

class _Actions extends Mock implements AppointmentActions {}

Appointment _appointment(BookedOffer? offer) => Appointment(
  id: '1',
  branchId: '1',
  number: 1,
  at: DateTime(2027, 1, 3, 9, 30),
  status: AppointmentStatus.confirmed,
  source: AppointmentSource.app,
  patientName: 'سارة',
  doctorName: const LocalizedName(ar: 'فهد', en: 'Fahad'),
  speciality: const LocalizedName(ar: 'تقويم الأسنان', en: 'Orthodontics'),
  offer: offer,
);

BookedOffer _offer({int? percent, num? amount}) => BookedOffer(
  title: const LocalizedName(ar: 'تقويم الأسنان', en: 'Orthodontics'),
  percent: percent,
  amount: amount,
  services: const [LocalizedName(ar: 'تقويم شفاف', en: 'Clear aligners')],
  from: DateTime(2026, 12, 26),
  to: DateTime(2027, 1, 25),
);

Widget _sheet(Appointment appointment) => Scaffold(
  body: SingleChildScrollView(
    child: RepositoryProvider<AppointmentActions>(
      create: (_) => _Actions(),
      child: AppointmentDetails(
        appointment: appointment,
        now: DateTime(2027),
        branchName: const LocalizedName(ar: 'السالمية', en: 'Salmiya'),
      ),
    ),
  ),
);

void main() {
  setUpAll(initLocalizationForTests);

  testLayouts('an appointment with an offer fits', (tester, layout) async {
    await tester.pumpLocalized(
      _sheet(_appointment(_offer(percent: 20))),
      locale: layout.locale,
      size: layout.size,
      textScale: layout.textScale,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the branch, services and discount', (tester) async {
    await tester.pumpLocalized(_sheet(_appointment(_offer(percent: 20))));
    for (final text in ['السالمية', 'تقويم الأسنان', 'خصم', '٢٠٪']) {
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
    expect(find.textContaining('تقويم شفاف'), findsOneWidget);
  });

  testWidgets('shows an amount in dinars', (tester) async {
    await tester.pumpLocalized(_sheet(_appointment(_offer(amount: 7.5))));
    expect(find.text('٧٫٥ د.ك'), findsOneWidget);
  });

  testWidgets('without an offer has no services or discount', (tester) async {
    await tester.pumpLocalized(_sheet(_appointment(null)));
    expect(find.text('خصم'), findsNothing);
    expect(find.text('الخدمات'), findsNothing);
    expect(find.textContaining('السالمية'), findsOneWidget);
  });
}
