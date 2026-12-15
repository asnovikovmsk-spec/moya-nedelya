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
          duration: const Duration(milliseconds: 2200),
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
      backgroundColor: palette.canvas,
      body: SizedBox.expand(
        child: PlannerAmbientBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final artSize = (constraints.maxWidth * .72).clamp(
                  210.0,
                  320.0,
                );
                final artOpticalOffset = (constraints.maxWidth * .025).clamp(
                  7.0,
                  12.0,
                );
                return Padding(
                  padding: const EdgeInsets.fromLTRB(28, 22, 28, 26),
                  child: Column(
                    children: [
                      const Spacer(),
                      FadeTransition(
                        opacity: _artOpacity,
                        child: ScaleTransition(
                          scale: _artScale,
                          child: Transform.translate(
                            offset: Offset(artOpticalOffset, 0),
                            child: Image.asset(
                              key: const ValueKey<String>(
                                'welcome_art_optical_center',
                              ),
                              'assets/illustrations/welcome_planner_optimized.png',
                              width: artSize,
                              height: artSize,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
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
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
