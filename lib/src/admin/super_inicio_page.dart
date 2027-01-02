import 'package:flutter/material.dart';

import '../cliente/api.dart' show ErroApi;
import '../cliente/tema_cliente.dart';
import '../theme.dart';
import 'api_super.dart';

/// Inicio do super admin: saudacao, luzes da gestao, metas e contagens.
class SuperInicioPage extends StatefulWidget {
  const SuperInicioPage({super.key, required this.onSair});

  final VoidCallback onSair;

  @override
  State<SuperInicioPage> createState() => _SuperInicioPageState();
}

class _SuperInicioPageState extends State<SuperInicioPage> {
  InicioSuper? _d;
  String? _erro;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final d = await ApiSuper.inicio();
      if (mounted) setState(() => _d = d);
    } on ErroApi catch (e) {
      if (e.status == 401) {
        widget.onSair();
        return;
      }
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _sair() async {
    await ApiSuper.sair();
    widget.onSair();
  }

  static Color _cor(String c) {
    final x = c.trim().toLowerCase();
    if (x.startsWith('#') && (x.length == 7)) {
      final v = int.tryParse(x.substring(1), radix: 16);
      if (v != null) return Color(0xFF000000 | v);
    }
    switch (x) {
      case 'vermelho':
      case 'red':
        return const Color(0xFFEF5350);
      case 'amarelo':
      case 'yellow':
        return FotonsCores.amarelo;
      case 'verde':
      case 'green':
        return const Color(0xFF66BB6A);
      case 'azul':
      case 'blue':
        return const Color(0xFF42A5F5);
      case 'laranja':
      case 'orange':
        return const Color(0xFFFFA726);
      case 'roxo':
      case 'purple':
        return const Color(0xFFAB47BC);
      case 'rosa':
      case 'pink':
        return const Color(0xFFEC407A);
    }
    return FotonsCores.textoMudo;
  }

  static String _fmt(dynamic v) {
    if (v == null) return '-';
    if (v is Map) return v.entries.map((e) => '${e.key}: ${_fmt(e.value)}').join(' · ');
    return '$v';
  }

  static String _rotulo(String k) {
    final t = k.replaceAll('_', ' ');
    return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Row(children: [
            Expanded(
              child: Text(
                d == null || d.nome.isEmpty ? 'Olá!' : 'Olá, ${d.nome}!',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
            ),
            TextButton.icon(
              onPressed: _sair,
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sair'),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            d == null ? 'Gestão da plataforma' : '${d.acesas} de ${d.luzes.length} luzes acesas',
            style: const TextStyle(color: FotonsCores.textoMudo),
          ),
          const SizedBox(height: 16),
          if (_carregando && d == null)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
          if (_erro != null) ...[
            Text(_erro!, style: const TextStyle(color: FotonsCores.erro)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _carregar, child: const Text('Tentar de novo')),
          ],
          if (d != null) ...[
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 720 ? 3 : (c.maxWidth >= 460 ? 2 : 1);
              final w = (c.maxWidth - 12 * (cols - 1)) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [for (final l in d.luzes) SizedBox(width: w, child: _CartaoLuz(l, _cor(l.cor)))],
              );
            }),
            if (d.metas.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text('Metas do mês', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              PainelEspectro(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in d.metas.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Expanded(child: Text(_rotulo(e.key), style: const TextStyle(color: FotonsCores.textoMudo))),
                          Flexible(
                            child: Text(_fmt(e.value),
                                textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                  ],
                ),
              ),
            ],
            if (d.contagens.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text('Em números', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final e in d.contagens.entries)
                    Container(
                      width: 170,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: FotonsCores.painel,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: FotonsCores.borda),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_fmt(e.value), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(_rotulo(e.key), style: const TextStyle(fontSize: 12, color: FotonsCores.textoMudo)),
                      ]),
                    ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _CartaoLuz extends StatelessWidget {
  const _CartaoLuz(this.luz, this.cor);

  final Luz luz;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final miolo = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: luz.acesa ? cor : FotonsCores.borda,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(luz.nome, style: const TextStyle(fontWeight: FontWeight.w700))),
          Text('${luz.pendencias}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: luz.acesa ? cor : FotonsCores.textoMudo)),
        ]),
        if (luz.texto.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(luz.texto, style: const TextStyle(fontSize: 12, color: FotonsCores.textoMudo)),
        ],
      ]),
    );
    if (luz.acesa) {
      return Container(
        decoration: BoxDecoration(
          color: FotonsCores.painel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cor, width: 1.5),
        ),
        child: miolo,
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: FotonsCores.painel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FotonsCores.borda),
      ),
      child: miolo,
    );
  }
}
