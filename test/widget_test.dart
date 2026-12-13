import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rooznegar/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Rooznegar home screen loads', (tester) async {
    await tester.pumpWidget(const RooznegarApp());
    await tester.pumpAndSettle();

    expect(find.text('روزنگار'), findsOneWidget);
    expect(find.text('سلام، روزت بخیر'), findsOneWidget);
    expect(find.text('برنامه ساعتی فردا'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('هنوز کاری ثبت نشده است'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('هنوز کاری ثبت نشده است'), findsOneWidget);
  });

  testWidgets('bottom navigation opens the calendar and settings', (tester) async {
    await tester.pumpWidget(const RooznegarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('تقویم'));
    await tester.pumpAndSettle();
    expect(find.textContaining('تقویم'), findsWidgets);

    await tester.tap(find.text('بیشتر'));
    await tester.pumpAndSettle();
    expect(find.text('مدیریت دسته‌بندی‌ها'), findsOneWidget);
    expect(find.text('رویدادها و یادآورها'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('مطابق تنظیمات دستگاه'), findsOneWidget);
    expect(find.text('انتخاب پوسته'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('تهیه نسخه پشتیبان'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('تهیه نسخه پشتیبان'), findsOneWidget);
    expect(find.text('بازیابی نسخه پشتیبان'), findsOneWidget);
  });
}
