import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class ErroApi implements Exception {
  ErroApi(this.mensagem, {this.status = 0});

  final String mensagem;
  final int status;

  @override
  String toString() => mensagem;
}

class Pendente {
  Pendente(this.tipo, this.id, this.titulo, this.versao, this.duracao, this.em);

  final String tipo;
  final int id;
  final String titulo;
  final int versao;
  final int duracao;
  final String em;

  bool get eVideo => tipo == 'video';
}

class Projeto {
  Projeto(this.nome, this.etapa, this.frase);

  final String nome;
  final int etapa;
  final String frase;
}

class Entrega {
  Entrega(this.titulo, this.em, this.projeto);

  final String titulo;
  final String em;
  final String? projeto;
}

class Inicio {
  Inicio({
    required this.nome,
    required this.pendentes,
    required this.projetos,
    required this.entregas,
    this.proximoTitulo,
    this.proximoInicio,
    this.proximoProjeto,
    this.plano,
    this.porMes = 0,
    this.aprovadosNoMes = 0,
    this.vence,
  });

  final String nome;
  final List<Pendente> pendentes;
  final List<Projeto> projetos;
  final List<Entrega> entregas;
  final String? proximoTitulo;
  final String? proximoInicio;
  final String? proximoProjeto;
  final String? plano;
  final int porMes;
  final int aprovadosNoMes;
  final String? vence;

  bool get temAssinatura => plano != null || porMes > 0;

  factory Inicio.fromJson(Map<String, dynamic> j) {
    int n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    String? s(dynamic v) => v == null ? null : '$v';
    final prox = j['proximo'] is Map ? j['proximo'] as Map : null;
    final ass = j['assinatura'] is Map ? j['assinatura'] as Map : null;
    return Inicio(
      nome: s(j['nome']) ?? '',
      pendentes: [
        for (final p in (j['pendentes'] as List? ?? const []))
          Pendente('${p['tipo']}', n(p['id']), '${p['titulo']}', n(p['versao']),
              n(p['duracao']), '${p['em']}'),
      ],
      projetos: [
        for (final p in (j['projetos'] as List? ?? const []))
          Projeto('${p['nome']}', n(p['etapa']), '${p['frase']}'),
      ],
      entregas: [
        for (final e in (j['entregas'] as List? ?? const []))
          Entrega('${e['titulo']}', '${e['em']}', s(e['projeto'])),
      ],
      proximoTitulo: prox == null ? null : s(prox['titulo']),
      proximoInicio: prox == null ? null : s(prox['inicio']),
      proximoProjeto: prox == null ? null : s(prox['projeto']),
      plano: ass == null ? null : s(ass['plano']),
      porMes: ass == null ? 0 : n(ass['por_mes']),
      aprovadosNoMes: ass == null ? 0 : n(ass['aprovados_no_mes']),
      vence: ass == null ? null : s(ass['vence']),
    );
  }
}

/// Fala com a API do app (/api/app). A senha so e enviada no login; o app guarda
/// apenas o codigo do aparelho, que a plataforma pode apagar a qualquer hora.
class ApiCliente {
  static const _chave = 'cliente_token';

  static Uri _u(String caminho) =>
      Uri.parse('${AppConfig.base.value}/api/app/$caminho');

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
    throw ErroApi(_msg(j) ?? 'Não foi possível entrar agora.', status: r.statusCode);
  }

  static Future<Inicio> inicio() async {
    final t = await token();
    if (t == null) throw ErroApi('Entre de novo.', status: 401);
    http.Response r;
    try {
      r = await http
          .get(_u('cliente/inicio'), headers: {'Authorization': 'Bearer $t'})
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
    return Inicio.fromJson(_json(r));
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
