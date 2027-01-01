import 'dart:io' show Directory;

import 'package:file_selector/file_selector.dart';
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

  /// Pasta do computador onde os downloads sao gravados. So pergunta na hora
  /// de salvar um arquivo (e so na primeira vez, ou quando a pessoa pedir para trocar).
  static Future<String?> pastaDownloads({bool trocar = false}) async {
    try {
      final p = await SharedPreferences.getInstance();
      final atual = p.getString('pasta_downloads');
      final valida = atual != null && Directory(atual).existsSync();
      if (!trocar && valida) return atual;
      final nova = await getDirectoryPath(confirmButtonText: 'Usar esta pasta');
      if (nova != null) {
        await p.setString('pasta_downloads', nova);
        return nova;
      }
      return valida ? atual : null;
    } catch (_) {
      return null;
    }
  }

  /// Atualizacao automatica (padrao: ligada). Baixa sozinha e pede para instalar.
  static Future<bool> atualizacaoAuto() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool('atualizacao_auto') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> definirAtualizacaoAuto(bool v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('atualizacao_auto', v);
    } catch (_) {}
  }

  static Future<String?> pastaSalva() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getString('pasta_downloads');
    } catch (_) {
      return null;
    }
  }
}
