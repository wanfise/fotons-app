import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Resultado da consulta de versao.
class InfoVersao {
  InfoVersao({
    required this.atual,
    required this.atualBuild,
    this.nova,
    this.novaBuild = 0,
    this.link,
    this.notas = '',
  });

  final String atual;
  final int atualBuild;
  final String? nova;
  final int novaBuild;
  final String? link;
  final String notas;

  bool get temNova => link != null && novaBuild > atualBuild;
}

/// Verifica e instala atualizacoes publicadas nas versoes (releases) do GitHub.
/// O repositorio do app e publico e nao guarda senha nenhuma.
class Atualizador {
  static const String repo = 'wanfise/fotons-app';

  static String get _arquivo {
    if (Platform.isAndroid) return 'fotons-android.apk';
    if (Platform.isWindows) return 'fotons-windows.zip';
    if (Platform.isMacOS) return 'fotons-mac.zip';
    return '';
  }

  /// Vale para Android, Windows e Mac. No iPhone e iPad a instalacao depende da Apple.
  static bool get instalaSozinho =>
      Platform.isAndroid || Platform.isWindows || Platform.isMacOS;

  static Future<InfoVersao> verificar() async {
    final pkg = await PackageInfo.fromPlatform();
    final atualBuild = int.tryParse(pkg.buildNumber) ?? 0;
    final atual = '${pkg.version}+${pkg.buildNumber}';
    final r = await http
        .get(
          Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode == 404) {
      return InfoVersao(atual: atual, atualBuild: atualBuild);
    }
    if (r.statusCode != 200) {
      throw Exception('O servidor respondeu ${r.statusCode}');
    }
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final tag = (j['tag_name'] ?? '').toString(); // ex.: v1.0.12
    final numero = int.tryParse(tag.split('.').last) ?? 0;
    String? link;
    for (final a in (j['assets'] as List? ?? const [])) {
      final m = a as Map<String, dynamic>;
      if (m['name'] == _arquivo) {
        link = m['browser_download_url']?.toString();
      }
    }
    return InfoVersao(
      atual: atual,
      atualBuild: atualBuild,
      nova: tag.startsWith('v') ? tag.substring(1) : tag,
      novaBuild: numero,
      link: link,
      notas: (j['body'] ?? '').toString(),
    );
  }

  /// Baixa e instala. [progresso] vai de 0 a 1.
  static Future<void> atualizar(
    InfoVersao v,
    void Function(double) progresso,
  ) async {
    final arquivo = await baixar(v, progresso);
    await instalar(arquivo);
  }

  /// So baixa (usado na atualizacao automatica). Devolve o arquivo baixado.
  static Future<File> baixar(
    InfoVersao v,
    void Function(double) progresso,
  ) async {
    final link = v.link;
    if (link == null) throw Exception('Esta versao nao tem arquivo para este aparelho.');
    final pasta = await getTemporaryDirectory();
    final nome = _arquivo;
    final destino = File('${pasta.path}${Platform.pathSeparator}atualizacao-$nome');
    if (await destino.exists()) await destino.delete();

    final cliente = http.Client();
    try {
      final resp = await cliente.send(http.Request('GET', Uri.parse(link)));
      if (resp.statusCode != 200) {
        throw Exception('Falha ao baixar (${resp.statusCode})');
      }
      final total = resp.contentLength ?? 0;
      var lido = 0;
      final saida = destino.openWrite();
      await for (final pedaco in resp.stream) {
        saida.add(pedaco);
        lido += pedaco.length;
        if (total > 0) progresso(lido / total);
      }
      await saida.close();
    } finally {
      cliente.close();
    }
    return destino;
  }

  /// Instala o arquivo ja baixado. No computador o app fecha e abre de novo.
  static Future<void> instalar(File destino) async {
    final pasta = await getTemporaryDirectory();
    if (Platform.isAndroid) {
      // Abre o instalador do Android. Na primeira vez ele pede para permitir
      // instalar apps da Fotons.
      final r = await OpenFilex.open(
        destino.path,
        type: 'application/vnd.android.package-archive',
      );
      if (r.type != ResultType.done) {
        throw Exception('Nao consegui abrir o instalador: ${r.message}');
      }
    } else if (Platform.isWindows) {
      await _instalarWindows(destino, pasta);
    } else if (Platform.isMacOS) {
      await _instalarMac(destino, pasta);
    }
  }

  static Future<void> _instalarWindows(File zip, Directory pasta) async {
    final exe = Platform.resolvedExecutable;
    final instalada = File(exe).parent.path;
    final nova = Directory('${pasta.path}\\fotons_novo');
    if (await nova.exists()) await nova.delete(recursive: true);
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      'Expand-Archive -Force -LiteralPath "${zip.path}" -DestinationPath "${nova.path}"',
    ]);
    if (r.exitCode != 0) throw Exception('Nao consegui abrir o arquivo baixado.');
    final bat = File('${pasta.path}\\fotons_atualizar.bat');
    await bat.writeAsString(
      '@echo off\r\n'
      'timeout /t 4 /nobreak >nul\r\n'
      'xcopy /e /y /i "${nova.path}\\*" "$instalada\\" >nul\r\n'
      'start "" "$exe"\r\n',
    );
    await Process.start(
      'cmd',
      ['/c', bat.path],
      mode: ProcessStartMode.detached,
    );
    exit(0);
  }

  static Future<void> _instalarMac(File zip, Directory pasta) async {
    // .../Fotons.app/Contents/MacOS/fotons_app -> .../Fotons.app
    final app = File(Platform.resolvedExecutable).parent.parent.parent.path;
    final nova = Directory('${pasta.path}/fotons_novo');
    if (await nova.exists()) await nova.delete(recursive: true);
    await nova.create(recursive: true);
    final r = await Process.run('ditto', ['-x', '-k', zip.path, nova.path]);
    if (r.exitCode != 0) throw Exception('Nao consegui abrir o arquivo baixado.');
    final sh = File('${pasta.path}/fotons_atualizar.sh');
    await sh.writeAsString(
      '#!/bin/sh\n'
      'sleep 3\n'
      'rm -rf "$app"\n'
      'ditto "${nova.path}/fotons_app.app" "$app"\n'
      'open "$app"\n',
    );
    await Process.start('sh', [sh.path], mode: ProcessStartMode.detached);
    exit(0);
  }
}

@visibleForTesting
int numeroDaVersao(String tag) => int.tryParse(tag.split('.').last) ?? 0;
