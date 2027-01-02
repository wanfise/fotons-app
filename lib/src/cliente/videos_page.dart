import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../theme.dart';
import 'api.dart';
import 'midia_api.dart';

String _tempo(num s) {
  final t = s.toInt();
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

Color _corEstado(String e) => e == 'pending' || e == 'aguardando'
    ? FotonsCores.amarelo
    : (e == 'adjustment' || e == 'ajuste' ? FotonsCores.aviso : FotonsCores.ok);

String _txtAprov(String e) =>
    e == 'aguardando' ? 'Aguardando sua aprovação' : (e == 'ajuste' ? 'Alteração em andamento' : 'Aprovado');

/// Pede o texto do ajuste. Devolve null se a pessoa cancelar.
Future<String?> _pedirTexto(BuildContext c, String titulo, String dica) async {
  final ctl = TextEditingController();
  final r = await showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: TextField(controller: ctl, maxLines: 5, minLines: 3, decoration: InputDecoration(hintText: dica)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: const Text('Enviar')),
      ],
    ),
  );
  ctl.dispose();
  return r;
}

void _aviso(BuildContext c, String t) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

/// Base das listas: carrega, puxa para atualizar e trata erro e sessao vencida.
class _Lista extends StatefulWidget {
  const _Lista({required this.titulo, required this.carregar, required this.linha, required this.aoSair});

  final String titulo;
  final Future<List<Map<String, dynamic>>> Function() carregar;
  final Widget Function(BuildContext, Map<String, dynamic>, Future<void> Function()) linha;
  final VoidCallback aoSair;

  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  List<Map<String, dynamic>>? _d;
  String? _erro;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _ir();
  }

  Future<void> _ir() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final d = await widget.carregar();
      if (mounted) setState(() => _d = d);
    } on ErroApi catch (e) {
      if (e.status == 401) {
        widget.aoSair();
        return;
      }
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) {
      return Center(
        child: _carregando
            ? const CircularProgressIndicator()
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_erro ?? 'Não foi possível carregar.'),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: _ir, child: const Text('Tentar de novo')),
              ]),
      );
    }
    return RefreshIndicator(
      onRefresh: _ir,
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
                  Text(widget.titulo, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  if (d.isEmpty)
                    const Painel(child: Text('Nada por aqui ainda.', style: TextStyle(color: FotonsCores.textoMudo)))
                  else
                    for (final x in d)
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: widget.linha(context, x, _ir)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VideosPage extends StatelessWidget {
  const VideosPage({super.key, required this.aoSair});

  final VoidCallback aoSair;

  @override
  Widget build(BuildContext context) {
    return _Lista(
      titulo: 'Vídeos',
      carregar: ApiMidia.videos,
      aoSair: aoSair,
      linha: (c, v, recarregar) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.of(c).push(MaterialPageRoute<void>(
              builder: (_) => VideoDetalhePage(id: v['id'] as int, aoSair: aoSair)));
          await recarregar();
        },
        child: Painel(
          child: Row(children: [
            Icon(Icons.play_circle_outline, color: _corEstado('${v['estado']}'), size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${v['titulo']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  '${v['estado_txt']} · versão ${v['versao']}'
                  '${(v['duracao'] as int) > 0 ? ' · ${_tempo(v['duracao'] as int)}' : ''}'
                  '${v['projeto'] != null ? ' · ${v['projeto']}' : ''}',
                  style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                ),
              ]),
            ),
            const Icon(Icons.chevron_right, color: FotonsCores.textoMudo),
          ]),
        ),
      ),
    );
  }
}

class AprovacoesPage extends StatelessWidget {
  const AprovacoesPage({super.key, required this.aoSair});

  final VoidCallback aoSair;

