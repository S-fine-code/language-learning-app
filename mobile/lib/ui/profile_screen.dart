import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'history_screen.dart';
import 'widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final student = s.student;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, kTabBarClearance),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Профиль', style: appText(26, weight: FontWeight.w700)),
            GestureDetector(
              onTap: () => showComingSoon(context),
              child: SvgPicture.asset('assets/icons/cog_outline.svg', width: 24, height: 24),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 68,
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                student.firstName.characters.first,
                style: appText(28, weight: FontWeight.w700, color: AppColors.amber),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.fullName, style: appText(20, weight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Студент · ${s.course.level}',
                    style: appText(13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        StatsCard(
          learnedWords: s.learnedCount,
          bestStreak: s.bestStreak,
          completedUnits: s.completedUnits,
          totalUnits: s.course.units.length,
        ),
        const SizedBox(height: 20),
        Text('Настройки обучения', style: appText(19, weight: FontWeight.w700)),
        const SizedBox(height: 20),
        SoftCard(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _SettingRow(
                title: 'Язык подсказок',
                subtitle: 'Перевод и пояснения слов',
                value: 'Русский',
                onTap: () => showComingSoon(context),
              ),
              const SizedBox(height: 12),
              const Hairline(),
              const SizedBox(height: 12),
              _SettingRow(
                title: 'Дневная цель',
                subtitle: 'Сколько слов учить в день',
                value: wordsLabel(s.dailyGoal),
                onTap: () => _pickGoal(context, s),
              ),
              const SizedBox(height: 12),
              const Hairline(),
              const SizedBox(height: 12),
              _SettingRow(
                title: 'Язык интерфейса',
                subtitle: 'Язык меню и кнопок',
                value: 'Русский',
                onTap: () => showComingSoon(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SoftCard(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _LinkRow(
                title: 'История занятий',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
                ),
              ),
              _LinkRow(title: 'Мои курсы', onTap: () => s.openTab(1)),
              if (s.backend case final backend?)
                _LinkRow(title: 'Выйти', onTap: backend.signOut),
            ],
          ),
        ),
      ],
    );
  }

  void _pickGoal(BuildContext context, AppState s) {
    showGlassSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final goal in const [5, 10, 15, 20, 30])
              ListTile(
                title: Text('${wordsLabel(goal)} в день', style: appText(15, weight: FontWeight.w500)),
                trailing: goal == s.dailyGoal
                    ? const Icon(Icons.check, color: AppColors.accent)
                    : null,
                onTap: () {
                  s.setDailyGoal(goal);
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: appText(14, weight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(subtitle, style: appText(11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Text(
            '$value  ›',
            style: appText(13, weight: FontWeight.w700, color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: appText(15, weight: FontWeight.w500)),
            Text('›', style: appText(22, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
