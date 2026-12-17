import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'usage_permission.dart';
import '../usage_service.dart';
import 'apps.dart';
import 'bedtime.dart';
import 'focus_run.dart';

/// Aba Foco: começar um bloco livre, ver o uso de redes de hoje e ajustar o limite.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  late Future<(Settings, int, bool)> _future = _load();

  Future<(Settings, int, bool)> _load() async {
    final s = await Repo.i.settings();
    final usage = await Repo.i.usage(lastDays: 1);
    final today = usage.where((u) => dateKey(u.day) == dateKey(DateTime.now())).fold<int>(0, (a, u) => a + u.minutes);
    final perm = await UsageService.hasPermission();
    return (s, today, perm);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _editLimit(Settings s) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: MF.sand,
      builder: (_) => _LimitSheet(initial: s.dailyLimitMin),
    );
    if (changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MF.moss,
      child: FutureBuilder<(Settings, int, bool)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: MF.leaf));
          final (s, used, perm) = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              const Text(
                'Foco',
                style: TextStyle(color: MF.sand, fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: MF.amber, foregroundColor: MF.ink),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FocusRun())),
                child: const Text('Começar bloco livre de 25 min'),
              ),
              const SizedBox(height: 12),
              _DarkLink(
                icon: FA.ban,
                label: 'Apps bloqueados',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppsScreen())),
              ),
              const SizedBox(height: 10),
              _DarkLink(
                icon: FA.moon,
                label: 'Hora de dormir',
                trailing: s.bedtimeEnabled ? '${s.bedtimeStart} – ${s.bedtimeEnd}' : 'desligada',
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const BedtimeScreen()));
                  _reload();
                },
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: MF.sand, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Redes sociais hoje',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Editar limite diário',
                          onPressed: () => _editLimit(s),
                          icon: const Icon(FA.edit),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _Ring(value: used / s.dailyLimitMin, size: 84),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Você usou', style: TextStyle(color: MF.muted, fontSize: 13)),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '$used min ',
                                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                                    ),
                                    TextSpan(
                                      text: 'de ${s.dailyLimitMin} min',
                                      style: const TextStyle(fontSize: 16, color: MF.muted),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                used >= s.dailyLimitMin ? 'limite atingido' : 'restam ${s.dailyLimitMin - used} min',
                                style: const TextStyle(fontSize: 12, color: MF.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (!perm && UsageService.isSupported) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Para medir seu uso de verdade, o Meu Foco precisa da permissão de acesso ao uso.',
                        style: TextStyle(fontSize: 13),
                      ),
                      TextButton(
                        onPressed: () async {
                          if (await UsagePermissionScreen.open(context)) _reload();
                        },
                        child: const Text('Permitir acesso ›'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DarkLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;
  const _DarkLink({required this.icon, required this.label, this.trailing, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF24472F),
    borderRadius: BorderRadius.circular(16),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: onTap,
      leading: Icon(icon, color: MF.leaf),
      title: Text(label, style: const TextStyle(color: MF.sand)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            Text(
              trailing!,
              style: const TextStyle(color: MF.sand, fontWeight: FontWeight.w600),
            ),
          const Icon(FA.chevronRight, color: MF.leaf),
        ],
      ),
    ),
  );
}

class _Ring extends StatelessWidget {
  final double value;
  final double size;
  const _Ring({required this.value, required this.size});
  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(v, value >= 1 ? const Color(0xFFC2552E) : MF.moss),
        child: Center(
          child: Text('${(v * 100).round()}%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color;
  _RingPainter(this.v, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect.deflate(5), 0, math.pi * 2, false, stroke..color = const Color(0xFFE3DCCB));
    canvas.drawArc(rect.deflate(5), -math.pi / 2, math.pi * 2 * v, false, stroke..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.color != color;
}

class _LimitSheet extends StatefulWidget {
  final int initial;
  const _LimitSheet({required this.initial});
  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  late int _limit = widget.initial;

  String _fmt(int m) => m >= 60 ? '${m ~/ 60}h${m % 60 == 0 ? '' : ' ${m % 60}'}' : '$m min';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Seu limite diário', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.outlined(
                  tooltip: 'Diminuir 5 minutos',
                  onPressed: () => setState(() => _limit = math.max(5, _limit - 5)),
                  icon: const Icon(FA.minus),
                ),
                Column(
                  children: [
                    Text(_fmt(_limit), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700)),
                    const Text('por dia, somando todas as redes', style: TextStyle(fontSize: 12, color: MF.muted)),
                  ],
                ),
                IconButton.outlined(
                  tooltip: 'Aumentar 5 minutos',
                  onPressed: () => setState(() => _limit = math.min(240, _limit + 5)),
                  icon: const Icon(FA.plus),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Sugestões baseadas em pesquisas', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final s in limitSuggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: s.minutes == _limit ? MF.moss : const Color(0xFFE3DCCB), width: 2),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _limit = s.minutes),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _fmt(s.minutes),
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                ),
                              ),
                              Chip(label: Text(s.tag), visualDensity: VisualDensity.compact),
                            ],
                          ),
                          Text(s.why, style: const TextStyle(fontSize: 12)),
                          Text(s.source, style: const TextStyle(fontSize: 11, color: MF.muted)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const Text(
              'Ao atingir o limite, abrir uma rede passa pela pausa consciente.',
              style: TextStyle(fontSize: 12, color: MF.muted),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                await Repo.i.updateSettings({'daily_limit_min': _limit});
                if (context.mounted) Navigator.pop(context, true);
              },
              child: const Text('Concluir'),
            ),
          ],
        ),
      ),
    );
  }
}
