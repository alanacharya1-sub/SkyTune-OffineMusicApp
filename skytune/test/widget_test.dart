// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skytune/main.dart';

void main() {
  testWidgets('SkyTune home screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SkyTuneApp());

    // Verify that the home screen is displayed.
    expect(find.text('Recommended'), findsOneWidget);

    // Verify that top bar icons are present
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.grid_view), findsOneWidget);

    // Verify that collection cards are present
    expect(find.text('Chillout'), findsOneWidget);

    // Verify that songs are present in the list
    expect(find.text('Midnight City'), findsOneWidget);
  });
}
