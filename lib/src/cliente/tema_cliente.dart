import 'package:flutter/material.dart';

import '../theme.dart';

/// Diz ao resto do app se o cliente ja entrou (a casca esconde o menu tecnico quando sim).
class ClienteSessao {
  static final logado = ValueNotifier<bool>(false);
}

/// Tema do cliente: tudo em amarelo da marca (sem o turquesa padrao do Material).
ThemeData temaCliente(ThemeData b) {
  const am = FotonsCores.amarelo;
  const suave = Color(0x33FFCB28);
  final cs = b.colorScheme.copyWith(
    primary: am,
    onPrimary: Colors.black,
    secondary: am,
    onSecondary: Colors.black,
    tertiary: am,
    primaryContainer: const Color(0xFF2E2710),
    onPrimaryContainer: am,
    secondaryContainer: suave,
    onSecondaryContainer: am,
    surfaceTint: Colors.transparent,
  );
  return b.copyWith(
    colorScheme: cs,
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: FotonsCores.painel,
      indicatorColor: suave,
      selectedIconTheme: IconThemeData(color: am),
      unselectedIconTheme: IconThemeData(color: FotonsCores.textoMudo),
      selectedLabelTextStyle: TextStyle(color: am, fontWeight: FontWeight.w700, fontSize: 13),
      unselectedLabelTextStyle: TextStyle(color: FotonsCores.textoMudo, fontSize: 13),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: FotonsCores.painel,
      indicatorColor: suave,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? am : FotonsCores.textoMudo),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? am : FotonsCores.textoMudo,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: Colors.black,
        backgroundColor: am,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: am)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: am, side: const BorderSide(color: am)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: am),
    inputDecorationTheme: const InputDecorationTheme(
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: am, width: 1.6)),
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: am),
  );
}

/// Contorno em espectro (a luz da marca) em volta de um cartao de destaque.
class BordaEspectro extends StatelessWidget {
  const BordaEspectro({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19.5),
        gradient: const LinearGradient(colors: FotonsCores.espectro),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: FotonsCores.painel,
          borderRadius: BorderRadius.circular(18),
        ),
        child: child,
      ),
    );
  }
}

/// Cartao de destaque (mesma assinatura do Painel) com contorno em espectro.
class PainelEspectro extends StatelessWidget {
  const PainelEspectro({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return BordaEspectro(child: Padding(padding: padding ?? const EdgeInsets.all(16), child: child));
  }
}

/// Marca no topo do menu lateral do computador.
class MarcaMenu extends StatelessWidget {
  const MarcaMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('FÓTONS',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 2, color: FotonsCores.texto)),
          const Text('STUDIOS',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11, letterSpacing: 4, color: FotonsCores.textoMudo)),
          const SizedBox(height: 10),
          Container(
            height: 3,
            width: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: const LinearGradient(colors: FotonsCores.espectro),
            ),
          ),
        ],
      ),
    );
  }
}
