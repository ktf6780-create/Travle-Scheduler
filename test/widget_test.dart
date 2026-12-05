import 'package:flutter_test/flutter_test.dart';
import 'package:japan_trip_mate/main.dart';

void main() {
  testWidgets('JapanTripMateApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const JapanTripMateApp());
    expect(find.text('일정'), findsOneWidget);
    expect(find.text('준비물'), findsOneWidget);
    expect(find.text('환율·현금'), findsOneWidget);
    expect(find.text('회화'), findsOneWidget);
  });
}
