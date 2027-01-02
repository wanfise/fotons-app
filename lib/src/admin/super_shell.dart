import 'package:flutter/material.dart';

import '../cliente/tema_cliente.dart';
import '../theme.dart';
import 'super_inicio_page.dart';

/// Menu unico do super admin: lateral no computador, barra inferior no celular.
class SuperShell extends StatefulWidget {
  const SuperShell({super.key, required this.onSair});

  final VoidCallback onSair;

  @override
  State<SuperShell> createState() => _SuperShellState();
}

class _SuperShellState extends State<SuperShell> {
  int _i = 0;
  final _abertas = <int>{0};

  static const _itens = [
    (Icons.home_outlined, 'Início'),
    (Icons.task_alt_outlined, 'Aprovações'),
    (Icons.people_outline, 'Clientes'),
    (Icons.payments_outlined, 'Financeiro'),
  ];

  Widget _aba(int i) {
    if (i == 0) return SuperInicioPage(onSair: widget.onSair);
    return _EmBreve(titulo: _itens[i].$2);
  }

  @override
  Widget build(BuildContext context) {
    final largo = MediaQuery.of(context).size.width >= 800;
    final corpo = IndexedStack(
      index: _i,
      children: [for (var k = 0; k < _itens.length; k++) (_abertas.contains(k) ? _aba(k) : const SizedBox.shrink())],
    );
    if (largo) {
      return Row(children: [
        NavigationRail(
          selectedIndex: _i,
          onDestinationSelected: (x) => setState(() {
          _i = x;
          _abertas.add(x);
        }),
          extended: true,
          minExtendedWidth: 210,
          leading: const MarcaMenu(),
          destinations: [for (final t in _itens) NavigationRailDestination(icon: Icon(t.$1), label: Text(t.$2))],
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
        onDestinationSelected: (x) => setState(() {
          _i = x;
          _abertas.add(x);
        }),
        destinations: [for (final t in _itens) NavigationDestination(icon: Icon(t.$1), label: t.$2)],
      ),
    ]);
  }
}

class _EmBreve extends StatelessWidget {
  const _EmBreve({required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(titulo, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Em breve', style: TextStyle(color: FotonsCores.textoMudo)),
          ],
        ),
      ),
    );
  }
}
