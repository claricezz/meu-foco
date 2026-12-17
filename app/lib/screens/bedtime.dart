import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';

import '../models.dart';
import '../repo.dart';

class BedtimeScreen extends StatefulWidget {
  const BedtimeScreen({super.key});
  @override
  State<BedtimeScreen> createState() => _BedtimeScreenState();
}

class _BedtimeScreenState extends State<BedtimeScreen> {
  Settings? _s;

  static const _night = Color(0xFF141C26);
  static const _card = Color(0xFF1E2836);
  static const _text = Color(0xFFE8E6F0);
  static const _soft = Color(0xFFA9B2C3);

  @override
  void initState() {
    super.initState();
    Repo.i.settings().then((s) => setState(() => _s = s));
  }

  Future<void> _patch(Map<String, dynamic> p) async {
    await Repo.i.updateSettings(p);
    final s = await Repo.i.settings();
    if (mounted) setState(() => _s = s);
  }

  Future<void> _pick(bool start) async {
    final cur = (start ? _s!.bedtimeStart : _s!.bedtimeEnd).split(':').map(int.parse).toList();
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur[0], minute: cur[1]),
    );
    if (t == null) return;
    final v = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    _patch({start ? 'bedtime_start' : 'bedtime_end': v});
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
      backgroundColor: _night,
      appBar: AppBar(backgroundColor: _night, foregroundColor: _text, title: const Text('Hora de dormir')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bloquear redes à noite', style: TextStyle(color: _text)),
                  value: s.bedtimeEnabled,
                  activeThumbColor: const Color(0xFF8C6FE6),
                  onChanged: (v) => _patch({'bedtime_enabled': v}),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22)),
                  child: Column(
                    children: [
                      const Icon(FA.moon, color: Color(0xFFC8B6FF), size: 44),
                      Text(
                        '${s.bedtimeStart} – ${s.bedtimeEnd}',
                        style: const TextStyle(color: _text, fontSize: 32, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _timeBtn('Começa às', s.bedtimeStart, () => _pick(true))),
                    const SizedBox(width: 10),
                    Expanded(child: _timeBtn('Termina às', s.bedtimeEnd, () => _pick(false))),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFF2A2440), borderRadius: BorderRadius.circular(18)),
                  child: const Text(
                    'Usar redes à noite está ligado a dormir pior e mais tarde. Parar 30–60 min antes de deitar ajuda o corpo a desacelerar.',
                    style: TextStyle(color: _text, height: 1.4),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _timeBtn(String label, String value, VoidCallback onTap) => Material(
    color: _card,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: _soft, fontSize: 12)),
            Text(
              value,
              style: const TextStyle(color: _text, fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}
