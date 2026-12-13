import '../../../app/l10n/ui_text.dart';
import 'package:flutter/material.dart';

import '../../../app/data/campus_data.dart';
import '../../../app/data/campus_store.dart';
import '../../../app/module_body.dart';
import '../../../shared/models/schedule_item.dart';
import '../../../shared/models/time_range.dart';
import '../../../shared/presentation/civil_datetime_field.dart';
import '../../../shared/presentation/record_editor_dialog.dart';
import '../models/assignment.dart';
import '../models/course.dart';
import '../models/course_adjustment.dart';
import '../models/exam.dart';
import '../models/semester.dart';
import '../services/course_occurrence_service.dart';
import 'academic_editors.dart';
import 'assignment_exam_page.dart';

class CourseDetailPage extends StatefulWidget {
  const CourseDetailPage({
    super.key,
    required this.data,
    required this.id,
    this.occurrence,
  });

  final CampusData data;
  final String id;
  final ScheduleItem? occurrence;

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

typedef _CourseDetail = ({
  Course course,
  List<Semester> semesters,
  List<Assignment> assignments,
  List<Exam> exams,
});

class _CourseDetailPageState extends State<CourseDetailPage> {
  late Future<_CourseDetail?> _detail = _load();
  bool _working = false;
  TimeRange? _original;

  Future<_CourseDetail?> _load() async {
    final course = await widget.data.courses.getById(widget.id);
    if (course == null) return null;
    return (
      course: course,
      semesters: await widget.data.semesters.list(),
      assignments: sortAssignmentsForDisplay(
        await widget.data.assignments.listForCourse(course.id),
      ),
      exams: sortExamsForDisplay(
        await widget.data.exams.listForCourse(course.id),
      ),
    );
  }

  void _reload() => setState(() => _detail = _load());

