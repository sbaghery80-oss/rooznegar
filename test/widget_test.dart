import 'package:flutter_test/flutter_test.dart';
import 'package:rooznegar/main.dart';

void main() {
  testWidgets('Rooznegar home screen loads', (tester) async {
    await tester.pumpWidget(const RooznegarApp());
    expect(find.text('روزنگار'), findsOneWidget);
    expect(find.text('کارهای امروز'), findsOneWidget);
  });
}
