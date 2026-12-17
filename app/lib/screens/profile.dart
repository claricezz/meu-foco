import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../fa_icons.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../usage_service.dart';
import 'usage_permission.dart';
import '../widgets/mf_alert.dart';
import 'apps.dart';
import 'bedtime.dart';
import 'hobbies.dart';
import 'progress.dart' show streakFrom;

class _ProfileData {
  final Settings settings;
  final int activeApps;
  final int hobbies;
  final int streak;
  final bool usageAccess;
  _ProfileData(this.settings, this.activeApps, this.hobbies, this.streak, this.usageAccess);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<_ProfileData> _future = _load();

  Future<_ProfileData> _load() async {
    final r = await Future.wait([Repo.i.settings(), Repo.i.blockedApps(), Repo.i.hobbies(), Repo.i.focusDays()]);
    return _ProfileData(
      r[0] as Settings,
      (r[1] as List<BlockedApp>).where((a) => a.enabled).length,
      (r[2] as List).length,
      streakFrom(r[3] as List<DateTime>, DateTime.now()),
      await UsageService.hasPermission(),
    );
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _go(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _reload();
  }

  Future<void> _editName(String current) async {
    final ctrl = TextEditingController(text: current);
    final name = await showMFAlert<String>(context, builder: (c) => _NameAlert(ctrl: ctrl));
    if (name == null || name.trim().isEmpty) return;
    await Repo.i.updateSettings({'display_name': name.trim()});
    _reload();
  }

  Future<void> _changePassword() async {
    final pass = await showMFAlert<String>(context, builder: (c) => const _PasswordAlert());
    if (pass == null) return;
    try {
      await Supabase.instance.client.auth.updateUser(UserAttributes(password: pass));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Senha alterada.')));
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _signOut() async {
    final ok = await confirmMF(
      context,
      icon: FA.signOutAlt,
      title: 'Sair da conta?',
      message: 'Seus dados ficam salvos. É só entrar de novo com seu e-mail.',
      confirmLabel: 'Sair da conta',
    );
    if (!ok) return;
    if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? '';
    final since = user == null ? null : DateTime.tryParse(user.createdAt);
    return Scaffold(
      appBar: AppBar(title: const Text('Meu perfil')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: SizedBox(
          height: 52,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: MF.danger,
              side: const BorderSide(color: MF.danger, width: 1.5),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            onPressed: _signOut,
            child: const Text('Sair da conta'),
          ),
        ),
      ),
      body: FutureBuilder<_ProfileData>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          final name = d.settings.displayName;
          final badge = [
            if (since != null) 'Usando desde ${DateFormat('MMMM', 'pt_BR').format(since)}',
            if (d.streak > 0) '${d.streak} ${d.streak == 1 ? 'dia' : 'dias'} seguidos',
          ].join(' · ');
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: MF.moss,
                  foregroundColor: MF.sand,
                  child: Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              Text(
                email,
                textAlign: TextAlign.center,
                style: const TextStyle(color: MF.muted),
              ),
              if (badge.isNotEmpty) ...[
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFE3ECE5), borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      badge,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF2E6B47), fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const _Label('Dados'),
              _Box(
                children: [
                  _Row('Nome', value: name, onTap: () => _editName(name)),
                  _Row('E-mail', value: email),
                  _Row('Trocar senha', onTap: _changePassword),
                ],
              ),
              const SizedBox(height: 20),
              const _Label('Preferências'),
              _Box(
                children: [
                  _Row('Limite diário de redes', value: '${d.settings.dailyLimitMin} min'),
                  if (UsageService.isSupported)
                    _Row(
                      'Acesso ao uso',
                      value: d.usageAccess ? 'ativo' : 'desativado',
                      onTap: () =>
                          d.usageAccess ? UsageService.openPermissionSettings() : _go(const UsagePermissionScreen()),
                    ),
                  _Row('Apps bloqueados', value: '${d.activeApps} ativos', onTap: () => _go(const AppsScreen())),
                  _Row(
                    'Hora de dormir',
                    value: d.settings.bedtimeEnabled
                        ? '${d.settings.bedtimeStart}–${d.settings.bedtimeEnd}'
                        : 'desligado',
                    onTap: () => _go(const BedtimeScreen()),
                  ),
                  _Row('Meus hobbies', value: '${d.hobbies}', onTap: () => _go(const HobbiesScreen())),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12, color: MF.muted, letterSpacing: 0.7)),
  );
}

class _Box extends StatelessWidget {
  final List<Widget> children;
  const _Box({required this.children});
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: Color(0xFFEEE8DC)),
          children[i],
        ],
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback? onTap;
  const _Row(this.label, {this.value, this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value ?? '',
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, color: MF.muted),
            ),
          ),
          // Espaço da seta sempre reservado, para os valores ficarem alinhados.
          SizedBox(
            width: 22,
            child: onTap == null
                ? null
                : const Align(
                    alignment: Alignment.centerRight,
                    child: Icon(FA.chevronRight, size: 12, color: MF.muted),
                  ),
          ),
        ],
      ),
    ),
  );
}

class _NameAlert extends StatelessWidget {
  final TextEditingController ctrl;
  const _NameAlert({required this.ctrl});
  @override
  Widget build(BuildContext context) => _FormAlert(
    title: 'Como quer ser chamada(o)?',
    field: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words),
    onSave: () => Navigator.pop(context, ctrl.text),
  );
}

class _PasswordAlert extends StatefulWidget {
  const _PasswordAlert();
  @override
  State<_PasswordAlert> createState() => _PasswordAlertState();
}

class _PasswordAlertState extends State<_PasswordAlert> {
  final _ctrl = TextEditingController();
  String? _error;
  @override
  Widget build(BuildContext context) => _FormAlert(
    title: 'Nova senha',
    field: TextField(
      controller: _ctrl,
      autofocus: true,
      obscureText: true,
      decoration: InputDecoration(hintText: 'Mínimo de 6 caracteres', errorText: _error),
    ),
    onSave: () {
      if (_ctrl.text.length < 6) return setState(() => _error = 'Use pelo menos 6 caracteres.');
      Navigator.pop(context, _ctrl.text);
    },
  );
}

/// Alerta com um campo de texto, no mesmo visual do MFAlert.
class _FormAlert extends StatelessWidget {
  final String title;
  final Widget field;
  final VoidCallback onSave;
  const _FormAlert({required this.title, required this.field, required this.onSave});
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(28, 0, 28, MediaQuery.of(context).viewInsets.bottom),
      child: Material(
        color: MF.sand,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              field,
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: MF.moss, shape: const StadiumBorder()),
                  onPressed: onSave,
                  child: const Text('Salvar'),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: MF.ink),
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
