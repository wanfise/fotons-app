import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as caminho;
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

  bool get _ehComputador => !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  // No computador o app e so da equipe: abre direto no login, depois de uma abertura animada.
  String get _urlInicial => _ehComputador ? '${AppConfig.base.value}/auth/login' : _url;

  bool _intro = true;
  Timer? _timerIntro;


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

  void _aviso(String texto, {SnackBarAction? acao}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto), action: acao));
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
        final pasta = await AppConfig.pastaDownloads();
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
        _aviso(
          'Salvo em ${destino.path}',
          acao: SnackBarAction(
            label: 'Trocar pasta',
            onPressed: () async {
              final n = await AppConfig.pastaDownloads(trocar: true);
              if (n != null) _aviso('Pasta: $n');
            },
          ),
        );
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

  // ---- Windows: rolagem com o dedo (toque) ----
  static const String _jsRolar = r'''function(x,y,dx,dy){var e=document.elementFromPoint(x,y);while(e&&e!==document.body&&e!==document.documentElement){var s=getComputedStyle(e);if(dy&&e.scrollHeight>e.clientHeight&&/(auto|scroll)/.test(s.overflowY)){var a=e.scrollTop;e.scrollTop+=dy;if(e.scrollTop!==a)return;}if(dx&&e.scrollWidth>e.clientWidth&&/(auto|scroll)/.test(s.overflowX)){var b=e.scrollLeft;e.scrollLeft+=dx;if(e.scrollLeft!==b)return;}e=e.parentElement;}window.scrollBy(dx,dy);}''';
  VelocityTracker? _vel;
  Timer? _inercia;
  double _pendX = 0, _pendY = 0;
  Offset _ponto = Offset.zero;
  bool _emVoo = false;

  Future<void> _rolar(Offset p, double dx, double dy) async {
    _pendX += dx;
    _pendY += dy;
    _ponto = p;
    if (_emVoo) return;
    _emVoo = true;
    while (_pendX != 0 || _pendY != 0) {
      final ax = _pendX, ay = _pendY;
      _pendX = 0;
      _pendY = 0;
      try {
        await _janela.executeScript('($_jsRolar)(${_ponto.dx.round()},${_ponto.dy.round()},$ax,$ay);');
      } catch (_) {}
    }
    _emVoo = false;
  }

  void _toqueDown(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _inercia?.cancel();
    _vel = VelocityTracker.withKind(e.kind)..addPosition(e.timeStamp, e.position);
  }

  void _toqueMove(PointerMoveEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _vel?.addPosition(e.timeStamp, e.position);
    _rolar(e.localPosition, -e.delta.dx, -e.delta.dy);
  }

  void _toqueUp(PointerUpEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    final v = _vel?.getVelocity().pixelsPerSecond;
    _vel = null;
    if (v == null || v.distance < 300) return;
    var vx = v.dx, vy = v.dy;
    final p = e.localPosition;
    _inercia = Timer.periodic(const Duration(milliseconds: 16), (t) {
      vx *= 0.94;
      vy *= 0.94;
      if (vx.abs() < 20 && vy.abs() < 20) {
        t.cancel();
        return;
      }
      _rolar(p, -vx * 0.016, -vy * 0.016);
    });
  }

  @override
  void initState() {
    super.initState();
    if (_ehComputador) {
      _timerIntro = Timer(const Duration(milliseconds: 3600), () {
        if (mounted) setState(() => _intro = false);
      });
    } else {
      _intro = false;
    }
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
        await _janela.loadUrl(_urlInicial);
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
          ..loadRequest(Uri.parse(_urlInicial));
      }
      if (mounted) setState(() => _pronto = true);
    } catch (e) {
      if (mounted) setState(() => _erro = 'Nao foi possivel abrir a plataforma: $e');
    }
  }

  @override
  void dispose() {
    _inercia?.cancel();
    _timerIntro?.cancel();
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
    final corpo = _ehWindows
        ? Listener(
            onPointerDown: _toqueDown,
            onPointerMove: _toqueMove,
            onPointerUp: _toqueUp,
            child: win.Webview(_janela),
          )
        : WebViewWidget(controller: _movel!);
    if (!_ehComputador) return corpo;
    return Stack(
      children: [
        Positioned.fill(child: corpo),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_intro,
            child: AnimatedOpacity(
              opacity: _intro ? 1 : 0,
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              child: const _AberturaFotons(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Abertura animada da Fotons Studios (so no computador, antes do login).
class _AberturaFotons extends StatelessWidget {
  const _AberturaFotons();

  static const _espectro = [
    Color(0xFFFF7A00),
    Color(0xFFFFCB28),
    Color(0xFF22E06F),
    Color(0xFF00C8FF),
    Color(0xFF7158FF),
    Color(0xFFD83BFF),
    Color(0xFFFF3797),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: FotonsCores.fundo,
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2600),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final texto = (t * 2).clamp(0.0, 1.0);
          final sub = ((t - 0.4) * 2.2).clamp(0.0, 1.0);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: texto,
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - texto)),
                  child: const Text(
                    'FÓTONS',
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 10,
                      color: Color(0xFFF0F2F7),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: 320 * t,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(colors: _espectro),
                ),
              ),
              const SizedBox(height: 16),
              Opacity(
                opacity: sub,
                child: const Text(
                  'STUDIOS  ·  ÁREA DA EQUIPE',
                  style: TextStyle(
                    fontSize: 14,
                    letterSpacing: 6,
                    color: Color(0xFF8F98AB),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as caminho;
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

  bool get _ehComputador => !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  // No computador o app e so da equipe: abre direto no login, depois de uma abertura animada.
  String get _urlInicial => _ehComputador ? '${AppConfig.base.value}/auth/login' : _url;

  bool _intro = true;
  Timer? _timerIntro;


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

  void _aviso(String texto, {SnackBarAction? acao}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto), action: acao));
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
        final pasta = await AppConfig.pastaDownloads();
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
        _aviso(
          'Salvo em ${destino.path}',
          acao: SnackBarAction(
            label: 'Trocar pasta',
            onPressed: () async {
              final n = await AppConfig.pastaDownloads(trocar: true);
              if (n != null) _aviso('Pasta: $n');
            },
          ),
        );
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

  // ---- Windows: rolagem com o dedo (toque) ----
  static const String _jsRolar = r'''function(x,y,dx,dy){var e=document.elementFromPoint(x,y);while(e&&e!==document.body&&e!==document.documentElement){var s=getComputedStyle(e);if(dy&&e.scrollHeight>e.clientHeight&&/(auto|scroll)/.test(s.overflowY)){var a=e.scrollTop;e.scrollTop+=dy;if(e.scrollTop!==a)return;}if(dx&&e.scrollWidth>e.clientWidth&&/(auto|scroll)/.test(s.overflowX)){var b=e.scrollLeft;e.scrollLeft+=dx;if(e.scrollLeft!==b)return;}e=e.parentElement;}window.scrollBy(dx,dy);}''';
  VelocityTracker? _vel;
  Timer? _inercia;
  double _pendX = 0, _pendY = 0;
  Offset _ponto = Offset.zero;
  bool _emVoo = false;

  Future<void> _rolar(Offset p, double dx, double dy) async {
    _pendX += dx;
    _pendY += dy;
    _ponto = p;
    if (_emVoo) return;
    _emVoo = true;
    while (_pendX != 0 || _pendY != 0) {
      final ax = _pendX, ay = _pendY;
      _pendX = 0;
      _pendY = 0;
      try {
        await _janela.executeScript('($_jsRolar)(${_ponto.dx.round()},${_ponto.dy.round()},$ax,$ay);');
      } catch (_) {}
    }
    _emVoo = false;
  }

  // Roda do mouse (e touchpad): rola a pagina pelo proprio app.
  void _roda(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      _rolar(e.localPosition, e.scrollDelta.dx, e.scrollDelta.dy);
    }
  }

  void _toqueDown(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _inercia?.cancel();
    _vel = VelocityTracker.withKind(e.kind)..addPosition(e.timeStamp, e.position);
  }

  void _toqueMove(PointerMoveEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _vel?.addPosition(e.timeStamp, e.position);
    _rolar(e.localPosition, -e.delta.dx, -e.delta.dy);
  }

  void _toqueUp(PointerUpEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    final v = _vel?.getVelocity().pixelsPerSecond;
    _vel = null;
    if (v == null || v.distance < 300) return;
    var vx = v.dx, vy = v.dy;
    final p = e.localPosition;
    _inercia = Timer.periodic(const Duration(milliseconds: 16), (t) {
      vx *= 0.94;
      vy *= 0.94;
      if (vx.abs() < 20 && vy.abs() < 20) {
        t.cancel();
        return;
      }
      _rolar(p, -vx * 0.016, -vy * 0.016);
    });
  }

  @override
  void initState() {
    super.initState();
    if (_ehComputador) {
      _timerIntro = Timer(const Duration(milliseconds: 3600), () {
        if (mounted) setState(() => _intro = false);
      });
    } else {
      _intro = false;
    }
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
        await _janela.loadUrl(_urlInicial);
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
          ..loadRequest(Uri.parse(_urlInicial));
      }
      if (mounted) setState(() => _pronto = true);
    } catch (e) {
      if (mounted) setState(() => _erro = 'Nao foi possivel abrir a plataforma: $e');
    }
  }

  @override
  void dispose() {
    _inercia?.cancel();
    _timerIntro?.cancel();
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
    final corpo = _ehWindows
        ? Listener(
            onPointerDown: _toqueDown,
            onPointerMove: _toqueMove,
            onPointerUp: _toqueUp,
            onPointerSignal: _roda,
            child: win.Webview(_janela),
          )
        : WebViewWidget(controller: _movel!);
    if (!_ehComputador) return corpo;
    return Stack(
      children: [
        Positioned.fill(child: corpo),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_intro,
            child: AnimatedOpacity(
              opacity: _intro ? 1 : 0,
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              child: const _AberturaFotons(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Abertura animada da Fotons Studios (so no computador, antes do login).
class _AberturaFotons extends StatelessWidget {
  const _AberturaFotons();

  static const _espectro = [
    Color(0xFFFF7A00),
    Color(0xFFFFCB28),
    Color(0xFF22E06F),
    Color(0xFF00C8FF),
    Color(0xFF7158FF),
    Color(0xFFD83BFF),
    Color(0xFFFF3797),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: FotonsCores.fundo,
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2600),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final texto = (t * 2).clamp(0.0, 1.0);
          final sub = ((t - 0.4) * 2.2).clamp(0.0, 1.0);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: texto,
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - texto)),
                  child: const Text(
                    'FÓTONS',
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 10,
                      color: Color(0xFFF0F2F7),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: 320 * t,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(colors: _espectro),
                ),
              ),
              const SizedBox(height: 16),
              Opacity(
                opacity: sub,
                child: const Text(
                  'STUDIOS  ·  ÁREA DA EQUIPE',
                  style: TextStyle(
                    fontSize: 14,
                    letterSpacing: 6,
                    color: Color(0xFF8F98AB),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
