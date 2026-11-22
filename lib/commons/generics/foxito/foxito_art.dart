import 'dart:math' as math;
import 'dart:ui';

import 'package:gamico/commons/generics/foxito/foxito_motion.dart';

/// Foxito tracé en code, dans le repère 250 × 250 des anciennes images
/// (`assets/images/foxito/<humeur>/NN.png`) : même silhouette, même palette.
///
/// Les ombres sont un noir à 30 % : sur l'orange `#ED7D31` il donne le
/// `#A65822` des images, sur le blanc le gris `#B3B3B3`.
abstract final class FoxitoArt {
  /// Côté du repère de dessin.
  static const double size = 250;

  static const Color _fur = Color(0xFFED7D31);
  static const Color _furDeep = Color(0xFFC55A11);
  static const Color _ink = Color(0xFF000000);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _shadeColor = Color(0x4D000000);
  static const Color _mouthLine = Color(0xFF3C3C3C);
  static const Color _mouthInside = Color(0xFF7A3510);
  static const Color _anxiousInside = Color(0xFF8A4513);
  static const Color _tongue = Color(0xFFE5242B);
  static const Color _blushColor = Color(0xCCF2552C);
  static const Color _sweatColor = Color(0xFF93B4E6);

  static const double _line = 2.2;

  static final Paint _furPaint = Paint()..color = _fur;
  static final Paint _furDeepPaint = Paint()..color = _furDeep;
  static final Paint _whitePaint = Paint()..color = _white;
  static final Paint _inkPaint = Paint()..color = _ink;
  static final Paint _shade = Paint()..color = _shadeColor;
  static final Paint _mouthInsidePaint = Paint()..color = _mouthInside;
  static final Paint _anxiousInsidePaint = Paint()..color = _anxiousInside;
  static final Paint _tonguePaint = Paint()..color = _tongue;
  static final Paint _blush = Paint()..color = _blushColor;
  static final Paint _sweatPaint = Paint()..color = _sweatColor;
  static final Paint _noseShine = Paint()..color = const Color(0x66FFFFFF);

