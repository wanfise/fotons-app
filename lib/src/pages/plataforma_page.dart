import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