  @override
  Widget build(BuildContext context) {
    return _Lista(
      titulo: 'Aprovações',
      carregar: ApiMidia.aprovacoes,
      aoSair: aoSair,
      linha: (c, a, recarregar) {
        final est = '${a['estado']}';
        final video = a['tipo'] == 'video';
        Future<void> agir(bool aprovar) async {
          String coment = '';
          if (!aprovar) {
            final t = await _pedirTexto(c, 'O que precisa mudar?', 'Escreva o ajuste');
            if (t == null) return;
            if (t.isEmpty) {
              if (c.mounted) _aviso(c, 'Conte o que precisa mudar.');
              return;
            }
            coment = t;
          }
          try {
            await ApiMidia.responder(a['id'] as int, aprovar, coment);
            if (c.mounted) _aviso(c, aprovar ? 'Aprovado.' : 'Pedido de ajuste enviado.');
            await recarregar();
          } on ErroApi catch (e) {
            if (e.status == 401) {
              aoSair();
            } else if (c.mounted) {
              _aviso(c, e.mensagem);
            }
          }
        }

        return Painel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(video ? Icons.play_circle_outline : Icons.description_outlined, color: _corEstado(est)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a['titulo']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Text('${video ? 'Vídeo' : 'Roteiro'} · versão ${a['versao']} · ${_txtAprov(est)}',
                      style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12)),
                ]),
              ),
              if (video)
                TextButton(
                  onPressed: () async {
                    await Navigator.of(c).push(MaterialPageRoute<void>(
                        builder: (_) => VideoDetalhePage(id: a['item_id'] as int, aoSair: aoSair)));
                    await recarregar();
                  },
                  child: const Text('Assistir'),
                ),
            ]),
            if (est == 'aguardando') ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: FilledButton(onPressed: () => agir(true), child: const Text('Aprovar'))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton(onPressed: () => agir(false), child: const Text('Pedir ajuste'))),
              ]),
            ],
          ]),
        );
      },
    );
  }
}

class VideoDetalhePage extends StatefulWidget {
  const VideoDetalhePage({super.key, required this.id, required this.aoSair});

  final int id;
  final VoidCallback aoSair;

  @override
  State<VideoDetalhePage> createState() => _VideoDetalhePageState();
}

