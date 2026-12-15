import 'package:flutter/material.dart';

import '../models/planner_task.dart';

extension TaskPriorityVisuals on TaskPriority {
  Color get color => switch (this) {
    TaskPriority.unimportant => const Color(0xFF7C8798),
    TaskPriority.medium => const Color(0xFF3D74D8),
    TaskPriority.important => const Color(0xFFE59318),
    TaskPriority.critical => const Color(0xFFDF4B55),
  };

  IconData get icon => switch (this) {
    TaskPriority.unimportant => Icons.low_priority_rounded,
    TaskPriority.medium => Icons.remove_rounded,
    TaskPriority.important => Icons.priority_high_rounded,
    TaskPriority.critical => Icons.priority_high_rounded,
  };
}
