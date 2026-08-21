import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu_dashboard/main.dart';
import 'package:setu_dashboard/src/presentation/sign_in_page.dart';

void main() {
  testWidgets('an unauthenticated visitor gets the sign-in page, never the queue', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SetuDashboard()));
    await tester.pump();

    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('SI-10 — the positioning disclaimer is on the entry screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SetuDashboard()));
    await tester.pump();

    expect(find.textContaining('Not a diagnosis'), findsOneWidget);
  });

  testWidgets('sign-in refuses to submit an empty form', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SetuDashboard()));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter your worker code'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });
}
