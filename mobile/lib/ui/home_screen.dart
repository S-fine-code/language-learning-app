import 'package:material_ui/material_ui.dart';

import '../data/supabase_backend.dart';
import '../rooms/rooms_screen.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final course = s.course;
    final unit = s.currentUnit;
    final due = s.dueWords.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, kTabBarClearance),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Привет, ${s.student.firstName} 👋',
                style: appText(25, weight: FontWeight.w700),
              ),
            ),
            Text('●', style: appText(14, weight: FontWeight.w700, color: AppColors.accent)),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Твой английский становится сильнее',
          style: appText(14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        DailyGoalCard(done: s.wordsToday, goal: s.dailyGoal),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text('Продолжить обучение', style: appText(17, weight: FontWeight.w700)),
            ),
            GestureDetector(
              onTap: () => s.openTab(1),
              child: Text(
                'Все курсы →',
                style: appText(12, weight: FontWeight.w500, color: AppColors.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    course.level.toUpperCase(),
                    style: appText(11, weight: FontWeight.w700, color: AppColors.accent),
                  ),
                  Text(
                    'Книга · ${unitsLabel(course.units.length)}',
                    style: appText(11, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(course.title, style: appText(23, weight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text(
                'Unit ${unit.number}  ·  ${unit.title}',
                style: appText(14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              const Hairline(),
              const SizedBox(height: 12),
              Text(
                '${wordsLabel(unit.words.length)} в словаре',
                style: appText(13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Открыть →',
                height: 48,
                radius: 14,
                gradient: false,
                onTap: () => s.openUnit(unit),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SoftCard(
          radius: 18,
          onTap: due > 0 ? s.startReviewSession : null,
          child: Text(
            due > 0 ? 'Пора повторить · ${wordsLabel(due)} →' : 'Повторять пока нечего ✓',
            style: appText(15, weight: FontWeight.w700),
          ),
        ),
        // Voice rooms need the server, so the offline demo has none.
        if (s.backend is SupabaseBackend) ...[
          const SizedBox(height: 12),
          SoftCard(
            radius: 18,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => RoomsScreen(myLevel: course.level)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Разговорные комнаты →', style: appText(15, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'Поговори по-английски с другими студентами',
                  style: appText(13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
