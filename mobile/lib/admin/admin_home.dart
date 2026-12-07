import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../ui/widgets.dart';
import 'admin_repository.dart';
import 'admin_widgets.dart';
import 'import_parser.dart';

/// The center admin panel: courses with their words, and students.
/// Built for a computer browser; also usable on a tablet or phone.
class AdminHome extends StatefulWidget {
  const AdminHome({super.key, required this.repo});

  final AdminRepository repo;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Панель центра',
                                style: appText(13, weight: FontWeight.w700, color: AppColors.primary)),
                            FutureBuilder(
                              future: widget.repo.centerName(),
                              builder: (_, s) => Text(s.data ?? '',
                                  style: appText(24, weight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.repo.signOut,
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('Выйти'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Курсы и слова'), icon: Icon(Icons.menu_book_outlined)),
                      ButtonSegment(value: 1, label: Text('Студенты'), icon: Icon(Icons.people_outline)),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (s) => setState(() => _tab = s.first),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _tab == 0
                        ? _CoursesPage(repo: widget.repo)
                        : _StudentsPage(repo: widget.repo),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Courses ----------------

class _CoursesPage extends StatelessWidget {
  const _CoursesPage({required this.repo});

  final AdminRepository repo;

  @override
  Widget build(BuildContext context) {
    return Loader<List<CourseInfo>>(
      load: repo.courses,
      builder: (context, courses, reload) => ListView(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Каждый курс — один уровень и одна книга. Студенту назначают курс во вкладке «Студенты».',
                  style: appText(13, color: AppColors.textSecondary),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addCourse(context, reload),
                icon: const Icon(Icons.add),
                label: const Text('Добавить курс'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (courses.isEmpty)
            Text('Курсов пока нет. Добавьте первый.', style: appText(14)),
          for (final c in courses)
            Card(
              color: AppColors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primarySoft,
                  child: Text(c.level.characters.first,
                      style: appText(16, weight: FontWeight.w700, color: AppColors.primary)),
                ),
                title: Text(c.label, style: appText(16, weight: FontWeight.w700)),
                subtitle: Text('${unitsLabel(c.unitCount)} · ${wordsLabel(c.wordCount)}',
                    style: appText(13, color: AppColors.textSecondary)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Удалить курс',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirm(context, 'Удалить курс?',
                                '«${c.label}»: ${wordsLabel(c.wordCount)} и прогресс студентов по ним будут удалены.') &&
                            context.mounted &&
                            await runAction(context, () => repo.deleteCourse(c.id), done: 'Курс удалён')) {
                          reload();
                        }
                      },
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => _CoursePage(repo: repo, course: c),
                  ));
                  reload();
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addCourse(BuildContext context, VoidCallback reload) async {
    final v = await showFormDialog(context, title: 'Новый курс', submit: 'Добавить', fields: const [
      FieldSpec('level', 'Уровень', required: true, hint: 'Beginner, Elementary, Pre-Intermediate…'),
      FieldSpec('title', 'Книга', required: true, hint: 'Название учебника'),
    ]);
    if (v == null || !context.mounted) return;
    if (await runAction(context, () => repo.addCourse(level: v['level']!, title: v['title']!),
        done: 'Курс добавлен')) {
      reload();
    }
  }
}

class _CoursePage extends StatelessWidget {
  const _CoursePage({required this.repo, required this.course});

  final AdminRepository repo;
  final CourseInfo course;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F7FB),
        title: Text(course.label, style: appText(18, weight: FontWeight.w700)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Loader<List<UnitData>>(
            load: () => repo.units(course.id),
            builder: (context, units, reload) => ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _import(context, reload),
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Импорт из Excel / CSV'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _addUnit(context, units, reload),
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить юнит'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (units.isEmpty)
                  Text('В курсе пока нет юнитов. Импортируйте таблицу слов или добавьте юнит вручную.',
                      style: appText(14)),
                for (final u in units) _UnitCard(repo: repo, unit: u, reload: reload),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addUnit(BuildContext context, List<UnitData> units, VoidCallback reload) async {
    final next = units.isEmpty ? 1 : units.map((u) => u.number).reduce((a, b) => a > b ? a : b) + 1;
    final v = await showFormDialog(context, title: 'Новый юнит', submit: 'Добавить', fields: [
      FieldSpec('number', 'Номер', initial: '$next', required: true, number: true),
      const FieldSpec('title', 'Название', required: true, hint: 'Например, My family'),
    ]);
    if (v == null || !context.mounted) return;
    if (await runAction(
        context, () => repo.addUnit(course.id, number: int.parse(v['number']!), title: v['title']!))) {
      reload();
    }
  }

  Future<void> _import(BuildContext context, VoidCallback reload) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['xlsx', 'csv']);
    if (file == null || !context.mounted) return;
    final ParsedTable table;
    try {
      table = parseWordTable(file.name, await file.readAsBytes());
    } on FormatException catch (e) {
      if (context.mounted) await runAction(context, () => throw AdminException(e.message));
      return;
    }
    if (!context.mounted) return;
    final unitCount = table.rows.map((r) => r.unitNumber).toSet().length;
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Импорт: ${file.name}', style: appText(18, weight: FontWeight.w700)),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Найдено ${wordsLabel(table.rows.length)} в ${unitsLabel(unitCount)}.',
                    style: appText(14, weight: FontWeight.w500)),
                const SizedBox(height: 6),
                Text('Слова, которые уже есть в юните, будут пропущены.',
                    style: appText(13, color: AppColors.textSecondary)),
                if (table.problems.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('Не прочитаны (${table.problems.length}):',
                      style: appText(13, weight: FontWeight.w700, color: AppColors.warmText)),
                  for (final p in table.problems.take(10)) Text(p, style: appText(12)),
                  if (table.problems.length > 10) Text('…', style: appText(12)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          FilledButton(
            onPressed: table.rows.isEmpty ? null : () => Navigator.pop(c, true),
            child: const Text('Импортировать'),
          ),
        ],
      ),
    );
    if (go != true || !context.mounted) return;
    ImportResult? result;
    final ok = await runAction(context, () async {
      result = await repo.importWords(course.id, table.rows);
    });
    if (ok && context.mounted) {
      final r = result!;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Добавлено: ${wordsLabel(r.added)}'
            '${r.newUnits > 0 ? ', новых юнитов: ${r.newUnits}' : ''}'
            '${r.skipped > 0 ? ', пропущено повторов: ${r.skipped}' : ''}'),
      ));
      reload();
    }
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({required this.repo, required this.unit, required this.reload});

  final AdminRepository repo;
  final UnitData unit;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        title: Text('Unit ${unit.number} · ${unit.title}', style: appText(15, weight: FontWeight.w700)),
        subtitle: Text(wordsLabel(unit.words.length), style: appText(12, color: AppColors.textSecondary)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          for (final w in unit.words)
            ListTile(
              dense: true,
              title: Text.rich(TextSpan(children: [
                TextSpan(text: w.term, style: appText(14, weight: FontWeight.w700)),
                if (w.transcription.isNotEmpty)
                  TextSpan(text: '  ${w.transcription}', style: appText(13, color: AppColors.textSecondary)),
                TextSpan(text: '  —  ${w.translation}', style: appText(14)),
              ])),
              subtitle: w.example.isEmpty
                  ? null
                  : Text('${w.example}  ${w.exampleTranslation}',
                      style: appText(12, color: AppColors.textSecondary)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Изменить',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () => _editWord(context, w),
                  ),
                  IconButton(
                    tooltip: 'Удалить',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () async {
                      if (await runAction(context, () => repo.deleteWord(w.id!))) reload();
                    },
                  ),
                ],
              ),
            ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _editWord(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Слово'),
              ),
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: AppColors.warmText),
                onPressed: () async {
                  if (await confirm(context, 'Удалить юнит?',
                          'Unit ${unit.number} и все ${wordsLabel(unit.words.length)} в нём будут удалены.') &&
                      context.mounted &&
                      await runAction(context, () => repo.deleteUnit(unit.id))) {
                    reload();
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Удалить юнит'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editWord(BuildContext context, WordData? w) async {
    final v = await showFormDialog(
      context,
      title: w == null ? 'Новое слово · Unit ${unit.number}' : 'Слово «${w.term}»',
      fields: [
        FieldSpec('term', 'Слово (англ.)', initial: w?.term ?? '', required: true),
        FieldSpec('translation', 'Перевод', initial: w?.translation ?? '', required: true),
        FieldSpec('transcription', 'Транскрипция', initial: w?.transcription ?? '', hint: '/həˈləʊ/'),
        FieldSpec('part_of_speech', 'Часть речи', initial: w?.partOfSpeech ?? '', hint: 'существительное'),
        FieldSpec('example', 'Пример', initial: w?.example ?? ''),
        FieldSpec('example_translation', 'Перевод примера', initial: w?.exampleTranslation ?? ''),
      ],
    );
    if (v == null || !context.mounted) return;
    final word = WordData(
      id: w?.id,
      term: v['term']!,
      translation: v['translation']!,
      transcription: v['transcription']!,
      partOfSpeech: v['part_of_speech']!,
      example: v['example']!,
      exampleTranslation: v['example_translation']!,
    );
    if (await runAction(context, () => repo.saveWord(unit.id, word))) reload();
  }
}

