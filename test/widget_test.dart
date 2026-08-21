import 'package:flutter_test/flutter_test.dart';

import 'package:setu/app.dart';

void main() {
  testWidgets('Setu home shows offline-first entry point', (tester) async {
    await tester.pumpWidget(const SetuApp());
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Child check-up\nमुलाची तपासणी'), findsOneWidget);
    expect(find.text('Offline ready'), findsOneWidget);
    expect(find.text('Start new check-up / नवीन तपासणी'), findsOneWidget);
  });
}
