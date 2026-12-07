import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../ui/glass.dart';
import '../ui/widgets.dart';
import 'rooms_api.dart';
import 'rooms_screen.dart';

/// Inside a voice room: who is here, who is speaking, the microphone and the
/// exit. Audio goes through LiveKit. Pops with a message to show when the
/// room ends or a center admin removes the student.
class VoiceRoomScreen extends StatefulWidget {
  const VoiceRoomScreen({super.key, required this.ticket, required this.title, required this.api});

  final RoomTicket ticket;
  final String title;
  final RoomsApi api;

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  final _room = Room();
  late final EventsListener<RoomEvent> _events = _room.createListener();
  bool _connecting = true;
  String? _error;
  bool _micOn = false;
  bool _micBusy = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _events.listen((event) {
      if (event is RoomDisconnectedEvent) {
        _onDisconnected(event.reason);
      } else if (mounted) {
        setState(() {});
      }
    });
    _connect();
  }

  @override
  void dispose() {
    _leaving = true;
    _events.dispose();
    _room.disconnect().whenComplete(_room.dispose);
    super.dispose();
  }

  Future<void> _connect() async {
    try {
      await _room.connect(widget.ticket.url, widget.ticket.token);
    } catch (_) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = 'Не удалось подключиться к комнате. Проверьте интернет';
        });
      }
      return;
    }
    // Browsers play sound only after a tap; joining was one.
    if (kIsWeb) {
      try {
        await _room.startAudio();
      } catch (_) {}
    }
    if (mounted) setState(() => _connecting = false);
    await _setMic(true);
  }

  Future<void> _setMic(bool on) async {
    final me = _room.localParticipant;
    if (me == null || _micBusy) return;
    setState(() => _micBusy = true);
    try {
      await me.setMicrophoneEnabled(on);
      _micOn = on;
    } catch (_) {
      _micOn = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Нет доступа к микрофону. Разрешите его в настройках телефона — пока вы только слушаете'),
          ),
        );
      }
    }
    if (mounted) setState(() => _micBusy = false);
  }

  void _onDisconnected(DisconnectReason? reason) {
    if (_leaving || !mounted) return;
    _leaving = true;
    Navigator.of(context).pop(switch (reason) {
      DisconnectReason.participantRemoved => 'Администратор центра удалил вас из комнаты',
      DisconnectReason.roomDeleted => 'Администратор центра закрыл комнату',
      DisconnectReason.duplicateIdentity => 'Вы вошли в эту комнату с другого устройства',
      _ => 'Связь с комнатой прервалась',
    });
  }

  void _leave() {
    _leaving = true;
    Navigator.of(context).pop();
  }

  Future<void> _report(Participant p) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReportDialog(name: _nameOf(p)),
    );
    if (reason == null || !mounted) return;
    try {
      await widget.api.report(roomId: widget.ticket.roomId, userId: p.identity, reason: reason);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Жалоба отправлена администратору центра')));
      }
    } on RoomsException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static String _nameOf(Participant p) => p.name.isNotEmpty ? p.name : 'Участник';

  @override
  Widget build(BuildContext context) {
    final me = _room.localParticipant;
    final people = <Participant>[?me, ..._room.remoteParticipants.values];
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScreenHeader(
                        title: widget.title,
                        subtitle: _connecting ? 'Подключаемся…' : '${people.length} / $maxRoomPeople в комнате',
                        onBack: _leave,
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: _error != null
                            ? Center(
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: appText(15, color: AppColors.textSecondary),
                                ),
                              )
                            : _connecting
                            ? const Center(child: CircularProgressIndicator())
                            : GridView.count(
                                crossAxisCount: 3,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.78,
                                children: [
                                  for (final p in people)
                                    _PersonTile(
                                      name: _nameOf(p),
                                      isMe: p == me,
                                      speaking: p.isSpeaking,
                                      muted: p == me ? !_micOn : p.isMuted,
                                      onTap: p == me ? null : () => _report(p),
                                    ),
                                ],
                              ),
                      ),
                      if (!_connecting && _error == null)
                        Text(
                          'Нажми на участника, чтобы пожаловаться на него',
                          textAlign: TextAlign.center,
                          style: appText(12, color: AppColors.textSecondary),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          GlassButton(
                            semanticLabel: _micOn ? 'Выключить микрофон' : 'Включить микрофон',
                            onTap: _connecting || _error != null || _micBusy ? null : () => _setMic(!_micOn),
                            tint: _micOn ? Colors.white : const Color(0xFFFFE4E4),
                            opacity: 0.8,
                            child: SizedBox.square(
                              dimension: 56,
                              child: Icon(
                                _micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                                size: 28,
                                color: _micOn ? AppColors.primary : const Color(0xFFC62828),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: PrimaryButton(label: 'Выйти из комнаты', height: 56, onTap: _leave),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.name,
    required this.isMe,
    required this.speaking,
    required this.muted,
    required this.onTap,
  });

  final String name;
  final bool isMe;
  final bool speaking;
  final bool muted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              // A green ring lights up while the person is talking.
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: speaking ? const Color(0xFF2ECC71) : Colors.transparent, width: 3),
                ),
                child: Avatar(name: name, size: 68),
              ),
              if (muted)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.mic_off_rounded, size: 16, color: Color(0xFFC62828)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isMe ? 'Вы' : name.split(' ').first,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: appText(13, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Asks what happened; returns the reason, or null if cancelled.
class _ReportDialog extends StatefulWidget {
  const _ReportDialog({required this.name});

  final String name;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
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
              Text('Пожаловаться: ${widget.name}', style: appText(20, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Жалобу увидит только администратор вашего центра',
                style: appText(13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _reason,
                autofocus: true,
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                style: appText(15, weight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Что случилось?',
                  hintStyle: appText(14, color: AppColors.textSecondary),
                  filled: true,
                  fillColor: AppColors.primarySoft,
                  border: border,
                  enabledBorder: border,
                  focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                ),
              ),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: _reason,
                builder: (context, _) => PrimaryButton(
                  label: 'Отправить',
                  onTap: _reason.text.trim().isEmpty ? null : () => Navigator.of(context).pop(_reason.text.trim()),
                ),
              ),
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
