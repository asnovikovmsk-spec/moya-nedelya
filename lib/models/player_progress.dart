import 'dart:math' as math;

import 'planner_task.dart';

class PlayerProgress {
  const PlayerProgress({
    this.points = 0,
    this.totalCompleted = 0,
    this.totalMoves = 0,
    this.criticalCompleted = 0,
    this.importantCompleted = 0,
    this.mediumCompleted = 0,
    this.unimportantCompleted = 0,
    this.highestLevel = 1,
    this.unreadAchievements = 0,
    this.totalEarnedPoints = 0,
    this.totalPenaltyPoints = 0,
    this.focusMinutes = 0,
    this.focusSessions = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.streakFreezes = 1,
    this.freezesUsed = 0,
    this.lastProductiveDate,
    this.completedByWeekday = const <int>[0, 0, 0, 0, 0, 0, 0],
    this.totalCompletionMinutes = 0,
    this.timedCompletions = 0,
    this.achievementUnlockedAt = const <String, String>{},
    this.rewardPointsSpent = 0,
  });

  final int points;
  final int totalCompleted;
  final int totalMoves;
  final int criticalCompleted;
  final int importantCompleted;
  final int mediumCompleted;
  final int unimportantCompleted;
  final int highestLevel;
  final int unreadAchievements;
  final int totalEarnedPoints;
  final int totalPenaltyPoints;
  final int focusMinutes;
  final int focusSessions;
  final int currentStreak;
  final int longestStreak;
  final int streakFreezes;
  final int freezesUsed;
  final String? lastProductiveDate;
  final List<int> completedByWeekday;
  final int totalCompletionMinutes;
  final int timedCompletions;
  final Map<String, String> achievementUnlockedAt;
  final int rewardPointsSpent;

  int get rewardBalance => math.max(0, points - rewardPointsSpent);

  PlayerProgress award(
    TaskPriority priority, {
    DateTime? completedAt,
    int? completionMinutes,
  }) {
    final reward = priority.completionReward;
    final nextPoints = points + reward;
    final nextLevel = levelStatusFor(nextPoints).level;
    final weekdays = List<int>.of(completedByWeekday);
    while (weekdays.length < 7) {
      weekdays.add(0);
    }
    if (completedAt != null) {
      weekdays[completedAt.weekday - 1]++;
    }
    final duration = math.max(0, completionMinutes ?? 0);
    return _copyWith(
      points: nextPoints,
      totalCompleted: totalCompleted + 1,
      criticalCompleted:
          criticalCompleted + (priority == TaskPriority.critical ? 1 : 0),
      importantCompleted:
          importantCompleted + (priority == TaskPriority.important ? 1 : 0),
      mediumCompleted:
          mediumCompleted + (priority == TaskPriority.medium ? 1 : 0),
      unimportantCompleted:
          unimportantCompleted + (priority == TaskPriority.unimportant ? 1 : 0),
      highestLevel: math.max(highestLevel, nextLevel),
      totalEarnedPoints: totalEarnedPoints + reward,
      completedByWeekday: weekdays,
      totalCompletionMinutes: totalCompletionMinutes + duration,
      timedCompletions: timedCompletions + (completionMinutes == null ? 0 : 1),
    );
  }

  PlayerProgress penalizeMove(TaskPriority priority) {
    final penalty = priority.movePenalty;
    return _copyWith(
      points: math.max(0, points - penalty),
      totalMoves: totalMoves + 1,
      totalPenaltyPoints: totalPenaltyPoints + penalty,
    );
  }

  PlayerProgress spendPoints(int amount) {
    if (amount <= 0 || amount > rewardBalance) return this;
    return _copyWith(rewardPointsSpent: rewardPointsSpent + amount);
  }

  PlayerProgress recordFocusSession(int minutes) {
    final safeMinutes = math.max(1, minutes);
    return _copyWith(
      focusMinutes: focusMinutes + safeMinutes,
      focusSessions: focusSessions + 1,
    );
  }

