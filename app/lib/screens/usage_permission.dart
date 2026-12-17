import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';
import '../theme.dart';
import '../usage_service.dart';

/// Explica e pede a permissão "Acesso ao uso" do Android.
/// Fecha sozinha (retornando true) quando o usuário volta das Configurações com ela ligada.
class UsagePermissionScreen extends StatefulWidget {
  const UsagePermissionScreen({super.key});

  /// Abre a tela; retorna true se a permissão ficou ativa.
  static Future<bool> open(BuildContext context) async =>
      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const UsagePermissionScreen())) ?? false;

  @override
  State<UsagePermissionScreen> createState() => _UsagePermissionScreenState();
}

class _UsagePermissionScreenState extends State<UsagePermissionScreen> with WidgetsBindingObserver {
  bool _checking = false;
  bool _wentToSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // A permissão é dada fora do app; conferimos quando o usuário volta.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _wentToSettings) _check();
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final ok = await UsageService.hasPermission();
    if (!mounted) return;
    setState(() => _checking = false);
    if (ok) {
      UsageService.syncRecent();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pronto! Seu uso das redes vai aparecer em instantes.')));
      Navigator.pop(context, true);
    } else if (_wentToSettings) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ainda não está ativo. Ligue a chave do Meu Foco e volte aqui.')));
    }
  }

  Future<void> _openSettings() async {
    _wentToSettings = true;
    await UsageService.openPermissionSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medir uso das redes')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: MF.moss, shape: const StadiumBorder()),
                onPressed: _checking ? null : _openSettings,
                child: const Text('Abrir configurações'),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: MF.ink),
              onPressed: _checking ? null : _check,
              child: Text(_checking ? 'Conferindo…' : 'Já permiti'),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: MF.beige, shape: BoxShape.circle),
              child: const Icon(FA.chartBar, color: MF.moss, size: 30),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Veja quanto tempo as redes levam do seu dia',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25),
          ),
          const SizedBox(height: 8),
          const Text(
            'O Instagram e o TikTok não mostram isso para outros apps. Quem sabe é o próprio Android, '
            'e ele só compartilha com a sua permissão.',
            textAlign: TextAlign.center,
            style: TextStyle(color: MF.muted, height: 1.45),
          ),
          const SizedBox(height: 24),
          const _Point(
            icon: FA.clock,
            title: 'O que lemos',
            text: 'Só quanto tempo cada rede ficou aberta e quantas vezes você abriu.',
          ),
          const _Point(
            icon: FA.ban,
            title: 'O que nunca lemos',
            text: 'Mensagens, fotos, vídeos, o que você vê ou digita nos apps.',
          ),
          const _Point(
            icon: FA.seedling,
            title: 'Para quê',
            text: 'Mostrar seu consumo, avisar no limite diário e contar o tempo que você ganhou de volta.',
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Como permitir', style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 8),
                Text(
                  '1. Toque em “Abrir configurações”.\n'
                  '2. Procure “Meu Foco” na lista.\n'
                  '3. Ligue “Permitir acesso ao uso”.\n'
                  '4. Volte para cá; o app confere sozinho.',
                  style: TextStyle(height: 1.6),
                ),
                SizedBox(height: 8),
                Text(
                  'Não achou? Em alguns celulares fica em Configurações › Apps › Acesso especial › Acesso ao uso.',
                  style: TextStyle(fontSize: 12, color: MF.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _Point({required this.icon, required this.title, required this.text});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 28, child: Icon(icon, size: 18, color: MF.moss)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(color: MF.muted, height: 1.4)),
            ],
          ),
        ),
      ],
    ),
  );
}
