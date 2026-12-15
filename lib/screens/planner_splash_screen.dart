import 'package:flutter/material.dart';

import '../design/planner_design.dart';

class PlannerSplashScreen extends StatefulWidget {
  const PlannerSplashScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<PlannerSplashScreen> createState() => _PlannerSplashScreenState();
}

class _PlannerSplashScreenState extends State<PlannerSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _artOpacity;
  late final Animation<double> _artScale;
  late final Animation<Offset> _copyOffset;
  late final Animation<double> _copyOpacity;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1250),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) widget.onFinished();
        });
    _artOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .56, curve: Curves.easeOutCubic),
    );
    _artScale = Tween<double>(begin: .82, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, .72, curve: Curves.easeOutBack),
      ),
    );
    _copyOffset = Tween<Offset>(begin: const Offset(0, .24), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(.24, .82, curve: Curves.easeOutCubic),
          ),
        );
    _copyOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.2, .75, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    return Scaffold(
      body: PlannerAmbientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final artSize = (constraints.maxWidth * .72).clamp(210.0, 320.0);
              return Padding(
                padding: const EdgeInsets.fromLTRB(28, 22, 28, 26),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface.withValues(alpha: .72),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: palette.line),
                        ),
                        child: Text(
                          'ПЛАН · ФОКУС · РИТМ',
                          style: TextStyle(
                            color: palette.sage,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    FadeTransition(
                      opacity: _artOpacity,
                      child: ScaleTransition(
                        scale: _artScale,
                        child: Image.asset(
                          'assets/illustrations/welcome_planner.png',
                          width: artSize,
                          height: artSize,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FadeTransition(
                      opacity: _copyOpacity,
                      child: SlideTransition(
                        position: _copyOffset,
                        child: Column(
                          children: [
                            Text(
                              'Моя неделя',
                              style: Theme.of(context).textTheme.displaySmall
                                  ?.copyWith(letterSpacing: -1.6),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Спокойный план. Видимый прогресс.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: palette.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    FadeTransition(
                      opacity: _copyOpacity,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List<Widget>.generate(7, (index) {
                          final active = index == DateTime.now().weekday - 1;
                          return AnimatedContainer(
                            duration: PlannerMotion.standard,
                            width: active ? 22 : 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: active ? palette.amber : palette.line,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
