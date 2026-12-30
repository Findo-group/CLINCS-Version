import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/app/app.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_button.dart';
import 'package:urclinic_clinic_app/core/design_system/widgets/app_tab_bar.dart';
import 'package:urclinic_clinic_app/core/di/service_locator.dart';
import 'package:urclinic_clinic_app/core/l10n/app_locales.dart';
import 'package:urclinic_clinic_app/core/time/clock.dart';
import 'package:urclinic_clinic_app/features/today/presentation/cubit/today_cubit.dart';
import 'package:urclinic_clinic_app/features/today/presentation/pages/attendance_page.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/attendance_row.dart';
import 'package:urclinic_clinic_app/features/today/presentation/widgets/attendance_tiles.dart';

import '../helpers/auth_fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/shell_fakes.dart';

/// Today on the mock clinic (phase 4), at 2:20 pm: Hawalli has two
/// appointments to mark, a phone booking, two new emergencies and one
/// cancelled appointment.
void main() {
  setUpAll(initLocalizationForTests);
  setUp(registerShellFakes);
  tearDown(sl.reset);

  Future<void> start(WidgetTester tester, {LayoutCase? layout}) async {
    final l =
        layout ??
        (locale: AppLocales.arabic, size: defaultViewport, textScale: 1.0);
    tester.setLayout(size: l.size, textScale: l.textScale);
    await tester.pumpWidget(
      localizedTestRoot(
        locale: l.locale,
        child: App(session: signedInSession()),
      ),
    );
    await tester.pumpUntilLocalized();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder tabCount(String n) =>
      find.descendant(of: find.byType(AppTabBar), matching: find.text(n));

  Finder inToast(String text) =>
      find.descendant(of: find.byType(SnackBar), matching: find.text(text));

  testWidgets('the day: title, counters, emergencies and the list', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('موعد اليوم'), findsOneWidget);
    expect(find.text('٨'), findsOneWidget);
    expect(find.text('ملغية اليوم'), findsOneWidget);
    expect(find.text('خالد العنزي'), findsOneWidget);
    expect(find.text('#٣١٢'), findsOneWidget);
    expect(find.textContaining('٢:١٦ مساءً'), findsOneWidget);
    expect(find.text('جديد'), findsWidgets);
    // The demo has no "now" line, progress ring or "next" line.
    expect(find.textContaining('الآن، '), findsNothing);
    expect(find.textContaining('كل شغل اليوم في صفحة وحدة'), findsOneWidget);
    expect(find.text('مسكّرة اليوم'), findsOneWidget);
    // Cancelled appointments leave the list (R64).
    expect(find.text('بدر الفضلي'), findsNothing);
    expect(find.text('حجز بالتلفون'), findsOneWidget);
    expect(find.text('تحتاج حضور'), findsWidgets);
    expect(tabCount('٢'), findsNWidgets(2));
  });

  testWidgets('attended, then undo from the row (R16)', (tester) async {
    await start(tester);
    await tap(tester, find.widgetWithText(AppButton, 'تم الحضور').first);

    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.textContaining('تم تسجيل حضور'),
      ),
      findsOneWidget,
    );
    expect(tabCount('١'), findsOneWidget);

    // The row keeps «تراجع» under it.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap(tester, find.text('تراجع').first);
    expect(tabCount('٢'), findsNWidgets(2));
  });

  testWidgets('the toast undoes a "not attended"', (tester) async {
    await start(tester);
    await tap(tester, find.widgetWithText(AppButton, 'لم يتم الحضور').first);
    expect(tabCount('١'), findsOneWidget);
    await tester.tap(inToast('تراجع'));
    await tester.pumpAndSettle();
    expect(tabCount('٢'), findsNWidgets(2));
  });

  testWidgets('an emergency marked arrived leaves the new list', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('وصل').first);
    expect(inToast('تم تسجيل وصول خالد العنزي'), findsOneWidget);
    expect(find.text('خالد العنزي'), findsNothing);
    expect(tabCount('١'), findsOneWidget);
  });

  testWidgets('details of a family member, with the medical file', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.textContaining('نورة العجمي'));
    expect(find.text('موعد #١٠٣١'), findsOneWidget);
    expect(find.text('تابع لـ'), findsOneWidget);
    expect(find.text('سالم العجمي (ابنة)'), findsOneWidget);
    expect(find.text('رقم التلفون'), findsOneWidget);
    expect(find.text('الملف الطبي'), findsOneWidget);
    expect(find.text('التقارير المرفوعة'), findsOneWidget);
    expect(find.text('تقرير أشعة الأسنان'), findsOneWidget);
    // The demo cancels an appointment still to come; this one has started.
    expect(find.text('إلغاء الموعد'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel needs a reason, then leaves the list (R17)', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('دانة المطيري'));
    await tap(tester, find.text('إلغاء الموعد'));
    // The reason box opens in the same sheet, with the red button.
    expect(find.textContaining('سبب الإلغاء'), findsOneWidget);

    await tap(tester, find.text('إلغاء الموعد').last);
    expect(find.text('اكتب السبب. يوصل للمريض.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'الطبيب عنده ظرف طارئ');
    await tap(tester, find.text('إلغاء الموعد').last);

    expect(inToast('انلغى الموعد، ووصل السبب للمريض'), findsOneWidget);
    expect(find.text('دانة المطيري'), findsNothing);
    expect(find.text('٧'), findsOneWidget);
  });

  testWidgets('a phone booking opens its time', (tester) async {
    await start(tester);
    await tap(tester, find.text('جاسم البلوشي'));
    expect(find.text('رقم التلفون'), findsOneWidget);
    await tap(tester, find.text('فتح الوقت'));
    expect(inToast('انفتح الوقت ورجع متاح'), findsOneWidget);
    expect(find.text('جاسم البلوشي'), findsNothing);
  });

  testWidgets('the counter opens Attendance; marked rows stay to undo', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('تحتاج حضور').first);
    expect(find.byType(AttendancePage), findsOneWidget);
    expect(find.textContaining('نورة العجمي'), findsOneWidget);
    expect(find.text('محمد الكندري'), findsOneWidget);

    await tap(tester, find.widgetWithText(AppButton, 'تم الحضور').first);
    expect(
      find.descendant(
        of: find.byType(AttendanceRow),
        matching: find.textContaining('نورة العجمي'),
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('تراجع'), findsOneWidget);

    await tap(tester, find.text('كل مواعيد اليوم'));
    expect(find.text('الأزرار تطلع بعد وقت الموعد'), findsWidgets);
  });

  testWidgets('Attendance counts in four tiles and lists what was marked', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('تحتاج حضور').first);
    expect(find.byType(AttendancePage), findsOneWidget);

    // The demo's four counts, and the third tab.
    expect(find.byType(AttendanceTiles), findsOneWidget);
    for (final label in [
      'تحتاج تحديد الحضور',
      'تم الحضور',
      'لم يتم الحضور',
      'لاحقاً اليوم',
    ]) {
      expect(
        find.descendant(
          of: find.byType(AttendanceTiles),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('تمت'), findsOneWidget);

    TodayCubit cubit() =>
        tester.element(find.byType(AttendancePage)).read<TodayCubit>();
    final now = sl<Clock>().now();
    final before = cubit().state.attendanceCounts(now);

    await tap(tester, find.widgetWithText(AppButton, 'تم الحضور').first);
    final after = cubit().state.attendanceCounts(now);
    expect(after.pending, before.pending - 1);
    expect(after.attended, before.attended + 1);

    // «تمت» lists it, still with «تراجع» (marked on this visit).
    await tap(tester, find.text('تمت'));
    expect(
      find.byType(AttendanceRow),
      findsNWidgets(after.attended + after.notAttended),
    );
    // Every marked row has «تراجع» (the toast has its own, not a button).
    expect(
      find.widgetWithText(AppButton, 'تراجع'),
      findsNWidgets(after.attended + after.notAttended),
    );
  });

  testWidgets('a branch not yet published says why it is empty', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('عيادة النور للأسنان – حولي'));
    await tap(tester, find.text('عيادة النور للأسنان – السالمية'));
    expect(find.text('المواعيد تبدأ بعد نشر الفرع.'), findsOneWidget);
    expect(find.text('موعد اليوم'), findsNothing);
  });

  testWidgets('a frozen branch still lists its booked appointments (R44)', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('عيادة النور للأسنان – حولي'));
    await tap(tester, find.text('عيادة النور للأسنان – الجهراء'));
    expect(find.text('مشعل العتيبي'), findsOneWidget);
  });

  testLayouts('the details sheet and Attendance fit', (tester, layout) async {
    await start(tester, layout: layout);
    final ar = layout.locale.languageCode == 'ar';
    await tap(tester, find.text(ar ? 'نورة العجمي' : 'نورة العجمي'));
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tap(tester, find.text(ar ? 'تحتاج حضور' : 'Need attendance').first);
    expect(tester.takeException(), isNull);
  });
}
