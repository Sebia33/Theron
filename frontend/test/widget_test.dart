// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:theron_chess_ai/main.dart';
import 'package:theron_chess_ai/core/theme.dart';

void main() {
  testWidgets('App renders with correct theme and home',
      (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: TheronChessApp()));

    // Verify that the app exists
    expect(find.byType(MaterialApp), findsOneWidget);

    // Verify debugShowCheckedModeBanner is false
    final MaterialApp app = tester.widget(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, false);
    expect(app.title, 'Theron Chess AI');

    // Verify dark theme is used by checking scaffold background color
    expect(app.theme?.scaffoldBackgroundColor,
        AppTheme.darkTheme.scaffoldBackgroundColor);

    // Pump past the splash screen timer (3s) and any navigation
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