  PlayerProgress recordProductiveDay(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final previous = lastProductiveDate == null
        ? null
        : DateTime.tryParse(lastProductiveDate!);
    if (previous != null && !day.isAfter(previous)) return this;

    var nextStreak = 1;
    var freezes = streakFreezes;
    var used = freezesUsed;
    if (previous != null) {
      final difference = day.difference(previous).inDays;
      if (difference == 1) {
        nextStreak = currentStreak + 1;
      } else if (difference == 2 && freezes > 0) {
        nextStreak = currentStreak + 1;
        freezes--;
        used++;
      }
    }
    if (nextStreak > 0 && nextStreak % 7 == 0 && freezes < 2) {
      freezes++;
    }
    return _copyWith(
      currentStreak: nextStreak,
      longestStreak: math.max(longestStreak, nextStreak),
      streakFreezes: freezes,
      freezesUsed: used,
      lastProductiveDate: _dateKey(day),
    );
  }

  PlayerProgress addUnreadAchievements(int count) {
    if (count <= 0) return this;
    return _copyWith(unreadAchievements: unreadAchievements + count);
  }

  PlayerProgress markAchievementsSeen() => _copyWith(unreadAchievements: 0);

  PlayerProgress recordAchievementUnlocks(
    Iterable<String> ids, {
    DateTime? at,
  }) {
    final next = Map<String, String>.of(achievementUnlockedAt);
    final timestamp = (at ?? DateTime.now()).toIso8601String();
    for (final id in ids) {
      next.putIfAbsent(id, () => timestamp);
    }
    return _copyWith(achievementUnlockedAt: next);
  }

