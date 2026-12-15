import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/planner_design.dart';
import '../design/planner_glyphs.dart';
import '../models/planner_task.dart';
import '../widgets/task_visuals.dart';

typedef FocusSessionCallback = Future<void> Function(int minutes);

class FocusModeScreen extends StatefulWidget {
  const FocusModeScreen({
    super.key,
    required this.task,
    required this.onSessionFinished,
  });

  final PlannerTask task;
  final FocusSessionCallback onSessionFinished;

  @override
  State<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends State<FocusModeScreen>
    with WidgetsBindingObserver {
  int _focusMinutes = 25;
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  int _elapsedFocusSeconds = 0;
  bool _isRunning = false;
  bool _isBreak = false;
  bool _sessionRecorded = false;
  DateTime? _endsAt;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning) _tick();
  }

  void _selectDuration(int minutes) {
    if (_isRunning || _elapsedFocusSeconds > 0) return;
    setState(() {
      _focusMinutes = minutes;
      _totalSeconds = minutes * 60;
      _remainingSeconds = _totalSeconds;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _pause();
    } else {
      _start();
    }
  }

  void _start() {
    _endsAt = DateTime.now().add(Duration(seconds: _remainingSeconds));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    setState(() => _isRunning = true);
  }

  void _pause() {
    _syncRemaining();
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _syncRemaining() {
    final end = _endsAt;
    if (end == null) return;
    final next = end.difference(DateTime.now()).inSeconds;
    final previous = _remainingSeconds;
    _remainingSeconds = next.clamp(0, _totalSeconds);
    if (!_isBreak) {
      _elapsedFocusSeconds += (previous - _remainingSeconds).clamp(0, previous);
    }
  }

  Future<void> _tick() async {
    _syncRemaining();
    if (!mounted) return;
    if (_remainingSeconds > 0) {
      setState(() {});
      return;
    }
    _timer?.cancel();
    _isRunning = false;
    if (!_isBreak) {
      await _recordSession(_focusMinutes);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _isBreak = true;
        _totalSeconds = 5 * 60;
        _remainingSeconds = _totalSeconds;
      });
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.celebration_rounded, size: 44),
          title: const Text('Фокус-сессия завершена'),
          content: const Text(
            'Отличная работа. Сделайте пятиминутную паузу и восстановите внимание.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Начать перерыв'),
            ),
          ],
        ),
      );
    } else {
      HapticFeedback.mediumImpact();
      setState(() {
        _isBreak = false;
        _totalSeconds = _focusMinutes * 60;
        _remainingSeconds = _totalSeconds;
        _elapsedFocusSeconds = 0;
        _sessionRecorded = false;
      });
    }
  }

  Future<void> _recordSession(int minutes) async {
    if (_sessionRecorded) return;
    _sessionRecorded = true;
    await widget.onSessionFinished(minutes);
  }

  Future<void> _finishEarly() async {
    _pause();
    final minutes = (_elapsedFocusSeconds / 60).ceil();
    if (minutes < 1) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить сессию?'),
        content: Text('В статистику будет записано $minutes мин.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Продолжить'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Завершить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _recordSession(minutes);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    final progress = _totalSeconds == 0
        ? 0.0
        : 1 - (_remainingSeconds / _totalSeconds);
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return Scaffold(
      body: PlannerAmbientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 38,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        PlannerIconButton(
                          icon: Icons.close_rounded,
                          onPressed: () => Navigator.pop(context),
                          tooltip: 'Закрыть',
                        ),
                        const Spacer(),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: palette.line),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _isBreak
                                    ? Icons.self_improvement_rounded
                                    : Icons.center_focus_strong_rounded,
                                size: 17,
                                color: palette.sage,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                _isBreak ? 'Перерыв' : 'Глубокий фокус',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/illustrations/focus_orb.png',
                            width: 88,
                            height: 88,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              PlannerPriorityGlyph(
                                priority: widget.task.priority,
                                color: widget.task.priority.color,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  widget.task.title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ],
                          ),
                          if (!_isBreak) ...[
                            const SizedBox(height: 18),
                            _FocusDurationSelector(
                              value: _focusMinutes,
                              enabled: !_isRunning && _elapsedFocusSeconds == 0,
                              onChanged: _selectDuration,
                            ),
                          ],
                          const SizedBox(height: 26),
                          PlannerProgressRing(
                            value: progress,
                            size: constraints.maxHeight < 680 ? 210 : 242,
                            strokeWidth: 8,
                            color: _isBreak ? palette.amber : palette.sage,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${minutes.toString().padLeft(2, '0')}:'
                                  '${seconds.toString().padLeft(2, '0')}',
                                  style: TextStyle(
                                    fontSize: constraints.maxHeight < 680
                                        ? 43
                                        : 50,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: -2.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _isRunning
                                      ? 'оставайтесь в моменте'
                                      : _remainingSeconds == _totalSeconds
                                      ? 'пространство готово'
                                      : 'мягкая пауза',
                                  style: TextStyle(
                                    color: palette.inkMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _toggleTimer,
                            icon: Icon(
                              _isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(
                              _isRunning
                                  ? 'Пауза'
                                  : _remainingSeconds == _totalSeconds
                                  ? 'Начать фокус'
                                  : 'Продолжить',
                            ),
                          ),
                        ),
                        if (!_isBreak && _elapsedFocusSeconds >= 60)
                          TextButton(
                            onPressed: _finishEarly,
                            child: const Text('Завершить сессию'),
                          ),
                        if (widget.task.subtasks.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            '${widget.task.subtasks.where((item) => item.isCompleted).length}'
                            ' из ${widget.task.subtasks.length} этапов выполнено',
                            style: TextStyle(
                              color: palette.inkMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusDurationSelector extends StatelessWidget {
  const _FocusDurationSelector({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.planner.surfaceStrong.withValues(alpha: .72),
      borderRadius: BorderRadius.circular(19),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final minutes in const [25, 50])
          PlannerPressable(
            onTap: enabled ? () => onChanged(minutes) : null,
            borderRadius: 15,
            child: AnimatedContainer(
              duration: PlannerMotion.standard,
              width: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: value == minutes
                    ? context.planner.surfaceRaised
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
                boxShadow: value == minutes
                    ? [
                        BoxShadow(
                          color: context.planner.shadow,
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                '$minutes мин',
                style: TextStyle(
                  color: enabled
                      ? context.planner.ink
                      : context.planner.inkMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
