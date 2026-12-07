import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final course = s.course;
    final current = s.currentUnit;
    final onHero = appText(12, weight: FontWeight.w500, color: AppColors.onPrimaryMuted);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, kTabBarClearance),
      children: [
        ScreenHeader(
          title: 'Мои курсы',
          subtitle: 'Твой учебный маршрут',
          onBack: () => s.openTab(0),
        ),
        const SizedBox(height: 12),
        GradientCard(
          gradient: const LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            stops: [0.37, 0.89],
            colors: [Color(0xFF3237BC), Color(0xFF464BD0)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ТЕКУЩИЙ УРОВЕНЬ',
                style: appText(11, weight: FontWeight.w500, color: AppColors.onPrimaryLabel),
              ),
              const SizedBox(height: 8),
              Text(
                course.level,
                style: appText(32, weight: FontWeight.w700, color: AppColors.white),
              ),
              const SizedBox(height: 8),
              Text(course.title, style: appText(14, color: AppColors.onPrimaryMuted)),
              const SizedBox(height: 8),
              Text(
                '${unitsLabel(course.units.length)}  ·  ${wordsLabel(course.wordCount)}',
                style: onHero,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('Содержание книги', style: appText(19, weight: FontWeight.w700)),
        for (final unit in course.units) ...[
          const SizedBox(height: 12),
          _UnitTile(
            unit: unit,
            completed: s.isUnitCompleted(unit),
            isCurrent: unit == current,
            onTap: () => s.openUnit(unit),
          ),
        ],
      ],
    );
  }
}

class _UnitTile extends StatelessWidget {
  const _UnitTile({
    required this.unit,
    required this.completed,
    required this.isCurrent,
    required this.onTap,
  });

  final Unit unit;
  final bool completed;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      color: isCurrent ? AppColors.primaryMedium : AppColors.primarySoft,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCurrent ? AppColors.amber : AppColors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              unit.numberLabel,
              style: appText(
                14,
                weight: FontWeight.w700,
                color: isCurrent ? AppColors.white : AppColors.accent,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(unit.title, style: appText(16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  wordsLabel(unit.words.length),
                  style: appText(
                    12,
                    color: isCurrent ? const Color(0xFFF9F9F9) : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            completed ? '✓' : '›',
            style: appText(21, weight: FontWeight.w700, color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}
