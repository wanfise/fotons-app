import 'package:flutter/material.dart';

import '../cliente/api.dart' show ErroApi;
import '../theme.dart';
import 'api_super.dart';

/// Login do super admin (e-mail e senha). A senha nunca e guardada no app.
class SuperEntradaPage extends StatefulWidget {
  const SuperEntradaPage({super.key, required this.onEntrou});

  final VoidCallback onEntrou;

  @override
  State<SuperEntradaPage> createState() => _SuperEntradaPageState();
}

class _SuperEntradaPageState extends State<SuperEntradaPage> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _ocupado = false;
  bool _ver = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_email.text.trim().isEmpty || _senha.text.isEmpty) {
      setState(() => _erro = 'Preencha o e-mail e a senha.');
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await ApiSuper.entrar(_email.text, _senha.text);
      _senha.clear();
      widget.onEntrou();
    } on ErroApi catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Super admin'), toolbarHeight: 44),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'FÓTONS STUDIOS',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 3),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(colors: FotonsCores.espectro),
                  ),
                ),
                const SizedBox(height: 28),
                const Text('Acesso do super admin', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text(
                  'Gestão da plataforma no celular e no computador.',
                  style: TextStyle(color: FotonsCores.textoMudo),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'E-mail', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _senha,
                  obscureText: !_ver,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _entrar(),
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(_ver ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _ver = !_ver),
                    ),
                  ),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  Text(_erro!, style: const TextStyle(color: FotonsCores.erro)),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _ocupado ? null : _entrar,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: Text(_ocupado ? 'Entrando...' : 'Entrar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
