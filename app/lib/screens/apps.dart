import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../usage_service.dart';

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});
  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  List<BlockedApp>? _apps;
  Set<String>? _installed; // null = não dá para saber (ex.: iPhone)

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await Repo.i.blockedApps();
    final installed = UsageService.isSupported ? await UsageService.installedPackages(a.map((x) => x.package)) : null;
    if (mounted) {
      setState(() {
        _apps = a;
        _installed = installed;
      });
    }
  }

  Future<void> _patch(BlockedApp a, Map<String, dynamic> p) async {
    await Repo.i.updateBlockedApp(a.id, p);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final apps = _apps;
    return Scaffold(
      appBar: AppBar(title: const Text('Apps bloqueados')),
      body: apps == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                const Text('Ligados: contam no limite diário e passam pela pausa consciente.'),
                const SizedBox(height: 14),
                Card(
                  child: Column(
                    children: [
                      for (final a in apps) ...[
                        SwitchListTile(
                          title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            _installed == null || _installed!.contains(a.package)
                                ? 'instalado neste celular'
                                : 'não instalado neste celular',
                            style: const TextStyle(fontSize: 12),
                          ),
                          value: a.enabled,
                          onChanged: (v) => _patch(a, {'enabled': v}),
                        ),
                        if (a.enabled)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text('Limite próprio', style: TextStyle(fontSize: 12, color: MF.muted)),
                                ),
                                for (final m in [null, 10, 15, 30])
                                  Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: ChoiceChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(m == null ? 'Geral' : '${m}m'),
                                      selected: a.ownLimitMin == m,
                                      onSelected: (_) => _patch(a, {'own_limit_min': m}),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Telefone, mensagens, mapas e apps de estudo nunca são bloqueados.',
                  style: TextStyle(fontSize: 12, color: MF.muted),
                ),
              ],
            ),
    );
  }
}
