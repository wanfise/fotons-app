import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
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

  Future<void> _salvarNaGaleria(String msg) async {
    String texto;
    try {
      final i = msg.indexOf('|');
      final url = msg.substring(0, i);
      if (url == 'erro') throw Exception(msg.substring(i + 1));
      final dados = msg.substring(i + 1);
      final bytes = base64Decode(dados.substring(dados.indexOf(',') + 1));
      final eVideo = RegExp(r'\.(mp4|mov|m4v)(\?|$)', caseSensitive: false).hasMatch(url);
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
      texto = 'Salvo na galeria';
    } catch (e) {
      texto = 'Nao foi possivel salvar na galeria';
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
    }
  }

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
        await _janela.loadUrl(_url);
      } else {
        _movel = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(FotonsCores.fundo)
          ..addJavaScriptChannel('FotonsGaleria',
              onMessageReceived: (m) => _salvarNaGaleria(m.message))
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
        Expanded(child: corpo),
      ],
    );
  }
}
