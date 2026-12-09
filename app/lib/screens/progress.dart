import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'hobbies.dart';
import 'usage_detail.dart';

const plantStages = [('Semente', 0), ('Broto', 5), ('Muda', 12), ('Flor', 15), ('Árvore', 40)];

/// Dias seguidos (até hoje ou ontem) com pelo menos 1 bloco de foco.
int streakFrom(List<DateTime> sessions, DateTime today) {
  final days = sessions.map(dateKey).toSet();
  var d = DateTime(today.year, today.month, today.day);
  if (!days.contains(dateKey(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(dateKey(d))) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late Future<(int, List<DateTime>)> _future = _load();

  Future<(int, List<DateTime>)> _load() async => (await Repo.i.leaves(), await Repo.i.focusDays());
  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(int, List<DateTime>)>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final (leaves, sessions) = snap.data!;
        final stage = plantStages.lastWhere((s) => leaves >= s.$2);
        final next = plantStages.where((s) => s.$2 > leaves).firstOrNull;
        final now = DateTime.now();
        final weekSessions = sessions.where((d) => now.difference(d).inDays < 7).length;
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Row(children: [
                const Expanded(child: Text('Seu progresso', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700))),
                IconButton(
                  tooltip: 'Sair da conta',
                  onPressed: () => Supabase.instance.client.auth.signOut(),
                  icon: const Icon(Icons.logout),
                ),
              ]),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: MF.moss, borderRadius: BorderRadius.circular(22)),
                child: Column(children: [
                  const Icon(Icons.eco, color: MF.leaf, size: 84),
                  Text('${stage.$1} · $leaves folhas',
                      style: const TextStyle(color: MF.sand, fontSize: 24, fontWeight: FontWeight.w700)),
                  Text(next == null ? 'Sua planta virou árvore!' : 'Faltam ${next.$2 - leaves} para ${next.$1}',
                      style: const TextStyle(color: Color(0xFFC9D8CC))),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: next == null ? 1 : (leaves - stage.$2) / (next.$2 - stage.$2),
                      backgroundColor: MF.mossLight,
                      color: MF.amber,
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _Stat(value: '${streakFrom(sessions, now)} dias', label: 'sequência atual')),
                const SizedBox(width: 10),
                Expanded(child: _Stat(value: '$weekSessions', label: 'blocos nos últimos 7 dias')),
              ]),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bar_chart, color: MF.moss),
                  title: const Text('Consumo de redes'),
                  subtitle: const Text('Gráfico por dia e por app'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsageDetailScreen())),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined, color: MF.moss),
                  title: const Text('Meus hobbies'),
                  subtitle: const Text('O que fazer no lugar das redes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HobbiesScreen())),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            Text(label, style: const TextStyle(fontSize: 12, color: MF.muted)),
          ]),
        ),
      );
}
