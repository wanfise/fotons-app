import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config.dart';
import '../theme.dart';
import '../update.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  late final TextEditingController _ctl =
      TextEditingController(text: AppConfig.base.value);

  String _versao = '...';
  InfoVersao? _info;
  bool _ocupado = false;
  double? _progresso;
  String _msg = '';
  String? _pasta;
  bool _auto = true;

  bool get _computador =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  @override
  void initState() {
    super.initState();
    if (_computador) {
      AppConfig.pastaSalva().then((p) {
        if (mounted) setState(() => _pasta = p);
      });
    }
    AppConfig.atualizacaoAuto().then((v) {
      if (mounted) setState(() => _auto = v);
    });
    PackageInfo.fromPlatform().then((p) {
      if (mounted) setState(() => _versao = 'Versão ${p.version} (build ${p.buildNumber})');
    }).catchError((_) {});
  }

  Future<void> _verificar() async {
    setState(() {
      _ocupado = true;
      _msg = 'Verificando...';
      _info = null;
    });
    try {
      final i = await Atualizador.verificar();
      if (!mounted) return;
      setState(() {
        _info = i;
        _msg = i.temNova
            ? 'Tem atualização: versão ${i.nova}.'
            : 'Você já está na versão mais nova.';
      });
    } catch (e) {
      if (mounted) setState(() => _msg = 'Não consegui verificar agora. Confira a internet e tente de novo.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _atualizar() async {
    final i = _info;
    if (i == null) return;
    setState(() {
      _ocupado = true;
      _progresso = 0;
      _msg = 'Baixando a atualização...';
    });
    try {
      await Atualizador.atualizar(i, (p) {
        if (mounted) setState(() => _progresso = p);
      });
      if (mounted) {
        setState(() => _msg = 'Pronto. Siga a tela de instalação do aparelho.');
      }
    } catch (e) {
      if (mounted) setState(() => _msg = 'Não deu para atualizar: $e');
    } finally {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _progresso = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Configuração',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Painel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Endereço base da plataforma',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text(
                'O padrão é a produção pública. O sandbox é protegido por chave '
                'de acesso e responde 403 para o app.',
                style: TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: AppConfig.basepadrao,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton(
                    onPressed: () async {
                      await AppConfig.salvar(_ctl.text);
                      _ctl.text = AppConfig.base.value;
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Endereço salvo')),
                      );
                    },
                    child: const Text('Salvar'),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      await AppConfig.salvar(AppConfig.basepadrao);
                      _ctl.text = AppConfig.base.value;
                    },
                    child: const Text('Restaurar padrão'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_computador) ...[
          const SizedBox(height: 16),
          Painel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pasta dos downloads',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  _pasta ?? 'Nenhuma pasta escolhida. O app pergunta na hora de salvar o primeiro arquivo.',
                  style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    final n = await AppConfig.pastaDownloads(trocar: true);
                    if (mounted && n != null) setState(() => _pasta = n);
                  },
                  child: Text(_pasta == null ? 'Escolher pasta' : 'Trocar pasta'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Painel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Atualizações',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                _versao,
                style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
              ),
              if (Atualizador.instalaSozinho)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Atualizar automaticamente'),
                  subtitle: Text(
                    _auto
                        ? 'O app confere e baixa a nova versão sozinho, aos poucos. Você só confirma a instalação.'
                        : 'Desligado: só atualiza quando você clicar em verificar e atualizar.',
                    style: const TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                  ),
                  value: _auto,
                  onChanged: (v) {
                    setState(() => _auto = v);
                    AppConfig.definirAtualizacaoAuto(v);
                  },
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton(
                    onPressed: _ocupado ? null : _verificar,
                    child: const Text('Verificar atualizações'),
                  ),
                  if (_info != null && _info!.temNova && Atualizador.instalaSozinho)
                    FilledButton(
                      onPressed: _ocupado ? null : _atualizar,
                      child: const Text('Atualizar aplicativo'),
                    ),
                ],
              ),
              if (_progresso != null) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(value: _progresso),
              ],
              if (_msg.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(_msg, style: const TextStyle(height: 1.4)),
              ],
              if (_info != null && _info!.temNova && !Atualizador.instalaSozinho)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'No iPhone e iPad a instalação da nova versão é feita pela Apple.',
                    style: TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Painel(
          child: Text(
            'Fótons App\n'
            'Um código só para Android, iOS, iPad, tablets, Windows e Mac.',
            style: TextStyle(color: FotonsCores.textoMudo, height: 1.5),
          ),
        ),
      ],
    );
  }
}
