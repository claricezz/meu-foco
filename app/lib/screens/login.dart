import 'package:material_ui/material_ui.dart';

import '../fa_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (_signUp) {
        await auth.signUp(email: _email.text.trim(), password: _pass.text, data: {'name': _name.text.trim()});
      } else {
        await auth.signInWithPassword(email: _email.text.trim(), password: _pass.text);
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Não foi possível conectar. Tente de novo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 40),
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(color: MF.moss, shape: BoxShape.circle),
              child: const Icon(FA.seedling, color: MF.leaf, size: 52),
            ),
            const SizedBox(height: 24),
            const Text(
              'Menos rolagem,\nmais vida.',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.1),
            ),
            const SizedBox(height: 12),
            const Text(
              'Organize estudos, trabalho e vida pessoal — e troque o tempo nas redes pelo que importa.',
              style: TextStyle(fontSize: 15, color: MF.muted),
            ),
            const SizedBox(height: 32),
            if (_signUp) ...[
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Como quer ser chamada(o)?'),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-mail'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Senha'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: MF.danger)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Aguarde…' : (_signUp ? 'Criar conta' : 'Entrar')),
            ),
            TextButton(
              onPressed: () => setState(() => _signUp = !_signUp),
              child: Text(_signUp ? 'Já tenho conta' : 'Criar uma conta'),
            ),
          ],
        ),
      ),
    );
  }
}
