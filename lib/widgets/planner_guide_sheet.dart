import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design/planner_design.dart';

Future<void> showPlannerGuide(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _PlannerGuideSheet(),
  );
}

class _PlannerGuideSheet extends StatelessWidget {
  const _PlannerGuideSheet();

  @override
  Widget build(BuildContext context) {
    final sections = <_GuideSectionData>[
      const _GuideSectionData(
        icon: Icons.add_task_rounded,
        color: Color(0xFF6F8061),
        title: 'Как создавать и планировать',
        lines: [
          'Кнопка «Быстро» понимает фразы вроде «Позвонить завтра в 14:30 важно». Обычная кнопка плюса в общем списке открывает полный редактор.',
          'Удерживайте карточку и перетаскивайте её из общего списка на день или между днями.',
          'В форме можно добавить заметку, дату, время и локальное напоминание.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.dashboard_customize_rounded,
        color: Color(0xFF8A6C55),
        title: 'Шаблоны и направления',
        lines: [
          'Свайпните от левого края, чтобы открыть меню. В «Шаблонах» доступны рабочая неделя, подготовка к поездке и уборка.',
          'Цветные теги «Работа», «Дом», «Здоровье» и «Учёба» выбираются в редакторе и фильтруют весь план.',
          'Для каждого направления можно выбрать тематическую иконку: сердце, больницу, спорт, учёбу, дом, поездки и другие.',
          'Раздел тегов показывает отдельную статистику выполнения; там же можно создавать и переоформлять свои направления.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.redeem_rounded,
        color: Color(0xFFB36B62),
        title: 'Магазин наград',
        lines: [
          'Заработанные баллы можно обменять на кофе, свободный вечер, книгу или покупку на маркетплейсе.',
          'Нажмите на карточку, затем подтвердите покупку снизу. Купленная награда остаётся в разделе «Полученные награды».',
          'Потраченные баллы уменьшают только кошелёк: достигнутый уровень и опыт не снижаются.',
          'Каждая карточка становится доступна снова в понедельник следующей недели.',
        ],
      ),
      _GuideSectionData(
        icon: Icons.backup_rounded,
        color: Color(0xFF527A8B),
        title: kIsWeb ? 'Копии и установка' : 'Копии и виджет Android',
        lines: kIsWeb
            ? const [
                'В левом меню скачайте единую JSON-копию и сохраните её в iCloud Drive или другом облаке.',
                'Импорт заменяет задачи, прогресс, теги и награды данными из выбранной копии после подтверждения.',
                'Раздел «Синхронизация» связывает iPhone, Android и браузер через одноразовую ссылку на email — пароль не нужен.',
                'На iPhone откройте планнер в Safari, нажмите «Поделиться» и выберите «На экран Домой».',
                'Переключатель тёмной темы находится в левом меню и сохраняется между запусками.',
              ]
            : const [
                'В левом меню экспортируйте единую JSON-копию и сохраните её в Google Drive, Dropbox или другом облаке через системное меню.',
                'Импорт заменяет задачи, прогресс, теги и награды данными из выбранной копии после подтверждения.',
                'Раздел «Синхронизация» связывает Android, iPhone и браузер через одноразовую ссылку на email — пароль не нужен.',
                'Добавьте виджет «Моя неделя» на рабочий стол Android: он показывает задачи и прогресс дня, а кнопка открывает сразу быстрый ввод.',
                'Переключатель тёмной темы находится в левом меню и сохраняется между запусками приложения.',
              ],
      ),
      const _GuideSectionData(
        icon: Icons.flag_rounded,
        color: Color(0xFFCF7B46),
        title: 'Приоритеты и награды',
        lines: [
          'Критичная задача приносит 10 очков, важная — 8, средняя — 6, неважная — 4.',
          'Награда выдаётся один раз: повторная установка галочки не начислит очки снова.',
          'За перенос критичной задачи списывается 2 очка, важной или средней — 1 очко. Неважную можно переносить без штрафа.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.event_busy_rounded,
        color: Color(0xFFD05E62),
        title: 'Правила переноса',
        lines: [
          'Критичную задачу можно перенести вперёд максимум на 1 день, важную — на 2 дня.',
          'Средние и неважные задачи переносятся свободно. Перенос назад не ограничен.',
          'Перед списанием очков приложение всегда покажет предупреждение и новый баланс.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.view_day_rounded,
        color: Color(0xFF4F8E83),
        title: 'Ограничения дня',
        lines: [
          'В одном дне может быть не более 5 задач.',
          'На день разрешена только 1 критичная и только 1 важная задача.',
          'Сегодня всегда показывается первым. Будущие дни идут следом, прошедшие перемещаются вниз.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.repeat_rounded,
        color: Color(0xFF598A78),
        title: 'Повторения и чек-листы',
        lines: [
          'В редакторе задачи выберите ежедневное, еженедельное, будничное повторение или собственные дни недели.',
          'После завершения повторяющейся задачи следующий экземпляр создаётся автоматически.',
          'Чек-лист разбивает большую задачу на шаги. Нажмите на карточку задачи, чтобы открыть и изменить пункты.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.center_focus_strong_rounded,
        color: Color(0xFF587AA4),
        title: 'Фокус и продуктивные серии',
        lines: [
          'Кнопка фокуса на карточке запускает полноэкранный таймер на 25 или 50 минут с паузой и перерывом.',
          'Когда все задачи дня завершены, день добавляется в серию продуктивности.',
          'Заморозка автоматически спасает серию при одном пропущенном дне. Новая заморозка выдаётся каждые 7 дней серии.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.stars_rounded,
        color: Color(0xFFE0A238),
        title: 'Уровни и достижения',
        lines: [
          'В приложении 100 уровней. Для каждого следующего требуется на 2 очка больше, чем для предыдущего.',
          'Полоса под заголовком показывает прогресс текущего уровня. Нажмите на неё или на кубок, чтобы открыть достижения.',
          'Достижения выдаются за выполненные задачи, переносы, критичные дела и новые уровни.',
          'В разделе достижений находится аналитика: недели, приоритеты, очки, фокус-время и средняя скорость выполнения.',
        ],
      ),
      const _GuideSectionData(
        icon: Icons.calendar_month_rounded,
        color: Color(0xFF6682A3),
        title: 'Недели, месяцы и календарь',
        lines: [
          'Переключайтесь между обзором недели и месяца и используйте стрелки для навигации.',
          'Кнопка календаря наверху открывает выбор даты и переносит вас к нужной неделе или месяцу.',
          'Нажмите галочку у задачи, чтобы завершить её: карточка станет нежно-зелёной.',
        ],
      ),
    ];

    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.93,
      minChildSize: 0.62,
      maxChildSize: 0.97,
      expand: false,
      builder: (context, controller) => Material(
        color: context.planner.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          key: const ValueKey<String>('planner_guide_scroll'),
          controller: controller,
          padding: EdgeInsets.fromLTRB(18, 12, 18, 72 + bottomSafe),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: context.planner.line,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: context.planner.sageSoft,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(21),
                      topRight: Radius.circular(13),
                      bottomLeft: Radius.circular(13),
                      bottomRight: Radius.circular(21),
                    ),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: context.planner.sage,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Как пользоваться планнером',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        'Коротко обо всех возможностях и правилах',
                        style: TextStyle(color: context.planner.inkMuted),
                      ),
                    ],
                  ),
                ),
                PlannerIconButton(
                  tooltip: 'Закрыть',
                  onPressed: () => Navigator.pop(context),
                  icon: Icons.close_rounded,
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var index = 0; index < sections.length; index++) ...[
              _GuideSection(data: sections[index], number: index + 1),
              if (index < sections.length - 1) const SizedBox(height: 11),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuideSectionData {
  const _GuideSectionData({
    required this.icon,
    required this.color,
    required this.title,
    required this.lines,
  });

  final IconData icon;
  final Color color;
  final String title;
  final List<String> lines;
}

class _GuideSection extends StatelessWidget {
  const _GuideSection({required this.data, required this.number});

  final _GuideSectionData data;
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: data.color.withValues(alpha: 0.18)),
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
                  color: data.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(data.icon, color: data.color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  '$number. ${data.title}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          for (final line in data.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: data.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      line,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
