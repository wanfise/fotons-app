import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Enderecos usados pelos testes. O endereco base pode ser trocado na aba Config.
class AppConfig {
  // Producao: as paginas publicas respondem sem login.
  static const String basepadrao =
      'https://fotonsstudios.com.br/fotons-studios-platform';
  static const String crm = 'https://crm.fotonsstudios.com.br';
  static const String midia = 'https://media.fotonsstudios.com.br';

  static final ValueNotifier<String> base = ValueNotifier<String>(basepadrao);

  static Future<void> carregar() async {
    try {
      final p = await SharedPreferences.getInstance();
      final salvo = p.getString('base');
      if (salvo != null && salvo.isNotEmpty) base.value = salvo;
    } catch (_) {}
  }

  static Future<void> salvar(String valor) async {
    var v = valor.trim();
    while (v.endsWith('/')) {
      v = v.substring(0, v.length - 1);
    }
    if (v.isEmpty) v = basepadrao;
    base.value = v;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('base', v);
    } catch (_) {}
  }
}
