import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'task_form.dart';

const areaColors = {Area.academico: MF.moss, Area.trabalho: MF.amber, Area.pessoal: MF.leaf};

class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key});
  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  late DateTime _monday = _startOfWeek(DateTime.now());
  late Future<List<Task>> _future = _load();

  static DateTime _startOfWeek(DateTime d) => DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
  Future<List<Task>> _load() => Repo.i.tasksBetween(_monday, _monday.add(const Duration(days: 6)));
  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final f = DateFormat("d 'de' MMMM", 'pt_BR');
    return FutureBuilder<List<Task>>(
      future: _future,
      builder: (context, snap) {
        final tasks = snap.data ?? [];
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Semana anterior',
                    onPressed: () {
                      _monday = _monday.subtract(const Duration(days: 7));
                      _reload();
                    },
                    icon: const Icon(FA.chevronLeft),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        const Text('Sua semana', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                        Text(
                          '${f.format(_monday)} – ${f.format(_monday.add(const Duration(days: 6)))}',
                          style: const TextStyle(color: MF.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próxima semana',
                    onPressed: () {
                      _monday = _monday.add(const Duration(days: 7));
                      _reload();
                    },
                    icon: const Icon(FA.chevronRight),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                children: [
                  for (final a in Area.values)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: areaColors[a], borderRadius: BorderRadius.circular(3)),
                        ),
                        const SizedBox(width: 6),
                        Text(a.label, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (!snap.hasData) const Center(child: CircularProgressIndicator()),
              if (snap.hasData)
                for (var i = 0; i < 7; i++)
                  _DayRow(
                    day: _monday.add(Duration(days: i)),
                    tasks: tasks.where((t) => dateKey(t.dueDate) == dateKey(_monday.add(Duration(days: i)))).toList(),
                    onAdd: () async {
                      final day = _monday.add(Duration(days: i));
                      final dayTasks = tasks.where((t) => dateKey(t.dueDate) == dateKey(day)).toList();
                      if (dayTasks.isEmpty) {
                        final ok = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(builder: (_) => TaskForm(initialDate: day)),
                        );
                        if (ok == true) _reload();
                        return;
                      }
                      await showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: MF.sand,
                        showDragHandle: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                        builder: (_) => _DaySheet(day: day, tasks: dayTasks),
                      );
                      _reload();
                    },
                  ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: MF.beige, borderRadius: BorderRadius.circular(18)),
                child: const Text(
                  'Revisão de domingo: 10 minutos para escolher as 3 metas da semana e escrever um plano “quando–então” para cada uma.',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayRow extends StatelessWidget {
  final DateTime day;
  final List<Task> tasks;
  final VoidCallback onAdd;
  const _DayRow({required this.day, required this.tasks, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final blocks = tasks.fold<int>(0, (a, t) => a + t.blocks);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: tasks.isEmpty ? Colors.transparent : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: tasks.isEmpty ? const BorderSide(color: Color(0xFFD6CFBE), width: 1.5) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Column(
                    children: [
                      Text(
                        DateFormat.E('pt_BR').format(day).toUpperCase().replaceAll('.', ''),
                        style: const TextStyle(fontSize: 11, color: MF.muted),
                      ),
                      Text('${day.day}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: tasks.isEmpty
                      ? const Text(
                          'livre — toque para planejar',
                          style: TextStyle(color: Color(0xFF8A8676), fontSize: 13),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Row(
                                children: [
                                  for (final t in tasks)
                                    Expanded(
                                      flex: t.blocks,
                                      child: Container(
                                        height: 10,
                                        margin: const EdgeInsets.only(right: 3),
                                        color: areaColors[t.area],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tasks.map((t) => t.title).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                ),
                if (tasks.isNotEmpty)
                  Text(
                    '$blocks ${blocks > 1 ? 'blocos' : 'bloco'}',
                    style: const TextStyle(fontSize: 12, color: MF.muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lista de tarefas de um dia, aberta ao tocar no dia na semana.
class _DaySheet extends StatefulWidget {
  final DateTime day;
  final List<Task> tasks;
  const _DaySheet({required this.day, required this.tasks});
  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late List<Task> _tasks = widget.tasks;
  final Map<String, bool> _done = {};

  bool _isDone(Task t) => _done[t.id] ?? t.done;

  Future<void> _refresh() async {
    final t = await Repo.i.tasksBetween(widget.day, widget.day);
    if (mounted) {
      setState(() {
        _tasks = t;
        _done.clear();
      });
    }
  }

  Future<void> _toggle(Task t) async {
    final v = !_isDone(t);
    setState(() => _done[t.id!] = v);
    try {
      await Repo.i.setTaskDone(t.id!, v);
    } catch (_) {
      if (mounted) setState(() => _done.remove(t.id));
    }
  }

  Future<void> _open([Task? t]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TaskForm(task: t, initialDate: widget.day),
      ),
    );
    if (ok == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final title = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(widget.day);
    final blocks = _tasks.fold<int>(0, (a, t) => a + t.blocks);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title[0].toUpperCase() + title.substring(1),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              Text(
                '${_tasks.length} ${_tasks.length == 1 ? 'tarefa' : 'tarefas'} · $blocks ${blocks == 1 ? 'bloco' : 'blocos'} de 25 min',
                style: const TextStyle(color: MF.muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = _tasks[i];
                    final done = _isDone(t);
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _toggle(t),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
                          child: Row(
                            children: [
                              Semantics(
                                checked: done,
                                label: done ? 'Concluída' : 'Não concluída',
                                child: Icon(done ? FA.checkCircle : FA.circle, color: MF.moss, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: done ? MF.muted : MF.ink,
                                        decoration: done ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: areaColors[t.area],
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          [
                                            t.area.label,
                                            if (t.dueTime != null) t.dueTime!,
                                            '${t.blocks * 25} min',
                                          ].join(' · '),
                                          style: const TextStyle(fontSize: 12, color: MF.muted),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Editar tarefa',
                                onPressed: () => _open(t),
                                icon: const Icon(FA.edit, size: 18, color: MF.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: MF.moss, shape: const StadiumBorder()),
                  onPressed: () => _open(),
                  icon: const Icon(FA.plus, size: 14),
                  label: const Text('Nova tarefa neste dia'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
