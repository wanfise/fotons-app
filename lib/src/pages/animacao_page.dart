import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Teste de animação 2D com o motor de desenho do Flutter.
/// O encaixe para o Rive (.riv) entra aqui depois, no lugar do desenho.
class AnimacaoPage extends StatefulWidget {
  const AnimacaoPage({super.key});

  @override
  State<AnimacaoPage> createState() => _AnimacaoPageState();
}

class _AnimacaoPageState extends State<AnimacaoPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Animação 2D',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Anel de luz e brilhos desenhados em tempo real. Serve para medir a '
          'fluidez em cada aparelho.',
          style: TextStyle(color: FotonsCores.textoMudo, fontSize: 13),
        ),
        const SizedBox(height: 16),
        AspectRatio(
          aspectRatio: 1,
          child: Painel(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AnimatedBuilder(
                animation: _ctl,
                builder: (context, _) => CustomPaint(
                  painter: _AnelPainter(_ctl.value),
                  child: const Center(
                    child: Text(
                      '2027',
                      style: TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Painel(
          child: Text(
            'Próximo passo: animações do Rive (.riv) carregadas aqui, com '
            'estados controlados pelo app (por exemplo: carregando, sucesso, erro).',
            style: TextStyle(color: FotonsCores.textoMudo, height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _AnelPainter extends CustomPainter {
  _AnelPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raio = size.shortestSide * 0.34;
    final rect = Rect.fromCircle(center: centro, radius: raio);
    final cores = <Color>[...FotonsCores.espectro, FotonsCores.espectro.first];
    final luz = cores.map((c) => c.withAlpha(110)).toList();

    Shader sweep(List<Color> c) => SweepGradient(
          colors: c,
          transform: GradientRotation(t * 2 * math.pi),
        ).createShader(rect);

    final brilho = Paint()
      ..shader = sweep(luz)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawCircle(centro, raio, brilho);

    final anel = Paint()
      ..shader = sweep(cores)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(centro, raio, anel);

    // Brilhos dourados espalhados, cada um pisca em um ritmo.
    final ponto = Paint()..color = FotonsCores.amarelo;
    for (var i = 0; i < 48; i++) {
      final ang = i * 2.399963;
      final dist = raio * (0.25 + 1.05 * (((i * 37) % 100) / 100));
      final fase = (math.sin(t * 2 * math.pi * 2 + i) + 1) / 2;
      ponto.color = FotonsCores.amarelo.withAlpha((fase * 200).round());
      final p = centro + Offset(math.cos(ang) * dist, math.sin(ang) * dist);
      canvas.drawCircle(p, 1.2 + (i % 3) * 0.8, ponto);
    }
  }

  @override
  bool shouldRepaint(covariant _AnelPainter old) => old.t != t;
}
