import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'focus_run.dart';
import 'pause.dart';
import 'profile.dart';
import 'task_form.dart';
import 'usage_detail.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Area _area = Area.academico;
  late Future<_TodayData> _future = _load();

  /// Marcações feitas na tela, mostradas na hora enquanto o banco salva.
  final Map<String, bool> _doneNow = {};

  Future<_TodayData> _load() async {
    final now = DateTime.now();
    final results = await Future.wait([Repo.i.tasksBetween(now, now), Repo.i.settings(), Repo.i.usage(lastDays: 7)]);
    _doneNow.clear(); // dados novos do banco já trazem as marcações
    return _TodayData(results[0] as List<Task>, results[1] as Settings, results[2] as List<UsageDay>);
  }

  void _reload() => setState(() => _future = _load());

  bool _isDone(Task t) => _doneNow[t.id] ?? t.done;

  Future<void> _toggle(Task t) async {
    final v = !_isDone(t);
    setState(() => _doneNow[t.id!] = v);
    try {
      await Repo.i.setTaskDone(t.id!, v);
    } catch (_) {
      if (!mounted) return;
      setState(() => _doneNow.remove(t.id));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Não deu para salvar. Confira sua conexão.')));
    }
  }

  Future<void> _openTask([Task? t]) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => TaskForm(task: t)));
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_TodayData>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return _ErrorRetry(onRetry: _reload);
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final d = snap.data!;
        final areaTasks = d.tasks.where((t) => t.area == _area).toList();
        final next = areaTasks.where((t) => !_isDone(t)).firstOrNull;
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Text(
                DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(DateTime.now()),
                style: const TextStyle(color: MF.muted, fontSize: 13),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Olá, ${d.settings.displayName}',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Abrir meu perfil',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                        _reload();
                      },
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: MF.moss,
                        foregroundColor: MF.sand,
                        child: Text(
                          d.settings.displayName.isEmpty ? '?' : d.settings.displayName.characters.first.toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _FocusCard(
                task: next,
                onStart: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => FocusRun(task: next)));
                  _reload();
                },
              ),
              const SizedBox(height: 16),
              _AreaTabs(value: _area, onChanged: (a) => setState(() => _area = a)),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text('Só 3 prioridades hoje', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  TextButton(onPressed: () => _openTask(), child: const Text('+ Nova tarefa')),
                ],
              ),
              if (areaTasks.isEmpty)
                const _EmptyDay()
              else
                for (final t in areaTasks.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TaskTile(task: t, done: _isDone(t), onToggle: () => _toggle(t), onTap: () => _openTask(t)),
                  ),
              const SizedBox(height: 8),
              _UsageCard(usage: d.usage, limit: d.settings.dailyLimitMin),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: MF.beige, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vontade de abrir o Instagram?',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    const Text('Respire alguns segundos. Depois escolha algo que te faz bem.'),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PauseScreen(appLabel: 'Instagram')),
                      ),
                      child: const Text('Fazer pausa consciente'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TodayData {
  final List<Task> tasks;
  final Settings settings;
  final List<UsageDay> usage;
  _TodayData(this.tasks, this.settings, this.usage);
}

class _FocusCard extends StatelessWidget {
  final Task? task;
  final VoidCallback onStart;
  const _FocusCard({required this.task, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: MF.moss, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Próximo bloco de foco', style: TextStyle(color: Color(0xFFC9D8CC), fontSize: 13)),
          const SizedBox(height: 8),
          const Text(
            '25:00',
            style: TextStyle(color: MF.sand, fontSize: 56, fontWeight: FontWeight.w700, height: 1),
          ),
          const SizedBox(height: 10),
          Text(
            task?.title ?? 'Nenhuma tarefa pendente nesta área',
            style: const TextStyle(color: MF.sand, fontSize: 15),
          ),
          if (task?.planSentence != null) ...[
            const SizedBox(height: 6),
            Text('Plano: “${task!.planSentence}”', style: const TextStyle(color: Color(0xFFC9D8CC), fontSize: 13)),
          ],
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MF.amber, foregroundColor: MF.ink),
            onPressed: onStart,
            child: Text(task == null ? 'Começar bloco livre de 25 min' : 'Começar foco de 25 min'),
          ),
        ],
      ),
    );
  }
}

class _AreaTabs extends StatelessWidget {
  final Area value;
  final ValueChanged<Area> onChanged;
  const _AreaTabs({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MF.line)),
      ),
      child: Row(
        children: [
          for (final a in Area.values)
            Expanded(
              child: InkWell(
                onTap: () => onChanged(a),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: a == value ? MF.moss : Colors.transparent, width: 3)),
                  ),
                  child: Text(
                    a.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: a == value ? FontWeight.w600 : FontWeight.w500,
                      color: a == value ? MF.moss : MF.muted,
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

class _TaskTile extends StatelessWidget {
  final Task task;
  final bool done;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  const _TaskTile({required this.task, required this.done, required this.onToggle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
          child: Row(
            children: [
              Semantics(
                checked: done,
                label: done ? 'Concluída' : 'Não concluída',
                child: Icon(done ? FA.checkCircle : FA.circle, color: MF.moss, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 15,
                    color: done ? MF.muted : MF.ink,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (task.dueTime != null) Text(task.dueTime!, style: const TextStyle(fontSize: 12, color: MF.muted)),
              IconButton(
                tooltip: 'Editar tarefa',
                onPressed: onTap,
                icon: const Icon(FA.edit, size: 20, color: MF.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Text(
      'Seu dia está em branco. Escolha até 3 prioridades — pouca coisa, bem feita.',
      style: TextStyle(color: MF.muted),
    ),
  );
}

class _UsageCard extends StatelessWidget {
  final List<UsageDay> usage;
  final int limit;
  const _UsageCard({required this.usage, required this.limit});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(7, (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i)));
    final totals = [
      for (final d in days) usage.where((u) => dateKey(u.day) == dateKey(d)).fold<int>(0, (a, u) => a + u.minutes),
    ];
    final maxV = [...totals, limit].reduce((a, b) => a > b ? a : b).toDouble();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Tempo de volta pra vida', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                Text(
                  '${totals.last} min hoje',
                  style: const TextStyle(color: Color(0xFF2E6B47), fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 70,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: maxV == 0 ? 2 : (totals[i] / maxV * 48).clamp(2, 48),
                              decoration: BoxDecoration(
                                color: i == 6 ? const Color(0xFF2E6B47) : MF.leafPale,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat.E('pt_BR').format(days[i]).substring(0, 1).toUpperCase(),
                              style: const TextStyle(fontSize: 11, color: MF.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsageDetailScreen())),
              child: const Text('Ver detalhes do consumo ›'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorRetry({required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Não foi possível carregar.'),
        TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
      ],
    ),
  );
}