class _VideoDetalhePageState extends State<VideoDetalhePage> {
  Map<String, dynamic>? _v;
  String? _erro;
  VideoPlayerController? _pl;
  bool _semPlayer = false;
  bool _marcar = false;
  final _txt = TextEditingController();
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _pl?.dispose();
    _txt.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final v = await ApiMidia.video(widget.id);
      if (!mounted) return;
      setState(() => _v = v);
      final url = v['url'];
      if (url is String && _pl == null) {
        final c = VideoPlayerController.networkUrl(Uri.parse(url));
        _pl = c;
        try {
          await c.initialize();
          if (mounted) setState(() {});
        } catch (_) {
          if (mounted) setState(() => _semPlayer = true);
        }
      }
    } on ErroApi catch (e) {
      if (e.status == 401) {
        widget.aoSair();
        if (mounted) Navigator.of(context).pop();
        return;
      }
      if (mounted) setState(() => _erro = e.mensagem);
    }
  }

  Future<void> _acao(Future<void> Function() f, String ok) async {
    setState(() => _ocupado = true);
    try {
      await f();
      if (mounted) _aviso(context, ok);
      final p = _pl;
      _pl = null;
      await p?.dispose();
      await _carregar();
    } on ErroApi catch (e) {
      if (e.status == 401) {
        widget.aoSair();
        if (mounted) Navigator.of(context).pop();
      } else if (mounted) {
        _aviso(context, e.mensagem);
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _decidir(bool aprovar) async {
    String coment = '';
    if (!aprovar) {
      final t = await _pedirTexto(context, 'O que precisa mudar?', 'Escreva o ajuste');
      if (t == null) return;
      if (t.isEmpty) {
        if (mounted) _aviso(context, 'Conte o que precisa mudar.');
        return;
      }
      coment = t;
    }
    await _acao(() => ApiMidia.decidir(widget.id, aprovar, coment),
        aprovar ? 'Vídeo aprovado.' : 'Correções enviadas para a edição.');
  }

  Future<void> _comentar() async {
    final t = _txt.text.trim();
    if (t.isEmpty) return;
    final ponto = _marcar && _pl != null && _pl!.value.isInitialized
        ? _pl!.value.position.inMilliseconds / 1000.0
        : null;
    await _acao(() => ApiMidia.comentar(widget.id, t, inicio: ponto), 'Comentário enviado.');
    _txt.clear();
  }

  @override
  Widget build(BuildContext context) {
    final v = _v;
    return Scaffold(
      appBar: AppBar(title: Text(v == null ? 'Vídeo' : '${v['titulo']}'), toolbarHeight: 44),
      body: v == null
          ? Center(child: _erro != null ? Text(_erro!) : const CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _player(),
                      const SizedBox(height: 14),
                      Painel(
                        child: Row(children: [
                          Icon(Icons.circle, size: 12, color: _corEstado('${v['estado']}')),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text('${v['estado_txt']} · versão ${v['versao']}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                      if (v['estado'] == 'pending') ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _ocupado ? null : () => _decidir(true),
                              child: const Text('Aprovar vídeo'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _ocupado ? null : () => _decidir(false),
                              child: const Text('Pedir ajuste'),
                            ),
                          ),
                        ]),
                      ],
                      const SizedBox(height: 22),
                      const Text('Comentários', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      if ((v['comentarios'] as List).isEmpty)
                        const Text('Nenhum comentário ainda.', style: TextStyle(color: FotonsCores.textoMudo)),
                      for (final c in (v['comentarios'] as List))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Painel(
                            padding: const EdgeInsets.all(12),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(
                                '${c['autor']}${c['inicio'] != null ? ' · em ${_tempo(c['inicio'] as num)}' : ''}',
                                style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text('${c['texto']}'),
                            ]),
                          ),
                        ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _txt,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(labelText: 'Escreva um comentário', border: OutlineInputBorder()),
                      ),
                      Row(children: [
                        if (_pl != null && _pl!.value.isInitialized)
                          Expanded(
                            child: CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: _marcar,
                              onChanged: (x) => setState(() => _marcar = x ?? false),
                              title: const Text('Marcar neste ponto do vídeo', style: TextStyle(fontSize: 13)),
                            ),
                          )
                        else
                          const Spacer(),
                        FilledButton.tonal(
                          onPressed: _ocupado ? null : _comentar,
                          child: const Text('Enviar'),
                        ),
                      ]),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _player() {
    final c = _pl;
    if (c == null || _semPlayer) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(color: FotonsCores.painel, borderRadius: BorderRadius.circular(18)),
          child: Text(
            _semPlayer ? 'Não foi possível tocar este vídeo agora.' : 'Este vídeo ainda não tem arquivo para assistir aqui.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: FotonsCores.textoMudo),
          ),
        ),
      );
    }
    if (!c.value.isInitialized) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(color: FotonsCores.painel, borderRadius: BorderRadius.circular(18)),
          child: const CircularProgressIndicator(),
        ),
      );
    }
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
      ),
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: c,
        builder: (_, val, __) => Row(children: [
          IconButton(
            icon: Icon(val.isPlaying ? Icons.pause : Icons.play_arrow),
            onPressed: () => val.isPlaying ? c.pause() : c.play(),
          ),
          Text(_tempo(val.position.inSeconds), style: const TextStyle(fontSize: 12)),
          Expanded(
            child: Slider(
              value: val.position.inMilliseconds.clamp(0, val.duration.inMilliseconds).toDouble(),
              max: val.duration.inMilliseconds > 0 ? val.duration.inMilliseconds.toDouble() : 1.0,
              onChanged: (x) => c.seekTo(Duration(milliseconds: x.toInt())),
            ),
          ),
          Text(_tempo(val.duration.inSeconds), style: const TextStyle(fontSize: 12)),
        ]),
      ),
    ]);
  }
}
