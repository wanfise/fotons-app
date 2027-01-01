import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:flutter/foundation.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as caminho;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as win;

import '../config.dart';
import '../theme.dart';

/// Abre a propria plataforma Fotons dentro do app (login e telas do site).
/// A senha e digitada pela pessoa na tela da plataforma; o app nunca a guarda.
class PlataformaPage extends StatefulWidget {
  const PlataformaPage({super.key});

  @override
  State<PlataformaPage> createState() => _PlataformaPageState();
}

class _PlataformaPageState extends State<PlataformaPage> {
  WebViewController? _movel;
  final win.WebviewController _janela = win.WebviewController();
  bool _pronto = false;
  String? _erro;

  bool get _ehWindows => !kIsWeb && Platform.isWindows;

  String get _url => '${AppConfig.base.value}/';


  static final _midia = RegExp(r'\.(jpe?g|png|webp|gif|mp4|mov|m4v)(\?|$)', caseSensitive: false);

  bool _ehArquivoDeMidia(String url) {
    final u = url.toLowerCase();
    return _midia.hasMatch(u) && (u.contains('download') || u.contains('baixar'));
  }

  /// Baixa o arquivo pela propria pagina (mantem o login) e devolve em base64.
  Future<void> _baixarPelaPagina(String url) async {
    final js = '''
(async () => {
  try {
    const r = await fetch(${jsonEncode(url)}, {credentials: 'include'});
    const b = await r.blob();
    const d = await new Promise((ok) => { const f = new FileReader(); f.onloadend = () => ok(f.result); f.readAsDataURL(b); });
    FotonsGaleria.postMessage(${jsonEncode(url)} + '|' + d);
  } catch (e) { FotonsGaleria.postMessage('erro|' + e); }
})();
''';
    await _movel?.runJavaScript(js);
  }

  bool get _ehCelular => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<String?> _pastaDownloads({bool trocar = false}) async {
    final prefs = await SharedPreferences.getInstance();
    var pasta = prefs.getString('pasta_downloads');
    if (trocar || pasta == null || !Directory(pasta).existsSync()) {
      pasta = await getDirectoryPath(confirmButtonText: 'Usar esta pasta');
      if (pasta != null) await prefs.setString('pasta_downloads', pasta);
    }
    return pasta;
  }

  void _aviso(String texto) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
    }
  }

  /// Celular: grava na galeria. Computador: grava na pasta escolhida.
  Future<void> _salvarArquivo(String msg) async {
    try {
      final i = msg.indexOf('|');
      final url = msg.substring(0, i);
      if (url == 'erro') throw Exception(msg.substring(i + 1));
      final dados = msg.substring(i + 1);
      final bytes = base64Decode(dados.substring(dados.indexOf(',') + 1));
      final semQuery = Uri.parse(url).path;
      final eVideo = RegExp(r'\.(mp4|mov|m4v)$', caseSensitive: false).hasMatch(semQuery);
      if (_ehCelular) {
        if (!await Gal.hasAccess(toAlbum: true)) {
          await Gal.requestAccess(toAlbum: true);
        }
        if (eVideo) {
          final dir = await getTemporaryDirectory();
          final f = File('${dir.path}/fotons_${DateTime.now().millisecondsSinceEpoch}.mp4');
          await f.writeAsBytes(bytes);
          await Gal.putVideo(f.path, album: 'Fotons');
          await f.delete();
        } else {
          await Gal.putImageBytes(bytes, album: 'Fotons');
        }
        _aviso('Salvo na galeria');
      } else {
        final pasta = await _pastaDownloads();
        if (pasta == null) {
          _aviso('Escolha uma pasta para salvar');
          return;
        }
        var nome = caminho.basename(semQuery);
        if (nome.isEmpty || !nome.contains('.')) {
          nome = 'fotons_${DateTime.now().millisecondsSinceEpoch}';
        }
        final destino = File(caminho.join(pasta, nome));
        await destino.writeAsBytes(bytes);
        _aviso('Salvo em ${destino.path}');
      }
    } catch (e) {
      _aviso('Nao foi possivel salvar o arquivo');
    }
  }


  // Windows: intercepta cliques em links de download de foto e video e devolve o arquivo ao app.
  static const String _scriptWindows = r'''
document.addEventListener('click', function (e) {
  var a = e.target.closest ? e.target.closest('a') : null;
  if (!a || !a.href) return;
  var u = a.href.toLowerCase();
  if (!/\.(jpe?g|png|webp|gif|mp4|mov|m4v)(\?|$)/.test(u)) return;
  if (u.indexOf('download') < 0 && u.indexOf('baixar') < 0 && !a.hasAttribute('download')) return;
  e.preventDefault();
  e.stopPropagation();
  fetch(a.href, {credentials: 'include'})
    .then(function (r) { return r.blob(); })
    .then(function (b) {
      var f = new FileReader();
      f.onloadend = function () { window.chrome.webview.postMessage(a.href + '|' + f.result); };
      f.readAsDataURL(b);
    })
    .catch(function (err) { window.chrome.webview.postMessage('erro|' + err); });
}, true);
''';

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      if (_ehWindows) {
        await _janela.initialize();
        await _janela.setBackgroundColor(FotonsCores.fundo);
        _janela.webMessage.listen((m) {
          if (m is String) _salvarArquivo(m);
        });
        await _janela.addScriptToExecuteOnDocumentCreated(_scriptWindows);
        await _janela.loadUrl(_url);
      } else {
        _movel = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(FotonsCores.fundo)
          ..addJavaScriptChannel('FotonsGaleria',
              onMessageReceived: (m) => _salvarArquivo(m.message))
          ..setNavigationDelegate(NavigationDelegate(
            onNavigationRequest: (req) {
              if (_ehArquivoDeMidia(req.url)) {
                _baixarPelaPagina(req.url);
                return NavigationDecision.prevent;
              }
              return NavigationDecision.navigate;
            },
          ))
          ..loadRequest(Uri.parse(_url));
      }
      if (mounted) setState(() => _pronto = true);
    } catch (e) {
      if (mounted) setState(() => _erro = 'Nao foi possivel abrir a plataforma: $e');
    }
  }

  @override
  void dispose() {
    if (_ehWindows) _janela.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_erro != null) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_erro!)));
    }
    if (!_pronto) {
      return const Center(child: CircularProgressIndicator());
    }
    final corpo = _ehWindows ? win.Webview(_janela) : WebViewWidget(controller: _movel!);
    return Column(
      children: [
        if (!_ehCelular)
          Container(
            color: FotonsCores.painel,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                const Text('Downloads salvos na pasta escolhida',
                    style: TextStyle(fontSize: 12)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    final p = await _pastaDownloads(trocar: true);
                    if (p != null) _aviso('Pasta: $p');
                  },
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: const Text('Escolher pasta'),
                ),
              ],
            ),
          ),
        Expanded(child: corpo),
      ],
    );
  }
}
