import 'dart:async';

import 'package:flutter/material.dart';

import 'pages/aparelho_page.dart';
import 'pages/animacao_page.dart';
import 'pages/config_page.dart';
import 'pages/diagnostico_page.dart';
import 'cliente/entrada_page.dart';
import 'cliente/tema_cliente.dart';
import 'config.dart';
import 'theme.dart';
import 'update.dart';

class FotonsApp extends StatelessWidget {
  const FotonsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fótons Studios',
      debugShowCheckedModeBanner: false,
      theme: temaFotons(),
      home: const Casca(),
    );
  }
}

class _Aba {
  const _Aba(this.titulo, this.icone);

  final String titulo;
  final IconData icone;
}

/// Menu lateral em telas largas (tablet, computador) e barra inferior no celular.
class Casca extends StatefulWidget {
  const Casca({super.key});

  @override
  State<Casca> createState() => _CascaState();
}

class _CascaState extends State<Casca> {
  int _indice = 0;
  Timer? _timerAtualizar;
  final _chaveCorpo = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Atualizacao automatica: confere pouco depois de abrir, baixa em segundo
    // plano e so pede para instalar quando o arquivo ja estiver pronto.
    _timerAtualizar = Timer(const Duration(seconds: 12), _atualizarSozinho);
  }

  @override
  void dispose() {
    _timerAtualizar?.cancel();
    super.dispose();
  }

  // No celular o menu do app fica escondido: uma aba fina na borda esquerda abre a lista.
  void _abrirMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: FotonsCores.painel,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < _abas.length; i++)
              ListTile(
                leading: Icon(_abas[i].icone),
                title: Text(_abas[i].titulo),
                selected: i == _indice,
                onTap: () {
                  Navigator.pop(c);
                  setState(() => _indice = i);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _atualizarSozinho() async {
    try {
      if (!Atualizador.instalaSozinho) return;
      if (!await AppConfig.atualizacaoAuto()) return;
      final i = await Atualizador.verificar();
      if (!i.temNova) return;
      final arquivo = await Atualizador.baixar(i, (_) {});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(minutes: 30),
          content: Text('Atualização ${i.nova} pronta para instalar.'),
          action: SnackBarAction(
            label: 'Instalar agora',
            onPressed: () => Atualizador.instalar(arquivo),
          ),
        ),
      );
    } catch (_) {}
  }

  static const _abas = <_Aba>[
    _Aba('Plataforma', Icons.dashboard_outlined),
    _Aba('Diagnóstico', Icons.monitor_heart_outlined),
    _Aba('Aparelho', Icons.devices_outlined),
    _Aba('Animação', Icons.auto_awesome_outlined),
    _Aba('Config', Icons.tune),
  ];

  Widget _pagina(int i) {
    switch (i) {
      case 0:
        return const EntradaPage();
      case 1:
        return const DiagnosticoPage();
      case 2:
        return const AparelhoPage();
      case 3:
        return const AnimacaoPage();
      default:
        return const ConfigPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ClienteSessao.logado,
      builder: (context, logado, _) => _montar(context, logado),
    );
  }

  Widget _montar(BuildContext context, bool logado) {
    final idx = logado ? 0 : _indice;
    final largura = MediaQuery.of(context).size.width;
    final largo = largura >= 800;
    // Leve: so a aba Plataforma fica sempre viva (para nao perder o login e a
    // rolagem). As outras so sao criadas quando abertas e liberadas ao sair.
    final corpo = Stack(
      key: _chaveCorpo,
      children: [
        for (var i = 0; i < _abas.length; i++)
          Offstage(
            offstage: i != idx,
            child: TickerMode(
              enabled: i == idx,
              child: (i == 0 || i == idx)
                  ? _pagina(i)
                  : const SizedBox.shrink(),
            ),
          ),
      ],
    );

    if (logado) {
      // Cliente logado: so o menu do cliente (Inicio, Videos, Aprovacoes), sem as abas tecnicas.
      return Scaffold(body: SafeArea(child: corpo));
    }

    if (largo) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _indice,
                extended: false,
                minWidth: 52,
                labelType: NavigationRailLabelType.none,
                backgroundColor: FotonsCores.painel,
                onDestinationSelected: (i) => setState(() => _indice = i),
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'F',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: Color(0xFFFFCB28),
                    ),
                  ),
                ),
                destinations: [
                  for (final a in _abas)
                    NavigationRailDestination(
                      icon: Tooltip(message: a.titulo, child: Icon(a.icone)),
                      label: Text(a.titulo),
                    ),
                ],
              ),
              const VerticalDivider(width: 1, color: FotonsCores.borda),
              Expanded(child: corpo),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: corpo),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _abrirMenu,
                  child: SizedBox(
                    width: 26,
                    height: 72,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 14,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: Color(0x88FFCB28),
                          borderRadius: BorderRadius.horizontal(right: Radius.circular(10)),
                        ),
                        child: const Icon(Icons.chevron_right, size: 14, color: Colors.black),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
