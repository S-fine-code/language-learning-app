import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'courses_screen.dart';
import 'glass.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'progress_screen.dart';
import 'study_screen.dart';

/// Five tabs with a floating Liquid Glass bottom bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const _tabs = [
    (Icons.home_outlined, 'Главная'),
    (Icons.view_list_outlined, 'Курсы'),
    (Icons.auto_awesome, 'Учить'),
    (Icons.schedule, 'Прогресс'),
    (Icons.radio_button_checked, 'Профиль'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          Center(
            // Keeps the phone layout readable when opened in a wide browser.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              // Screens scroll under the floating glass bar, as in iOS apps;
              // their lists end with kTabBarClearance so nothing stays hidden.
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SafeArea(
                      bottom: false,
                      child: IndexedStack(
                        index: state.tab,
                        children: const [
                          HomeScreen(),
                          CoursesScreen(),
                          StudyScreen(),
                          ProgressScreen(),
                          ProfileScreen(),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: safeBottom > 0 ? safeBottom - 8 : 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (state.backend case final backend?)
                          ValueListenableBuilder(
                            valueListenable: backend.hasUnsentChanges,
                            builder: (context, unsent, _) => unsent
                                ? Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: GlassSurface(
                                      opacity: 0.8,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        'Нет связи с сервером: ответы сохранены на телефоне и отправятся позже',
                                        textAlign: TextAlign.center,
                                        style: appText(
                                          11,
                                          color: AppColors.warmText,
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        _BottomNav(current: state.tab, onSelect: state.openTab),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final count = AppShell._tabs.length;
    return GlassSurface(
      borderRadius: BorderRadius.circular(32),
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / count;
          return Stack(
            children: [
              // The selected tab sits under a glass lens that glides between
              // tabs and stretches while moving, like a drop of liquid.
              TweenAnimationBuilder<double>(
                tween: Tween(end: current.toDouble()),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutBack,
                builder: (context, position, _) {
                  final stretch =
                      (current - position).abs().clamp(0.0, 1.0) * 0.45;
                  final width = tabWidth * (1 + stretch);
                  return Positioned(
                    left: tabWidth * position - (width - tabWidth) / 2,
                    top: 0,
                    bottom: 0,
                    width: width,
                    child: const _Lens(),
                  );
                },
              ),
              Row(
                children: [
                  // Tabs share the width so the bar fits narrow phones (320–360 dp).
                  for (final (i, (icon, label)) in AppShell._tabs.indexed)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i != current) HapticFeedback.selectionClick();
                          onSelect(i);
                        },
                        child: SizedBox(
                          height: 56,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                scale: i == current ? 1.12 : 1,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  icon,
                                  size: 23,
                                  color: i == current
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.fade,
                                softWrap: false,
                                style: appText(
                                  10,
                                  weight: i == current
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: i == current
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Raised glass droplet under the selected tab.
class _Lens extends StatelessWidget {
  const _Lens();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF2FFFFFF), Color(0xB3EEF0FF)],
        ),
        border: Border.all(color: AppColors.white, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E3E45EB),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
    );
  }
}
