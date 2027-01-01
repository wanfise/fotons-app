import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../checks.dart';
import '../config.dart';
import '../theme.dart';

class DiagnosticoPage extends StatefulWidget {
  const DiagnosticoPage({super.key});

  @override
  State<DiagnosticoPage> createState() => _DiagnosticoPageState();
}

class _DiagnosticoPageState extends State<DiagnosticoPage> {
  final Map<String, Resultado> _res = {};
  bool _rodando = false;

  Future<void> _rodar() async {
    if (_rodando) return;
    final base = AppConfig.base.value;
    setState(() {
      _rodando = true;
      _res.clear();
      for (final t in testes) {
        _res[t.id] = const Resultado(Estado.rodando);
      }
    });
    await Future.wait(testes.map((t) async {
      final r = await executar(t, base);
      if (!mounted) return;
      setState(() => _res[t.id] = r);
    }));
    if (mounted) setState(() => _rodando = false);
  }

  String _relatorio() {
    final b = StringBuffer('Fótons App - diagnóstico\n');
    b.writeln('Base: ${AppConfig.base.value}');
    for (final t in testes) {
      final r = _res[t.id];
      b.writeln(
        '${t.titulo}: ${r == null ? "não testado" : r.estado.name} '
        '${r?.status ?? ""} ${r?.ms != null ? "${r!.ms} ms" : ""} ${r?.detalhe ?? ""}',
      );
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final feitos = _res.values
        .where((r) => r.estado != Estado.rodando && r.estado != Estado.parado)
        .toList();
    final oks = feitos.where((r) => r.estado == Estado.ok).length;
    final falhas = feitos.where((r) => r.estado == Estado.falha).length;

    final grupos = <String>[];
    for (final t in testes) {
      if (!grupos.contains(t.grupo)) grupos.add(t.grupo);
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Diagnóstico da plataforma',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<String>(
          valueListenable: AppConfig.base,
          builder: (_, b, __) => Text(
            b,
            style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 13),
          ),
        ),
        const SizedBox(height: 16),
        Painel(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  feitos.isEmpty
                      ? 'Toque em "Testar agora" para chamar cada endereço.'
                      : '$oks de ${testes.length} funcionando'
                          '${falhas > 0 ? " · $falhas com falha" : ""}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: falhas > 0
                        ? FotonsCores.erro
                        : (feitos.length == testes.length && oks == testes.length
                            ? FotonsCores.ok
                            : FotonsCores.texto),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _rodando ? null : _rodar,
                icon: _rodando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(_rodando ? 'Testando' : 'Testar agora'),
              ),
            ],
          ),
        ),
        for (final g in grupos) ...[
          Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 8),
            child: Text(
              g.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                letterSpacing: 2,
                color: FotonsCores.textoMudo,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final t in testes.where((t) => t.grupo == g))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Linha(teste: t, resultado: _res[t.id]),
            ),
        ],
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _res.isEmpty
              ? null
              : () async {
                  await Clipboard.setData(ClipboardData(text: _relatorio()));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Relatório copiado')),
                  );
                },
          icon: const Icon(Icons.copy),
          label: const Text('Copiar relatório'),
        ),
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.teste, required this.resultado});

  final Teste teste;
  final Resultado? resultado;

  @override
  Widget build(BuildContext context) {
    final r = resultado;
    Widget icone;
    Color cor = FotonsCores.textoMudo;
    switch (r?.estado ?? Estado.parado) {
      case Estado.ok:
        icone = const Icon(Icons.check_circle, color: FotonsCores.ok);
        cor = FotonsCores.ok;
        break;
      case Estado.aviso:
        icone = const Icon(Icons.warning_amber_rounded, color: FotonsCores.aviso);
        cor = FotonsCores.aviso;
        break;
      case Estado.falha:
        icone = const Icon(Icons.cancel, color: FotonsCores.erro);
        cor = FotonsCores.erro;
        break;
      case Estado.rodando:
        icone = const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
        break;
      case Estado.parado:
        icone = const Icon(Icons.circle_outlined, color: FotonsCores.textoMudo);
        break;
    }
    return Painel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          icone,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teste.titulo,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  r == null || r.detalhe.isEmpty ? teste.dica : r.detalhe,
                  style: const TextStyle(
                    color: FotonsCores.textoMudo,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (r?.status != null || r?.ms != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (r?.status != null)
                  Text(
                    'HTTP ${r!.status}',
                    style: TextStyle(color: cor, fontWeight: FontWeight.w700),
                  ),
                if (r?.ms != null)
                  Text(
                    '${r!.ms} ms',
                    style: const TextStyle(
                      color: FotonsCores.textoMudo,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
