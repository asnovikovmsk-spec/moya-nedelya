class TaskTag {
  const TaskTag({
    required this.id,
    required this.name,
    required this.colorValue,
    this.iconKey = 'label',
  });

  final String id;
  final String name;
  final int colorValue;
  final String iconKey;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'colorValue': colorValue,
    'iconKey': iconKey,
  };

  factory TaskTag.fromJson(Map<String, Object?> json) => TaskTag(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF6F8061,
    iconKey:
        json['iconKey'] as String? ??
        switch (json['id'] as String?) {
          'work' => 'work',
          'home' => 'home',
          'health' => 'heart',
          'study' => 'school',
          _ => 'label',
        },
  );
}

class UserReward {
  const UserReward({required this.id, required this.title, required this.cost});

  final String id;
  final String title;
  final int cost;

  Map<String, Object> toJson() => {'id': id, 'title': title, 'cost': cost};

  factory UserReward.fromJson(Map<String, Object?> json) => UserReward(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    cost: (json['cost'] as num?)?.toInt() ?? 50,
  );
}

class RewardRedemption {
  const RewardRedemption({
    required this.id,
    required this.title,
    required this.cost,
    required this.redeemedAt,
    this.rewardId,
    this.used = false,
  });

  final String id;
  final String title;
  final int cost;
  final DateTime redeemedAt;
  final String? rewardId;
  final bool used;

  RewardRedemption copyWith({bool? used}) => RewardRedemption(
    id: id,
    title: title,
    cost: cost,
    redeemedAt: redeemedAt,
    rewardId: rewardId,
    used: used ?? this.used,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'cost': cost,
    'redeemedAt': redeemedAt.toIso8601String(),
    'rewardId': rewardId,
    'used': used,
  };

  factory RewardRedemption.fromJson(Map<String, Object?> json) =>
      RewardRedemption(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        cost: (json['cost'] as num?)?.toInt() ?? 0,
        redeemedAt:
            DateTime.tryParse(json['redeemedAt'] as String? ?? '') ??
            DateTime.now(),
        rewardId: json['rewardId'] as String?,
        used: json['used'] as bool? ?? false,
      );
}

class PlannerExtras {
  const PlannerExtras({
    this.tags = defaultTaskTags,
    this.rewards = defaultUserRewards,
    this.redemptions = const <RewardRedemption>[],
    this.darkMode = false,
  });

  final List<TaskTag> tags;
  final List<UserReward> rewards;
  final List<RewardRedemption> redemptions;
  final bool darkMode;

  PlannerExtras copyWith({
    List<TaskTag>? tags,
    List<UserReward>? rewards,
    List<RewardRedemption>? redemptions,
    bool? darkMode,
  }) => PlannerExtras(
    tags: tags ?? this.tags,
    rewards: rewards ?? this.rewards,
    redemptions: redemptions ?? this.redemptions,
    darkMode: darkMode ?? this.darkMode,
  );

  Map<String, Object> toJson() => {
    'tags': tags.map((value) => value.toJson()).toList(),
    'rewards': rewards.map((value) => value.toJson()).toList(),
    'redemptions': redemptions.map((value) => value.toJson()).toList(),
    'darkMode': darkMode,
  };

  factory PlannerExtras.fromJson(Map<String, Object?> json) {
    List<T> decode<T>(String key, T Function(Map<String, Object?>) parse) =>
        (json[key] as List<Object?>? ?? const <Object?>[])
            .whereType<Map<Object?, Object?>>()
            .map(
              (value) => parse(
                value.map((key, item) => MapEntry(key.toString(), item)),
              ),
            )
            .toList();
    final tags = decode(
      'tags',
      TaskTag.fromJson,
    ).where((value) => value.id.isNotEmpty && value.name.isNotEmpty).toList();
    final rewards = decode(
      'rewards',
      UserReward.fromJson,
    ).where((value) => value.id.isNotEmpty && value.title.isNotEmpty).toList();
    return PlannerExtras(
      tags: tags.isEmpty ? defaultTaskTags : tags,
      rewards: rewards.isEmpty ? defaultUserRewards : rewards,
      redemptions: decode('redemptions', RewardRedemption.fromJson),
      darkMode: json['darkMode'] as bool? ?? false,
    );
  }
}

const defaultTaskTags = <TaskTag>[
  TaskTag(id: 'work', name: 'Работа', colorValue: 0xFF4F78A8, iconKey: 'work'),
  TaskTag(id: 'home', name: 'Дом', colorValue: 0xFFC17A4A, iconKey: 'home'),
  TaskTag(
    id: 'health',
    name: 'Здоровье',
    colorValue: 0xFF4F9368,
    iconKey: 'heart',
  ),
  TaskTag(
    id: 'study',
    name: 'Учёба',
    colorValue: 0xFF8A65A8,
    iconKey: 'school',
  ),
];

const defaultUserRewards = <UserReward>[
  UserReward(id: 'coffee', title: 'Кофе', cost: 40),
  UserReward(id: 'free_evening', title: 'Вечер без дел', cost: 120),
  UserReward(id: 'book', title: 'Купить книгу', cost: 180),
  UserReward(
    id: 'marketplace',
    title: 'Покупка на Ozon/WB на 500 ₽',
    cost: 300,
  ),
];