  PlayerProgress _copyWith({
    int? points,
    int? totalCompleted,
    int? totalMoves,
    int? criticalCompleted,
    int? importantCompleted,
    int? mediumCompleted,
    int? unimportantCompleted,
    int? highestLevel,
    int? unreadAchievements,
    int? totalEarnedPoints,
    int? totalPenaltyPoints,
    int? focusMinutes,
    int? focusSessions,
    int? currentStreak,
    int? longestStreak,
    int? streakFreezes,
    int? freezesUsed,
    String? lastProductiveDate,
    List<int>? completedByWeekday,
    int? totalCompletionMinutes,
    int? timedCompletions,
    Map<String, String>? achievementUnlockedAt,
    int? rewardPointsSpent,
  }) {
    return PlayerProgress(
      points: points ?? this.points,
      totalCompleted: totalCompleted ?? this.totalCompleted,
      totalMoves: totalMoves ?? this.totalMoves,
      criticalCompleted: criticalCompleted ?? this.criticalCompleted,
      importantCompleted: importantCompleted ?? this.importantCompleted,
      mediumCompleted: mediumCompleted ?? this.mediumCompleted,
      unimportantCompleted: unimportantCompleted ?? this.unimportantCompleted,
      highestLevel: highestLevel ?? this.highestLevel,
      unreadAchievements: unreadAchievements ?? this.unreadAchievements,
      totalEarnedPoints: totalEarnedPoints ?? this.totalEarnedPoints,
      totalPenaltyPoints: totalPenaltyPoints ?? this.totalPenaltyPoints,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      focusSessions: focusSessions ?? this.focusSessions,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      freezesUsed: freezesUsed ?? this.freezesUsed,
      lastProductiveDate: lastProductiveDate ?? this.lastProductiveDate,
      completedByWeekday:
          completedByWeekday ?? List<int>.of(this.completedByWeekday),
      totalCompletionMinutes:
          totalCompletionMinutes ?? this.totalCompletionMinutes,
      timedCompletions: timedCompletions ?? this.timedCompletions,
      achievementUnlockedAt:
          achievementUnlockedAt ??
          Map<String, String>.of(this.achievementUnlockedAt),
      rewardPointsSpent: rewardPointsSpent ?? this.rewardPointsSpent,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'points': points,
    'totalCompleted': totalCompleted,
    'totalMoves': totalMoves,
    'criticalCompleted': criticalCompleted,
    'importantCompleted': importantCompleted,
    'mediumCompleted': mediumCompleted,
    'unimportantCompleted': unimportantCompleted,
    'highestLevel': highestLevel,
    'unreadAchievements': unreadAchievements,
    'totalEarnedPoints': totalEarnedPoints,
    'totalPenaltyPoints': totalPenaltyPoints,
    'focusMinutes': focusMinutes,
    'focusSessions': focusSessions,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'streakFreezes': streakFreezes,
    'freezesUsed': freezesUsed,
    'lastProductiveDate': lastProductiveDate,
    'completedByWeekday': completedByWeekday,
    'totalCompletionMinutes': totalCompletionMinutes,
    'timedCompletions': timedCompletions,
    'achievementUnlockedAt': achievementUnlockedAt,
    'rewardPointsSpent': rewardPointsSpent,
  };

  factory PlayerProgress.fromJson(Map<String, Object?> json) {
    int value(String key, [int fallback = 0]) =>
        (json[key] as num?)?.toInt() ?? fallback;
    final points = value('points');
    final weekdayValues = (json['completedByWeekday'] as List<Object?>? ?? [])
        .whereType<num>()
        .map((item) => item.toInt())
        .toList();
    while (weekdayValues.length < 7) {
      weekdayValues.add(0);
    }
    final unlocks = <String, String>{};
    final rawUnlocks = json['achievementUnlockedAt'];
    if (rawUnlocks is Map<Object?, Object?>) {
      for (final entry in rawUnlocks.entries) {
        if (entry.value is String) {
          unlocks[entry.key.toString()] = entry.value! as String;
        }
      }
    }
    return PlayerProgress(
      points: points,
      totalCompleted: value('totalCompleted'),
      totalMoves: value('totalMoves'),
      criticalCompleted: value('criticalCompleted'),
      importantCompleted: value('importantCompleted'),
      mediumCompleted: value('mediumCompleted'),
      unimportantCompleted: value('unimportantCompleted'),
      highestLevel: math.max(
        value('highestLevel', 1),
        levelStatusFor(points).level,
      ),
      unreadAchievements: value('unreadAchievements'),
      totalEarnedPoints: value('totalEarnedPoints', points),
      totalPenaltyPoints: value('totalPenaltyPoints'),
      focusMinutes: value('focusMinutes'),
      focusSessions: value('focusSessions'),
      currentStreak: value('currentStreak'),
      longestStreak: value('longestStreak'),
      streakFreezes: value('streakFreezes', 1),
      freezesUsed: value('freezesUsed'),
      lastProductiveDate: json['lastProductiveDate'] as String?,
      completedByWeekday: weekdayValues.take(7).toList(),
      totalCompletionMinutes: value('totalCompletionMinutes'),
      timedCompletions: value('timedCompletions'),
      achievementUnlockedAt: unlocks,
      rewardPointsSpent: value('rewardPointsSpent'),
    );
  }

  factory PlayerProgress.fromCompletedTasks(List<PlannerTask> tasks) {
    var progress = const PlayerProgress();
    final completed = tasks.where((task) => task.isCompleted).toList()
      ..sort(
        (a, b) => (a.completedAt ?? a.createdAt).compareTo(
          b.completedAt ?? b.createdAt,
        ),
      );
    for (final task in completed) {
      final completedAt = task.completedAt ?? task.createdAt;
      final minutes = completedAt.difference(task.createdAt).inMinutes;
      progress = progress.award(
        task.priority,
        completedAt: completedAt,
        completionMinutes: minutes,
      );
    }
    return progress;
  }
}

class LevelStatus {
  const LevelStatus({
    required this.level,
    required this.pointsInLevel,
    required this.pointsForNextLevel,
  });

  final int level;
  final int pointsInLevel;
  final int pointsForNextLevel;

  double get progress =>
      level >= 100 ? 1 : (pointsInLevel / pointsForNextLevel).clamp(0, 1);
}

int pointsNeededForLevel(int level) => 30 + (level - 1) * 2;

LevelStatus levelStatusFor(int totalPoints) {
  var remaining = math.max(0, totalPoints);
  var level = 1;
  while (level < 100) {
    final needed = pointsNeededForLevel(level);
    if (remaining < needed) {
      return LevelStatus(
        level: level,
        pointsInLevel: remaining,
        pointsForNextLevel: needed,
      );
    }
    remaining -= needed;
    level++;
  }
  return const LevelStatus(level: 100, pointsInLevel: 0, pointsForNextLevel: 0);
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
