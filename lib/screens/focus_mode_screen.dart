import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final colors = Theme.of(context).colorScheme;
    final progress = _totalSeconds == 0
        ? 0.0
        : 1 - (_remainingSeconds / _totalSeconds);
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? (_isBreak ? const Color(0xFF152A1C) : const Color(0xFF171A17))
          : (_isBreak ? const Color(0xFFE7F2E8) : const Color(0xFFF4EDDF)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Закрыть',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isBreak
                              ? Icons.self_improvement_rounded
                              : Icons.center_focus_strong_rounded,
                          size: 17,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _isBreak ? 'Перерыв' : 'Фокус',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Icon(
                widget.task.priority.icon,
                color: widget.task.priority.color,
                size: 32,
              ),
              const SizedBox(height: 12),
              Text(
                widget.task.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
              if (!_isBreak) ...[
                const SizedBox(height: 16),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 25, label: Text('25 мин')),
                    ButtonSegment(value: 50, label: Text('50 мин')),
                  ],
                  selected: {_focusMinutes},
                  showSelectedIcon: false,
                  onSelectionChanged: _isRunning || _elapsedFocusSeconds > 0
                      ? null
                      : (values) => _selectDuration(values.first),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: 238,
                height: 238,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.round,
                      backgroundColor: colors.primary.withValues(alpha: 0.12),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${minutes.toString().padLeft(2, '0')}:'
                          '${seconds.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontSize: 50,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -2,
                          ),
                        ),
                        Text(
                          _isRunning
                              ? 'сохраняйте внимание'
                              : _remainingSeconds == _totalSeconds
                              ? 'готовы начать?'
                              : 'таймер на паузе',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _toggleTimer,
                icon: Icon(
                  _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(
                  _isRunning
                      ? 'Пауза'
                      : _remainingSeconds == _totalSeconds
                      ? 'Начать'
                      : 'Продолжить',
                ),
                style: FilledButton.styleFrom(minimumSize: const Size(210, 54)),
              ),
              if (!_isBreak && _elapsedFocusSeconds >= 60)
                TextButton(
                  onPressed: _finishEarly,
                  child: const Text('Завершить сессию'),
                ),
              const Spacer(),
              if (widget.task.subtasks.isNotEmpty)
                Text(
                  '${widget.task.subtasks.where((item) => item.isCompleted).length}'
                  ' из ${widget.task.subtasks.length} пунктов выполнено',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
