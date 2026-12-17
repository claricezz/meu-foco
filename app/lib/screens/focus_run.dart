import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/mf_alert.dart';

/// Timer de um bloco de 25 min. Ao terminar, registra a sessão e mostra o fim do bloco.
class FocusRun extends StatefulWidget {
  final Task? task;
  final int minutes;
  const FocusRun({super.key, this.task, this.minutes = 25});
  @override
  State<FocusRun> createState() => _FocusRunState();
}

class _FocusRunState extends State<FocusRun> {
  late int _left = widget.minutes * 60;
  Timer? _timer;
  DateTime? _startedAt;
  bool _finished = false;

  void _toggle() {
    if (_timer != null) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    _startedAt ??= DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left <= 1) {
        _timer?.cancel();
        _timer = null;
        _complete();
      } else {
        setState(() => _left--);
      }
    });
    setState(() {});
  }

  Future<void> _complete() async {
    setState(() {
      _left = 0;
      _finished = true;
    });
    await Repo.i.logFocus(startedAt: _startedAt ?? DateTime.now(), minutes: widget.minutes, taskId: widget.task?.id);
  }

  Future<bool> _confirmLeave() async {
    if (_finished || _startedAt == null) return true;
    final ok = await showMFAlert<bool>(context, dismissible: false, builder: (_) => const _WaitDialog());
    return ok ?? false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mm = (_left ~/ 60).toString().padLeft(2, '0');
    final ss = (_left % 60).toString().padLeft(2, '0');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop();
      },
      child: Scaffold(
        backgroundColor: MF.moss,
        appBar: AppBar(backgroundColor: MF.moss, foregroundColor: MF.sand),
        body: SafeArea(
          child: _finished
              ? _Done(task: widget.task)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      if (widget.task != null) ...[
                        Text(widget.task!.area.label, style: const TextStyle(color: Color(0xFFC9D8CC))),
                        const SizedBox(height: 4),
                        Text(
                          widget.task!.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: MF.sand, fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                      ],
                      const Spacer(),
                      Container(
                        width: 230,
                        height: 230,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF24472F),
                          border: Border.all(color: MF.mossLight, width: 10),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(FA.seedling, color: MF.leaf, size: 48),
                            Text(
                              '$mm:$ss',
                              style: const TextStyle(color: MF.sand, fontSize: 54, fontWeight: FontWeight.w700),
                            ),
                            const Text(
                              'sua planta está crescendo',
                              style: TextStyle(color: Color(0xFFC9D8CC), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (widget.task?.planSentence != null) ...[
                        const SizedBox(height: 20),
                        Text(
                          '“${widget.task!.planSentence}”',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFDCE7DE)),
                        ),
                      ],
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: MF.amber, foregroundColor: MF.ink),
                        onPressed: _toggle,
                        child: Text(_timer == null ? (_startedAt == null ? 'Começar' : 'Continuar') : 'Pausar'),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sair antes do fim pede 10 segundos de espera.',
                        style: TextStyle(color: Color(0xFFA9BFAE), fontSize: 12),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _WaitDialog extends StatefulWidget {
  const _WaitDialog();
  @override
  State<_WaitDialog> createState() => _WaitDialogState();
}

class _WaitDialogState extends State<_WaitDialog> {
  int _s = 10;
  late final Timer _t = Timer.periodic(const Duration(seconds: 1), (_) {
    if (_s > 0) setState(() => _s--);
  });

  @override
  void initState() {
    super.initState();
    _t;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MFAlert(
    tone: MFAlertTone.dark,
    icon: FA.spa,
    title: 'Sair do foco?',
    message: 'Lembre por que você começou. Se ainda quiser sair, espere alguns segundos.',
    primaryLabel: 'Voltar ao foco',
    onPrimary: () => Navigator.pop(context, false),
    secondaryLabel: _s == 0 ? 'Sair mesmo assim' : 'Sair em ${_s}s',
    onSecondary: _s == 0 ? () => Navigator.pop(context, true) : null,
  );
}

class _Done extends StatefulWidget {
  final Task? task;
  const _Done({this.task});
  @override
  State<_Done> createState() => _DoneState();
}

class _DoneState extends State<_Done> {
  bool? _finishedTask;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(FA.seedling, color: MF.leaf, size: 96),
          const SizedBox(height: 8),
          const Text(
            '+1 folha!',
            style: TextStyle(color: MF.sand, fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const Text('Bloco de foco concluído sem redes.', style: TextStyle(color: Color(0xFFC9D8CC))),
          const SizedBox(height: 24),
          if (widget.task != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: MF.sand, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.task!.title, style: const TextStyle(color: MF.muted, fontSize: 13)),
                  const Text('Você terminou a tarefa?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: _finishedTask == true
                              ? OutlinedButton.styleFrom(backgroundColor: MF.moss, foregroundColor: MF.sand)
                              : null,
                          onPressed: () async {
                            await Repo.i.setTaskDone(widget.task!.id!, true);
                            setState(() => _finishedTask = true);
                          },
                          child: const Text('Sim, concluí'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: _finishedTask == false
                              ? OutlinedButton.styleFrom(backgroundColor: MF.moss, foregroundColor: MF.sand)
                              : null,
                          onPressed: () => setState(() => _finishedTask = false),
                          child: const Text('Ainda não'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const Spacer(),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MF.amber, foregroundColor: MF.ink),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => FocusRun(task: widget.task, minutes: 5)),
            ),
            child: const Text('Pausa de 5 min'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: MF.sand,
              side: const BorderSide(color: MF.leaf),
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () =>
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FocusRun(task: widget.task))),
            child: const Text('Começar próximo bloco'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Encerrar por hoje', style: TextStyle(color: Color(0xFFC9D8CC))),
          ),
        ],
      ),
    );
  }
}
