import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pr10/main.dart';

void main() {
  testWidgets('Notes app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NotesApp());

    expect(find.text('Менеджер нотаток'), findsOneWidget);
  });

  testWidgets('Layout: search on top, text field at bottom', (WidgetTester tester) async {
    await tester.pumpWidget(const NotesApp());
    await tester.pump();

    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.text('Оберіть нотатку або створіть нову для редагування'), findsOneWidget);
  });

  testWidgets('Add note button visible', (WidgetTester tester) async {
    await tester.pumpWidget(const NotesApp());
    await tester.pump();

    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
