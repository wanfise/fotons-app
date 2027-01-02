import 'package:flutter/material.dart';

import '../pages/plataforma_page.dart';
import '../theme.dart';
import 'api.dart';
import 'cliente_shell.dart';
import '../admin/api_super.dart';
import '../admin/super_entrada_page.dart';
import '../admin/super_shell.dart';
import 'tema_cliente.dart';

/// Primeira tela do app: se a pessoa ja entrou como cliente, abre o Inicio nativo;
/// senao mostra o login. A equipe continua entrando pela plataforma (navegador interno).
class EntradaPage extends StatefulWidget {
  const EntradaPage({super.key});

  @override
  State<EntradaPage> createState() => _EntradaPageState();
}

class _EntradaPageState extends State<EntradaPage> {
  bool? _logado;
  bool _super = false;

  @override
  void initState() {
    super.initState();
    _ver();
  }

  Future<void> _ver() async {
    final t = await ApiCliente.token();
    final s = await ApiSuper.token();
    ClienteSessao.logado.value = t != null || s != null;
    if (mounted) {
      setState(() {
        _super = s != null;
        _logado = t != null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_logado == null) return const SizedBox.shrink();
    return Theme(
      data: temaCliente(Theme.of(context)),
      child: _super
          ? SuperShell(onSair: () {
              ClienteSessao.logado.value = false;
              setState(() {
                _super = false;
                _logado = false;
              });
            })
          : _logado!
          ? ClienteShell(onSair: () {
              ClienteSessao.logado.value = false;
              setState(() => _logado = false);
            })
          : _LoginPage(onSuper: () {
              ClienteSessao.logado.value = true;
              setState(() => _super = true);
            }, onEntrou: () {
              ClienteSessao.logado.value = true;
              setState(() => _logado = true);
            }),
    );
  }
}

class _LoginPage extends StatefulWidget {
  const _LoginPage({required this.onEntrou, required this.onSuper});

  final VoidCallback onEntrou;
  final VoidCallback onSuper;

  @override
  State<_LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<_LoginPage> {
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
      await ApiCliente.entrar(_email.text, _senha.text);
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
    return Center(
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
              const Text('Entrar', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                'Acompanhe seus vídeos e aprove tudo por aqui.',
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
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const _TelaEquipe(),
                  ),
                ),
                child: const Text('Entrar como equipe'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (ctx) => Theme(
                      data: temaCliente(Theme.of(ctx)),
                      child: SuperEntradaPage(onEntrou: () {
                        Navigator.of(ctx).pop();
                        widget.onSuper();
                      }),
                    ),
                  ),
                ),
                child: const Text('Sou super admin', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A equipe usa a plataforma completa dentro do app.
class _TelaEquipe extends StatelessWidget {
  const _TelaEquipe();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipe Fótons'), toolbarHeight: 44),
      body: const PlataformaPage(),
    );
  }
}
