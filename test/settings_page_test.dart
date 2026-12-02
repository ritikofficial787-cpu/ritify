import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/widgets/settings_page.dart';

void main() {
  testWidgets('shows Ritify information and switches to light theme', (
    tester,
  ) async {
    ThemeMode? selectedTheme;

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          themeMode: ThemeMode.dark,
          onThemeModeChanged: (themeMode) async {
            selectedTheme = themeMode;
          },
        ),
      ),
    );

    expect(find.text('About Ritify'), findsOneWidget);
    expect(find.text('Made by Ritik Singh'), findsOneWidget);
    expect(find.text('Search and stream music'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();

    expect(selectedTheme, ThemeMode.light);
  });
}