  Future<void> _dialog(Widget child) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      if (await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => child,
              ) ==
              true &&
          mounted) {
        _reload();
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _storeAdjustment(String id, CourseAdjustment? adjustment) async {
    final latest = await widget.data.courses.getById(widget.id);
    if (latest == null) throw const FormatException('课程已经删除。');
    final candidate = Course.fromJson({
      ...latest.toJson(),
      'adjustments': [
        for (final row in latest.adjustments)
          if (row.occurrenceId != id) row.toJson(),
        if (adjustment != null) adjustment.toJson(),
      ],
    }, scoreScaleMax: CampusStore.scoreScaleMax);
    final term = await widget.data.semesters.getById(latest.semesterId);
    if (term == null) throw const FormatException('所属学期已删除。');
    validateCourseAdjustments(candidate, term);
    await widget.data.courses.update(candidate);
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      AppLanguage.of(context);
      return Scaffold(
        appBar: AppBar(title: const UiText('课程详情')),
        body: FutureBuilder<_CourseDetail?>(
          future: _detail,
          builder: (context, snapshot) {
            final detail = snapshot.data;
            if (snapshot.connectionState != ConnectionState.done &&
                detail == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: _reload,
                  child: const UiText('读取课程失败，点击重试'),
                ),
              );
            }
            if (detail == null) return const Center(child: UiText('课程已删除'));
            final course = detail.course;
            final occurrence = widget.occurrence;
            final current = course.adjustments
                .where((row) => row.occurrenceId == occurrence?.id)
                .firstOrNull;
            _original ??= current?.original ?? occurrence?.range;
            final original = _original;
            final term = detail.semesters
                .where((row) => row.id == course.semesterId)
                .firstOrNull;
            final originalItem = original == null || term == null
                ? null
                : occurrencesForDate(
                    course,
                    term,
                    original.start,
                  ).where((row) => row.id == occurrence?.id).firstOrNull;
            final range = current == null
                ? originalItem?.range
                : current.replacement;
            final location = current?.location ?? originalItem?.location;
            return ModuleBody(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    course.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  UiText.template("{0} 学分 · {1}", [
                    course.credits,
                    course.gradePoint == null
                        ? '未评分'
                        : '绩点 ${course.gradePoint}',
                  ]),
                  UiText.template("教师 · {0}", [course.teacher ?? '未填写']),
                  if (occurrence != null) ...[
                    if (range != null) ...[
                      UiText.template("本次 {0} — {1}", [
                        formatLocalDateTime(range.start),
                        formatLocalDateTime(range.end),
                      ]),
                      UiText.template("教室 · {0}", [location ?? '未填写']),
                    ] else
                      UiText(current != null ? '本次已停课' : '原课次已变更，请从日程重新打开。'),
                    OutlinedButton(
                      onPressed: _working || originalItem == null
                          ? null
                          : () => _dialog(
                              _AdjustmentEditor(
                                occurrence: originalItem,
                                current: current,
                                onSave: (value) =>
                                    _storeAdjustment(occurrence.id, value),
                              ),
                            ),
                      child: const UiText('仅修改这一次'),
                    ),
                  ],
                  TextButton(
                    onPressed: _working
                        ? null
                        : () => _dialog(
                            CourseEditor(
                              data: widget.data,
                              semesters: detail.semesters,
                              course: course,
                            ),
                          ),
                    child: const UiText('修改每周安排及课程资料'),
                  ),
                  if (occurrence != null)
                    TextButton(
                      onPressed: () async {
                        await Navigator.of(
                          context,
                        ).pushNamed<void>('/academic');
                        if (mounted) _reload();
                      },
                      child: const UiText('进入学期与课程管理'),
                    ),
                  const Divider(),
                  const UiText('每周安排'),
                  if (course.slots.isEmpty) const UiText('暂无上课时间'),
                  for (final slot in course.slots)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: UiText.template("周{0} · {1}–{2}", [
                        slot.weekday,
                        _minute(slot.startMinute),
                        _minute(slot.endMinute),
                      ]),
                      subtitle: UiText.template("第 {0} 周\n教室 · {1}", [
                        slot.weeks.join('、'),
                        slot.location ?? '未填写',
                      ]),
                    ),
                  if (course.adjustments.isNotEmpty) const UiText('单次调课和停课'),
                  for (final row in course.adjustments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(formatLocalDateTime(row.original.start)),
                      subtitle: UiText(
                        row.replacement == null
                            ? '停课'
                            : '${formatLocalDateTime(row.replacement!.start)} — ${formatLocalDateTime(row.replacement!.end)}'
                                  '${row.location == null ? '' : '\n教室 · ${row.location}'}',
                      ),
                      trailing: IconButton(
                        tooltip: AppLanguage.text('恢复原安排'),
                        onPressed: _working
                            ? null
                            : () => _dialog(
                                RecordEditorDialog(
                                  title: '恢复原安排',
                                  onSave: () =>
                                      _storeAdjustment(row.occurrenceId, null),
                                  child: const UiText('保存后，这一次课将恢复原日期、时间和教室。'),
                                ),
                              ),
                        icon: const Icon(Icons.restore),
                      ),
                    ),
                  const Divider(),
                  Wrap(
                    spacing: 12,
                    children: [
                      TextButton(
                        onPressed: _working
                            ? null
                            : () => _dialog(
                                AssignmentEditor(
                                  repository: widget.data.assignments,
                                  courseId: course.id,
                                ),
                              ),
                        child: const UiText('新建作业'),
                      ),
                      TextButton(
                        onPressed: _working
                            ? null
                            : () => _dialog(
                                ExamEditor(
                                  repository: widget.data.exams,
                                  courseId: course.id,
                                ),
                              ),
                        child: const UiText('新建考试'),
                      ),
                    ],
                  ),
                  if (detail.assignments.isEmpty) const UiText('暂无关联作业'),
                  for (final assignment in detail.assignments)
                    ListTile(
                      title: Text(assignment.title),
                      subtitle: UiText.template("{0} · 截止 {1}", [
                        assignment.status.label,
                        formatLocalDateTime(assignment.dueAt),
                      ]),
                      onTap: _working
                          ? null
                          : () => _dialog(
                              AssignmentEditor(
                                repository: widget.data.assignments,
                                courseId: course.id,
                                assignment: assignment,
                              ),
                            ),
                    ),
                  if (detail.exams.isEmpty) const UiText('暂无关联考试'),
                  for (final exam in detail.exams)
                    ListTile(
                      title: Text(exam.title),
                      subtitle: UiText.template("{0} — {1}\n地点 · {2}", [
                        formatLocalDateTime(exam.range.start),
                        formatLocalDateTime(exam.range.end),
                        exam.location ?? '未填写',
                      ]),
                      onTap: _working
                          ? null
                          : () => _dialog(
                              ExamEditor(
                                repository: widget.data.exams,
                                courseId: course.id,
                                exam: exam,
                              ),
                            ),
                    ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

String _minute(int value) =>
    '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';

class _AdjustmentEditor extends StatefulWidget {
  const _AdjustmentEditor({
    required this.occurrence,
    this.current,
    required this.onSave,
  });
  final ScheduleItem occurrence;
  final CourseAdjustment? current;
  final Future<void> Function(CourseAdjustment) onSave;

  @override
  State<_AdjustmentEditor> createState() => _AdjustmentEditorState();
}

class _AdjustmentEditorState extends State<_AdjustmentEditor> {
  late final TimeRange _original =
      widget.current?.original ?? widget.occurrence.range;
  late DateTime _start =
      (widget.current?.replacement ?? widget.occurrence.range).start;
  late DateTime _end =
      (widget.current?.replacement ?? widget.occurrence.range).end;
  late final _location = TextEditingController(
    text: widget.current?.location ?? widget.occurrence.location ?? '',
  );
  late bool _cancelled =
      widget.current != null && widget.current!.replacement == null;

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      AppLanguage.of(context);
      return RecordEditorDialog(
        title: '仅修改这一次',
        onSave: () {
          if (!_cancelled && !_start.isBefore(_end)) {
            throw const FormatException('结束时间必须晚于开始时间。');
          }
          return widget.onSave(
            CourseAdjustment(
              occurrenceId: widget.occurrence.id,
              original: _original,
              replacement: _cancelled
                  ? null
                  : TimeRange(start: _start, end: _end),
              location: _cancelled || _location.text.trim().isEmpty
                  ? null
                  : _location.text.trim(),
            ),
          );
        },
        child: Column(
          children: [
            UiText.template("原安排 · {0}", [
              formatLocalDateTime(_original.start),
            ]),
            SwitchListTile(
              title: const UiText('本次停课'),
              value: _cancelled,
              onChanged: (value) => setState(() => _cancelled = value),
            ),
            if (!_cancelled) ...[
              CivilDateTimeField(
                label: '开始',
                value: _start,
                enabled: true,
                onChanged: (value) => setState(() => _start = value),
              ),
              CivilDateTimeField(
                label: '结束',
                value: _end,
                enabled: true,
                onChanged: (value) => setState(() => _end = value),
              ),
              TextField(
                controller: _location,
                decoration: const InputDecoration(label: UiText('教室')),
              ),
            ],
          ],
        ),
      );
    },
  );
}
