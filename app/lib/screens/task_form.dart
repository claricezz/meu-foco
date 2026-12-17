import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/mf_alert.dart';

class TaskForm extends StatefulWidget {
  final Task? task;
  final DateTime? initialDate;
  const TaskForm({super.key, this.task, this.initialDate});
  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  late final _title = TextEditingController(text: widget.task?.title);
  late final _when = TextEditingController(text: widget.task?.planWhen);
  late final _then = TextEditingController(text: widget.task?.planThen);
  late Area _area = widget.task?.area ?? Area.academico;
  late DateTime _date = widget.task?.dueDate ?? widget.initialDate ?? DateTime.now();
  late String? _time = widget.task?.dueTime;
  late int _blocks = widget.task?.blocks ?? 1;
  late bool _priority = widget.task?.isPriority ?? true;
  bool _busy = false;

  bool get _editing => widget.task?.id != null;

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await Repo.i.saveTask(
        Task(
          id: widget.task?.id,
          title: _title.text.trim(),
          area: _area,
          dueDate: _date,
          dueTime: _time,
          blocks: _blocks,
          planWhen: _when.text.trim().isEmpty ? null : _when.text.trim(),
          planThen: _then.text.trim().isEmpty ? null : _then.text.trim(),
          isPriority: _priority,
          done: widget.task?.done ?? false,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar.')));
      }
    }
  }

  Future<void> _delete() async {
    final ok = await confirmMF(
      context,
      title: 'Excluir tarefa?',
      message: 'Essa ação não pode ser desfeita.',
      confirmLabel: 'Excluir tarefa',
    );
    if (!ok) return;
    await Repo.i.deleteTask(widget.task!.id!);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final mins = _blocks * 25;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar tarefa' : 'Nova tarefa'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Título'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<Area>(
            initialValue: _area,
            decoration: const InputDecoration(labelText: 'Área'),
            items: [for (final a in Area.values) DropdownMenuItem(value: a, child: Text(a.label))],
            onChanged: (a) => setState(() => _area = a!),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(FA.calendarCheck),
                  label: Text(DateFormat('dd/MM/yyyy').format(_date)),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(FA.clock),
                  label: Text(_time ?? 'Horário'),
                  onPressed: () async {
                    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 14, minute: 0));
                    if (t != null) {
                      setState(
                        () => _time = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Duração', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text(
                        '$_blocks ${_blocks > 1 ? 'blocos' : 'bloco'} · ${mins >= 60 ? '${mins ~/ 60}h ${mins % 60 == 0 ? '' : '${mins % 60}'}' : '$mins min'}',
                        style: const TextStyle(color: MF.muted, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<int>(
                    segments: [for (var n = 1; n <= 4; n++) ButtonSegment(value: n, label: Text('$n'))],
                    selected: {_blocks},
                    onSelectionChanged: (s) => setState(() => _blocks = s.first),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Cada bloco = 25 min de foco + 5 min de pausa.',
                    style: TextStyle(fontSize: 12, color: MF.muted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: MF.moss, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Plano “quando–então”',
                  style: TextStyle(color: MF.sand, fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Planos específicos ajudam a começar (Gollwitzer & Sheeran, 2006).',
                  style: TextStyle(color: Color(0xFFC9D8CC), fontSize: 12),
                ),
                const SizedBox(height: 10),
                _DarkField(controller: _when, label: 'Quando…', hint: 'eu abrir o notebook às 14h'),
                const SizedBox(height: 8),
                _DarkField(controller: _then, label: '…então eu vou', hint: 'ler 10 páginas'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Prioridade do dia'),
            subtitle: const Text('Máximo de 3 por dia'),
            value: _priority,
            onChanged: (v) => setState(() => _priority = v),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy ? null : _save, child: const Text('Salvar tarefa')),
          if (_editing)
            TextButton(
              onPressed: _delete,
              child: const Text('Excluir tarefa', style: TextStyle(color: MF.danger)),
            ),
        ],
      ),
    );
  }
}

class _DarkField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  const _DarkField({required this.controller, required this.label, required this.hint});
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    style: const TextStyle(color: MF.sand),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: Color(0xFFC9D8CC)),
      hintStyle: const TextStyle(color: Color(0xFF8FA896)),
      filled: true,
      fillColor: MF.mossLight,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    ),
  );
}
