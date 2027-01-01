import 'package:flutter/material.dart';

import 'pages/aparelho_page.dart';
import 'pages/animacao_page.dart';
import 'pages/config_page.dart';
import 'pages/diagnostico_page.dart';
import 'pages/plataforma_page.dart';
import 'theme.dart';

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
        return const PlataformaPage();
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
    final largura = MediaQuery.of(context).size.width;
    final largo = largura >= 800;
    // Leve: so a aba Plataforma fica sempre viva (para nao perder o login e a
    // rolagem). As outras so sao criadas quando abertas e liberadas ao sair.
    final corpo = Stack(
      children: [
        for (var i = 0; i < _abas.length; i++)
          Offstage(
            offstage: i != _indice,
            child: TickerMode(
              enabled: i == _indice,
              child: (i == 0 || i == _indice)
                  ? _pagina(i)
                  : const SizedBox.shrink(),
            ),
          ),
      ],
    );

    if (largo) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _indice,
                extended: largura >= 1100,
                backgroundColor: FotonsCores.painel,
                onDestinationSelected: (i) => setState(() => _indice = i),
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'FÓTONS',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      fontSize: 16,
                    ),
                  ),
                ),
                destinations: [
                  for (final a in _abas)
                    NavigationRailDestination(
                      icon: Icon(a.icone),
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
      body: SafeArea(child: corpo),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        backgroundColor: FotonsCores.painel,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: [
          for (final a in _abas)
            NavigationDestination(icon: Icon(a.icone), label: a.titulo),
        ],
      ),
    );
  }
}
