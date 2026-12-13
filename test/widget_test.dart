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
    expect(find.text('آرشیو حکمت‌ها و علاقه‌مندی‌ها'), findsNothing);
    expect(find.text('حکمت روز'), findsOneWidget);
    expect(find.text('حکمت ۸۱'), findsOneWidget);
    expect(find.text('قِيمَةُ كُلِّ امْرِئٍ مَا يُحْسِنُهُ'), findsOneWidget);
    expect(find.text('آرشیو حکمت‌ها'), findsNothing);
    expect(find.text('سلام، روزت بخیر'), findsOneWidget);
    expect(find.text('برنامه‌ریزی ساعتی'), findsOneWidget);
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
    await tester.scrollUntilVisible(
      find.text('مطابق تنظیمات دستگاه'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('مطابق تنظیمات دستگاه'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('انتخاب پوسته'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('انتخاب پوسته'), findsOneWidget);
    expect(find.text('نوع قلم'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('وزیرمتن به‌صورت همراه برنامه نصب می‌شود و به قلم گوشی وابسته نیست.'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('وزیرمتن (پیشنهادی)'), findsOneWidget);
    expect(find.text('وزیرمتن به‌صورت همراه برنامه نصب می‌شود و به قلم گوشی وابسته نیست.'), findsOneWidget);
  });
}
