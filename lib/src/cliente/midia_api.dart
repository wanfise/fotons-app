import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'api.dart';

/// Videos e aprovacoes do cliente (etapa 2). Devolve mapas simples da API /api/app/cliente.
class ApiMidia {
  static Uri _u(String c) => Uri.parse('${AppConfig.base.value}/api/app/cliente/$c');

  static Future<Map<String, dynamic>> _chamar(String metodo, String caminho, [Map<String, dynamic>? corpo]) async {
    final t = await ApiCliente.token();
    if (t == null) throw ErroApi('Entre de novo.', status: 401);
    final cab = {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
    http.Response r;
    try {
      r = metodo == 'GET'
          ? await http.get(_u(caminho), headers: cab).timeout(const Duration(seconds: 25))
          : await http
              .post(_u(caminho), headers: cab, body: jsonEncode(corpo ?? {}))
              .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ErroApi('Sem conexão. Confira a internet e tente de novo.');
    }
    Map<String, dynamic> j = {};
    try {
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      if (d is Map<String, dynamic>) j = d;
    } catch (_) {}
    if (r.statusCode == 401) {
      await ApiCliente.sair();
      throw ErroApi('Sua sessão terminou. Entre de novo.', status: 401);
    }
    if (r.statusCode >= 400) {
      final e = j['error'];
      throw ErroApi(e is Map ? '${e['message']}' : 'A plataforma não respondeu (${r.statusCode}).',
          status: r.statusCode);
    }
    return j;
  }

  static Future<List<Map<String, dynamic>>> videos() async {
    final j = await _chamar('GET', 'videos');
    return [for (final v in (j['videos'] as List? ?? const [])) Map<String, dynamic>.from(v as Map)];
  }

  static Future<Map<String, dynamic>> video(int id) => _chamar('GET', 'videos/$id');

  static Future<void> comentar(int id, String texto, {double? inicio}) =>
      _chamar('POST', 'videos/$id/comentar', {'texto': texto, if (inicio != null) 'inicio': inicio});

  static Future<void> decidir(int id, bool aprovar, String comentario) =>
      _chamar('POST', 'videos/$id/decidir', {'decisao': aprovar ? 'aprovar' : 'ajustar', 'comentario': comentario});

  static Future<List<Map<String, dynamic>>> aprovacoes() async {
    final j = await _chamar('GET', 'aprovacoes');
    return [for (final v in (j['aprovacoes'] as List? ?? const [])) Map<String, dynamic>.from(v as Map)];
  }

  static Future<void> responder(int id, bool aprovar, String comentario) =>
      _chamar('POST', 'aprovacoes/$id/${aprovar ? 'aprovar' : 'ajustar'}', {'comentario': comentario});
}
