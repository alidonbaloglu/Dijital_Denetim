// Basic widget test for Denetim App

import 'package:flutter_test/flutter_test.dart';
import 'package:denetim_app/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const DenetimApp());

    // Verify that the login screen is displayed
    expect(find.text('İSG Denetim'), findsOneWidget);
  });
}
