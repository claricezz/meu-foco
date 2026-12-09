import 'package:material_ui/material_ui.dart';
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
              Row(children: [
                IconButton(
                  tooltip: 'Semana anterior',
                  onPressed: () {
                    _monday = _monday.subtract(const Duration(days: 7));
                    _reload();
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Column(children: [
                    const Text('Sua semana', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                    Text('${f.format(_monday)} – ${f.format(_monday.add(const Duration(days: 6)))}',
                        style: const TextStyle(color: MF.muted, fontSize: 13)),
                  ]),
                ),
                IconButton(
                  tooltip: 'Próxima semana',
                  onPressed: () {
                    _monday = _monday.add(const Duration(days: 7));
                    _reload();
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 14, children: [
                for (final a in Area.values)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: areaColors[a], borderRadius: BorderRadius.circular(3))),
                    const SizedBox(width: 6),
                    Text(a.label, style: const TextStyle(fontSize: 12)),
                  ]),
              ]),
              const SizedBox(height: 14),
              if (!snap.hasData) const Center(child: CircularProgressIndicator()),
              if (snap.hasData)
                for (var i = 0; i < 7; i++) _DayRow(
                  day: _monday.add(Duration(days: i)),
                  tasks: tasks.where((t) => dateKey(t.dueDate) == dateKey(_monday.add(Duration(days: i)))).toList(),
                  onAdd: () async {
                    final ok = await Navigator.push<bool>(context,
                        MaterialPageRoute(builder: (_) => TaskForm(initialDate: _monday.add(Duration(days: i)))));
                    if (ok == true) _reload();
                  },
                ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: MF.beige, borderRadius: BorderRadius.circular(18)),
                child: const Text(
                    'Revisão de domingo: 10 minutos para escolher as 3 metas da semana e escrever um plano “quando–então” para cada uma.'),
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
            child: Row(children: [
              SizedBox(
                width: 44,
                child: Column(children: [
                  Text(DateFormat.E('pt_BR').format(day).toUpperCase().replaceAll('.', ''),
                      style: const TextStyle(fontSize: 11, color: MF.muted)),
                  Text('${day.day}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: tasks.isEmpty
                    ? const Text('livre — toque para planejar', style: TextStyle(color: Color(0xFF8A8676), fontSize: 13))
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Row(children: [
                            for (final t in tasks)
                              Expanded(flex: t.blocks, child: Container(height: 10, margin: const EdgeInsets.only(right: 3), color: areaColors[t.area])),
                          ]),
                        ),
                        const SizedBox(height: 6),
                        Text(tasks.map((t) => t.title).join(' · '),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                      ]),
              ),
              if (tasks.isNotEmpty)
                Text('$blocks ${blocks > 1 ? 'blocos' : 'bloco'}', style: const TextStyle(fontSize: 12, color: MF.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}
