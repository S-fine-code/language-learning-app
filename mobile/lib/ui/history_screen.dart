import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

String _two(int n) => n.toString().padLeft(2, '0');

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = AppScope.of(context).history;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
              children: [
                ScreenHeader(
                  title: 'История занятий',
                  onBack: () => Navigator.of(context).pop(),
                ),
                if (history.isEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Здесь появятся твои занятия',
                    style: appText(14, color: AppColors.textSecondary),
                  ),
                ],
                for (final r in history) ...[
                  const SizedBox(height: 12),
                  SoftCard(
                    radius: 18,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                style: appText(11, weight: FontWeight.w700, color: AppColors.accent),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_two(r.date.day)}.${_two(r.date.month)} в ${_two(r.date.hour)}:${_two(r.date.minute)}',
                                style: appText(13, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${r.known} / ${r.total}',
                          style: appText(17, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
