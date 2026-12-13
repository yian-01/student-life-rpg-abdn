import 'dart:convert';
import 'package:flutter/widgets.dart';
import '../app_data.dart';
import '../../shared/storage/json_document_store.dart';
import 'translations.dart';

enum AppLocale {
  zh('zh', '中文'),
  en('en', 'English'),
  ko('ko', '한국어');

  const AppLocale(this.code, this.label);
  final String code, label;
  Locale get locale => Locale(code);
  static AppLocale parse(Object? value) =>
      values.firstWhere((v) => v.code == value, orElse: () => zh);
}

/// Device preference only: never writes to account records or sync snapshots.
class AppLanguage extends ValueNotifier<AppLocale> {
  AppLanguage({this.readPreference, this.writePreference})
    : super(AppLocale.zh);
  static final instance = AppLanguage();
  final Future<String?> Function()? readPreference;
  final Future<void> Function(String)? writePreference;
  Future<void> _pending = Future.value();

  Future<String> _path() async =>
      '${(await AppData.rootDirectory()).path}/interface-language-v1.json';
  Future<void> load() async {
    try {
      final raw = readPreference == null
          ? await const FileJsonDocumentStore().readDocument(await _path())
          : await readPreference!();
      if (raw != null) {
        value = AppLocale.parse((jsonDecode(raw) as Map)['language']);
      }
    } catch (_) {
      value = AppLocale.zh;
    }
  }

  Future<bool> select(AppLocale next) async {
    value = next;
    final document = jsonEncode({'version': 1, 'language': next.code});
    var saved = true;
    _pending = _pending.then((_) async {
      try {
        if (writePreference != null) {
          await writePreference!(document);
        } else {
          await const FileJsonDocumentStore().writeDocument(
            await _path(),
            document,
          );
        }
      } catch (_) {
        saved = false;
      }
    });
    await _pending;
    return saved;
  }

  static AppLanguage controllerOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppLanguageScope>()
          ?.notifier ??
      instance;

  static AppLocale of(BuildContext context) => controllerOf(context).value;

  static String? validation(String? error) =>
      error == null ? null : text(error);

  static final _hasChinese = RegExp(r'[\u3400-\u9fff]');
  static final _patterns = <(RegExp, String)>[
    for (final key in translations.keys.where(
      (key) =>
          RegExp(r'\{\d+\}').hasMatch(key) &&
          RegExp(r'[\u3400-\u9fff]').hasMatch(key),
    ))
      (
        RegExp(
          '^${key.splitMapJoin(RegExp(r'\{\d+\}'), onMatch: (_) => r'([\s\S]*?)', onNonMatch: RegExp.escape)}\$',
        ),
        key,
      ),
  ]..sort((a, b) => b.$2.length.compareTo(a.$2.length));

  static String text(
    String source, {
    AppLocale? language,
    List<Object?> args = const [],
  }) {
    final lang = language ?? instance.value;
    var row = translations[source];
    var values = args;
    if (row == null && lang != AppLocale.zh && _hasChinese.hasMatch(source)) {
      for (final pattern in _patterns) {
        final match = pattern.$1.firstMatch(source);
        if (match == null) continue;
        row = translations[pattern.$2];
        values = [for (var i = 1; i <= match.groupCount; i++) match[i]];
        break;
      }
    }
    final result = lang == AppLocale.zh || row == null
        ? source
        : row[lang == AppLocale.en ? 0 : 1];
    // Substitute only explicit placeholders; user-authored content stays verbatim.
    return result.replaceAllMapped(RegExp(r'\{(\d+)\}'), (match) {
      final i = int.parse(match[1]!);
      return i < values.length ? '${values[i] ?? ''}' : match[0]!;
    });
  }

  static String weekday(int day, AppLocale language, {bool short = false}) {
    const zh = ['一', '二', '三', '四', '五', '六', '日'];
    const ko = ['월', '화', '수', '목', '금', '토', '일'];
    const en = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final index = day - 1;
    return switch (language) {
      AppLocale.zh => short ? zh[index] : '星期${zh[index]}',
      AppLocale.ko => short ? ko[index] : '${ko[index]}요일',
      AppLocale.en => short ? en[index].substring(0, 3) : en[index],
    };
  }

  static String date(DateTime date, AppLocale language) {
    final day = weekday(date.weekday, language);
    if (language == AppLocale.zh) return '${date.month} 月 ${date.day} 日 · $day';
    if (language == AppLocale.ko) return '${date.month}월 ${date.day}일 · $day';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day} · $day';
  }
}

class AppLanguageScope extends InheritedNotifier<AppLanguage> {
  const AppLanguageScope({
    super.key,
    required AppLanguage language,
    required super.child,
  }) : super(notifier: language);
}
