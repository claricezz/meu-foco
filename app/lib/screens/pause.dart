import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'hobbies.dart';

/// Pausa consciente: respirar alguns segundos e escolher uma alternativa à rede.
class PauseScreen extends StatefulWidget {
  final String appLabel;
  const PauseScreen({super.key, required this.appLabel});
  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: const Duration(seconds: 4))
    ..repeat(reverse: true);
  int _left = 10;
  Timer? _timer;
  List<Hobby> _hobbies = [];

  @override
  void initState() {
    super.initState();
    Repo.i.settings().then((s) {
      if (mounted) setState(() => _left = s.pauseSeconds);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_left > 0 && mounted) setState(() => _left--);
      });
    });
    _loadHobbies();
  }

  Future<void> _loadHobbies() async {
    final h = await Repo.i.hobbies();
    if (mounted) setState(() => _hobbies = h);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breath.dispose();
    super.dispose();
  }

  Future<void> _finish(String outcome, {Hobby? hobby}) async {
    await Repo.i.logUrge(widget.appLabel, outcome, hobbyId: hobby?.id);
    if (!mounted) return;
    final msg = switch (outcome) {
      'hobby' => 'Boa escolha! ${hobby!.name} conta +1 folha.',
      'back_to_focus' => 'De volta ao foco.',
      _ => 'Registramos 1 abertura consciente.',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final locked = _left > 0;
    return Scaffold(
      appBar: AppBar(title: Text('Você tentou abrir ${widget.appLabel}')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Antes de abrir, respire junto com o círculo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: AnimatedBuilder(
                      animation: _breath,
                      builder: (_, _) => Container(
                        width: 150 + 60 * _breath.value,
                        height: 150 + 60 * _breath.value,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: MF.leafPale),
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: MF.moss),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                locked ? '$_left' : '✓',
                                style: const TextStyle(color: MF.sand, fontSize: 44, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                locked ? (_breath.status == AnimationStatus.forward ? 'inspire' : 'expire') : 'pronto',
                                style: const TextStyle(color: Color(0xFFC9D8CC)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Ou que tal, em vez disso…',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => const HobbiesScreen()));
                          _loadHobbies();
                        },
                        child: const Text('Editar hobbies'),
                      ),
                    ],
                  ),
                  if (_hobbies.isEmpty)
                    const Text('Cadastre seus hobbies para receber sugestões aqui.', style: TextStyle(color: MF.muted)),
                  for (final h in _hobbies.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFE3ECE5),
                            foregroundColor: MF.moss,
                            child: Text(h.kind.substring(0, 1)),
                          ),
                          title: Text(h.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: h.nextStep == null ? null : Text(h.nextStep!),
                          onTap: () => _finish('hobby', hobby: h),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => _finish('back_to_focus'),
                    child: const Text('Voltar ao foco'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: locked ? null : () => _finish('opened'),
                    child: Text(locked ? 'Abrir mesmo assim em ${_left}s' : 'Abrir mesmo assim'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
