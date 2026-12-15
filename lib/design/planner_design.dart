import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

abstract final class PlannerMotion {
  static const quick = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 260);
  static const expressive = Duration(milliseconds: 520);
  static const curve = Curves.easeOutCubic;
  static const spring = Curves.easeOutBack;
}

@immutable
class PlannerColors extends ThemeExtension<PlannerColors> {
  const PlannerColors({
    required this.canvas,
    required this.canvasSecondary,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceStrong,
    required this.ink,
    required this.inkMuted,
    required this.sage,
    required this.sageSoft,
    required this.amber,
    required this.coral,
    required this.blue,
    required this.line,
    required this.shadow,
    required this.successSurface,
  });

  final Color canvas;
  final Color canvasSecondary;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceStrong;
  final Color ink;
  final Color inkMuted;
  final Color sage;
  final Color sageSoft;
  final Color amber;
  final Color coral;
  final Color blue;
  final Color line;
  final Color shadow;
  final Color successSurface;

  static const light = PlannerColors(
    canvas: Color(0xFFF4F0E7),
    canvasSecondary: Color(0xFFEDE5D7),
    surface: Color(0xFFFCFAF5),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceStrong: Color(0xFFE7E0D2),
    ink: Color(0xFF222720),
    inkMuted: Color(0xFF74766E),
    sage: Color(0xFF63745B),
    sageSoft: Color(0xFFDCE4D4),
    amber: Color(0xFFD69332),
    coral: Color(0xFFC76858),
    blue: Color(0xFF607D98),
    line: Color(0xFFD9D2C5),
    shadow: Color(0x1C2C3028),
    successSurface: Color(0xFFDDECDD),
  );

  static const dark = PlannerColors(
    canvas: Color(0xFF111510),
    canvasSecondary: Color(0xFF181D17),
    surface: Color(0xFF1B211A),
    surfaceRaised: Color(0xFF232A22),
    surfaceStrong: Color(0xFF30382E),
    ink: Color(0xFFF1F2EB),
    inkMuted: Color(0xFFA8AEA4),
    sage: Color(0xFFA4B79A),
    sageSoft: Color(0xFF2E3A2C),
    amber: Color(0xFFE7AC58),
    coral: Color(0xFFE28B7B),
    blue: Color(0xFF91ADCA),
    line: Color(0xFF343C32),
    shadow: Color(0x66000000),
    successSurface: Color(0xFF203829),
  );

  @override
  PlannerColors copyWith({
    Color? canvas,
    Color? canvasSecondary,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceStrong,
    Color? ink,
    Color? inkMuted,
    Color? sage,
    Color? sageSoft,
    Color? amber,
    Color? coral,
    Color? blue,
    Color? line,
    Color? shadow,
    Color? successSurface,
  }) => PlannerColors(
    canvas: canvas ?? this.canvas,
    canvasSecondary: canvasSecondary ?? this.canvasSecondary,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfaceStrong: surfaceStrong ?? this.surfaceStrong,
    ink: ink ?? this.ink,
    inkMuted: inkMuted ?? this.inkMuted,
    sage: sage ?? this.sage,
    sageSoft: sageSoft ?? this.sageSoft,
    amber: amber ?? this.amber,
    coral: coral ?? this.coral,
    blue: blue ?? this.blue,
    line: line ?? this.line,
    shadow: shadow ?? this.shadow,
    successSurface: successSurface ?? this.successSurface,
  );

  @override
  PlannerColors lerp(covariant PlannerColors? other, double t) {
    if (other == null) return this;
    Color blend(Color a, Color b) => Color.lerp(a, b, t)!;
    return PlannerColors(
      canvas: blend(canvas, other.canvas),
      canvasSecondary: blend(canvasSecondary, other.canvasSecondary),
      surface: blend(surface, other.surface),
      surfaceRaised: blend(surfaceRaised, other.surfaceRaised),
      surfaceStrong: blend(surfaceStrong, other.surfaceStrong),
      ink: blend(ink, other.ink),
      inkMuted: blend(inkMuted, other.inkMuted),
      sage: blend(sage, other.sage),
      sageSoft: blend(sageSoft, other.sageSoft),
      amber: blend(amber, other.amber),
      coral: blend(coral, other.coral),
      blue: blend(blue, other.blue),
      line: blend(line, other.line),
      shadow: blend(shadow, other.shadow),
      successSurface: blend(successSurface, other.successSurface),
    );
  }
}

extension PlannerBuildContext on BuildContext {
  PlannerColors get planner => Theme.of(this).extension<PlannerColors>()!;
}

