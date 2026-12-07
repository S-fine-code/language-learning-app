import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// Russian plural: plural(5, 'слово', 'слова', 'слов') → 'слов'.
String plural(int n, String one, String few, String many) {
  final mod10 = n % 10, mod100 = n % 100;
  if (mod10 == 1 && mod100 != 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

/// Bottom padding for tab screens: their content scrolls under the floating
/// glass tab bar and must end above it.
const double kTabBarClearance = 120;

String wordsLabel(int n) => '$n ${plural(n, 'слово', 'слова', 'слов')}';
String unitsLabel(int n) => '$n ${plural(n, 'юнит', 'юнита', 'юнитов')}';
String daysLabel(int n) => '$n ${plural(n, 'день', 'дня', 'дней')}';

void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Появится в следующей версии')));
}

/// Light card used across the app, made of frosted glass. The default is
/// the pale blue of the mockup; other colors give tinted glass.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
    this.color = AppColors.primarySoft,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Pale blue at 10% would read as grey glass; a light lavender keeps the
    // mockup's color while staying see-through.
    final soft = color == AppColors.primarySoft;
    final tint = soft ? const Color(0xFFE4E7FF) : color.withValues(alpha: 1);
    final opacity = soft ? 0.6 : (color.a < 1 ? color.a + 0.1 : 0.72);
    final borderRadius = BorderRadius.circular(radius);
    final content = SizedBox(width: double.infinity, child: child);

    if (onTap case final onTap?) {
      return GlassButton(
        onTap: onTap,
        borderRadius: borderRadius,
        padding: padding,
        tint: tint,
        opacity: opacity,
        blur: false,
        child: content,
      );
    }
    return GlassSurface(
      borderRadius: borderRadius,
      padding: padding,
      tint: tint,
      opacity: opacity,
      blur: false,
      child: content,
    );
  }
}

/// Blue card (daily goal, stats) as tinted glass.
class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.gradient = AppGradients.card,
    this.padding = const EdgeInsets.all(22),
    this.radius = 24,
  });

  final Widget child;
  final Gradient gradient;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(radius),
      padding: padding,
      gradient: gradient.withOpacity(0.86),
      blur: false,
      lift: 0.3,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

/// Main action button: blue tinted glass that sinks under the finger.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 50,
    this.radius = 15,
    this.fontSize = 15,
    this.gradient = true,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final double radius;
  final double fontSize;

  /// The mockup uses a gradient on most buttons and flat blue on "Открыть".
  final bool gradient;

  static const _flat = LinearGradient(colors: [AppColors.primary, AppColors.primary]);

  @override
  Widget build(BuildContext context) {
    return GlassButton(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      gradient: (gradient ? AppGradients.button : _flat).withOpacity(0.9),
      blur: false,
      child: SizedBox(
        height: height,
        child: Center(
          child: Text(
            label,
            style: appText(fontSize, weight: FontWeight.w700, color: AppColors.white),
          ),
        ),
      ),
    );
  }
}

/// "‹ Title" top bar with an optional subtitle.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.onBack});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (onBack != null) ...[
              GlassButton(
                semanticLabel: 'Назад',
                onTap: onBack!,
                child: const SizedBox.square(
                  dimension: 42,
                  child: Icon(Icons.chevron_left_rounded, size: 30, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(title, style: appText(26, weight: FontWeight.w700)),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          Text(subtitle!, style: appText(14, color: AppColors.textSecondary)),
        ],
      ],
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key});

  @override
  Widget build(BuildContext context) => Container(height: 1, color: AppColors.divider);
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.height = 9,
    this.track = AppColors.warmSoft,
    this.fill = AppColors.amber,
  });

  final double value;
  final double height;
  final Color track;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: track,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: Container(color: fill),
        ),
      ),
    );
  }
}

class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({super.key, required this.done, required this.goal});

  final int done;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final left = goal - done;
    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Цель на сегодня',
                  style: appText(15, weight: FontWeight.w500, color: AppColors.white),
                ),
              ),
              Text(
                '$done / $goal',
                style: appText(28, weight: FontWeight.w700, color: AppColors.goalNumber),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ProgressBar(value: goal == 0 ? 1 : done / goal),
          const SizedBox(height: 16),
          Text(
            left > 0
                ? 'Ещё ${wordsLabel(left)} — и цель выполнена'
                : 'Цель на сегодня выполнена 🎉',
            style: appText(13, color: AppColors.onPrimaryMuted),
          ),
        ],
      ),
    );
  }
}

class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.learnedWords,
    required this.bestStreak,
    required this.completedUnits,
    required this.totalUnits,
  });

  final int learnedWords;
  final int bestStreak;
  final int completedUnits;
  final int totalUnits;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label, {bool highlight = false}) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: appText(
                highlight ? 28 : 23,
                weight: FontWeight.w700,
                color: highlight ? AppColors.statHighlight : AppColors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: appText(11, color: AppColors.onPrimaryMuted)),
          ],
        ),
      );
    }

    return GradientCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ТВОЙ ПРОГРЕСС',
            style: appText(11, weight: FontWeight.w500, color: AppColors.onPrimaryLabel),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              stat('$learnedWords', 'слов изучено', highlight: true),
              stat(daysLabel(bestStreak), 'лучшая серия'),
              stat('$completedUnits / $totalUnits', 'юнитов'),
            ],
          ),
        ],
      ),
    );
  }
}
