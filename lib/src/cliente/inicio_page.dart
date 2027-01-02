import 'package:flutter/material.dart';

import '../pages/plataforma_page.dart';
import '../theme.dart';
import 'api.dart';
import 'tema_cliente.dart';
import 'videos_page.dart';

/// Inicio do cliente (nativo): o que espera aprovacao, projetos, proximo compromisso e plano.
class InicioPage extends StatefulWidget {
  const InicioPage({super.key, required this.onSair, required this.aoAbrir});

  final VoidCallback onSair;
  final void Function(int) aoAbrir;

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  Inicio? _d;
  String? _erro;
  bool _carregando = true;

  static const _meses = [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'
  ];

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
      final d = await ApiCliente.inicio();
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
    await ApiCliente.sair();
    widget.onSair();
  }

  String _saudacao() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Bom dia' : (h < 18 ? 'Boa tarde' : 'Boa noite');
  }

  String _data(String? iso) {
    final t = DateTime.tryParse((iso ?? '').replaceFirst(' ', 'T'));
    if (t == null) return '';
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '${t.day} ${_meses[t.month - 1]}, $hh:$mm';
  }

  String _dia(String? iso) {
    final t = DateTime.tryParse((iso ?? '').replaceFirst(' ', 'T'));
    return t == null ? '' : '${t.day} ${_meses[t.month - 1]}';
  }

  String _tempo(int s) {
    if (s <= 0) return '';
    final m = s ~/ 60;
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }

  void _abrirPlataforma() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Plataforma completa'), toolbarHeight: 44),
          body: const PlataformaPage(),
        ),
      ),
    );
  }

  Widget _titulo(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    Widget corpo;
    if (d == null) {
      corpo = Center(
        child: _carregando
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_erro ?? 'Não foi possível carregar.', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _carregar, child: const Text('Tentar de novo')),
                    TextButton(onPressed: _sair, child: const Text('Sair')),
                  ],
                ),
              ),
      );
    } else {
      final n = d.pendentes.length;
      corpo = RefreshIndicator(
        onRefresh: _carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_saudacao()}, ${d.nome}.',
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      n == 0
                          ? 'Tudo em dia. Avisamos quando chegar algo novo.'
                          : (n == 1
                              ? 'Um material espera a sua aprovação.'
                              : '$n materiais esperam a sua aprovação.'),
                      style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 15),
                    ),
                    if (n > 0) ...[
                      _titulo('Esperam você'),
                      for (final p in d.pendentes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PainelEspectro(
                            child: Row(
                              children: [
                                Icon(p.eVideo ? Icons.play_circle_outline : Icons.description_outlined,
                                    color: FotonsCores.amarelo, size: 30),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.titulo,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${p.eVideo ? 'Vídeo' : 'Roteiro'}, versão ${p.versao}'
                                        '${p.duracao > 0 ? ', ${_tempo(p.duracao)}' : ''}',
                                        style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    if (p.eVideo) {
                                      Navigator.of(context).push(MaterialPageRoute<void>(
                                          builder: (_) => VideoDetalhePage(id: p.id, aoSair: widget.onSair)));
                                    } else {
                                      widget.aoAbrir(2);
                                    }
                                  },
                                  child: Text(p.eVideo ? 'Assistir' : 'Ler'),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                    _titulo('Em produção'),
                    if (d.projetos.isEmpty)
                      const Painel(
                        child: Text('Nenhum projeto em andamento.',
                            style: TextStyle(color: FotonsCores.textoMudo)),
                      )
                    else
                      Painel(
                        child: Column(
                          children: [
                            for (var i = 0; i < d.projetos.length; i++) ...[
                              if (i > 0) const Divider(color: FotonsCores.borda, height: 26),
                              _ProjetoLinha(p: d.projetos[i]),
                            ],
                          ],
                        ),
                      ),
                    _titulo('Próximo compromisso'),
                    Painel(
                      child: Row(
                        children: [
                          const Icon(Icons.event_outlined, color: FotonsCores.amarelo),
                          const SizedBox(width: 14),
                          Expanded(
                            child: d.proximoInicio == null
                                ? const Text('Nada marcado. Peça uma reunião pela plataforma.',
                                    style: TextStyle(color: FotonsCores.textoMudo))
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(d.proximoTitulo ?? 'Compromisso',
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_data(d.proximoInicio)}'
                                        '${d.proximoProjeto != null ? ' · ${d.proximoProjeto}' : ''}',
                                        style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                    if (d.temAssinatura) ...[
                      _titulo('Seu plano'),
                      Painel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.plano ?? 'Plano ativo',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text(
                              'Aprovados no mês: ${d.aprovadosNoMes}'
                              '${d.porMes > 0 ? ' de ${d.porMes}' : ''}'
                              '${d.vence != null ? ' · vence em ${_dia(d.vence)}' : ''}',
                              style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                            ),
                            if (d.porMes > 0) ...[
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                value: (d.aprovadosNoMes / d.porMes).clamp(0.0, 1.0),
                                color: FotonsCores.amarelo,
                                backgroundColor: FotonsCores.borda,
                                minHeight: 6,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (d.entregas.isNotEmpty) ...[
                      _titulo('Entregas recentes'),
                      for (final e in d.entregas)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Painel(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.movie_outlined, color: FotonsCores.textoMudo),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(e.titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
                                      Text(
                                        '${_dia(e.em)}${e.projeto != null ? ' · ${e.projeto}' : ''}',
                                        style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 26),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.tonal(
                          onPressed: _abrirPlataforma,
                          child: const Text('Abrir plataforma completa'),
                        ),
                        TextButton(onPressed: _sair, child: const Text('Sair')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return corpo;
  }
}

class _ProjetoLinha extends StatelessWidget {
  const _ProjetoLinha({required this.p});

  final Projeto p;

  static const _etapas = ['Roteiro', 'Gravação', 'Edição', 'Sua aprovação', 'Entrega'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            Text(p.frase, style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < _etapas.length; i++)
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i < p.etapa
                            ? FotonsCores.ok
                            : (i == p.etapa ? FotonsCores.amarelo : FotonsCores.borda),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _etapas[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        color: i == p.etapa ? FotonsCores.texto : FotonsCores.textoMudo,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
