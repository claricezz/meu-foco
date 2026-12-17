import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';

class UsageDetailScreen extends StatefulWidget {
  const UsageDetailScreen({super.key});
  @override
  State<UsageDetailScreen> createState() => _UsageDetailScreenState();
}

class _UsageDetailScreenState extends State<UsageDetailScreen> {
  late final Future<(List<UsageDay>, Settings)> _future = () async {
    return (await Repo.i.usage(lastDays: 7), await Repo.i.settings());
  }();
  int _sel = 6;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consumo de redes')),
      body: FutureBuilder<(List<UsageDay>, Settings)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (usage, settings) = snap.data!;
          final limit = settings.dailyLimitMin;
          final now = DateTime.now();
          final days = List.generate(7, (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i)));
          List<UsageDay> on(DateTime d) => usage.where((u) => dateKey(u.day) == dateKey(d)).toList();
          final totals = [for (final d in days) on(d).fold<int>(0, (a, u) => a + u.minutes)];
          final maxV = [...totals, limit].reduce((a, b) => a > b ? a : b).toDouble().clamp(1, double.infinity);
          final avg = (totals.reduce((a, b) => a + b) / 7).round();
          final within = totals.where((t) => t <= limit).length;
          final selApps = on(days[_sel])..sort((a, b) => b.minutes.compareTo(a.minutes));
          final selTotal = totals[_sel];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(child: _Kpi('$avg min', 'média por dia')),
                  const SizedBox(width: 8),
                  Expanded(child: _Kpi('$within/7', 'dentro do limite')),
                  const SizedBox(width: 8),
                  Expanded(child: _Kpi('$limit min', 'seu limite')),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Minutos por dia · toque numa barra', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 160,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 20 + limit / maxV * 120,
                              child: Container(height: 1.5, color: const Color(0xFFC2552E)),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (var i = 0; i < 7; i++)
                                  Expanded(
                                    child: Semantics(
                                      button: true,
                                      label: '${DateFormat.EEEE('pt_BR').format(days[i])}: ${totals[i]} minutos',
                                      child: InkWell(
                                        onTap: () => setState(() => _sel = i),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              Text(
                                                '${totals[i]}',
                                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                                              ),
                                              Container(
                                                height: (totals[i] / maxV * 120).clamp(2, 120),
                                                decoration: BoxDecoration(
                                                  color: i == _sel
                                                      ? MF.moss
                                                      : (totals[i] > limit ? MF.leafPale : MF.leaf),
                                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${DateFormat("EEEE, d/MM", 'pt_BR').format(days[_sel])}: $selTotal min · '
                        '${selTotal > limit ? '${selTotal - limit} acima do limite' : 'dentro do limite'}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Por app', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      if (selApps.isEmpty) const Text('Sem dados neste dia.', style: TextStyle(color: MF.muted)),
                      for (final a in selApps) ...[
                        Row(
                          children: [
                            Expanded(child: Text(a.app)),
                            if (a.opens > 0)
                              Text(
                                '${a.opens} ${a.opens == 1 ? 'abertura' : 'aberturas'} · ',
                                style: const TextStyle(fontSize: 12, color: MF.muted),
                              ),
                            Text('${a.minutes} min', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: selTotal == 0 ? 0 : a.minutes / selTotal,
                            backgroundColor: const Color(0xFFEEE8DC),
                            color: MF.moss,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String v;
  final String l;
  const _Kpi(this.v, this.l);
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(l, style: const TextStyle(fontSize: 11, color: MF.muted)),
        ],
      ),
    ),
  );
}