  static Paint _stroke(double width, [Color color = _ink]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = color;

  static final Paint _outline = _stroke(_line);
  static final Paint _fineOutline = _stroke(1.6);
  static final Paint _lidLine = _stroke(2.4);
  static final Paint _mouthStroke = _stroke(1.35, _mouthLine);
  static final Paint _socket = _stroke(1, _furDeep);
  static final Paint _sweatOutline = _stroke(1.3);

  // ───────────────────────────── Formes fixes ─────────────────────────────

  static final Path _body = Path()
    ..moveTo(101, 124)
    ..cubicTo(94, 130, 79, 150, 77, 175)
    ..cubicTo(76, 198, 85, 214, 96, 226)
    ..lineTo(154, 226)
    ..cubicTo(165, 214, 174, 198, 173, 175)
    ..cubicTo(171, 150, 156, 130, 149, 124)
    ..close();

  static final Path _legLines = Path()
    ..moveTo(87, 139)
    ..cubicTo(85, 165, 91, 200, 102, 224)
    ..moveTo(163, 139)
    ..cubicTo(165, 165, 159, 200, 148, 224)
    ..moveTo(125, 187)
    ..lineTo(125, 224);

  static final Path _bodyShade = Path()
    ..moveTo(125, 186)
    ..lineTo(115, 226)
    ..lineTo(135, 226)
    ..close()
    ..addRect(const Rect.fromLTRB(98, 213, 152, 230));

  /// Plastron blanc, touffes de poil sur les bords.
  static final Path _bib = () {
    const left = <Offset>[
      Offset(101, 124),
      Offset(97, 132),
      Offset(91.5, 136),
      Offset(98.5, 141),
      Offset(95, 148),
      Offset(90.5, 152.5),
      Offset(99.5, 155.5),
      Offset(98, 160.5),
      Offset(95.5, 165.5),
      Offset(104, 167.5),
    ];
    const tip = Offset(125, 187);
    final path = Path()..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    path.lineTo(tip.dx, tip.dy);
    for (final p in left.reversed) {
      path.lineTo(size - p.dx, p.dy);
    }
    return path..close();
  }();

  /// Pattes arrière puis avant : ovale plein, contour du bas seulement
  /// (le haut se fond dans la jambe) et séparations des doigts.
  static final List<(Rect, Path)> _paws = [
    for (final (center, rx, ry) in const [
      (Offset(99.5, 228.5), 6.0, 6.5),
      (Offset(150.5, 228.5), 6.0, 6.5),
      (Offset(113, 228.5), 9.5, 7.0),
      (Offset(137, 228.5), 9.5, 7.0),
    ])
      () {
        final rect = Rect.fromCenter(
          center: center,
          width: rx * 2,
          height: ry * 2,
        );
        final lines = Path()..addArc(rect, -0.25, math.pi + 0.5);
        for (final dx in rx > 7 ? const [-3.3, 3.3] : const [0.0]) {
          lines
            ..moveTo(center.dx + dx, center.dy + ry - 0.6)
            ..lineTo(center.dx + dx, center.dy + ry - 5.5);
        }
        return (rect, lines);
      }(),
  ];

  // Oreille gauche (la droite est son reflet) : rebord orange, creux blanc
  // cassé, rabat orange foncé cerné de noir, reflet sur la tranche.
  static final Path _ear = Path()
    ..moveTo(81, 73)
    ..cubicTo(76, 62, 72, 42, 73, 26)
    ..cubicTo(73, 17, 76, 12, 80, 12.5)
    ..cubicTo(84, 13, 88, 18, 93, 25)
    ..cubicTo(99, 33, 104, 41, 110, 48)
    ..lineTo(100, 62)
    ..close();

  static final Path _earHollow = Path()
    ..moveTo(80.5, 20)
    ..cubicTo(84, 29, 87, 40, 95.5, 50)
    ..lineTo(83.5, 62)
    ..cubicTo(82, 48, 80, 32, 80.5, 20)
    ..close();

  static final Path _earFlap = Path()
    ..moveTo(83, 20)
    ..cubicTo(88, 24, 98, 36, 104.5, 45.5)
    ..lineTo(100, 49.5)
    ..lineTo(95.5, 50)
    ..cubicTo(87, 40, 85, 30, 83, 20)
    ..close();

  static final Path _earShine = Path()
    ..moveTo(77, 16)
    ..cubicTo(80, 13.5, 84, 15, 89, 21)
    ..cubicTo(95, 29, 101, 37, 106, 45)
    ..lineTo(103, 46)
    ..cubicTo(98, 38, 92, 29, 86, 22)
    ..cubicTo(83, 18, 80, 17, 77, 17.5)
    ..close();

  static const Color _earHollowColor = Color(0xFFEDEDED);
  static final Paint _earHollowPaint = Paint()..color = _earHollowColor;

  static const Offset _earPivot = Offset(95, 62);

  static final Path _head = Path()
    ..moveTo(125, 47.3)
    ..cubicTo(132, 47.3, 138, 47.4, 144, 48)
    ..cubicTo(155, 49.5, 165, 58, 169, 66)
    ..cubicTo(174, 78, 174, 92, 172, 101)
    ..lineTo(183.5, 106.5)
    ..lineTo(176, 109)
    ..lineTo(180.5, 113.5)
    ..cubicTo(168, 124, 148, 129, 125, 129)
    ..cubicTo(102, 129, 82, 124, 69.5, 113.5)
    ..lineTo(74, 109)
    ..lineTo(66.5, 106.5)
    ..lineTo(78, 101)
    ..cubicTo(76, 92, 76, 78, 81, 66)
    ..cubicTo(85, 58, 95, 49.5, 106, 48)
    ..cubicTo(112, 47.4, 118, 47.3, 125, 47.3)
    ..close();

  /// Épi blanc sur le sommet du crâne (posé derrière le contour de la tête).
  static final Path _tuft = Path()
    ..moveTo(110.5, 48.5)
    ..lineTo(112.5, 37)
    ..lineTo(119.5, 44.5)
    ..lineTo(122.5, 46.5)
    ..lineTo(125, 43.5)
    ..lineTo(127.5, 46.5)
    ..lineTo(130.5, 44.5)
    ..lineTo(137.5, 37)
    ..lineTo(139.5, 48.5)
    ..close();

  /// Reflet le long du sommet du crâne, juste sous le contour.
  static final Path _crownShine = Path()
    ..moveTo(92, 56.5)
    ..cubicTo(102, 49.5, 115, 48.8, 125, 48.8)
    ..cubicTo(135, 48.8, 148, 49.5, 158, 56.5);

  static final Paint _crownShinePaint = _stroke(3.2, _white);

  /// Bas du visage blanc : la limite creuse sous chaque œil et remonte
  /// sous la truffe.
  static final Path _muzzle = Path()
    ..moveTo(55, 104)
    ..cubicTo(80, 104, 92, 110, 104, 108.5)
    ..cubicTo(114, 107, 118, 100.5, 125, 100.5)
    ..cubicTo(132, 100.5, 136, 107, 146, 108.5)
    ..cubicTo(158, 110, 170, 104, 195, 104)
    ..lineTo(195, 140)
    ..lineTo(55, 140)
    ..close();

  /// Côté droit de la tête dans l'ombre, jusque sur la joue blanche.
  static final Path _faceShade = Path()
    ..moveTo(152, 46)
    ..cubicTo(161, 58, 164, 80, 167, 103)
    ..quadraticBezierTo(166, 116, 148, 126)
    ..lineTo(148, 140)
    ..lineTo(200, 140)
    ..lineTo(200, 40)
    ..close();

  static final Path _smile = Path()
    ..moveTo(116.5, 114.6)
    ..quadraticBezierTo(120.75, 121.5, 125, 115.2)
    ..quadraticBezierTo(129.25, 121.5, 133.5, 114.6);

  static final Path _frown = Path()
    ..moveTo(118.6, 121)
    ..quadraticBezierTo(125, 112.8, 131.4, 121);

  static final Path _openMouth = Path()
    ..moveTo(117, 113.6)
    ..quadraticBezierTo(125, 112.4, 133, 113.6)
    ..cubicTo(134, 118, 132, 125.5, 125, 125.8)
    ..cubicTo(118, 125.5, 116, 118, 117, 113.6)
    ..close();

  static final Path _wavyMouth = Path()
    ..moveTo(116.5, 114)
    ..cubicTo(119.5, 113.2, 122.5, 115.5, 125, 116.6)
    ..cubicTo(127.5, 115.5, 130.5, 113, 134, 113.8)
    ..cubicTo(135.2, 117, 134.5, 121.5, 131.5, 121.8)
    ..cubicTo(129.5, 122, 127.5, 119.6, 125, 119.4)
    ..cubicTo(122.5, 119.6, 120.5, 122, 118.6, 121.6)
    ..cubicTo(116, 121, 115.6, 117, 116.5, 114)
    ..close();

  static final Path _sweatDrop = Path()
    ..moveTo(156.3, 61.8)
    ..quadraticBezierTo(160.4, 67.2, 159.8, 71.6)
    ..quadraticBezierTo(159.4, 76.2, 155, 76.2)
    ..quadraticBezierTo(150.6, 76, 150.6, 71.6)
    ..quadraticBezierTo(150.8, 67.6, 156.3, 61.8)
    ..close();

  // ─────────────────────────────── Dessin ────────────────────────────────

  /// Dessine Foxito dans le repère [size] × [size].
  static void paint(Canvas canvas, FoxitoPose pose) {
    canvas.save();
    canvas.translate(pose.shiverX, 0);

    _paintTail(canvas, pose);

    // La respiration étire le corps depuis le sol.
    canvas.save();
    canvas.translate(125, 234);
    canvas.scale(1, 1 + 0.012 * pose.breath);
    canvas.translate(-125, -234);

    _paintBody(canvas, pose.headY);

    canvas.save();
    canvas.translate(0, pose.headY);
    _paintEar(canvas, pose.leftEar);
    canvas.save();
    canvas.translate(size, 0);
    canvas.scale(-1, 1);
    _paintEar(canvas, pose.rightEar);
    canvas.restore();
    _paintHead(canvas, pose);
    canvas.restore();

    canvas.restore();
    canvas.restore();
  }

  // Queue : un fuseau posé sur une colonne vertébrale dont la courbure croît
  // vers le bout ; bout blanc découpé en pointes, dessous dans l'ombre.

  static const Offset _tailBase = Offset(148, 197);
  static const double _tailLength = 96;
  static const int _tailSteps = 28;

  static double _tailHalf(double t) =>
      21.0 *
      math.pow(math.max(0.0, math.sin(math.pi * (0.22 + 0.78 * t))), 0.55);

  // Limite orange / blanc, du dessus (s = 1) au dessous (s = -1).
  static const List<(double, double)> _tipEdge = [
    (0.60, 1),
    (0.50, 0.66),
    (0.64, 0.42),
    (0.55, 0.12),
    (0.70, -0.18),
    (0.62, -0.5),
    (0.78, -0.72),
    (0.84, -1),
  ];

  static void _paintTail(Canvas canvas, FoxitoPose pose) {
    final spine = _TailSpine(pose.tailAngle, pose.tailCurl);

    final outline = Path();
    for (var i = 0; i <= _tailSteps; i++) {
      final p = spine.at(i / _tailSteps, 1);
      i == 0 ? outline.moveTo(p.dx, p.dy) : outline.lineTo(p.dx, p.dy);
    }
    for (var i = _tailSteps - 1; i >= 0; i--) {
      final p = spine.at(i / _tailSteps, -1);
      outline.lineTo(p.dx, p.dy);
    }
    outline.close();

    canvas.drawPath(outline, _furPaint);

    canvas.save();
    canvas.clipPath(outline);

    final tip = Path();
    final first = spine.at(_tipEdge.first.$1, 1.2);
    tip.moveTo(first.dx, first.dy);
    for (final (t, s) in _tipEdge) {
      final p = spine.at(t, s);
      tip.lineTo(p.dx, p.dy);
    }
    for (var t = _tipEdge.last.$1; t <= 1.0001; t += 0.04) {
      final p = spine.at(math.min(t, 1), -1.2);
      tip.lineTo(p.dx, p.dy);
    }
    for (var t = 1.0; t >= _tipEdge.first.$1; t -= 0.04) {
      final p = spine.at(t, 1.2);
      tip.lineTo(p.dx, p.dy);
    }
    tip.close();
    canvas.drawPath(tip, _whitePaint);

    final shade = Path();
    for (var i = 0; i <= _tailSteps; i++) {
      final p = spine.at(i / _tailSteps, -0.08);
      i == 0 ? shade.moveTo(p.dx, p.dy) : shade.lineTo(p.dx, p.dy);
    }
    for (var i = _tailSteps; i >= 0; i--) {
      final p = spine.at(i / _tailSteps, -1.3);
      shade.lineTo(p.dx, p.dy);
    }
    shade.close();
    canvas.drawPath(shade, _shade);
    canvas.restore();

    final edge = Path();
    for (var i = 0; i < _tipEdge.length; i++) {
      final (t, s) = _tipEdge[i];
      final p = spine.at(t, s);
      i == 0 ? edge.moveTo(p.dx, p.dy) : edge.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(edge, _fineOutline);
    canvas.drawPath(outline, _outline);
  }

  static void _paintBody(Canvas canvas, double headY) {
    canvas.drawPath(_body, _furPaint);

    canvas.save();
    canvas.clipPath(_body);
    canvas.drawPath(_bodyShade, _shade);
    canvas.restore();

    canvas.drawPath(_legLines, _outline);
    canvas.drawPath(_body, _outline);

    canvas.drawPath(_bib, _whitePaint);
    canvas.save();
    canvas.clipPath(_bib);
    // Ombre portée par la tête sur le plastron.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(125, 128 + headY), width: 54, height: 26),
      _shade,
    );
    canvas.restore();
    canvas.drawPath(_bib, _outline);

    for (final (oval, lines) in _paws) {
      canvas.drawOval(oval, _furPaint);
      canvas.drawPath(lines, _outline);
    }
  }

  static void _paintEar(Canvas canvas, double twist) {
    canvas.save();
    canvas.translate(_earPivot.dx, _earPivot.dy);
    canvas.rotate(-twist);
    canvas.translate(-_earPivot.dx, -_earPivot.dy);
    canvas.drawPath(_ear, _furPaint);
    canvas.drawPath(_earShine, _whitePaint);
    canvas.drawPath(_earHollow, _earHollowPaint);
    canvas.drawPath(_earFlap, _furDeepPaint);
    canvas.drawPath(_earHollow, _fineOutline);
    canvas.drawPath(_earFlap, _fineOutline);
    canvas.drawPath(_ear, _outline);
    canvas.restore();
  }

  static void _paintHead(Canvas canvas, FoxitoPose pose) {
    canvas.drawPath(_tuft, _whitePaint);
    canvas.drawPath(_tuft, _outline);
    canvas.drawPath(_head, _furPaint);
    canvas.save();
    canvas.clipPath(_head);
    canvas.drawPath(_crownShine, _crownShinePaint);
    canvas.drawPath(_muzzle, _whitePaint);
    canvas.drawPath(_faceShade, _shade);
    canvas.restore();
    canvas.drawPath(_head, _outline);

    if (pose.feeling == FeelingType.happy) {
      for (final x in const [97.5, 152.5]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 107.2), width: 17, height: 6.4),
          _blush,
        );
      }
    }

    _paintEye(canvas, 103.5, pose.lid);
    _paintEye(canvas, 146.5, pose.lid);

    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(125, 105.3),
        width: 10.4,
        height: 5.4,
      ),
      _inkPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(123.6, 104.2),
        width: 3.4,
        height: 1.4,
      ),
      _noseShine,
    );

    switch (pose.feeling) {
      case FeelingType.normal:
        canvas.drawPath(_smile, _mouthStroke);
      case FeelingType.sad:
        canvas.drawPath(_frown, _mouthStroke);
      case FeelingType.happy:
        canvas.drawPath(_openMouth, _mouthInsidePaint);
        canvas.save();
        canvas.clipPath(_openMouth);
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(125, 125.2),
            width: 11,
            height: 6.4,
          ),
          _tonguePaint,
        );
        canvas.drawRect(const Rect.fromLTRB(115, 111, 135, 115.6), _whitePaint);
        canvas.restore();
        canvas.drawPath(_openMouth, _fineOutline);
      case FeelingType.anxious:
        canvas.drawPath(_wavyMouth, _anxiousInsidePaint);
        canvas.drawPath(_wavyMouth, _fineOutline);
        _paintSweat(canvas, pose.sweat);
    }
  }

  static void _paintEye(Canvas canvas, double cx, double lid) {
    const cy = 88.0, rx = 6.6, ry = 12.8;
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );

    if (lid >= 0.88) {
      // Œil fermé : il ne reste que le bas de la paupière.
      canvas.drawOval(rect, _socket);
      canvas.drawPath(Path()..addArc(rect, 0.35, math.pi - 0.7), _lidLine);
      return;
    }

    final lidY = cy - ry + 2 * ry * lid;
    if (lid > 0.02) {
      canvas.drawOval(rect, _socket);
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(cx - rx - 2, lidY, cx + rx + 2, cy + ry + 2),
      );
    }

    canvas.drawOval(rect, _inkPaint);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, 84), width: 3.4, height: 7.2),
      _whitePaint,
    );

    if (lid > 0.02) {
      canvas.restore();
      final dy = (lidY - cy) / ry;
      final half = rx * math.sqrt(math.max(0, 1 - dy * dy)) + 1.8;
      canvas.drawLine(
        Offset(cx - half, lidY),
        Offset(cx + half, lidY),
        _lidLine,
      );
    }
  }

  static void _paintSweat(Canvas canvas, double sweat) {
    // La goutte glisse de quelques pixels, s'efface puis revient.
    final fadeIn = (sweat / 0.15).clamp(0.0, 1.0);
    final fadeOut = ((1 - sweat) / 0.2).clamp(0.0, 1.0);
    final alpha = math.min(fadeIn, fadeOut);
    if (alpha <= 0) return;

    canvas.save();
    canvas.translate(0, 4 * sweat);
    canvas.saveLayer(
      const Rect.fromLTRB(145, 55, 166, 86),
      Paint()..color = Color.fromARGB((alpha * 255).round(), 0, 0, 0),
    );
    canvas.drawPath(_sweatDrop, _sweatPaint);
    canvas.drawPath(_sweatDrop, _sweatOutline);
    canvas.restore();
    canvas.restore();
  }
}

