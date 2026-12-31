import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_todo/main.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory directory;
  late CollectionBox<List<Object?>> box;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('flutter_todo_test');
    final path = '${directory.path}${Platform.pathSeparator}';
    final collection = await BoxCollection.open('db', {'data'}, path: path);
    box = await collection.openBox<List<Object?>>('data');
    await box.put('tasks', [
      {'id': 42, 'title': 'Saved task'},
    ]);
  });

  tearDown(() async {
    await Hive.close();
    directory.deleteSync(recursive: true);
  });

  testWidgets(
    'Loads saved tasks and persists additions, edits, and deletions',
    (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(const MyApp());
        final savedTask = find.text('Saved task');
        await waitForTask(tester, savedTask, findsOneWidget);

        await tester.tap(find.byIcon(Icons.add));
        final newTask = find.textContaining('new todo ');
        await waitForTask(tester, newTask, findsOneWidget);
        expect(await box.get('tasks'), hasLength(2));

        await tester.tap(find.byIcon(Icons.edit).first);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(TextField, 'Saved task'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Updated task');
        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();
        final updatedTask = find.text('Updated task');
        await waitForTask(tester, updatedTask, findsOneWidget);
        expect((await box.get('tasks'))?.first, {
          'id': 42,
          'title': 'Updated task',
        });

        await tester.tap(find.byIcon(Icons.delete).first);
        await waitForTask(tester, updatedTask, findsNothing);
        expect(await box.get('tasks'), hasLength(1));
      });
    },
  );
}

Future<void> waitForTask(
  WidgetTester tester,
  Finder task,
  Matcher matcher,
) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump();
    if (matcher.matches(task, {})) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(task, matcher);
}