// ---------------- Students ----------------

class _StudentsPage extends StatelessWidget {
  const _StudentsPage({required this.repo});

  final AdminRepository repo;

  @override
  Widget build(BuildContext context) {
    return Loader<(List<StudentInfo>, List<CourseInfo>, List<InviteCode>)>(
      load: () async => (await repo.students(), await repo.courses(), await repo.inviteCodes()),
      builder: (context, data, reload) {
        final (students, courses, codes) = data;
        final now = DateTime.now();
        String courseLabel(String? id) =>
            courses.where((c) => c.id == id).firstOrNull?.label ?? 'курс не назначен';
        return ListView(
          children: [
            Text(
              'Студентов: ${students.length}. Выдайте каждому студенту свой код: он вводит его в приложении, '
              'сам придумывает логин и пароль и сразу получает материалы своего уровня.',
              style: appText(13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () => _addCode(context, courses, reload),
                  icon: const Icon(Icons.confirmation_number_outlined),
                  label: const Text('Выдать код'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _addStudent(context, courses, reload),
                  icon: const Icon(Icons.person_add_alt),
                  label: const Text('Создать с паролем'),
                ),
              ],
            ),
            if (codes.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text('Коды ждут регистрации · ${codes.length}', style: appText(15, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final c in codes)
                Card(
                  color: AppColors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.fullName, style: appText(14, weight: FontWeight.w500)),
                              Text(courseLabel(c.courseId),
                                  style: appText(12, color: AppColors.textSecondary),
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 4),
                              SelectableText(InviteCode.format(c.code),
                                  style: appText(18, weight: FontWeight.w700, color: AppColors.primary)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Скопировать код',
                          icon: const Icon(Icons.copy_outlined, size: 20),
                          onPressed: () => _copyCode(context, c.code),
                        ),
                        IconButton(
                          tooltip: 'Удалить код',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () async {
                            if (await confirm(context, 'Удалить код?',
                                    'Код ${InviteCode.format(c.code)} перестанет работать.') &&
                                context.mounted &&
                                await runAction(context, () => repo.deleteInviteCode(c.code),
                                    done: 'Код удалён')) {
                              reload();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            LayoutBuilder(builder: (context, box) {
              Widget name(StudentInfo s) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.fullName, style: appText(14, weight: FontWeight.w500)),
                      Text('логин: ${s.login}', style: appText(12, color: AppColors.textSecondary)),
                    ],
                  );
              Widget course(StudentInfo s) => DropdownButton<String?>(
                    value: courses.any((c) => c.id == s.courseId) ? s.courseId : null,
                    isExpanded: box.maxWidth < 600,
                    underline: const SizedBox(),
                    hint: Text('не назначен', style: appText(13, color: AppColors.warmText)),
                    items: [
                      for (final c in courses)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(c.label, style: appText(13), overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (id) async {
                      if (await runAction(context, () => repo.setStudentCourse(s.id, id),
                          done: 'Курс назначен')) {
                        reload();
                      }
                    },
                  );
              Widget activity(StudentInfo s) => Text(
                    lastActivityLabel(s.lastSessionAt, now),
                    style: appText(
                      13,
                      color: s.lastSessionAt == null || now.difference(s.lastSessionAt!).inDays >= 7
                          ? AppColors.warmText
                          : AppColors.textPrimary,
                    ),
                  );
              Widget actions(StudentInfo s) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Новый пароль',
                        icon: const Icon(Icons.key_outlined, size: 20),
                        onPressed: () => _setPassword(context, s),
                      ),
                      IconButton(
                        tooltip: 'Удалить студента',
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () async {
                          if (await confirm(context, 'Удалить студента?',
                                  '${s.fullName} больше не сможет войти, его прогресс будет удалён.') &&
                              context.mounted &&
                              await runAction(context, () => repo.deleteStudent(s.id),
                                  done: 'Студент удалён')) {
                            reload();
                          }
                        },
                      ),
                    ],
                  );
              final cardShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

              // Phone: one card per student, so nothing hides off-screen.
              if (box.maxWidth < 600) {
                return Column(
                  children: [
                    for (final s in students)
                      Card(
                        color: AppColors.white,
                        elevation: 0,
                        shape: cardShape,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 4, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [Expanded(child: name(s)), actions(s)]),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text('Выучено: ${s.learnedWords}', style: appText(13)),
                                  Text('  ·  ', style: appText(13, color: AppColors.textSecondary)),
                                  Flexible(child: activity(s)),
                                ],
                              ),
                              Padding(padding: const EdgeInsets.only(right: 12), child: course(s)),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              }
              return Card(
                color: AppColors.white,
                elevation: 0,
                shape: cardShape,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Студент')),
                      DataColumn(label: Text('Курс')),
                      DataColumn(label: Text('Выучено слов'), numeric: true),
                      DataColumn(label: Text('Последнее занятие')),
                      DataColumn(label: Text('')),
                    ],
                    rows: [
                      for (final s in students)
                        DataRow(cells: [
                          DataCell(name(s)),
                          DataCell(course(s)),
                          DataCell(Text('${s.learnedWords}')),
                          DataCell(activity(s)),
                          DataCell(actions(s)),
                        ]),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            Text('Оранжевым выделены студенты, которые не занимались неделю и больше.',
                style: appText(12, color: AppColors.textSecondary)),
          ],
        );
      },
    );
  }

  Future<void> _addStudent(BuildContext context, List<CourseInfo> courses, VoidCallback reload) async {
    final result = await showDialog<(Map<String, String>, String?)>(
      context: context,
      builder: (_) => _NewStudentDialog(courses: courses),
    );
    if (result == null || !context.mounted) return;
    final (v, courseId) = result;
    if (await runAction(
      context,
      () => repo.createStudent(
        fullName: v['name']!,
        login: v['login']!.toLowerCase(),
        password: v['password']!,
        courseId: courseId,
      ),
      done: 'Студент добавлен. Передайте ему логин и пароль.',
    )) {
      reload();
    }
  }

  Future<void> _addCode(BuildContext context, List<CourseInfo> courses, VoidCallback reload) async {
    final result = await showDialog<(String, String?)>(
      context: context,
      builder: (_) => _NewCodeDialog(courses: courses),
    );
    if (result == null || !context.mounted) return;
    final (name, courseId) = result;
    String? code;
    if (!await runAction(context, () async {
      code = await repo.createInviteCode(fullName: name, courseId: courseId);
    })) {
      return;
    }
    reload();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Код для: $name', style: appText(18, weight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: SelectableText(InviteCode.format(code!),
                  style: appText(32, weight: FontWeight.w700, color: AppColors.primary)),
            ),
            const SizedBox(height: 16),
            Text(
              'Передайте код студенту. Он устанавливает приложение, на экране входа нажимает '
              '«У меня есть код от центра», вводит код и придумывает логин и пароль. '
              'Код срабатывает один раз.',
              style: appText(14),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => _copyCode(c, code!), child: const Text('Скопировать')),
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Готово')),
        ],
      ),
    );
  }

  static void _copyCode(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: InviteCode.format(code)));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Код скопирован')));
  }

  Future<void> _setPassword(BuildContext context, StudentInfo s) async {
    final v = await showFormDialog(context, title: 'Новый пароль · ${s.fullName}', fields: const [
      FieldSpec('password', 'Пароль', required: true, hint: 'Не короче 6 символов'),
    ]);
    if (v == null || !context.mounted) return;
    await runAction(context, () => repo.setStudentPassword(s.id, v['password']!), done: 'Пароль изменён');
  }
}

