import 'package:flutter/material.dart';

import '../models/planner_extras.dart';

class TagIconOption {
  const TagIconOption(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

const tagIconOptions = <TagIconOption>[
  TagIconOption('work', 'Работа', Icons.work_rounded),
  TagIconOption('home', 'Дом', Icons.home_rounded),
  TagIconOption('heart', 'Сердце', Icons.favorite_rounded),
  TagIconOption('medical', 'Медицина', Icons.local_hospital_rounded),
  TagIconOption('fitness', 'Спорт', Icons.fitness_center_rounded),
  TagIconOption('school', 'Учёба', Icons.school_rounded),
  TagIconOption('book', 'Чтение', Icons.menu_book_rounded),
  TagIconOption('finance', 'Финансы', Icons.account_balance_wallet_rounded),
  TagIconOption('shopping', 'Покупки', Icons.shopping_bag_rounded),
  TagIconOption('travel', 'Поездки', Icons.flight_takeoff_rounded),
  TagIconOption('family', 'Семья', Icons.family_restroom_rounded),
  TagIconOption('hobby', 'Хобби', Icons.palette_rounded),
  TagIconOption('food', 'Питание', Icons.restaurant_rounded),
  TagIconOption('pet', 'Питомцы', Icons.pets_rounded),
  TagIconOption('label', 'Другое', Icons.label_rounded),
];

extension TaskTagVisuals on TaskTag {
  IconData get icon {
    for (final option in tagIconOptions) {
      if (option.key == iconKey) return option.icon;
    }
    return Icons.label_rounded;
  }
}
