import 'package:flutter/material.dart';

import '../design/planner_design.dart';
import '../models/planner_task.dart';
import '../models/player_progress.dart';

class AchievementViewData {
  const AchievementViewData({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.current,
    required this.target,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int current;
  final int target;

  bool get unlocked => current >= target;
  double get progress => (current / target).clamp(0, 1);
}

List<AchievementViewData> achievementsFor(PlayerProgress progress) => [
  AchievementViewData(
    id: 'first_task',
    title: 'Первый шаг',
    description: 'Выполнить первую задачу',
    icon: Icons.rocket_launch_rounded,
    color: const Color(0xFF5C7CFA),
    current: progress.totalCompleted,
    target: 1,
  ),
  AchievementViewData(
    id: 'ten_tasks',
    title: 'Вошли во вкус',
    description: 'Выполнить 10 задач',
    icon: Icons.check_circle_rounded,
    color: const Color(0xFF3BA272),
    current: progress.totalCompleted,
    target: 10,
  ),
  AchievementViewData(
    id: 'fifty_tasks',
    title: 'Стабильный ритм',
    description: 'Выполнить 50 задач',
    icon: Icons.auto_awesome_rounded,
    color: const Color(0xFFE7A33E),
    current: progress.totalCompleted,
    target: 50,
  ),
  AchievementViewData(
    id: 'hundred_tasks',
    title: 'Сотня дел',
    description: 'Выполнить 100 задач',
    icon: Icons.workspace_premium_rounded,
    color: const Color(0xFFE06464),
    current: progress.totalCompleted,
    target: 100,
  ),
  AchievementViewData(
    id: 'five_moves',
    title: 'Гибкий план',
    description: 'Перенести задачи 5 раз',
    icon: Icons.swap_horiz_rounded,
    color: const Color(0xFFB8794D),
    current: progress.totalMoves,
    target: 5,
  ),
  AchievementViewData(
    id: 'twenty_moves',
    title: 'Мастер перемен',
    description: 'Перенести задачи 20 раз',
    icon: Icons.shuffle_rounded,
    color: const Color(0xFF4F8EAE),
    current: progress.totalMoves,
    target: 20,
  ),
  AchievementViewData(
    id: 'critical_ten',
    title: 'Антикризис',
    description: 'Выполнить 10 критичных задач',
    icon: Icons.local_fire_department_rounded,
    color: const Color(0xFFDF4B55),
    current: progress.criticalCompleted,
    target: 10,
  ),
  AchievementViewData(
    id: 'important_twenty_five',
    title: 'Главное — главное',
    description: 'Выполнить 25 важных задач',
    icon: Icons.priority_high_rounded,
    color: const Color(0xFFE59318),
    current: progress.importantCompleted,
    target: 25,
  ),
  AchievementViewData(
    id: 'level_five',
    title: 'Новый уровень',
    description: 'Достичь 5 уровня',
    icon: Icons.trending_up_rounded,
    color: const Color(0xFF4B9D8F),
    current: progress.highestLevel,
    target: 5,
  ),
  AchievementViewData(
    id: 'level_ten',
    title: 'Уверенный рост',
    description: 'Достичь 10 уровня',
    icon: Icons.stairs_rounded,
    color: const Color(0xFF5475D1),
    current: progress.highestLevel,
    target: 10,
  ),
  AchievementViewData(
    id: 'level_twenty_five',
    title: 'Четверть пути',
    description: 'Достичь 25 уровня',
    icon: Icons.explore_rounded,
    color: const Color(0xFF7A8F5A),
    current: progress.highestLevel,
    target: 25,
  ),
  AchievementViewData(
    id: 'level_fifty',
    title: 'Эксперт планирования',
    description: 'Достичь 50 уровня',
    icon: Icons.diamond_rounded,
    color: const Color(0xFF2E8CAA),
    current: progress.highestLevel,
    target: 50,
  ),
  AchievementViewData(
    id: 'level_hundred',
    title: 'Легенда',
    description: 'Достичь 100 уровня',
    icon: Icons.emoji_events_rounded,
    color: const Color(0xFFF0A72E),
    current: progress.highestLevel,
    target: 100,
  ),
  AchievementViewData(
    id: 'streak_three',
    title: 'Хорошее начало',
    description: 'Выполнять план 3 дня подряд',
    icon: Icons.local_fire_department_rounded,
    color: const Color(0xFFE67E3D),
    current: progress.longestStreak,
    target: 3,
  ),
  AchievementViewData(
    id: 'streak_seven',
    title: 'Неделя в ритме',
    description: 'Выполнять план 7 дней подряд',
    icon: Icons.whatshot_rounded,
    color: const Color(0xFFDC5C4F),
    current: progress.longestStreak,
    target: 7,
  ),
  AchievementViewData(
    id: 'streak_thirty',
    title: 'Неудержимый',
    description: 'Выполнять план 30 дней подряд',
    icon: Icons.bolt_rounded,
    color: const Color(0xFFE5A82F),
    current: progress.longestStreak,
    target: 30,
  ),
  AchievementViewData(
    id: 'focus_five',
    title: 'В потоке',
    description: 'Завершить 5 фокус-сессий',
    icon: Icons.center_focus_strong_rounded,
    color: const Color(0xFF578B78),
    current: progress.focusSessions,
    target: 5,
  ),
  AchievementViewData(
    id: 'focus_300',
    title: 'Глубокая работа',
    description: 'Провести в фокусе 300 минут',
    icon: Icons.timer_rounded,
    color: const Color(0xFF587AA4),
    current: progress.focusMinutes,
    target: 300,
  ),
];

Set<String> unlockedAchievementIds(PlayerProgress progress) =>
    achievementsFor(progress)
        .where((achievement) => achievement.unlocked)
        .map((item) => item.id)
        .toSet();

Future<void> showAchievementsSheet(
  BuildContext context,
  PlayerProgress progress,
  List<PlannerTask> tasks,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _AchievementsSheet(progress: progress, tasks: tasks),
  );
}

class _AchievementsSheet extends StatelessWidget {
  const _AchievementsSheet({required this.progress, required this.tasks});

