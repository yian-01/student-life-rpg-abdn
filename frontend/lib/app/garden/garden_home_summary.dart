import 'package:flutter/material.dart';

import '../../features/academic/models/assignment.dart';
import '../../shared/models/schedule_item.dart';
import '../app_data.dart';
import '../cloud/cloud_scope.dart';

class GardenHomeSnapshot {
  const GardenHomeSnapshot({
    required this.coursesToday,
    required this.pendingTasks,
    required this.assignmentsToday,
    required this.hasCourses,
    this.reminder,
  });

  final int coursesToday, pendingTasks, assignmentsToday;
  final bool hasCourses;
  final String? reminder;

  static Future<GardenHomeSnapshot> load() async {
    final now = DateTime.now();
    final campus = await AppData.campus();
    final tasks = await AppData.tasks();
    final day = await campus.schedule(tasks).loadDay(now);
    // A failed read must never be presented as an empty day.
    if (day.errors.isNotEmpty) throw StateError('Incomplete day summary');
    final taskRows = await tasks.list();
    final courses = await campus.courses.list();
    final assignments = day.assignmentDeadlines
        .where((a) => a.status != AssignmentStatus.submitted)
        .toList();
    final upcoming = day.items
        .where((i) => !day.isCompletedTask(i) && i.range.end.isAfter(now))
        .toList();
    String? reminder;
    if (assignments.isNotEmpty) {
      reminder = '今日作业 · ${assignments.first.title}';
    } else if (upcoming.isNotEmpty) {
      final item = upcoming.first;
      final start = item.range.start;
      final time =
          '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';
      reminder = '${start.isAfter(now) ? '接下来 $time' : '正在进行'} · ${item.title}';
    }
    return GardenHomeSnapshot(
      coursesToday: day.items
          .where((i) => i.sourceType == ScheduleSourceType.course)
          .length,
      pendingTasks: taskRows.where((t) => !t.isCompleted).length,
      assignmentsToday: assignments.length,
      hasCourses: courses.isNotEmpty,
      reminder: reminder,
    );
  }
}

class GardenHomeSummary extends StatefulWidget {
  const GardenHomeSummary({super.key, this.load = GardenHomeSnapshot.load});
  final Future<GardenHomeSnapshot> Function() load;

  @override
  State<GardenHomeSummary> createState() => _GardenHomeSummaryState();
}

class _GardenHomeSummaryState extends State<GardenHomeSummary>
    with WidgetsBindingObserver {
  late Future<GardenHomeSnapshot> _future = widget.load();
  DateTime _loadedDate = DateTime.now();
  int? _cloudRevision;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final revision = CloudScope.maybeOf(context)?.dataRevision;
    if (_cloudRevision != null && revision != _cloudRevision) {
      _future = widget.load();
    }
    _cloudRevision = revision;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _loadedDate = DateTime.now();
      _future = widget.load();
    });
  }

  Future<void> _open(String route) async {
    await Navigator.of(context).pushNamed(route);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (_loadedDate.year != now.year ||
        _loadedDate.month != now.month ||
        _loadedDate.day != now.day) {
      _loadedDate = now;
      _future = widget.load();
    }
    final theme = Theme.of(context);
    return FutureBuilder<GardenHomeSnapshot>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('今日摘要暂时无法读取，点击重试'),
          );
        }
        final summary = snapshot.data;
        if (summary == null) {
          return Text('正在读取今日安排…', style: theme.textTheme.bodySmall);
        }
        Widget metric(String title, int value, String route) => TextButton(
          onPressed: () => _open(route),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$title  ', style: theme.textTheme.bodyMedium),
                TextSpan(text: '$value', style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 20,
              runSpacing: 4,
              children: [
                metric('今日课程', summary.coursesToday, '/week'),
                metric('未完成待办', summary.pendingTasks, '/todo'),
                metric('今日截止作业', summary.assignmentsToday, '/assignments'),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: [
                TextButton(
                  onPressed: () => _open('/today'),
                  child: const Text('今日规划'),
                ),
                TextButton(
                  onPressed: () => _open('/todo'),
                  child: const Text('待办清单'),
                ),
                TextButton(
                  onPressed: () => _open('/finance'),
                  child: const Text('生活账本'),
                ),
              ],
            ),
            if (!summary.hasCourses)
              TextButton.icon(
                onPressed: () => _open('/academic'),
                icon: const Icon(Icons.add, size: 15),
                label: const Text('添加第一门课程'),
              )
            else if (summary.reminder != null)
              TextButton(
                onPressed: () => _open('/today'),
                child: Text(
                  summary.reminder!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        );
      },
    );
  }
}