/// Colonne vertébrale de la queue, échantillonnée une fois par image.
class _TailSpine {
  _TailSpine(double angle, double curl) {
    const n = FoxitoArt._tailSteps;
    const ds = FoxitoArt._tailLength / n;
    var x = FoxitoArt._tailBase.dx, y = FoxitoArt._tailBase.dy;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      if (i > 0) {
        final tm = (i - 0.5) / n;
        final am = angle + curl * tm * tm;
        x += math.cos(am) * ds;
        y += math.sin(am) * ds;
      }
      final a = angle + curl * t * t;
      _x[i] = x;
      _y[i] = y;
      _nx[i] = math.sin(a);
      _ny[i] = -math.cos(a);
      _h[i] = FoxitoArt._tailHalf(t);
    }
  }

  final _x = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _y = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _nx = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _ny = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _h = List<double>.filled(FoxitoArt._tailSteps + 1, 0);

  /// Point à la fraction [t] de la longueur (0 = base, 1 = bout) et à la
  /// fraction [s] de la demi-épaisseur (1 = dessus, -1 = dessous).
  Offset at(double t, double s) {
    final f = t.clamp(0.0, 1.0) * FoxitoArt._tailSteps;
    final i = math.min(f.floor(), FoxitoArt._tailSteps - 1);
    final u = f - i;
    double lerp(List<double> v) => v[i] + (v[i + 1] - v[i]) * u;
    final h = lerp(_h) * s;
    return Offset(lerp(_x) + lerp(_nx) * h, lerp(_y) + lerp(_ny) * h);
  }
}
