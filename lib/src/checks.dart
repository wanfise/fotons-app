import 'dart:async';

import 'package:http/http.dart' as http;

import 'config.dart';

enum Estado { parado, rodando, ok, aviso, falha }

class Resultado {
  const Resultado(this.estado, {this.status, this.ms, this.detalhe = ''});

  final Estado estado;
  final int? status;
  final int? ms;
  final String detalhe;
}

class Teste {
  const Teste({
    required this.id,
    required this.titulo,
    required this.grupo,
    required this.url,
    this.aceitos = const {200},
    this.tipoConteudo,
    this.dica = '',
  });

  final String id;
  final String titulo;
  final String grupo;
  final String Function(String base) url;
  final Set<int> aceitos;
  final String? tipoConteudo;
  final String dica;
}

final List<Teste> testes = [
  Teste(
    id: 'home',
    titulo: 'Site da plataforma',
    grupo: 'Plataforma',
    url: (b) => '$b/',
    dica: 'Página inicial pública',
  ),
  Teste(
    id: 'login',
    titulo: 'Tela de login',
    grupo: 'Plataforma',
    url: (b) => '$b/auth/login',
  ),
  Teste(
    id: 'portfolio',
    titulo: 'Portfólio público',
    grupo: 'Plataforma',
    url: (b) => '$b/public/portfolio',
  ),
  Teste(
    id: 'logo',
    titulo: 'Arquivo de imagem (logo)',
    grupo: 'Plataforma',
    url: (b) => '$b/public/assets/img/logo-fotons.webp',
    tipoConteudo: 'image',
  ),
  Teste(
    id: 'api',
    titulo: 'API protegida (sem login)',
    grupo: 'API',
    url: (b) => '$b/api/notifications',
    aceitos: {200, 301, 302, 401, 403},
    dica: 'Deve pedir login: 302, 401 ou 403 mostram que a proteção está ativa',
  ),
  Teste(
    id: 'crm',
    titulo: 'CRM (login)',
    grupo: 'Serviços',
    url: (_) => '${AppConfig.crm}/login',
  ),
  Teste(
    id: 'midia',
    titulo: 'Serviço de vídeo (saúde)',
    grupo: 'Serviços',
    url: (_) => '${AppConfig.midia}/health',
  ),
];

Future<Resultado> executar(Teste t, String base) async {
  final sw = Stopwatch()..start();
  try {
    final r = await http
        .get(
          Uri.parse(t.url(base)),
          headers: const {'User-Agent': 'FotonsApp/0.1'},
        )
        .timeout(const Duration(seconds: 15));
    sw.stop();
    final ms = sw.elapsedMilliseconds;
    final tipo = r.headers['content-type'] ?? '';
    if (!t.aceitos.contains(r.statusCode)) {
      final gate = r.statusCode == 403
          ? ' (acesso bloqueado; o sandbox exige chave de acesso)'
          : '';
      return Resultado(
        Estado.falha,
        status: r.statusCode,
        ms: ms,
        detalhe: 'Resposta inesperada: ${r.statusCode}$gate',
      );
    }
    if (t.tipoConteudo != null && !tipo.contains(t.tipoConteudo!)) {
      return Resultado(
        Estado.aviso,
        status: r.statusCode,
        ms: ms,
        detalhe: 'Tipo de arquivo inesperado: $tipo',
      );
    }
    final lento = ms > 3000;
    return Resultado(
      lento ? Estado.aviso : Estado.ok,
      status: r.statusCode,
      ms: ms,
      detalhe: lento
          ? 'Respondeu, mas devagar'
          : '${(r.bodyBytes.length / 1024).toStringAsFixed(1)} KB',
    );
  } on TimeoutException {
    return const Resultado(Estado.falha, detalhe: 'Tempo esgotado (15 s)');
  } catch (e) {
    final msg = e.toString();
    return Resultado(
      Estado.falha,
      detalhe: msg.length > 140 ? msg.substring(0, 140) : msg,
    );
  }
}
