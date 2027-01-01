import 'package:flutter/material.dart';

/// Identidade Fotons: fundo escuro, texto claro, amarelo #FFCB28 e espectro so em contornos e luz.
class FotonsCores {
  static const fundo = Color(0xFF080A0E);
  static const painel = Color(0xFF10121A);
  static const painel2 = Color(0xFF11141A);
  static const borda = Color(0xFF232833);
  static const texto = Color(0xFFF0F2F7);
  static const textoSuave = Color(0xFFCFD5E0);
  static const textoMudo = Color(0xFF8F98AB);
  static const amarelo = Color(0xFFFFCB28);
  static const ok = Color(0xFF22E06F);
  static const aviso = Color(0xFFFF7A00);
  static const erro = Color(0xFFFF3797);

  static const espectro = <Color>[
    Color(0xFFFF7A00),
    Color(0xFFFFCB28),
    Color(0xFF22E06F),
    Color(0xFF00C8FF),
    Color(0xFF7158FF),
    Color(0xFFD83BFF),
    Color(0xFFFF3797),
  ];
}

ThemeData temaFotons() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: FotonsCores.fundo,
    colorScheme: const ColorScheme.dark(
      primary: FotonsCores.amarelo,
      surface: FotonsCores.painel,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: FotonsCores.fundo,
      foregroundColor: FotonsCores.texto,
      elevation: 0,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: FotonsCores.texto,
      displayColor: FotonsCores.texto,
    ),
  );
}

/// Caixa com borda fina, usada em todas as telas.
class Painel extends StatelessWidget {
  const Painel({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FotonsCores.painel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FotonsCores.borda),
      ),
      child: child,
    );
  }
}
