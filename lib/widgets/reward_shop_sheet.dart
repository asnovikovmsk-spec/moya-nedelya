import 'package:flutter/material.dart';

import '../design/planner_design.dart';
import '../models/planner_extras.dart';

class ModernRewardShopResult {
  const ModernRewardShopResult(this.extras, this.spent);

  final PlannerExtras extras;
  final int spent;
}

Future<ModernRewardShopResult?> showModernRewardShop(
  BuildContext context,
  int walletBalance,
  PlannerExtras source,
) {
  var extras = source;
  var spent = 0;
  String? selectedId;
  return showModalBottomSheet<ModernRewardShopResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final balance = walletBalance - spent;
        UserReward? selected;
        for (final reward in extras.rewards) {
          if (reward.id == selectedId) selected = reward;
        }
        final canBuy =
            selected != null &&
            !_redeemedThisWeek(extras, selected.id) &&
            balance >= selected.cost;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: .94,
          minChildSize: .52,
          maxChildSize: .98,
          shouldCloseOnMinExtent: true,
          builder: (context, controller) => Material(
            color: context.planner.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                    children: [
                      _ShopHeader(
                        balance: balance,
                        onAdd: () async {
                          final reward = await _createReward(context);
                          if (reward != null) {
                            setState(() {
                              extras = extras.copyWith(
                                rewards: <UserReward>[
                                  ...extras.rewards,
                                  reward,
                                ],
                              );
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: extras.rewards.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 220,
                                  crossAxisSpacing: 11,
                                  mainAxisSpacing: 11,
                                  mainAxisExtent: 178,
                                ),
                            itemBuilder: (context, index) {
                              final reward = extras.rewards[index];
                              final available = !_redeemedThisWeek(
                                extras,
                                reward.id,
                              );
                              final custom = !defaultUserRewards.any(
                                (item) => item.id == reward.id,
                              );
                              return _RewardCard(
                                reward: reward,
                                selected: selectedId == reward.id,
                                available: available,
                                affordable: balance >= reward.cost,
                                onTap: available
                                    ? () =>
                                          setState(() => selectedId = reward.id)
                                    : null,
                                onDelete: custom
                                    ? () => setState(() {
                                        extras = extras.copyWith(
                                          rewards: extras.rewards
                                              .where(
                                                (item) => item.id != reward.id,
                                              )
                                              .toList(),
                                        );
                                        if (selectedId == reward.id) {
                                          selectedId = null;
                                        }
                                      })
                                    : null,
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Полученные награды',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      if (extras.redemptions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: context.planner.surfaceRaised,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: context.planner.line),
                          ),
                          child: const Text(
                            'Выберите награду выше — она появится здесь и будет ждать подходящего момента.',
                          ),
                        )
                      else
                        ...extras.redemptions.reversed.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Material(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerLow,
                              borderRadius: BorderRadius.circular(18),
                              child: CheckboxListTile(
                                value: item.used,
                                secondary: CircleAvatar(
                                  child: Icon(_rewardIcon(item.rewardId)),
                                ),
                                title: Text(
                                  item.title,
                                  style: TextStyle(
                                    decoration: item.used
                                        ? TextDecoration.lineThrough
                                        : null,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  item.used
                                      ? 'Использовано'
                                      : 'Готово к использованию',
                                ),
                                onChanged: (value) => setState(() {
                                  extras = extras.copyWith(
                                    redemptions: extras.redemptions
                                        .map(
                                          (entry) => entry.id == item.id
                                              ? entry.copyWith(used: value)
                                              : entry,
                                        )
                                        .toList(),
                                  );
                                }),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    10,
                    14,
                    14 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  decoration: BoxDecoration(
                    color: context.planner.surface,
                    border: Border(
                      top: BorderSide(color: context.planner.line),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(
                            context,
                            ModernRewardShopResult(extras, spent),
                          ),
                          child: const Text('Закрыть'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: !canBuy
                              ? null
                              : () {
                                  final reward = selected;
                                  if (reward == null) return;
                                  setState(() {
                                    spent += reward.cost;
                                    extras = extras.copyWith(
                                      redemptions: <RewardRedemption>[
                                        ...extras.redemptions,
                                        RewardRedemption(
                                          id: DateTime.now()
                                              .microsecondsSinceEpoch
                                              .toString(),
                                          rewardId: reward.id,
                                          title: reward.title,
                                          cost: reward.cost,
                                          redeemedAt: DateTime.now(),
                                        ),
                                      ],
                                    );
                                    selectedId = null;
                                  });
                                },
                          icon: const Icon(Icons.lock_open_rounded),
                          label: Text(
                            selected == null
                                ? 'Выберите награду'
                                : 'Получить за ${selected.cost}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

bool _redeemedThisWeek(PlannerExtras extras, String rewardId) {
  final now = DateTime.now();
  final start = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: now.weekday - 1));
  return extras.redemptions.any(
    (item) => item.rewardId == rewardId && !item.redeemedAt.isBefore(start),
  );
}

IconData _rewardIcon(String? id) => switch (id) {
  'coffee' => Icons.coffee_rounded,
  'free_evening' => Icons.weekend_rounded,
  'book' => Icons.auto_stories_rounded,
  'marketplace' => Icons.shopping_bag_rounded,
  _ => Icons.card_giftcard_rounded,
};

Future<UserReward?> _createReward(BuildContext context) async {
  final titleController = TextEditingController();
  final costController = TextEditingController(text: '100');
  final result = await showDialog<UserReward>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Своя награда'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleController,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Чем себя порадовать?',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: costController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Стоимость в баллах'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final title = titleController.text.trim();
            final cost = int.tryParse(costController.text);
            if (title.isEmpty || cost == null || cost < 1) return;
            Navigator.pop(
              context,
              UserReward(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                title: title,
                cost: cost,
              ),
            );
          },
          child: const Text('Добавить'),
        ),
      ],
    ),
  );
  titleController.dispose();
  costController.dispose();
  return result;
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({required this.balance, required this.onAdd});

  final int balance;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE7A53A), Color(0xFFD87B48)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.redeem_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Магазин наград',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                Text(
                  'Награды обновляются по понедельникам',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Своя награда',
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      const SizedBox(height: 13),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer
              .withValues(alpha: .5),
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          children: [
            const Icon(Icons.account_balance_wallet_rounded),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Доступно для наград',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '$balance',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.selected,
    required this.available,
    required this.affordable,
    required this.onTap,
    this.onDelete,
  });

  final UserReward reward;
  final bool selected;
  final bool available;
  final bool affordable;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    final accent = available ? palette.sage : palette.inkMuted;
    return PlannerPressable(
      onTap: onTap,
      borderRadius: 26,
      child: AnimatedContainer(
        duration: PlannerMotion.standard,
        curve: PlannerMotion.curve,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? palette.sageSoft : palette.surfaceRaised,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(28),
          ),
          border: Border.all(
            color: selected ? palette.sage : palette.line,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .14),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(11),
                      bottomLeft: Radius.circular(11),
                      bottomRight: Radius.circular(18),
                    ),
                  ),
                  child: Icon(_rewardIcon(reward.id), color: accent),
                ),
                const Spacer(),
                Text(
                  reward.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      available ? Icons.stars_rounded : Icons.refresh_rounded,
                      size: 17,
                      color: available ? palette.amber : palette.inkMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        available ? '${reward.cost} баллов' : 'До понедельника',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: available && !affordable
                              ? palette.coral
                              : palette.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (onDelete != null)
              Positioned(
                right: -10,
                top: -10,
                child: IconButton(
                  tooltip: 'Удалить',
                  onPressed: onDelete,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ),
            if (selected)
              Positioned(
                right: 0,
                bottom: 0,
                child: Icon(Icons.check_circle_rounded, color: palette.sage),
              ),
          ],
        ),
      ),
    );
  }
}
