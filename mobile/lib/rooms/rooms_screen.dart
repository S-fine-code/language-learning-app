import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_theme.dart';
import '../ui/glass.dart';
import '../ui/widgets.dart';
import 'rooms_api.dart';
import 'voice_room_screen.dart';

/// Speaking rooms of the student's center, as in Tandem: pick a level, join
/// a room and talk, or open a new one. The list updates live.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, required this.myLevel, this.api});

  /// The student's course level; the list starts filtered to it.
  final String myLevel;
  final RoomsApi? api;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  late final RoomsApi _api = widget.api ?? RoomsApi();
  late String? _level = roomLevels.contains(widget.myLevel) ? widget.myLevel : null;
  RealtimeChannel? _channel;
  Timer? _debounce;
  List<VoiceRoom>? _rooms;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
    // Joins and leaves come in bursts; reload once they settle.
    _channel = _api.watch(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), _load);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_channel case final c?) _api.stopWatching(c);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rooms = await _api.fetchRooms();
      if (mounted) {
        setState(() {
          _rooms = rooms;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Не удалось загрузить комнаты. Проверьте интернет');
    }
  }

  void _show(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  /// Gets a ticket from the server and opens the room.
  Future<void> _enter(String title, Future<RoomTicket> Function() getTicket) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final ticket = await getTicket();
      if (!mounted) return;
      final message = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => VoiceRoomScreen(ticket: ticket, title: title, api: _api),
        ),
      );
      if (message != null) _show(message);
    } on RoomsException catch (e) {
      _show(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
      _load();
    }
  }

  Future<void> _create() async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _NewRoomDialog(level: _level ?? widget.myLevel),
    );
    if (result case (final title, final level)) {
      await _enter(title, () => _api.create(title: title, level: level));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _rooms?.where((r) => _level == null || r.level == _level).toList();
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
                          children: [
                            ScreenHeader(
                              title: 'Разговорные комнаты',
                              subtitle: 'Заходи и говори по-английски. До $maxRoomPeople человек в комнате',
                              onBack: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(height: 20),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  LevelChip(
                                    label: 'Все',
                                    selected: _level == null,
                                    onTap: () => setState(() => _level = null),
                                  ),
                                  for (final l in roomLevels)
                                    LevelChip(label: l, selected: _level == l, onTap: () => setState(() => _level = l)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_error case final error? when rooms == null)
                              _Note(error)
                            else if (rooms == null)
                              const Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(child: CircularProgressIndicator()),
                              )
                            else if (rooms.isEmpty)
                              const _Note('Пока нет открытых комнат. Создай первую — к тебе присоединятся!')
                            else
                              for (final r in rooms)
                                _RoomCard(
                                  room: r,
                                  onJoin: _busy || r.isFull ? null : () => _enter(r.title, () => _api.join(r.id)),
                                ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: PrimaryButton(
                        label: _busy ? 'Подключаемся…' : 'Создать комнату',
                        onTap: _busy ? null : _create,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: appText(14, color: AppColors.textSecondary),
    ),
  );
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room, required this.onJoin});

  final VoiceRoom room;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final names = room.members.map((m) => m.fullName.split(' ').first).join(', ');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SoftCard(
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  room.level.toUpperCase(),
                  style: appText(11, weight: FontWeight.w700, color: AppColors.accent),
                ),
                Text(
                  '${room.members.length} / $maxRoomPeople',
                  style: appText(12, weight: FontWeight.w700, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(room.title, style: appText(18, weight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final m in room.members.take(maxRoomPeople))
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Avatar(name: m.fullName, size: 30),
                  ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    room.members.isEmpty ? 'Пока никого' : names,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appText(13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: room.isFull ? 'Комната заполнена' : 'Войти →',
              height: 44,
              radius: 14,
              gradient: false,
              onTap: onJoin,
            ),
          ],
        ),
      ),
    );
  }
}

/// A level filter pill.
class LevelChip extends StatelessWidget {
  const LevelChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.primarySoft,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: appText(13, weight: FontWeight.w600, color: selected ? AppColors.white : AppColors.primary),
          ),
        ),
      ),
    );
  }
}

/// A round avatar with the person's initials.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  static const _colors = [
    Color(0xFF3E45EB),
    Color(0xFF176B55),
    Color(0xFF98541E),
    Color(0xFF6A3EEB),
    Color(0xFFB8336A),
    Color(0xFF1F7A99),
  ];

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: _colors[name.hashCode.abs() % _colors.length]),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: appText(size * 0.38, weight: FontWeight.w700, color: AppColors.white),
      ),
    );
  }
}

/// Topic and level of a new room. Returns (title, level).
class _NewRoomDialog extends StatefulWidget {
  const _NewRoomDialog({required this.level});

  final String level;

  @override
  State<_NewRoomDialog> createState() => _NewRoomDialogState();
}

class _NewRoomDialogState extends State<_NewRoomDialog> {
  final _title = TextEditingController();
  late String _level = roomLevels.contains(widget.level) ? widget.level : roomLevels.first;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Напиши тему, например «Travel» или «My weekend»');
      return;
    }
    Navigator.of(context).pop((title, _level));
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none);
    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Новая комната', style: appText(22, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextField(
                controller: _title,
                autofocus: true,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _submit(),
                style: appText(15, weight: FontWeight.w500),
                decoration: InputDecoration(
                  labelText: 'Тема разговора',
                  labelStyle: appText(14, color: AppColors.textSecondary),
                  errorText: _error,
                  filled: true,
                  fillColor: AppColors.primarySoft,
                  border: border,
                  enabledBorder: border,
                  focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Уровень',
                style: appText(13, weight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                children: [
                  for (final l in roomLevels)
                    LevelChip(label: l, selected: _level == l, onTap: () => setState(() => _level = l)),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Создать и войти', onTap: _submit),
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Отмена',
                    style: appText(14, weight: FontWeight.w500, color: AppColors.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
