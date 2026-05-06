import 'package:flutter_test/flutter_test.dart';
import 'package:mapsapp/main.dart';

void main() {
  testWidgets('Check if Map Screen loads', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MapsApp());

    // Verify that the search text exists
    expect(find.byType(MapsApp), findsOneWidget);
  });
}