class _NewCodeDialog extends StatefulWidget {
  const _NewCodeDialog({required this.courses});

  final List<CourseInfo> courses;

  @override
  State<_NewCodeDialog> createState() => _NewCodeDialogState();
}

class _NewCodeDialogState extends State<_NewCodeDialog> {
  final _name = TextEditingController();
  late String? _courseId = widget.courses.firstOrNull?.id;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Укажите имя и фамилию');
      return;
    }
    Navigator.pop(context, (_name.text.trim(), _courseId));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Код для студента', style: appText(18, weight: FontWeight.w700)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(labelText: 'Имя и фамилия студента *'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: _courseId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Курс (уровень)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Назначить позже')),
                for (final c in widget.courses)
                  DropdownMenuItem(value: c.id, child: Text(c.label, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _courseId = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: appText(13, color: AppColors.warmText)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        FilledButton(onPressed: _submit, child: const Text('Получить код')),
      ],
    );
  }
}

class _NewStudentDialog extends StatefulWidget {
  const _NewStudentDialog({required this.courses});

  final List<CourseInfo> courses;

  @override
  State<_NewStudentDialog> createState() => _NewStudentDialogState();
}

class _NewStudentDialogState extends State<_NewStudentDialog> {
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  late String? _courseId = widget.courses.firstOrNull?.id;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final login = _login.text.trim().toLowerCase();
    final error = switch (null) {
      _ when _name.text.trim().isEmpty => 'Укажите имя и фамилию',
      _ when !RegExp(r'^[a-z0-9._-]{3,32}$').hasMatch(login) =>
        'Логин: от 3 символов, латинские буквы, цифры, точка, дефис или _',
      _ when _password.text.length < 6 => 'Пароль должен быть не короче 6 символов',
      _ => null,
    };
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, (
      {'name': _name.text.trim(), 'login': login, 'password': _password.text},
      _courseId,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Новый студент', style: appText(18, weight: FontWeight.w700)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Имя и фамилия *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _login,
              decoration: const InputDecoration(labelText: 'Логин *', hintText: 'например, madina.s'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _password,
              decoration: const InputDecoration(labelText: 'Пароль *', hintText: 'Не короче 6 символов'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: _courseId,
              decoration: const InputDecoration(labelText: 'Курс (уровень)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Назначить позже')),
                for (final c in widget.courses) DropdownMenuItem(value: c.id, child: Text(c.label)),
              ],
              onChanged: (v) => setState(() => _courseId = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: appText(13, color: AppColors.warmText)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        FilledButton(onPressed: _submit, child: const Text('Добавить')),
      ],
    );
  }
}