abstract final class PlannerTheme {
  static ThemeData create(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final tokens = dark ? PlannerColors.dark : PlannerColors.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: tokens.sage,
      brightness: brightness,
      surface: tokens.surface,
      primary: tokens.sage,
      secondary: tokens.amber,
      error: tokens.coral,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Manrope',
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.canvas,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
    final text = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontSize: 38,
        height: 1.04,
        letterSpacing: -1.5,
        fontWeight: FontWeight.w800,
        color: tokens.ink,
      ),
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontSize: 30,
        height: 1.08,
        letterSpacing: -1.0,
        fontWeight: FontWeight.w800,
        color: tokens.ink,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontSize: 24,
        height: 1.12,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w800,
        color: tokens.ink,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 19,
        height: 1.2,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w800,
        color: tokens.ink,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 15,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: tokens.ink,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(
        fontSize: 15,
        height: 1.45,
        fontWeight: FontWeight.w500,
        color: tokens.ink,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        fontSize: 13.5,
        height: 1.42,
        fontWeight: FontWeight.w500,
        color: tokens.ink,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        fontSize: 11.5,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: tokens.inkMuted,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.1,
      ),
    );
    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: tokens.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: tokens.line, thickness: 1),
      cardTheme: CardThemeData(
        color: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        labelStyle: TextStyle(
          color: tokens.inkMuted,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: tokens.inkMuted.withValues(alpha: .8)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: tokens.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: tokens.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: tokens.sage, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          backgroundColor: tokens.ink,
          foregroundColor: dark ? tokens.canvas : tokens.surface,
          disabledBackgroundColor: tokens.surfaceStrong,
          disabledForegroundColor: tokens.inkMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          foregroundColor: tokens.ink,
          side: BorderSide(color: tokens.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.surfaceRaised
              : tokens.inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.sage
              : tokens.surfaceStrong,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(color: tokens.line, width: 1.6),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.sage
              : Colors.transparent,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        modalBackgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        dragHandleColor: tokens.line,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.ink,
        contentTextStyle: TextStyle(
          color: tokens.surface,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

class PlannerSurface extends StatelessWidget {
  const PlannerSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.color,
    this.borderColor,
    this.shadow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? palette.line.withValues(alpha: .8),
        ),
        boxShadow: shadow
            ? <BoxShadow>[
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class PlannerPressable extends StatefulWidget {
  const PlannerPressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 22,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final String? semanticLabel;

  @override
  State<PlannerPressable> createState() => _PlannerPressableState();
}

class _PlannerPressableState extends State<PlannerPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.onTap != null,
    label: widget.semanticLabel,
    child: AnimatedScale(
      scale: _pressed ? .975 : 1,
      duration: PlannerMotion.quick,
      curve: PlannerMotion.curve,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: widget.child,
        ),
      ),
    ),
  );
}

class PlannerIconButton extends StatelessWidget {
  const PlannerIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.badge = 0,
    this.emphasized = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;
  final int badge;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    return Tooltip(
      message: tooltip,
      child: PlannerPressable(
        onTap: onPressed,
        borderRadius: 18,
        semanticLabel: tooltip,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: emphasized ? palette.ink : palette.surfaceRaised,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: emphasized ? Colors.transparent : palette.line,
            ),
            boxShadow: emphasized
                ? <BoxShadow>[
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Badge(
            isLabelVisible: badge > 0,
            label: Text(badge > 9 ? '9+' : '$badge'),
            backgroundColor: palette.coral,
            child: Icon(
              icon,
              size: 21,
              color: emphasized ? palette.surface : palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class PlannerChoicePill extends StatelessWidget {
  const PlannerChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    final accent = color ?? palette.sage;
    return PlannerPressable(
      onTap: onTap,
      borderRadius: 16,
      child: AnimatedContainer(
        duration: PlannerMotion.standard,
        curve: PlannerMotion.curve,
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: .14)
              : palette.surfaceRaised.withValues(alpha: .72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? accent : palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: selected ? accent : palette.inkMuted),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? accent : palette.ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlannerAmbientBackground extends StatelessWidget {
  const PlannerAmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.planner;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.canvas,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            palette.canvas,
            palette.canvasSecondary.withValues(alpha: .86),
            palette.canvas,
          ],
          stops: const <double>[0, .52, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -110,
            right: -80,
            child: _AmbientOrb(
              color: palette.sage.withValues(alpha: .12),
              size: 260,
            ),
          ),
          Positioned(
            bottom: 80,
            left: -100,
            child: _AmbientOrb(
              color: palette.amber.withValues(alpha: .08),
              size: 230,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    ),
  );
}

class PlannerProgressRing extends StatelessWidget {
  const PlannerProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 46,
    this.strokeWidth = 4,
    this.color,
  });

  final double value;
  final Widget child;
  final double size;
  final double strokeWidth;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _RingPainter(
        progress: value.clamp(0, 1),
        color: color ?? context.planner.sage,
        track: context.planner.line,
        strokeWidth: strokeWidth,
      ),
      child: Center(child: child),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color track;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = strokeWidth / 2;
    final arc = rect.deflate(inset);
    final background = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final foreground = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(arc, background);
    canvas.drawArc(
      arc,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      foreground,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.track != track;
}
