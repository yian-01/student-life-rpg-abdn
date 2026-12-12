import 'package:flutter/material.dart';
import 'garden_home_summary.dart';

abstract final class GardenRoutes {
  static const study = '/garden/study';
  static const days = '/garden/days';
  static const finance = '/garden/finance';
  static const more = '/garden/more';
  static const assignments = '/assignments';
  static const exams = '/exams';
  static const week = '/week';
  static const statistics = '/finance/statistics';
  static const categories = '/finance/categories';
  static const budgets = '/finance/budgets';
  static const receipts = '/finance/receipts';
  static const hubs = ['/', study, days, finance, more];
  static const names = ['首页', '学业', '日程', '财务', '更多'];
  static const english = [
    'HOME',
    'STUDY',
    'DAYS',
    'LIVING',
    'TOOLS & PERSONAL',
  ];
  static const intros = [
    '今天，也慢慢来。',
    '把好奇心，慢慢养大。',
    '让日子，有自己的节奏。',
    '留一点余裕，给生活。',
    '把生活，过成喜欢的样子。',
  ];
  static const tools = <List<(String, String)>>[
    [],
    [('课程', '/academic'), ('GPA', '/gpa'), ('作业', assignments), ('考试', exams)],
    [('周课表', week), ('待办', '/todo'), ('事件', '/events'), ('日程手账', '/schedule')],
    [
      ('账目', '/finance'),
      ('统计', statistics),
      ('分类', categories),
      ('预算', budgets),
      ('票据', receipts),
    ],
    [
      ('专注计时', '/focus'),
      ('备份与恢复', '/backup'),
      ('今日规划', '/today'),
      ('数据概览', '/dashboard'),
      ('个人资料与好友', '/people'),
    ],
  ];
  static int section(String route) {
    final hub = hubs.indexOf(route);
    if (hub >= 0) return hub;
    for (var i = 1; i < tools.length; i++) {
      if (tools[i].any((tool) => tool.$2 == route)) return i;
    }
    return 4;
  }
}

/// Named pages determine the section; anonymous detail routes keep its context.
class GardenRouteObserver extends NavigatorObserver {
  GardenRouteObserver(this.route, this.popup);
  final ValueNotifier<String> route;
  final ValueNotifier<bool> popup;
  Route<dynamic>? _top;
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    _top = topRoute;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator?.mounted != true || _top != topRoute) return;
      // Unnamed detail routes own their full-screen app bar, just like dialogs
      // own their overlay; outer chrome must not intercept their back buttons.
      popup.value = topRoute is PopupRoute || topRoute.settings.name == null;
      if (topRoute is! PopupRoute && topRoute.settings.name != null) {
        route.value = topRoute.settings.name!;
      }
    });
  }
}

class GardenLandingPage extends StatelessWidget {
  const GardenLandingPage({super.key, this.section = 0});
  final int section;

  static const descriptions = <String, String>{
    '/academic': '学期、课程与课表导入',
    '/gpa': '成绩记录与目标绩点试算',
    '/assignments': '截止时间与提交状态',
    '/exams': '时间、地点与考试安排',
    '/week': '一周课程与日程总览',
    '/todo': '优先级、截止时间与子步骤',
    '/events': '活动与个人时间安排',
    '/schedule': '按日期查看与调整安排',
    '/finance': '记录收入、支出与报销',
    '/finance/statistics': '了解每周收支变化',
    '/finance/categories': '管理收支分类',
    '/finance/budgets': '设定分类预算',
    '/finance/receipts': '查找票据与报销记录',
    '/focus': '选择时长，专注一件事',
    '/today': '查看接下来的安排与截止事项',
    '/dashboard': '汇总任务、学业与账本',
    '/people': '编辑资料、添加好友与私信',
    '/backup': '导出数据或从文件恢复',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, box) {
        final theme = Theme.of(context);
        final width = box.maxWidth < 760 ? box.maxWidth - 56 : 760.0;
        final tileWidth = width < 460 ? width : (width - 28) / 2;
        Widget entries(Iterable<(String, String)> rows) => Wrap(
          spacing: 28,
          runSpacing: 10,
          children: [
            for (final row in rows)
              SizedBox(
                width: tileWidth,
                child: GardenToolLink(
                  title: row.$1,
                  description: descriptions[row.$2] ?? '',
                  route: row.$2,
                ),
              ),
          ],
        );
        Widget group(String title, List<String> routes) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            entries([
              for (final route in routes)
                GardenRoutes.tools[section].firstWhere(
                  (row) => row.$2 == route,
                ),
            ]),
          ],
        );
        final date = DateTime.now();
        const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: box.maxHeight < 500 ? 76 : 128,
                bottom: 44,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section == 0
                        ? 'KEYULIFE / TODAY'
                        : GardenRoutes.english[section],
                    style: theme.textTheme.bodySmall?.copyWith(
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    section == 0
                        ? '今天，也慢慢来。'
                        : section == 4
                        ? '工具与个人'
                        : GardenRoutes.names[section],
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    section == 0
                        ? '${date.month} 月 ${date.day} 日 · 星期${weekdays[date.weekday - 1]}'
                        : GardenRoutes.intros[section],
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 36),
                  if (section == 0)
                    const GardenHomeSummary()
                  else if (section == 4) ...[
                    group('学习与规划', ['/today', '/focus', '/dashboard']),
                    const SizedBox(height: 32),
                    group('账号与数据', ['/people', '/backup']),
                  ] else
                    entries(GardenRoutes.tools[section]),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class GardenToolLink extends StatefulWidget {
  const GardenToolLink({
    super.key,
    required this.title,
    required this.description,
    required this.route,
  });
  final String title, description, route;
  @override
  State<GardenToolLink> createState() => _GardenToolLinkState();
}

class _GardenToolLinkState extends State<GardenToolLink> {
  bool _hover = false, _focus = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = _hover || _focus;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          padding: EdgeInsets.only(left: active ? 6 : 0),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
              ),
            ),
          ),
          child: TextButton(
            key: ValueKey('garden-tool-${widget.route}'),
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            ),
            onPressed: () => Navigator.of(context).pushNamed(widget.route),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 7),
                Text(widget.description, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
