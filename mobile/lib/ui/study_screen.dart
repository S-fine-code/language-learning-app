import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'widgets.dart';

final _tts = FlutterTts();

Future<void> _speak(String text) async {
  await _tts.setLanguage('en-US');
  await _tts.speak(text);
}

class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final session = s.session;
    // During a session the setup steps aside and the card gets the screen.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      // The old view clears out first and the new one starts only after,
      // so the two never show through each other.
      reverseDuration: const Duration(milliseconds: 140),
      switchInCurve: const Interval(0.4, 1, curve: Curves.easeOutCubic),
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => _SwitcherFade(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: session == null
          ? KeyedSubtree(key: const ValueKey('setup'), child: _setup(context, s))
          : _SessionView(key: ObjectKey(session), session: session),
    );
  }

  Widget _setup(BuildContext context, AppState s) {
    final label = appText(11, weight: FontWeight.w500, color: AppColors.textSecondary);

    void start() {
      if (s.startUnitSession()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('В этом юните нет слов с таким фильтром. Выбери «Все слова».'),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, kTabBarClearance),
      children: [
        ScreenHeader(
          title: 'Новое занятие',
          subtitle: 'Настрой занятие под себя',
          onBack: () => s.openTab(0),
        ),
        const SizedBox(height: 10),
        SoftCard(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('КУРС И ТЕМА', style: label),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _Field(title: 'Курс', value: s.course.level),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Field(
                      title: 'Юнит',
                      value: 'Unit ${s.selectedUnit.number} · ${s.selectedUnit.title}',
                      onTap: () => _pickUnit(context, s),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text('КАКИЕ СЛОВА УЧИТЬ?', style: label),
              const SizedBox(height: 9),
              Row(
                children: [
                  for (final (f, text) in [
                    (WordFilter.newWords, '✦ Новые'),
                    (WordFilter.all, 'Все слова'),
                    (WordFilter.difficult, 'Сложные'),
                  ]) ...[
                    if (f != WordFilter.newWords) const SizedBox(width: 5),
                    Expanded(
                      child: _FilterChip(
                        text: text,
                        selected: s.filter == f,
                        onTap: () => s.setFilter(f),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 9),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Слов за занятие', style: appText(13, weight: FontWeight.w500)),
                  _Stepper(
                    value: s.wordsPerSession,
                    onMinus: () => s.changeWordsPerSession(-5),
                    onPlus: () => s.changeWordsPerSession(5),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Начать занятие', onTap: start),
      ],
    );
  }

  void _pickUnit(BuildContext context, AppState s) {
    showGlassSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            for (final (i, unit) in s.course.units.indexed)
              ListTile(
                title: Text(
                  'Unit ${unit.number} · ${unit.title}',
                  style: appText(15, weight: FontWeight.w500),
                ),
                subtitle: Text(
                  'Выучено ${s.learnedInUnit(unit)} из ${unit.words.length}',
                  style: appText(12, color: AppColors.textSecondary),
                ),
                trailing: i == s.selectedUnitIndex
                    ? const Icon(Icons.check, color: AppColors.accent)
                    : null,
                onTap: () {
                  s.selectUnit(i);
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.title, required this.value, this.onTap});

  final String title;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.white,
      radius: 12,
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: appText(11, weight: FontWeight.w500, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: appText(13, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.text, required this.selected, required this.onTap});

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassButton(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      tint: AppColors.white,
      opacity: 0.7,
      gradient: selected ? AppGradients.button.withOpacity(0.9) : null,
      blur: false,
      child: SizedBox(
        height: 36,
        child: Center(
          child: Text(
            text,
            style: appText(
              12,
              weight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onMinus, required this.onPlus});

  final int value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final style = appText(16, weight: FontWeight.w700, color: AppColors.accent);
    return GlassSurface(
      borderRadius: BorderRadius.circular(12),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tint: AppColors.white,
      opacity: 0.7,
      blur: false,
      child: SizedBox(
        width: 96,
        height: 36,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: onMinus,
              child: Text('−', style: style),
            ),
            Text('$value', style: style),
            GestureDetector(
              onTap: onPlus,
              child: Text('+', style: style),
            ),
          ],
        ),
      ),
    );
  }
}

/// Focused study mode: glass close button, animated progress and one card
/// at a time. After the cards comes a check of the words marked as known.
class _SessionView extends StatelessWidget {
  const _SessionView({super.key, required this.session});

  final StudySession session;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final total = session.words.length;
    final Key currentKey = session.needsQuiz
        ? const ValueKey('quiz')
        : ValueKey<int>(session.isFinished ? -1 : session.index);

    final Widget body;
    if (!session.isFinished) {
      body = _FlipCard(
        key: currentKey,
        word: session.current,
        onAnswer: (known) => s.answer(known: known),
      );
    } else if (session.needsQuiz) {
      body = _QuizView(
        key: currentKey,
        words: session.knownWords,
        pool: [for (final unit in s.course.units) ...unit.words],
        onMistake: s.quizMistake,
        onDone: s.finishQuiz,
      );
    } else {
      body = _ResultCard(key: currentKey, session: session, onDone: s.closeSession);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, kTabBarClearance),
      children: [
        Row(
          children: [
            GlassButton(
              semanticLabel: 'Закончить занятие',
              onTap: s.closeSession,
              child: const SizedBox.square(
                dimension: 42,
                child: Icon(Icons.close_rounded, size: 22, color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appText(11, weight: FontWeight.w700, color: AppColors.accent),
                  ),
                  const SizedBox(height: 8),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: total == 0 ? 0 : session.index / total),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => ProgressBar(
                      value: value,
                      height: 8,
                      track: AppColors.primarySoft,
                      fill: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Text(
              '${min(session.index + 1, total)} / $total',
              style: appText(13, weight: FontWeight.w700, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 24),
        // Answered cards have already flown off, so the outgoing child only
        // fades; the next card rises into place.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          transitionBuilder: (child, animation) => _SwitcherFade(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween(begin: 0.88, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: body,
        ),
      ],
    );
  }
}

/// Anki-style card: the front shows only the word; a tap turns it over in 3D
/// to reveal the translation and an example. Swipe right — "Знаю",
/// swipe left — "Не знаю"; the buttons under the card do the same.
class _FlipCard extends StatefulWidget {
  const _FlipCard({super.key, required this.word, required this.onAnswer});

  final Word word;
  final ValueChanged<bool> onAnswer;

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard> with TickerProviderStateMixin {
  late final _flipController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  // A slight overshoot makes the card settle like a real one.
  late final _flip = CurvedAnimation(
    parent: _flipController,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInBack,
  );

  /// Horizontal offset of the card in pixels while dragged or flying off.
  late final _drag = AnimationController.unbounded(vsync: this);

  bool _revealed = false;
  bool _leaving = false;
  bool _pastThreshold = false;
  bool _reduceMotion = false;

  double get _width => MediaQuery.sizeOf(context).width;

  /// How far the card must travel to count as an answer.
  double get _threshold => _width * 0.28;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _flipController.duration = _reduceMotion ? Duration.zero : const Duration(milliseconds: 700);
  }

  @override
  void dispose() {
    _flip.dispose();
    _flipController.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_leaving) return;
    HapticFeedback.lightImpact();
    setState(() => _revealed = !_revealed);
    _revealed ? _flipController.forward() : _flipController.reverse();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_leaving) return;
    _drag.value += details.delta.dx;
    final past = _drag.value.abs() > _threshold;
    if (past != _pastThreshold) {
      _pastThreshold = past;
      if (past) HapticFeedback.selectionClick();
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (_leaving) return;
    final dx = _drag.value;
    final velocity = details.velocity.pixelsPerSecond.dx;
    // A quick flick counts even if the card hasn't travelled far.
    final flicked = velocity.abs() > 900 && velocity.sign == dx.sign;
    if (dx.abs() > _threshold || flicked) {
      _flyOff(known: dx > 0);
    } else {
      _drag.animateTo(
        0,
        duration: Duration(milliseconds: _reduceMotion ? 0 : 450),
        curve: Curves.easeOutBack,
      );
    }
  }

  /// The card leaves to the right (known) or left (not known), then the
  /// answer is recorded and the next card comes in.
  Future<void> _flyOff({required bool known}) async {
    if (_leaving) return;
    _leaving = true;
    known ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    await _drag.animateTo(
      (known ? 1 : -1) * _width * 1.3,
      duration: Duration(milliseconds: _reduceMotion ? 0 : 320),
      curve: Curves.easeInCubic,
    );
    if (mounted) widget.onAnswer(known);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          button: true,
          hint: _revealed ? 'Показать слово' : 'Показать перевод',
          child: GestureDetector(
            onTap: _toggle,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            child: AnimatedBuilder(
              animation: Listenable.merge([_flip, _drag]),
              builder: (context, _) {
                final t = _flip.value;
                final dx = _drag.value;
                // -1…1: how close the drag is to counting as an answer.
                final swipe = (dx / _threshold).clamp(-1.0, 1.0);
                // 0 → 1 → 0 over the turn: the card lifts toward the viewer.
                final flipLift = sin(t.clamp(0.0, 1.0) * pi);
                final lift = max(flipLift, swipe.abs() * 0.7);
                final showBack = t >= 0.5;

                final card = Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012) // perspective
                    ..rotateY(t * pi),
                  child: Transform.scale(
                    scale: 1 + 0.05 * flipLift,
                    child: IndexedStack(
                      index: showBack ? 1 : 0,
                      children: [
                        _FrontFace(word: widget.word, lift: lift),
                        // Pre-rotated so the back reads correctly once turned.
                        Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.rotationY(pi),
                          child: _BackFace(word: widget.word, lift: lift),
                        ),
                      ],
                    ),
                  ),
                );

                // The card follows the finger and tilts like one held at
                // the bottom; a stamp shows which answer a release gives.
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: Transform.rotate(
                    angle: dx / _width * 0.35,
                    alignment: Alignment.bottomCenter,
                    child: Stack(
                      children: [
                        card,
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  width: 3,
                                  color: (swipe >= 0 ? AppColors.accent : _wrongColor).withValues(
                                    alpha: swipe.abs() * 0.9,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 22,
                          left: 22,
                          child: _Stamp(
                            text: 'ЗНАЮ',
                            color: AppColors.accent,
                            angle: -0.2,
                            visibility: max(swipe, 0),
                          ),
                        ),
                        Positioned(
                          top: 22,
                          right: 22,
                          child: _Stamp(
                            text: 'НЕ ЗНАЮ',
                            color: _wrongColor,
                            angle: 0.2,
                            visibility: max(-swipe, 0),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => _SwitcherFade(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          child: _revealed
              ? Row(
                  key: const ValueKey('answers'),
                  children: [
                    Expanded(
                      child: GlassButton(
                        onTap: () => _flyOff(known: false),
                        borderRadius: BorderRadius.circular(22),
                        tint: AppColors.warmSoft,
                        opacity: 0.75,
                        child: SizedBox(
                          height: 58,
                          child: Center(
                            child: Text(
                              '← Не знаю',
                              semanticsLabel: 'Не знаю',
                              style: appText(
                                16,
                                weight: FontWeight.w700,
                                color: AppColors.warmText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: GlassButton(
                        onTap: () => _flyOff(known: true),
                        borderRadius: BorderRadius.circular(22),
                        gradient: AppGradients.button.withOpacity(0.9),
                        child: SizedBox(
                          height: 58,
                          child: Center(
                            child: Text(
                              'Знаю →',
                              semanticsLabel: 'Знаю',
                              style: appText(16, weight: FontWeight.w700, color: AppColors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : SizedBox(
                  key: const ValueKey('hint'),
                  height: 58,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.touch_app_outlined,
                            size: 17,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Нажми на карточку, чтобы увидеть перевод',
                            style: appText(13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '← не знаю   ·   свайп   ·   знаю →',
                        style: appText(12, weight: FontWeight.w500, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

const _wrongColor = Color(0xFFD9534F);

/// "ЗНАЮ" / "НЕ ЗНАЮ" label that fades in while the card is dragged.
class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.text,
    required this.color,
    required this.angle,
    required this.visibility,
  });

  final String text;
  final Color color;
  final double angle;
  final double visibility;

  @override
  Widget build(BuildContext context) {
    if (visibility <= 0) return const SizedBox.shrink();
    return Opacity(
      opacity: visibility,
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: 0.8 + 0.2 * visibility,
          child: GlassSurface(
            borderRadius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            tint: color,
            opacity: 0.85,
            blur: false,
            child: Text(
              text,
              style: appText(18, weight: FontWeight.w700, color: AppColors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrontFace extends StatelessWidget {
  const _FrontFace({required this.word, required this.lift});

  final Word word;
  final double lift;

  @override
  Widget build(BuildContext context) {
    return _Face(
      lift: lift,
      tint: AppColors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            word.term,
            textAlign: TextAlign.center,
            style: appText(46, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            word.transcription,
            textAlign: TextAlign.center,
            style: appText(17, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 26),
          _SpeakButton(
            text: word.term,
            label: 'Прослушать произношение',
            tint: const Color(0xFFE4E7FF),
            opacity: 0.75,
            color: AppColors.primary,
            size: 56,
          ),
        ],
      ),
    );
  }
}

class _BackFace extends StatelessWidget {
  const _BackFace({required this.word, required this.lift});

  final Word word;
  final double lift;

  @override
  Widget build(BuildContext context) {
    return _Face(
      lift: lift,
      gradient: AppGradients.card.withOpacity(0.9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${word.term}  ·  ${word.transcription}',
            textAlign: TextAlign.center,
            style: appText(15, weight: FontWeight.w500, color: AppColors.onPrimaryMuted),
          ),
          const SizedBox(height: 12),
          Text(
            word.translation,
            textAlign: TextAlign.center,
            style: appText(34, weight: FontWeight.w700, color: AppColors.white),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              word.partOfSpeech,
              style: appText(12, weight: FontWeight.w500, color: AppColors.white),
            ),
          ),
          const SizedBox(height: 22),
          Container(height: 1, color: AppColors.white.withValues(alpha: 0.2)),
          const SizedBox(height: 20),
          Text.rich(
            _highlight(word.example, word.term),
            textAlign: TextAlign.center,
            style: appText(18, weight: FontWeight.w500, color: AppColors.white),
          ),
          const SizedBox(height: 8),
          Text(
            word.exampleTranslation,
            textAlign: TextAlign.center,
            style: appText(14, color: AppColors.onPrimaryMuted),
          ),
          const SizedBox(height: 18),
          _SpeakButton(
            text: word.example,
            label: 'Прослушать пример',
            tint: AppColors.white,
            opacity: 0.2,
            color: AppColors.white,
            size: 44,
          ),
        ],
      ),
    );
  }

  /// The example with the studied word picked out in yellow.
  static TextSpan _highlight(String example, String term) {
    final at = example.toLowerCase().indexOf(term.toLowerCase());
    if (term.isEmpty || at < 0) return TextSpan(text: example);
    return TextSpan(
      children: [
        TextSpan(text: example.substring(0, at)),
        TextSpan(
          text: example.substring(at, at + term.length),
          style: const TextStyle(color: AppColors.statHighlight, fontWeight: FontWeight.w700),
        ),
        TextSpan(text: example.substring(at + term.length)),
      ],
    );
  }
}

/// Glass shape shared by both sides of the card; the shadow deepens while
/// the card is lifted by a flip or a drag.
class _Face extends StatelessWidget {
  const _Face({required this.child, required this.lift, this.tint, this.gradient});

  final Widget child;
  final double lift;
  final Color? tint;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(32),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      tint: tint ?? AppColors.white,
      opacity: 0.72,
      gradient: gradient,
      blur: false,
      lift: 0.35 + 0.65 * lift,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 304),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  const _SpeakButton({
    required this.text,
    required this.label,
    required this.tint,
    required this.opacity,
    required this.color,
    required this.size,
  });

  final String text;
  final String label;
  final Color tint;
  final double opacity;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Own gesture, so tapping the speaker doesn't flip the card.
    return GlassButton(
      semanticLabel: label,
      onTap: () => _speak(text),
      tint: tint,
      opacity: opacity,
      blur: false,
      child: SizedBox.square(
        dimension: size,
        child: Icon(Icons.volume_up_rounded, size: size * 0.46, color: color),
      ),
    );
  }
}

class _QuizQuestion {
  const _QuizQuestion(this.word, this.options);

  final Word word;
  final List<String> options;
}

/// Final check: every word marked as known is asked once with four
/// translations to choose from. A miss sends the word back to review.
class _QuizView extends StatefulWidget {
  const _QuizView({
    super.key,
    required this.words,
    required this.pool,
    required this.onMistake,
    required this.onDone,
  });

  final List<Word> words;

  /// Course words that supply the wrong options.
  final List<Word> pool;
  final ValueChanged<Word> onMistake;
  final ValueChanged<int> onDone;

  @override
  State<_QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<_QuizView> {
  late final List<_QuizQuestion> _questions = _makeQuestions();
  int _index = 0;
  int _score = 0;
  String? _picked;

  List<_QuizQuestion> _makeQuestions() {
    final random = Random();
    final translations = {for (final w in widget.pool) w.translation}.toList();
    return [
      for (final word in [...widget.words]..shuffle(random))
        _QuizQuestion(
          word,
          [
            word.translation,
            ...(translations.where((t) => t != word.translation).toList()..shuffle(random)).take(3),
          ]..shuffle(random),
        ),
    ];
  }

  Future<void> _pick(String option) async {
    if (_picked != null) return;
    final question = _questions[_index];
    final correct = option == question.word.translation;
    setState(() {
      _picked = option;
      if (correct) _score++;
    });
    if (correct) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
      widget.onMistake(question.word);
    }
    // Leave time to see the right answer before moving on.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _picked = null;
      });
    } else {
      widget.onDone(_score);
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[_index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.fact_check_outlined, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Проверка знаний', style: appText(17, weight: FontWeight.w700)),
            ),
            Text(
              '${_index + 1} / ${_questions.length}',
              style: appText(13, weight: FontWeight.w700, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Слова, которые ты отметил «Знаю». Выбери перевод.',
          style: appText(13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => _SwitcherFade(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.15, 0), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          child: Column(
            key: ValueKey(_index),
            children: [
              GlassSurface(
                borderRadius: BorderRadius.circular(32),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                opacity: 0.72,
                blur: false,
                lift: 0.4,
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      Text(
                        question.word.term,
                        textAlign: TextAlign.center,
                        style: appText(40, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        question.word.transcription,
                        style: appText(16, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (final option in question.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _QuizOption(
                    text: option,
                    state: _picked == null
                        ? _OptionState.idle
                        : option == question.word.translation
                        ? _OptionState.correct
                        : option == _picked
                        ? _OptionState.wrong
                        : _OptionState.dimmed,
                    onTap: () => _pick(option),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _OptionState { idle, correct, wrong, dimmed }

class _QuizOption extends StatelessWidget {
  const _QuizOption({required this.text, required this.state, required this.onTap});

  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (tint, opacity, textColor, icon) = switch (state) {
      _OptionState.correct => (AppColors.accent, 0.85, AppColors.white, Icons.check_rounded),
      _OptionState.wrong => (_wrongColor, 0.85, AppColors.white, Icons.close_rounded),
      _ => (AppColors.white, 0.65, AppColors.textPrimary, null),
    };
    return AnimatedOpacity(
      opacity: state == _OptionState.dimmed ? 0.45 : 1,
      duration: const Duration(milliseconds: 250),
      child: GlassButton(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        tint: tint,
        opacity: opacity,
        blur: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: appText(16, weight: FontWeight.w600, color: textColor),
                  ),
                ),
                if (icon != null) Icon(icon, color: AppColors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({super.key, required this.session, required this.onDone});

  final StudySession session;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final total = session.words.length;
    final unknown = total - session.known;
    final quizScore = session.quizScore;
    final checked = session.knownWords.length;
    // Words missed in the check are back in review as well.
    final toReview = unknown + (quizScore == null ? 0 : checked - quizScore);
    return SoftCard(
      color: AppColors.white,
      radius: 32,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Занятие завершено 🎉', style: appText(22, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Знаю: ${session.known} из $total', style: appText(16, weight: FontWeight.w500)),
          if (toReview > 0) ...[
            const SizedBox(height: 4),
            Text(
              'На повторение: ${wordsLabel(toReview)}',
              style: appText(13, color: AppColors.textSecondary),
            ),
          ],
          if (quizScore != null) ...[
            const SizedBox(height: 16),
            GlassSurface(
              borderRadius: BorderRadius.circular(18),
              padding: const EdgeInsets.all(14),
              gradient: AppGradients.card.withOpacity(0.88),
              blur: false,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Проверка: $quizScore из $checked',
                      style: appText(16, weight: FontWeight.w700, color: AppColors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      quizScore == checked
                          ? 'Все слова подтверждены ✓'
                          : 'Ошибки вернулись на повторение: ${wordsLabel(checked - quizScore)}',
                      style: appText(13, color: AppColors.onPrimaryMuted),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(label: 'Готово', height: 50, radius: 18, onTap: onDone),
        ],
      ),
    );
  }
}

/// Fade used by the switchers on this screen. The outgoing child stops
/// taking touches, so a tap during a transition can't land on a screen or
/// card that is already leaving.
class _SwitcherFade extends StatelessWidget {
  const _SwitcherFade({required this.opacity, required this.child});

  final Animation<double> opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: opacity,
      builder: (context, faded) => IgnorePointer(
        ignoring: opacity.status == AnimationStatus.reverse,
        child: faded,
      ),
      child: FadeTransition(opacity: opacity, child: child),
    );
  }
}
