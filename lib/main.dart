import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import 'update.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'ToDo'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  CollectionBox<List<Object?>>? _box;
  List<Map<String, Object?>> _tasks = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _readTasks();
  }

  Future<void> _readTasks() async {
    try {
      final collection = await BoxCollection.open('db', {'data'});
      final box = await collection.openBox<List<Object?>>('data');
      final storedTasks = await box.get('tasks') ?? [];
      final tasks = storedTasks
          .map((task) => Map<String, Object?>.from(task as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _box = box;
        _tasks = tasks;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not load tasks.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        children: [
          for (final task in _tasks)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${task['title']}',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => _updateTask(task),
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  onPressed: _saving ? null : () => _deleteTask(task),
                  icon: const Icon(Icons.delete),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _box == null || _saving ? null : _createTask,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _createTask() {
    final now = DateTime.now();
    return _saveTasks([
      ..._tasks,
      {
        'id': '${now.microsecondsSinceEpoch}',
        'title': 'new todo ${now.millisecondsSinceEpoch}',
      },
    ]);
  }

  Future<void> _deleteTask(Map<String, Object?> task) {
    return _saveTasks(_tasks.where((item) => item != task).toList());
  }

  Future<void> _updateTask(Map<String, Object?> task) async {
    final title = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => UpdatePage(title: '${task['title']}'),
      ),
    );
    if (!mounted || title == null) return;
    await _saveTasks([
      for (final item in _tasks)
        if (item == task) {...item, 'title': title} else item,
    ]);
  }

  Future<void> _saveTasks(List<Map<String, Object?>> tasks) async {
    final box = _box;
    if (box == null || _saving) return;
    setState(() => _saving = true);
    try {
      await box.put('tasks', tasks);
      if (!mounted) return;
      setState(() => _tasks = tasks);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not save tasks.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
