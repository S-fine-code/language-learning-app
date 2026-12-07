import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Liquid Glass–style surface, as in iOS 26: a translucent tint, a light
/// sheen at the top and a specular rim that catches light on the top-left
/// and bottom-right edges. Floating controls (tab bar, sheets, buttons over
/// content) also blur and saturate whatever scrolls behind them.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding = EdgeInsets.zero,
    this.tint = Colors.white,
    this.opacity = 0.45,
    this.gradient,
    this.blur = true,
    this.lift = 0,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  /// Glass color: white for regular controls, a brand color for prominent ones.
  final Color tint;

  /// Strength of the tint: higher keeps text readable on busy content.
  final double opacity;

  /// Colored glass (the blue cards and buttons); replaces [tint].
  final Gradient? gradient;

  /// Content cards lie on the static background, where blurring changes
  /// nothing visible, so they skip the costly backdrop filter.
  final bool blur;

  /// 0…1: deepens the shadow while the glass is picked up or moving.
  final double lift;

  // Blur first, then boost saturation so colors behind the glass glow.
  static final _filter = ui.ImageFilter.compose(
    outer: const ui.ColorFilter.matrix(_saturation),
    inner: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
  );

  // Saturation 1.8 (luminance weights 0.2126 / 0.7152 / 0.0722).
  static const _saturation = <double>[
    1.6299, -0.5722, -0.0578, 0, 0, //
    -0.1701, 1.2278, -0.0578, 0, 0, //
    -0.1701, -0.5722, 1.7422, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    Widget glass = CustomPaint(
      painter: _GlassSheenPainter(borderRadius),
      foregroundPainter: _GlassRimPainter(borderRadius),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient:
              gradient ??
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tint.withValues(alpha: (opacity + 0.15).clamp(0.0, 1.0)),
                  tint.withValues(alpha: (opacity - 0.1).clamp(0.0, 1.0)),
                ],
              ),
        ),
        child: child,
      ),
    );
    if (blur) glass = BackdropFilter(filter: _filter, child: glass);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          // Wide soft shadow lifts the glass off the page; the tight one
          // gives it a crisp contact edge.
          BoxShadow(
            color: Color.lerp(const Color(0x261B1F5C), const Color(0x403E45EB), lift)!,
            blurRadius: 32 + 24 * lift,
            offset: Offset(0, 12 + 14 * lift),
            spreadRadius: -6,
          ),
          const BoxShadow(color: Color(0x12000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: ClipRRect(borderRadius: borderRadius, child: glass),
    );
  }
}

/// Soft highlight across the top half, like light falling on a glass bead.
class _GlassSheenPainter extends CustomPainter {
  const _GlassSheenPainter(this.radius);

  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      radius.toRRect(rect),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [Color(0x66FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassSheenPainter old) => old.radius != radius;
}

/// Bright rim on the lit edges, nearly invisible on the sides, plus a faint
/// dark hairline so the glass stays defined on light backgrounds.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter(this.radius);

  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect);
    canvas.drawRRect(
      rrect.deflate(0.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = const Color(0x1A000000),
    );
    canvas.drawRRect(
      rrect.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.3, 0.7, 1],
          colors: [Color(0xF2FFFFFF), Color(0x33FFFFFF), Color(0x14FFFFFF), Color(0xB3FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) => old.radius != radius;
}

/// Glass button that sinks slightly under the finger, with a light haptic.
/// Without [onTap] it is shown dimmed and ignores touches.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding = EdgeInsets.zero,
    this.tint = Colors.white,
    this.opacity = 0.45,
    this.gradient,
    this.blur = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final double opacity;
  final Gradient? gradient;
  final bool blur;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onTap == null ? null : (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onTap();
              },
        child: AnimatedOpacity(
          opacity: onTap == null ? 0.5 : 1,
          duration: const Duration(milliseconds: 200),
          child: AnimatedScale(
            scale: _pressed ? 0.95 : 1,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: GlassSurface(
              borderRadius: widget.borderRadius,
              padding: widget.padding,
              tint: widget.tint,
              opacity: _pressed ? widget.opacity + 0.1 : widget.opacity,
              gradient: widget.gradient,
              blur: widget.blur,
              lift: _pressed ? 0 : 0.15,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft color fields behind the screens. Glass needs something to refract:
/// on plain white it would look like a flat white blob.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    Widget glow(Color color, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );

    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFFF7F7FD))),
          Positioned(top: -140, right: -120, child: glow(const Color(0x593E45EB), 440)),
          Positioned(top: 300, left: -160, child: glow(const Color(0x40FFBF00), 380)),
          Positioned(bottom: -120, right: -100, child: glow(const Color(0x47176B55), 420)),
          Positioned(bottom: 60, left: -80, child: glow(const Color(0x386A3EEB), 300)),
        ],
      ),
    );
  }
}

/// Bottom sheet floating on glass with a small inset from the screen edges.
Future<T?> showGlassSheet<T>({required BuildContext context, required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: const Color(0x331B1F5C),
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(34),
        // Denser than the tab bar so nothing shows through under the rows.
        opacity: 0.9,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Grabber, as on iOS sheets.
            Container(
              width: 38,
              height: 5,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Flexible(child: builder(sheetContext)),
          ],
        ),
      ),
    ),
  );
}
