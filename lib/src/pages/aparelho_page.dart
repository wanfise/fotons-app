import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

class AparelhoPage extends StatelessWidget {
  const AparelhoPage({super.key});

  String _classe(double w) {
    if (w < 600) return 'Celular';
    if (w < 1024) return 'Tablet / iPad';
    return 'Computador';
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final linhas = <MapEntry<String, String>>[
      MapEntry('Plataforma', kIsWeb ? 'Navegador (web)' : defaultTargetPlatform.name),
      MapEntry('Tipo de tela', _classe(w)),
      MapEntry('Tamanho', '${w.toStringAsFixed(0)} x ${mq.size.height.toStringAsFixed(0)}'),
      MapEntry('Densidade de pixels', mq.devicePixelRatio.toStringAsFixed(2)),
      MapEntry('Orientação', mq.orientation == Orientation.portrait ? 'Retrato' : 'Paisagem'),
      MapEntry('Tema do sistema', mq.platformBrightness == Brightness.dark ? 'Escuro' : 'Claro'),
      MapEntry('Escala de texto', mq.textScaler.scale(10).toStringAsFixed(2)),
      MapEntry('Modo', kReleaseMode ? 'Release' : (kProfileMode ? 'Profile' : 'Debug')),
      if (!kIsWeb) MapEntry('Sistema', Platform.operatingSystemVersion),
      if (!kIsWeb) MapEntry('Idioma', Platform.localeName),
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Este aparelho',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Confere se o app reconhece o tamanho e o sistema certos em cada plataforma.',
          style: TextStyle(color: FotonsCores.textoMudo, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Painel(
          child: Column(
            children: [
              for (var i = 0; i < linhas.length; i++) ...[
                if (i > 0) const Divider(height: 20, color: FotonsCores.borda),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        linhas[i].key,
                        style: const TextStyle(color: FotonsCores.textoMudo),
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: Text(
                        linhas[i].value,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
