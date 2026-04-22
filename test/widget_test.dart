import 'package:flutter_test/flutter_test.dart';
import 'package:scansy/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ScansyApp());
    expect(find.text('Scan'), findsOneWidget);
  });
}
