// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:gpscam/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame, starting at the login screen.
    await tester.pumpWidget(const MyApp(initialRoute: '/login'));

    // Verify that the login screen renders and asks for Driver Name.
    expect(find.text('Driver Name'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });
}
