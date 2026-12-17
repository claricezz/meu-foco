import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/mf_alert.dart';

const hobbyKinds = ['Leitura', 'Música', 'Movimento', 'Criativo', 'Pessoas'];

class HobbiesScreen extends StatefulWidget {
  const HobbiesScreen({super.key});
  @override
  State<HobbiesScreen> createState() => _HobbiesScreenState();
}

class _HobbiesScreenState extends State<HobbiesScreen> {
  late Future<List<Hobby>> _future = Repo.i.hobbies();
  void _reload() => setState(() => _future = Repo.i.hobbies());

  Future<void> _openSheet([Hobby? h]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _HobbySheet(hobby: h),
    );
    if (changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meus hobbies')),
      body: FutureBuilder<List<Hobby>>(
        future: _future,
        builder: (context, snap) {
          final list = snap.data ?? [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              const Text(
                'O que você gosta de fazer fora da tela. Vamos lembrar disso quando der vontade de abrir as redes.',
              ),
              const SizedBox(height: 14),
              FilledButton(onPressed: () => _openSheet(), child: const Text('+ Novo hobby')),
              const SizedBox(height: 18),
              if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator()),
              if (snap.hasData && list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'O que te faz bem offline? Um livro, um instrumento, uma caminhada…',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: MF.muted),
                  ),
                ),
              for (final h in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3ECE5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          h.kind.substring(0, 3),
                          style: const TextStyle(color: MF.moss, fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                      ),
                      title: Text(h.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Próximo passo: ${h.nextStep ?? '—'}'),
                      trailing: IconButton(
                        tooltip: 'Editar ${h.name}',
                        icon: const Icon(FA.edit, color: MF.moss),
                        onPressed: () => _openSheet(h),
                      ),
                    ),
                  ),
                ),
              const Text(
                'Dica: um passo de 5–10 minutos é mais fácil de escolher no lugar do celular.',
                style: TextStyle(fontSize: 12, color: MF.muted),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HobbySheet extends StatefulWidget {
  final Hobby? hobby;
  const _HobbySheet({this.hobby});
  @override
  State<_HobbySheet> createState() => _HobbySheetState();
}

class _HobbySheetState extends State<_HobbySheet> {
  late String _kind = widget.hobby?.kind ?? hobbyKinds.first;
  late final _name = TextEditingController(text: widget.hobby?.name);
  late final _next = TextEditingController(text: widget.hobby?.nextStep);
  bool get _editing => widget.hobby != null;

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    await Repo.i.saveHobby(
      Hobby(
        id: widget.hobby?.id,
        kind: _kind,
        name: _name.text.trim(),
        nextStep: _next.text.trim().isEmpty ? 'começar por 5 min' : _next.text.trim(),
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final ok = await confirmMF(
      context,
      title: 'Excluir hobby?',
      message: 'Ele deixa de aparecer na pausa consciente.',
      confirmLabel: 'Excluir hobby',
    );
    if (!ok) return;
    await Repo.i.deleteHobby(widget.hobby!.id!);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _editing ? 'Editar hobby' : 'Novo hobby',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in hobbyKinds)
                ChoiceChip(label: Text(k), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'O quê?', hintText: 'Ex.: livro que está lendo'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _next,
            decoration: const InputDecoration(labelText: 'Próximo passo pequeno', hintText: 'Ex.: ler 5 páginas'),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: Text(_editing ? 'Salvar alterações' : 'Salvar hobby')),
          if (_editing)
            TextButton(
              onPressed: _delete,
              child: const Text('Excluir hobby', style: TextStyle(color: MF.danger)),
            ),
        ],
      ),
    );
  }
}
