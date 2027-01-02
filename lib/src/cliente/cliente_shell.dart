import 'package:flutter/material.dart';

import '../theme.dart';
import 'inicio_page.dart';
import 'tema_cliente.dart';
import 'videos_page.dart';

/// Abas do cliente: Inicio, Videos e Aprovacoes. Cada aba so carrega quando aberta.
class ClienteShell extends StatefulWidget {
  const ClienteShell({super.key, required this.onSair});

  final VoidCallback onSair;

  @override
  State<ClienteShell> createState() => _ClienteShellState();
}

class _ClienteShellState extends State<ClienteShell> {
  int _i = 0;
  final _abertas = <int>{0};

  Widget _aba(int i) {
    switch (i) {
      case 0:
        return InicioPage(onSair: widget.onSair, aoAbrir: (x) => setState(() => _ir(x)));
      case 1:
        return VideosPage(aoSair: widget.onSair);
      default:
        return AprovacoesPage(aoSair: widget.onSair);
    }
  }

  void _ir(int x) {
    _i = x;
    _abertas.add(x);
  }

  @override
  Widget build(BuildContext context) {
    final largo = MediaQuery.of(context).size.width >= 800;
    final corpo = IndexedStack(
      index: _i,
      children: [for (var k = 0; k < 3; k++) _abertas.contains(k) ? _aba(k) : const SizedBox.shrink()],
    );
    const itens = [
      (Icons.home_outlined, 'Início'),
      (Icons.play_circle_outline, 'Vídeos'),
      (Icons.task_alt_outlined, 'Aprovações'),
    ];
    if (largo) {
      return Row(children: [
        NavigationRail(
          selectedIndex: _i,
          onDestinationSelected: (x) => setState(() => _ir(x)),
          extended: true,
          minExtendedWidth: 210,
          leading: const MarcaMenu(),
          destinations: [for (final t in itens) NavigationRailDestination(icon: Icon(t.$1), label: Text(t.$2))],
        ),
        const VerticalDivider(width: 1, color: FotonsCores.borda),
        Expanded(child: corpo),
      ]);
    }
    return Column(children: [
      Expanded(child: corpo),
      NavigationBar(
        height: 60,
        selectedIndex: _i,
        onDestinationSelected: (x) => setState(() => _ir(x)),
        destinations: [for (final t in itens) NavigationDestination(icon: Icon(t.$1), label: t.$2)],
      ),
    ]);
  }
}
