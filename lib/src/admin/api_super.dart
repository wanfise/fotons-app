import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../cliente/api.dart' show ErroApi;
import '../config.dart';

class Luz {
  Luz(this.chave, this.nome, this.cor, this.pendencias, this.texto, this.acesa);

  final String chave;
  final String nome;
  final String cor;
  final int pendencias;
  final String texto;
  final bool acesa;
}

class InicioSuper {
  InicioSuper({
    required this.nome,
    required this.luzes,
    required this.acesas,
    required this.metas,
    required this.contagens,
  });

  final String nome;
  final List<Luz> luzes;
  final int acesas;
  final Map<String, dynamic> metas;
  final Map<String, dynamic> contagens;

  factory InicioSuper.fromJson(Map<String, dynamic> j) {
    int n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    Map<String, dynamic> m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    return InicioSuper(
      nome: '${j['nome'] ?? ''}',
      luzes: [
        for (final l in (j['luzes'] as List? ?? const []))
          if (l is Map)
            Luz('${l['chave'] ?? ''}', '${l['nome'] ?? ''}', '${l['cor'] ?? ''}', n(l['pendencias']),
                '${l['texto'] ?? ''}', l['acesa'] == true || l['acesa'] == 1),
      ],
      acesas: n(j['acesas']),
      metas: m(j['metas']),
      contagens: m(j['contagens']),
    );
  }
}

/// API do super admin (/api/app/super). Guarda so o codigo do aparelho, apagado em 401.
class ApiSuper {
  static const _chave = 'super_token';

  static Uri _u(String caminho) =>
      Uri.parse('${AppConfig.base.value}/api/app/super/$caminho');

  static Future<String?> token() async {
    try {
      final p = await SharedPreferences.getInstance();
      final t = p.getString(_chave);
      return (t == null || t.isEmpty) ? null : t;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _guardar(String? t) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (t == null) {
        await p.remove(_chave);
      } else {
        await p.setString(_chave, t);
      }
    } catch (_) {}
  }

  static Map<String, dynamic> _json(http.Response r) {
    try {
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d is Map<String, dynamic> ? d : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static String? _msg(Map<String, dynamic> j) {
    final e = j['error'];
    return e is Map ? e['message']?.toString() : null;
  }

  static Future<void> entrar(String email, String senha) async {
    http.Response r;
    try {
      r = await http
          .post(
            _u('login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim(), 'password': senha}),
          )
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ErroApi('Sem conexão. Confira a internet e tente de novo.');
    }
    final j = _json(r);
    if (r.statusCode == 200 && j['token'] is String) {
      await _guardar(j['token'] as String);
      return;
    }
    if (r.statusCode == 403) {
      throw ErroApi(_msg(j) ?? 'Este acesso é só para o super admin.', status: 403);
    }
    throw ErroApi(_msg(j) ?? 'Não foi possível entrar agora.', status: r.statusCode);
  }

  static Future<InicioSuper> inicio() async {
    final t = await token();
    if (t == null) throw ErroApi('Entre de novo.', status: 401);
    http.Response r;
    try {
      r = await http
          .get(_u('inicio'), headers: {'Authorization': 'Bearer $t'})
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw ErroApi('Sem conexão. Puxe a tela para tentar de novo.');
    }
    if (r.statusCode == 401) {
      await _guardar(null);
      throw ErroApi('Sua sessão terminou. Entre de novo.', status: 401);
    }
    if (r.statusCode != 200) {
      throw ErroApi('A plataforma não respondeu agora (${r.statusCode}).', status: r.statusCode);
    }
    return InicioSuper.fromJson(_json(r));
  }

  static Future<void> sair() async {
    final t = await token();
    if (t != null) {
      try {
        await http
            .post(_u('logout'), headers: {'Authorization': 'Bearer $t'})
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    await _guardar(null);
  }
}
