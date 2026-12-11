import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bluescan_pro/main.dart';

void main() {
  testWidgets('BlueScan Pro smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const BlueScanApp());
    await tester.pumpAndSettle();

    expect(find.text('BlueScan Workspace'), findsOneWidget);
  });
}
