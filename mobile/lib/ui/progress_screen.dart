import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

/// Not in the mockup yet: built from the same components.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, kTabBarClearance),
      children: [
        const ScreenHeader(
          title: 'Прогресс',
          subtitle: 'Как продвигается твой английский',
        ),
        const SizedBox(height: 20),
        DailyGoalCard(done: s.wordsToday, goal: s.dailyGoal),
        const SizedBox(height: 12),
        StatsCard(
          learnedWords: s.learnedCount,
          bestStreak: s.bestStreak,
          completedUnits: s.completedUnits,
          totalUnits: s.course.units.length,
        ),
        const SizedBox(height: 20),
        Text('По юнитам', style: appText(19, weight: FontWeight.w700)),
        for (final unit in s.course.units) ...[
          const SizedBox(height: 12),
          SoftCard(
            radius: 18,
            padding: const EdgeInsets.all(14),
            onTap: () => s.openUnit(unit),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Unit ${unit.number} · ${unit.title}',
                        style: appText(14, weight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${s.learnedInUnit(unit)} / ${unit.words.length}',
                      style: appText(12, weight: FontWeight.w500, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ProgressBar(
                  value: s.learnedInUnit(unit) / unit.words.length,
                  height: 6,
                  track: AppColors.white,
                  fill: AppColors.primary,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