  final PlayerProgress progress;
  final List<PlannerTask> tasks;

  @override
  Widget build(BuildContext context) {
    final achievements = achievementsFor(progress);
    final unlocked = achievements.where((item) => item.unlocked).length;
    return DraggableScrollableSheet(
      initialChildSize: 0.93,
      minChildSize: 0.62,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, controller) => Material(
        color: context.planner.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        clipBehavior: Clip.antiAlias,
        child: CustomScrollView(
          controller: controller,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.planner.line,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                context.planner.amber,
                                context.planner.coral,
                              ],
                            ),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(22),
                              topRight: Radius.circular(13),
                              bottomLeft: Radius.circular(13),
                              bottomRight: Radius.circular(22),
                            ),
                          ),
                          child: Image.asset(
                            'assets/illustrations/focus_orb.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Достижения',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium,
                              ),
                              Text(
                                'Открыто $unlocked из ${achievements.length}',
                                style: TextStyle(
                                  color: context.planner.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PlannerIconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icons.close_rounded,
                          tooltip: 'Закрыть',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _LevelSummary(progress: progress),
                    const SizedBox(height: 10),
                    _StreakSummary(progress: progress),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
                child: _AnalyticsDashboard(progress: progress, tasks: tasks),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Text(
                  'Коллекция достижений',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                48 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 184,
                ),
                itemCount: achievements.length,
                itemBuilder: (context, index) =>
                    _AchievementCard(data: achievements[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelSummary extends StatelessWidget {
  const _LevelSummary({required this.progress});

  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final status = levelStatusFor(progress.points);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF20291F), Color(0xFF4A5E45)],
        ),
        border: Border.all(color: const Color(0xFF667860)),
        boxShadow: [
          BoxShadow(
            color: context.planner.shadow,
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Уровень ${status.level}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.stars_rounded, color: Color(0xFFFFD86B)),
              const SizedBox(width: 5),
              Text(
                '${progress.points} очков',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: status.progress),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 9,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD86B)),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              status.level >= 100
                  ? 'Максимальный уровень'
                  : '${status.pointsInLevel} / ${status.pointsForNextLevel} '
                        'до уровня ${status.level + 1}',
              style: const TextStyle(
                color: Color(0xFFE2E9DD),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                '${progress.totalCompleted} выполнено',
                style: const TextStyle(color: Color(0xFFE2E9DD), fontSize: 12),
              ),
              const Spacer(),
              Text(
                '${progress.totalMoves} переносов',
                style: const TextStyle(color: Color(0xFFE2E9DD), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakSummary extends StatelessWidget {
  const _StreakSummary({required this.progress});

  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF33261C) : const Color(0xFFFFF1DF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: dark ? const Color(0xFF76513A) : const Color(0xFFF0C991),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE9783E).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Color(0xFFE46F35),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${progress.currentStreak} дней подряд',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Лучшая серия: ${progress.longestStreak}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              const Icon(Icons.ac_unit_rounded, color: Color(0xFF5795B9)),
              Text(
                '${progress.streakFreezes}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnalyticsDashboard extends StatelessWidget {
  const _AnalyticsDashboard({required this.progress, required this.tasks});

  final PlayerProgress progress;
  final List<PlannerTask> tasks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - DateTime.monday),
    );
    final weekEnd = weekStart.add(const Duration(days: 7));
    final weekTasks = tasks.where((task) {
      final day = task.scheduledDay;
      return day != null && !day.isBefore(weekStart) && day.isBefore(weekEnd);
    }).toList();
    final weekDone = weekTasks.where((task) => task.isCompleted).length;
    final weekPercent = weekTasks.isEmpty
        ? 0
        : ((weekDone / weekTasks.length) * 100).round();
    final maxWeekday = progress.completedByWeekday.isEmpty
        ? 0
        : progress.completedByWeekday.reduce((a, b) => a > b ? a : b);
    final productiveIndex = maxWeekday == 0
        ? -1
        : progress.completedByWeekday.indexOf(maxWeekday);
    final productiveDay = productiveIndex < 0
        ? 'Нет данных'
        : const [
            'Понедельник',
            'Вторник',
            'Среда',
            'Четверг',
            'Пятница',
            'Суббота',
            'Воскресенье',
          ][productiveIndex];
    final averageMinutes = progress.timedCompletions == 0
        ? 0
        : progress.totalCompletionMinutes ~/ progress.timedCompletions;
    final totalByPriority =
        progress.criticalCompleted +
        progress.importantCompleted +
        progress.mediumCompleted +
        progress.unimportantCompleted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Аналитика',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _Metric(
                    icon: Icons.donut_large_rounded,
                    value: '$weekPercent%',
                    label: 'эта неделя',
                  ),
                  _Metric(
                    icon: Icons.swap_horiz_rounded,
                    value: '${progress.totalMoves}',
                    label: 'переносов',
                  ),
                  _Metric(
                    icon: Icons.timer_outlined,
                    value: _durationLabel(averageMinutes),
                    label: 'среднее',
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: Color(0xFF6F8061),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Самый продуктивный день',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    productiveDay,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _PointBalance(
                    color: const Color(0xFF4E9A6E),
                    icon: Icons.add_circle_rounded,
                    value: progress.totalEarnedPoints,
                    label: 'заработано',
                  ),
                  const SizedBox(width: 8),
                  _PointBalance(
                    color: const Color(0xFFD05E62),
                    icon: Icons.remove_circle_rounded,
                    value: progress.totalPenaltyPoints,
                    label: 'потеряно',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Выполнено по приоритетам',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              _PriorityBar(
                values: [
                  progress.criticalCompleted,
                  progress.importantCompleted,
                  progress.mediumCompleted,
                  progress.unimportantCompleted,
                ],
                total: totalByPriority,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.center_focus_strong_rounded,
                    size: 18,
                    color: Color(0xFF578B78),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${progress.focusSessions} фокус-сессий · '
                      '${progress.focusMinutes} минут',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _PointBalance extends StatelessWidget {
  const _PointBalance({
    required this.color,
    required this.icon,
    required this.value,
    required this.label,
  });

  final Color color;
  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              '$value',
              style: TextStyle(color: color, fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityBar extends StatelessWidget {
  const _PriorityBar({required this.values, required this.total});

  final List<int> values;
  final int total;

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFFDF4B55),
      Color(0xFFE59318),
      Color(0xFF3D74D8),
      Color(0xFF7C8798),
    ];
    return Row(
      children: List<Widget>.generate(values.length, (index) {
        final flex = total == 0 ? 1 : values[index].clamp(0, total);
        return Expanded(
          flex: flex == 0 ? 1 : flex,
          child: Container(
            height: 9,
            margin: EdgeInsets.only(right: index == values.length - 1 ? 0 : 3),
            decoration: BoxDecoration(
              color: total == 0
                  ? colors[index].withValues(alpha: 0.16)
                  : colors[index],
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }),
    );
  }
}

String _durationLabel(int minutes) {
  if (minutes <= 0) return '—';
  if (minutes < 60) return '$minutes м';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours ч' : '$hours:${rest.toString().padLeft(2, '0')}';
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.data});

  final AchievementViewData data;

  @override
  Widget build(BuildContext context) {
    final color = data.unlocked ? data.color : const Color(0xFF9A9A9A);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: data.unlocked
            ? data.color.withValues(alpha: 0.09)
            : Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(data.icon, color: color),
              ),
              const Spacer(),
              Icon(
                data.unlocked ? Icons.check_circle_rounded : Icons.lock_rounded,
                size: 19,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            data.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            data.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.15,
            ),
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: data.progress,
              minHeight: 5,
              backgroundColor: color.withValues(alpha: 0.13),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.unlocked
                ? 'Получено'
                : '${data.current.clamp(0, data.target)} / ${data.target}',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
