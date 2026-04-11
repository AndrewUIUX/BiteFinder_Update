import 'package:flutter_test/flutter_test.dart';

import 'package:bitefinder/main.dart';

void main() {
  testWidgets('BiteFinder app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const Main());

    expect(find.text('BiteFinder'), findsOneWidget);
  });
}
