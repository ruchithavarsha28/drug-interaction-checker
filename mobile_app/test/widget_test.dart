
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/main.dart';

void main() {
  testWidgets('DDI Checker app launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const DdiCheckerApp());
    await tester.pump();

    expect(find.text('Drug Checker'), findsWidgets);
  });
}
