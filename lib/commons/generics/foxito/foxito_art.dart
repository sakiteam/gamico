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

  static const double _line = 1.95;

  static final Paint _furPaint = Paint()..color = _fur;
  static final Paint _furDeepPaint = Paint()..color = _furDeep;
  static final Paint _whitePaint = Paint()..color = _white;
  static final Paint _inkPaint = Paint()..color = _ink;
  static final Paint _shade = Paint()..color = _shadeColor;
  static final Paint _mouthInsidePaint = Paint()..color = _mouthInside;
  static final Paint _anxiousInsidePaint = Paint()..color = _anxiousInside;
  static final Paint _tonguePaint = Paint()..color = _tongue;
  static final Paint _sweatPaint = Paint()..color = _sweatColor;
  static final Paint _noseShine = Paint()..color = const Color(0x66FFFFFF);

  static Paint _stroke(double width, [Color color = _ink]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = color;

  static final Paint _outline = _stroke(_line);
  static final Paint _crestPaint = _stroke(1.6, _white);
  static final Paint _seamLine = _stroke(1.1);
  static final Paint _fineOutline = _stroke(1.6);
  static final Paint _lidLine = _stroke(2.4);
  static final Paint _mouthStroke = _stroke(1.35, _mouthLine);
  static final Paint _socket = _stroke(1, _furDeep);
  static final Paint _sweatOutline = _stroke(1.3);

  // ───────────────────────────── Formes fixes ─────────────────────────────

  /// Axe de symétrie du bas du corps : la moitié droite (jambe, pattes,
  /// ombres) est le reflet de la gauche.
  static const double _axis = 123.95;

  static const Color _pawColor = Color(0xFF9F480D);
  static const Color _pawInnerColor = Color(0xFF713309);
  static const Color _gapColor = Color(0xFF793F19);
  static final Paint _pawPaint = Paint()..color = _pawColor;
  static final Paint _pawInnerPaint = Paint()..color = _pawInnerColor;
  static final Paint _gapPaint = Paint()..color = _gapColor;
  static final Paint _toeLine = _stroke(2.25);
  static final Paint _centerLinePaint = _stroke(1.9);
  static final Paint _legShadePaint = _stroke(2.6, _shadeColor);

  /// Ajoute à [path] une courbe lisse (Catmull-Rom) qui part de son point
  /// courant, supposé être [points.first].
  static void _catmull(Path path, List<Offset> points) {
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i == 0 ? 0 : i - 1], p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[i + 2 < points.length ? i + 2 : i + 1];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
  }

  static Offset _mirror(Offset p) => Offset(2 * _axis - p.dx, p.dy);

  /// Flanc gauche, de l'épaule (sous la tête) au-dessus de la patte arrière.
  static const List<Offset> _flank = [
    Offset(95, 124), Offset(89.8, 130), Offset(86.4, 138), Offset(82.8, 146), //
    Offset(80.6, 154), Offset(78.9, 162), Offset(77.6, 170), Offset(77.1, 177),
    Offset(77.8, 184), Offset(79.4, 190), Offset(82.8, 198), Offset(87, 206),
    Offset(89.5, 210), Offset(92, 214), Offset(94.6, 219),
  ];

  /// Tronc : les deux flancs, fermés au ras des pattes (y = 220) ; entre les
  /// pattes avant, on voit le fond.
  static final Path _body = () {
    final path = Path()..moveTo(_flank.first.dx, _flank.first.dy);
    _catmull(path, _flank);
    path
      ..lineTo(95, 220)
      ..lineTo(2 * _axis - 95, 220);
    final right = [for (final p in _flank.reversed) _mirror(p)];
    path.lineTo(right.first.dx, right.first.dy);
    _catmull(path, right);
    return path..close();
  }();

  /// Contour des flancs seulement (le bas est fait par les pattes).
  static final Path _bodyLine = () {
    final path = Path();
    for (final side in [
      _flank,
      [for (final p in _flank) _mirror(p)],
    ]) {
      path.moveTo(side.first.dx, side.first.dy);
      _catmull(path, side);
    }
    return path;
  }();

  /// Trait de la jambe avant gauche : il part de l'épaule, descend jusqu'au
  /// bout de la patte, en fait le tour et remonte par son bord intérieur,
  /// puis ferme le ventre entre les pattes.
  static final Path _legLine = () {
    const down = [
      Offset(86.2, 144), Offset(86, 152), Offset(86.2, 160), //
      Offset(86.8, 166), Offset(88, 172), Offset(88.6, 176), Offset(89.6, 180),
      Offset(90.6, 184),
      Offset(92.4, 190),
      Offset(93.6, 194),
      Offset(95.2, 199),
      Offset(96.6, 203), Offset(98, 208), Offset(99, 211), Offset(99.8, 214),
      Offset(101, 217), Offset(101.8, 219.5), Offset(102.8, 222),
      Offset(103.8, 224.5), Offset(104.6, 226.5), Offset(105.2, 229),
      Offset(106.4, 232), Offset(108, 234.2), Offset(113, 234.9),
      Offset(118.5, 234.6), Offset(120.2, 233.2),
    ];
    final path = Path()..moveTo(down.first.dx, down.first.dy);
    _catmull(path, down);
    return path
      ..lineTo(120.2, 219.5)
      ..lineTo(_axis, 219.5);
  }();

  /// Patte avant gauche (bout de la jambe), pour la remplir.
  static final Path _frontPaw = Path()
    ..moveTo(100.6, 214)
    ..lineTo(101, 217)
    ..cubicTo(102, 221, 104.4, 225.5, 105.2, 229)
    ..cubicTo(105.8, 231.5, 106.6, 233.2, 108, 234.2)
    ..cubicTo(111, 235, 116, 235, 118.5, 234.6)
    ..quadraticBezierTo(120.2, 234.2, 120.2, 232.6)
    ..lineTo(120.2, 219.5)
    ..lineTo(122.4, 219.5)
    ..lineTo(122.4, 214)
    ..close();

  /// Bas foncé de la patte avant : sous une limite arrondie.
  static final Path _pawDark = Path()
    ..moveTo(96, 218.4)
    ..quadraticBezierTo(111.5, 214.4, 127, 218.4)
    ..lineTo(127, 240)
    ..lineTo(96, 240)
    ..close();

  /// Deux orteils par patte avant.
  static final Path _frontToes = Path()
    ..moveTo(109.5, 224.4)
    ..lineTo(109.4, 232.2)
    ..moveTo(115.7, 224.4)
    ..lineTo(115.9, 232.2);

  /// Patte arrière gauche, à demi cachée derrière la jambe avant.
  static final Path _hindPaw = Path()
    ..moveTo(94.6, 219.2)
    ..lineTo(99.4, 219.6)
    ..lineTo(104.6, 219.6)
    ..lineTo(106, 231.2)
    ..lineTo(99.6, 231.2)
    ..quadraticBezierTo(96.4, 231, 95.6, 228.2)
    ..quadraticBezierTo(94.6, 224, 94.6, 219.2)
    ..close();

  static final Path _hindPawLine = Path()
    ..moveTo(99.4, 219.7)
    ..lineTo(94.6, 219.2)
    ..quadraticBezierTo(94.6, 224, 95.6, 228.2)
    ..quadraticBezierTo(96.4, 231, 99.6, 231.2)
    ..lineTo(106, 231.2)
    ..moveTo(100.4, 223)
    ..lineTo(100.4, 229.4);

  /// Séparation des jambes avant : un trait épais sous le plastron qui se
  /// dédouble, le creux entre les deux dans l'ombre.
  static final Path _centerLine = Path()
    ..moveTo(123.1, 186)
    ..lineTo(123.1, 195)
    ..lineTo(122, 200)
    ..lineTo(121.7, 219.5);

  static final Path _centerGap = Path()
    ..moveTo(_axis, 195)
    ..lineTo(122, 200)
    ..lineTo(121.7, 219.5)
    ..lineTo(_axis, 219.5)
    ..close();

  /// Bande d'ombre le long de la séparation, sur l'intérieur de la jambe.
  static final Path _centerShade = Path()
    ..moveTo(117.2, 185)
    ..lineTo(122, 185)
    ..lineTo(121.4, 218.6)
    ..lineTo(113.6, 218.6)
    ..lineTo(115.6, 200)
    ..close();

  /// Fine ombre le long du trait de jambe, côté flanc.
  static final Path _legShade = () {
    const points = [
      Offset(84, 150),
      Offset(83.8, 160),
      Offset(84.4, 166),
      Offset(85.6, 172), //
      Offset(86.4, 178), Offset(88, 184), Offset(90, 190), Offset(92.8, 199),
      Offset(95.6, 208), Offset(97.6, 214),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    _catmull(path, points);
    return path;
  }();

  /// Plastron blanc en V étroit, touffes de poil tournées vers le bas sur
  /// les bords ; son haut passe sous la tête.
  static final Path _bib = () {
    final path = Path()..moveTo(104, 124);
    for (final (x, y) in const [
      // Bord gauche : deux touffes en crochet tournées vers le bas.
      (99.5, 129.0), (97.0, 132.6), (95.6, 135.4), (94.2, 138.0), //
      (92.8, 140.6), (91.4, 143.8), (92.4, 141.4), (94.4, 140.4),
      (97.0, 140.2), (99.8, 140.6), (98.6, 142.2), (97.6, 143.8),
      (96.6, 146.4), (95.6, 149.4), (95.0, 152.0), (94.4, 154.8),
      (93.6, 157.4), (93.1, 159.8), (94.6, 156.8), (96.2, 154.8),
      (98.4, 153.6), (100.8, 152.8), (103.2, 152.4), (101.8, 154.6),
      (101.2, 157.2), (101.6, 159.6), (102.6, 161.4), (103.6, 162.6),
      // Pointe.
      (121.8, 184.8), (124.4, 186.6), (137.0, 172.5), (145.0, 161.4),
      // Bord droit, de bas en haut.
      (145.8, 159.6), (146.5, 157.0), (146.2, 154.4), (144.8, 152.4),
      (148.0, 153.2), (150.4, 153.8), (151.4, 154.8), (152.8, 156.0),
      (153.8, 157.6), (154.8, 160.2), (154.4, 157.6), (153.6, 155.0),
      (153.0, 152.4), (152.4, 149.6), (151.8, 147.0), (151.2, 145.0),
      (150.4, 143.4), (149.4, 142.0), (147.6, 140.6), (151.4, 140.8),
      (153.8, 141.8), (155.6, 144.2), (155.8, 141.6), (155.4, 139.2),
      (154.2, 137.4), (152.8, 135.0), (151.4, 132.6), (149.5, 129.0),
      (145.0, 124.0),
    ]) {
      path.lineTo(x, y);
    }
    return path..close();
  }();

  /// Ombre portée par la tête sur le haut du plastron.
  static final Path _chinShadow = Path()
    ..moveTo(94, 120)
    ..lineTo(96.5, 135)
    ..cubicTo(105, 136.8, 116, 139.4, 129.8, 139.8)
    ..cubicTo(137, 139.6, 144, 137.2, 151.5, 133.6)
    ..lineTo(154, 120)
    ..close();

  // Oreille gauche (la droite est son reflet) : rebord orange, creux blanc
  // cassé, rabat orange foncé, reflet sous le bord ; à part le contour,
  // seul un fin trait sépare le creux du rabat.
  static final Path _ear = Path()
    ..moveTo(81, 73)
    ..cubicTo(76, 62, 72, 42, 73, 26)
    ..cubicTo(73, 17.6, 76, 13, 80, 13.5)
    ..cubicTo(84, 14, 88, 18.6, 93, 25.4)
    ..cubicTo(99, 33, 104, 41, 110, 48)
    ..lineTo(100, 62)
    ..close();

  /// Couture entre le creux (à gauche) et le rabat (à droite), du haut de
  /// l'oreille jusqu'à la tête.
  static const List<Offset> _seam = [
    Offset(82.6, 19.5), Offset(83.7, 23), Offset(84.7, 26), Offset(85.5, 29), //
    Offset(86.3, 32), Offset(87.3, 35), Offset(88.3, 38), Offset(89.6, 41),
    Offset(91.2, 44), Offset(93.6, 47), Offset(96, 49.6),
  ];

  static final Path _earHollow = () {
    final path = Path()..moveTo(_seam.first.dx, _seam.first.dy);
    _catmull(path, _seam);
    path
      ..lineTo(95.6, 52)
      ..lineTo(86.4, 63.6)
      ..lineTo(82.4, 61);
    _catmull(path, const [
      Offset(82.4, 61), Offset(81, 50), Offset(80.8, 38), Offset(81.4, 27), //
      Offset(82.6, 19.5),
    ]);
    return path..close();
  }();

  /// Rabat orange foncé : entre la couture et le bord intérieur, dont le
  /// sépare un liseré orange.
  static final Path _earFlap = () {
    final path = Path()..moveTo(83.4, 21.5);
    _catmull(path, const [
      Offset(83.4, 21.5), Offset(85.2, 22), Offset(87.2, 24.5), //
      Offset(91.3, 28), Offset(94.3, 32), Offset(97.3, 36), Offset(101.3, 40),
      Offset(104.1, 44), Offset(106.2, 46.2),
    ]);
    path
      ..lineTo(102, 49.4)
      ..lineTo(96, 49.6);
    _catmull(path, [
      for (final p in _seam.reversed)
        if (p.dy >= 23) p,
    ]);
    return path..close();
  }();

  /// Creux de l'oreille gauche peint par-dessus la tête : à cet endroit, le
  /// contour du crâne disparaît derrière lui.
  static final Path _earHollowFront = Path()
    ..moveTo(94.1, 53.6)
    ..lineTo(97.3, 55.4)
    ..lineTo(93.3, 58.6)
    ..lineTo(90.3, 61.6)
    ..lineTo(87.7, 64.4)
    ..lineTo(85.3, 63.4)
    ..lineTo(82.7, 58)
    ..lineTo(82.7, 52)
    ..close();

  /// Les oreilles sont le reflet l'une de l'autre autour de cet axe.
  static const double _earAxis = 124;

  static final Path _earShine = () {
    const points = [
      Offset(75.7, 22.8), Offset(76.3, 19.2), Offset(78.3, 17), //
      Offset(80.9, 16.8), Offset(83.3, 18.3), Offset(86.3, 21),
      Offset(89.5, 24.4), Offset(92.3, 27.6), Offset(93.9, 29.5),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    _catmull(path, points);
    return path;
  }();

  static final Paint _earShinePaint = _stroke(1.9, _white);

  /// Sur l'oreille droite, une bande à l'ombre longe le creux, à quelques
  /// pixels du contour (qui reste bordé d'orange).
  static final Path _earRim = () {
    final path = Path()..moveTo(82.6, 20);
    _catmull(path, const [
      Offset(82.6, 20), Offset(81.4, 27), Offset(80.8, 38), Offset(81, 50), //
      Offset(82.4, 61),
    ]);
    path.lineTo(80.6, 66);
    _catmull(path, const [
      Offset(80.6, 66), Offset(79, 61), Offset(77.6, 50), Offset(77.4, 38), //
      Offset(78, 27), Offset(79.8, 21.4),
    ]);
    return path..close();
  }();

  /// Fin trait entre le creux et le rabat (le seul trait intérieur).
  static final Path _earSeam = () {
    final path = Path()..moveTo(_seam.first.dx, _seam.first.dy);
    _catmull(path, _seam);
    return path;
  }();

  static const Color _earHollowColor = Color(0xFFEDEDED);
  static final Paint _earHollowPaint = Paint()..color = _earHollowColor;

  static const Offset _earPivot = Offset(95, 62);

  /// Tête : crâne entre les oreilles, tempes, collerette à deux pointes de
  /// chaque côté, joues jusqu'au menton.
  static final Path _head = () {
    final path = Path()..moveTo(124.2, 45.9);
    // Courbe lisse (Catmull-Rom) qui part du point courant [points.first].
    void curve(List<(double, double)> points) {
      final pts = [for (final (x, y) in points) Offset(x, y)];
      for (var i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i == 0 ? 0 : i - 1], p1 = pts[i], p2 = pts[i + 1];
        final p3 = pts[i + 2 < pts.length ? i + 2 : i + 1];
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    }

    curve(const [
      (124.2, 45.9), (137, 46.1), (146.6, 49), (151.5, 53), (155.1, 56), //
      (158.2, 59), (161.1, 62), (163.4, 65), (165.4, 70), (166.6, 74),
      (167.6, 82), (168.5, 90), (170.6, 98), (172.6, 102), (174.8, 104.4),
    ]);
    // Collerette : une pointe presque horizontale, un creux qui rentre loin
    // sous la joue, une seconde pointe plus courte.
    path
      ..lineTo(182.6, 107)
      ..lineTo(169.4, 110)
      ..lineTo(178.8, 113.1);
    curve(const [
      (178.8, 113.1), (171.6, 118), (161, 122.4), (152, 126), (140, 128.6), //
      (125, 129.2), (110, 128.6), (96.5, 126), (87.2, 122.2), (76.5, 118),
      (69.4, 113.3),
    ]);
    path
      ..lineTo(78.6, 109.8)
      ..lineTo(66, 106.6)
      ..lineTo(75.2, 104.4);
    curve(const [
      (75.2, 104.4),
      (76.6, 102),
      (77.2, 99),
      (78.2, 96.5),
      (79.8, 90),
      (80.2, 82),
      (81.4, 74), //
      (82.6, 70), (84.6, 65), (86.9, 62), (89.8, 59), (92.9, 56), (96.5, 53),
      (101.4, 49.2), (111, 46.1), (124.2, 45.9),
    ]);
    return path..close();
  }();

  /// Le contour de la tête n'est pas tracé sous le menton (seul le passage
  /// du blanc au gris y marque la limite), ni sous le pied de l'épi.
  static final Path _headLineClip = Path.combine(
    PathOperation.difference,
    Path()..addRect(const Rect.fromLTRB(0, 0, size, size)),
    Path()
      ..addRect(const Rect.fromLTRB(103.5, 126.4, 144.5, 140))
      ..addRect(const Rect.fromLTRB(120.2, 44, 127.8, 49.6)),
  );

  /// Épi sur le sommet du crâne : deux mèches fines encrées, blanc
  /// seulement au pied, entre elles.
  static final Path _tuft = Path()
    ..moveTo(118.4, 46.4)
    ..lineTo(116.2, 40)
    ..lineTo(124.2, 45)
    ..lineTo(132.8, 40)
    ..lineTo(129.6, 46.4)
    ..lineTo(128, 48.8)
    ..lineTo(120.4, 48.8)
    ..close();

  static final Path _tuftLine = Path()
    ..moveTo(118.3, 46.2)
    ..lineTo(115.6, 38.2)
    ..lineTo(124.2, 44.6)
    ..lineTo(133.6, 38.2)
    ..lineTo(129.6, 46.2);

  /// Mince reflet sous le contour du crâne : blanc à gauche de l'épi,
  /// pêche pâle à droite.
  static final Path _crest = Path()
    ..moveTo(106.6, 48.4)
    ..lineTo(118.2, 48.2);

  static final Path _crestRight = Path()
    ..moveTo(129, 48.3)
    ..lineTo(140.6, 48.6);

  static final Paint _crestRightPaint = _stroke(1.1, const Color(0xFFFEE0CB));

  /// Bas du visage blanc : limite presque droite sous les yeux, qui
  /// remonte jusqu'à la truffe.
  static final Path _muzzle = Path()
    ..moveTo(55, 106)
    ..cubicTo(64, 106, 72, 107, 80, 109)
    ..cubicTo(88, 110.6, 98, 110.6, 104, 109.6)
    ..cubicTo(109, 108.4, 112, 104.6, 116, 102.8)
    ..cubicTo(119.5, 101.4, 122, 101, 124.4, 101)
    ..cubicTo(127, 101, 130, 101.6, 133, 103)
    ..cubicTo(137, 104.8, 140, 108.4, 145, 109.6)
    ..cubicTo(151, 110.6, 160, 110.6, 168, 109)
    ..cubicTo(176, 107, 184, 106, 195, 106)
    ..lineTo(195, 140)
    ..lineTo(55, 140)
    ..close();

  /// Côté droit de la tête dans l'ombre, jusque sur la joue blanche.
  static final Path _faceShade = Path()
    ..moveTo(142, 46)
    ..cubicTo(151, 53, 159, 63, 163.8, 75)
    ..cubicTo(166.4, 83, 168, 96, 167, 107)
    ..quadraticBezierTo(164, 118, 150.5, 124)
    ..lineTo(150, 140)
    ..lineTo(200, 140)
    ..lineTo(200, 40)
    ..close();

  static final Path _smile = Path()
    ..moveTo(115.6, 115)
    ..quadraticBezierTo(119.8, 121.8, 124, 115.6)
    ..quadraticBezierTo(128.2, 121.8, 132.4, 115);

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
    _paintEar(canvas, pose.leftEar, shaded: false);
    canvas.save();
    canvas.translate(2 * _earAxis, 0);
    canvas.scale(-1, 1);
    _paintEar(canvas, pose.rightEar, shaded: true);
    canvas.restore();
    _paintHead(canvas, pose);
    // Le creux de l'oreille gauche passe devant le contour du crâne.
    _earTransform(canvas, pose.leftEar);
    canvas.clipPath(_ear);
    canvas.drawPath(_earHollowFront, _earHollowPaint);
    canvas.restore();
    canvas.restore();

    canvas.restore();
    canvas.restore();
  }

  // Queue : un fuseau posé sur une colonne vertébrale dont la courbure croît
  // vers le bout ; bout blanc découpé en pointes, dessous dans l'ombre.

  static const Offset _tailBase = Offset(148.1, 194);
  static const double _tailLength = 105.4;
  static const int _tailSteps = 28;

  /// Demi-épaisseurs de la queue au-dessus et au-dessous de sa colonne : le
  /// dessus est bombé au milieu, le dessous presque plat.
  static double _tailTop(double t) =>
      17.96 *
      math.pow(math.max(0.0, math.sin(math.pi * (0.096 + 0.904 * t))), 2.958);

  static double _tailBottom(double t) =>
      27.64 *
      math.pow(math.max(0.0, math.sin(math.pi * (0.268 + 0.732 * t))), 0.38);

  /// Demi-épaisseur de la queue relevée : pleine dès sa naissance, la même
  /// au-dessus et au-dessous.
  static double _tailRaised(double t) =>
      21.5 *
      math.pow(math.max(0.0, math.sin(math.pi * (0.12 + 0.88 * t))), 0.6);

  /// Au repos, la queue part presque à plat et son bout retombe sur le sol ;
  /// plus elle se relève, moins le bout retombe. Les réglages de la pose
  /// s'y ajoutent.
  static const double _tailLift = 0.155;
  static const double _tailDroop = 0.952;

  // Limite orange / blanc, du dessus (s = 1) au dessous (s = -1) : des dents
  // pointées vers la base.
  static const List<(double, double)> _tipEdge = [
    (0.570, 1),
    (0.545, 0.85),
    (0.535, 0.71),
    (0.674, 0.61),
    (0.668, 0.41),
    (0.540, 0.12),
    (0.532, 0.05),
    (0.553, -0.04),
    (0.682, -0.21),
    (0.715, -0.32),
    (0.707, -0.41),
    (0.657, -0.55),
    (0.600, -0.61),
    (0.545, -0.66),
    (0.601, -0.71),
    (0.716, -0.73),
    (0.728, -0.81),
    (0.690, -0.93),
    (0.690, -1),
  ];

  static void _paintTail(Canvas canvas, FoxitoPose pose) {
    final lowered = ((pose.tailAngle + 0.5) / 0.62).clamp(0.0, 1.0);
    final spine = _TailSpine(
      pose.tailAngle - _tailLift,
      pose.tailCurl,
      _tailDroop * lowered,
      lowered,
      pose.tailWave,
    );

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

    // Dessous dans l'ombre, blanc de la pointe compris.
    final shade = Path();
    for (var i = 0; i <= _tailSteps; i++) {
      final p = spine.at(i / _tailSteps, -0.6);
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
    // Ombre portée de la tête sur les épaules.
    canvas.save();
    canvas.clipPath(_body);
    canvas.drawPath(_head.shift(Offset(0, headY + 4)), _shade);
    canvas.restore();
    for (final mirrored in const [false, true]) {
      canvas.save();
      if (mirrored) {
        canvas.translate(2 * _axis, 0);
        canvas.scale(-1, 1);
      }
      _paintLeg(canvas);
      canvas.restore();
    }
    canvas.drawPath(_bodyLine, _outline);

    // Le plastron suit la tête quand elle s'abaisse.
    final bib = _bib.shift(Offset(0, headY * 0.67));
    canvas.drawPath(bib, _whitePaint);
    canvas.save();
    canvas.clipPath(bib);
    canvas.drawPath(_chinShadow.shift(Offset(0, headY)), _shade);
    canvas.restore();
    canvas.drawPath(bib, _outline);
  }

  /// Jambe avant et patte arrière gauches (la droite est leur reflet).
  static void _paintLeg(Canvas canvas) {
    canvas.save();
    canvas.clipPath(_body);
    canvas.drawPath(_centerShade, _shade);
    canvas.drawPath(_legShade, _legShadePaint);
    canvas.restore();

    canvas.drawPath(_hindPaw, _pawPaint);
    canvas.drawPath(_hindPawLine, _outline);

    canvas.save();
    canvas.clipPath(_frontPaw);
    canvas.drawPath(_pawDark, _pawPaint);
    canvas.clipRect(const Rect.fromLTRB(113.8, 200, 130, 240));
    canvas.drawPath(_pawDark, _pawInnerPaint);
    canvas.restore();

    canvas.drawPath(_centerGap, _gapPaint);
    canvas.drawPath(_legLine, _outline);
    canvas.drawPath(_centerLine, _centerLinePaint);
    canvas.drawPath(_frontToes, _toeLine);
  }

  /// Repère de l'oreille gauche tournée de [twist] (à refermer par
  /// `canvas.restore()`). Le tracé de l'oreille est décalé de 0,7 vers la
  /// gauche pour tomber sur l'image d'origine.
  static void _earTransform(Canvas canvas, double twist) {
    canvas.save();
    canvas.translate(_earPivot.dx, _earPivot.dy);
    canvas.rotate(-twist);
    canvas.translate(-_earPivot.dx - 0.7, -_earPivot.dy);
  }

  static void _paintEar(Canvas canvas, double twist, {required bool shaded}) {
    _earTransform(canvas, twist);
    canvas.drawPath(_ear, _furPaint);
    if (shaded) canvas.drawPath(_earRim, _furDeepPaint);
    canvas.drawPath(_earHollow, _earHollowPaint);
    canvas.drawPath(_earFlap, _furDeepPaint);
    canvas.drawPath(_earSeam, _seamLine);
    canvas.save();
    canvas.clipPath(_ear);
    canvas.drawPath(_earShine, _earShinePaint);
    canvas.restore();
    canvas.drawPath(_ear, _outline);
    canvas.restore();
  }

  static void _paintHead(Canvas canvas, FoxitoPose pose) {
    canvas.drawPath(_head, _furPaint);
    canvas.save();
    canvas.clipPath(_head);
    canvas.drawPath(_crest, _crestPaint);
    canvas.drawPath(_crestRight, _crestRightPaint);
    canvas.drawPath(_muzzle, _whitePaint);
    canvas.drawPath(_faceShade, _shade);
    canvas.restore();
    canvas.save();
    canvas.clipPath(_headLineClip);
    canvas.drawPath(_head, _outline);
    canvas.restore();
    canvas.drawPath(_tuft, _whitePaint);
    canvas.drawPath(_tuftLine, _outline);

    // Joues qui rosissent avec la joie.
    if (pose.happy > 0.01) {
      final blush = Paint()
        ..color = _blushColor.withValues(alpha: _blushColor.a * pose.happy);
      for (final x in const [97.5, 152.5]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 107.2), width: 17, height: 6.4),
          blush,
        );
      }
    }

    _paintEye(canvas, 103.9, pose.lid);
    _paintEye(canvas, 144.4, pose.lid);

    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(124.4, 105.3),
        width: 10.4,
        height: 5.4,
      ),
      _inkPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(123, 104.2),
        width: 3.4,
        height: 1.4,
      ),
      _noseShine,
    );

    // Bouches : chacune selon sa part dans l'humeur du moment ; pendant un
    // changement, l'une s'efface en s'aplatissant pendant que l'autre
    // apparaît.
    _mouth(canvas, pose.normal, () => canvas.drawPath(_smile, _mouthStroke));
    _mouth(canvas, pose.sad, () {
      _narrow(canvas, 0.7, 123.5, -2);
      canvas.drawPath(_frown, _mouthStroke);
      canvas.restore();
    });
    _mouth(canvas, pose.happy, () {
      _narrow(canvas, 0.78, 123.6, 0);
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
      canvas.restore();
    });
    _mouth(canvas, pose.anxious, () {
      _narrow(canvas, 0.85, 124, -0.6);
      canvas.drawPath(_wavyMouth, _anxiousInsidePaint);
      canvas.drawPath(_wavyMouth, _fineOutline);
      canvas.restore();
    });
    if (pose.anxious > 0.01) _paintSweat(canvas, pose.sweat, pose.anxious);
  }

  /// Dessine une bouche ([draw]) à la part [weight] : entière à 1, rien à 0,
  /// entre les deux à demi transparente et un peu aplatie.
  static void _mouth(Canvas canvas, double weight, void Function() draw) {
    if (weight <= 0.01) return;
    if (weight >= 0.99) {
      draw();
      return;
    }
    canvas.saveLayer(
      const Rect.fromLTRB(108, 106, 142, 132),
      Paint()..color = Color.fromRGBO(0, 0, 0, weight),
    );
    canvas.translate(0, 117);
    canvas.scale(1, 0.55 + 0.45 * weight);
    canvas.translate(0, -117);
    draw();
    canvas.restore();
  }

  /// Resserre la bouche (tracée autour de x = 125) à [factor] de sa
  /// largeur, recentrée en [cx] et décalée de [dy] ; à refermer par
  /// `canvas.restore()`.
  static void _narrow(Canvas canvas, double factor, double cx, double dy) {
    canvas.save();
    canvas.translate(cx, dy);
    canvas.scale(factor, 1);
    canvas.translate(-125, 0);
  }

  static void _paintEye(Canvas canvas, double cx, double lid) {
    const cy = 89.0, rx = 7.0, ry = 12.9;
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );

    if (lid >= 0.88) {
      // Œil fermé : l'orbite et, en bas, un trait en sourire plus large que
      // l'œil.
      canvas.drawOval(rect, _socket);
      canvas.drawPath(
        Path()
          ..moveTo(cx - 8.8, cy + 9.1)
          ..quadraticBezierTo(cx, cy + 15.3, cx + 8.4, cy + 9.1),
        _lidLine,
      );
      return;
    }

    // Paupière : un trait bombé qui déborde un peu de l'œil, les bouts
    // retombants ; le noir de l'œil commence juste dessous.
    final lidY = cy - ry + 2 * ry * lid;
    final dy = (lidY - cy) / ry;
    final half = rx * math.sqrt(math.max(0, 1 - dy * dy)) + 1.3;
    final lidLine = Path()
      ..moveTo(cx - half, lidY + 1.2)
      ..quadraticBezierTo(cx, lidY - 2.2, cx + half, lidY + 1.2);
    if (lid > 0.02) {
      canvas.drawOval(rect, _socket);
      canvas.save();
      canvas.clipPath(
        Path()
          ..moveTo(cx - rx - 3, lidY + 1.2)
          ..lineTo(cx - half, lidY + 1.2)
          ..quadraticBezierTo(cx, lidY - 2.2, cx + half, lidY + 1.2)
          ..lineTo(cx + rx + 3, lidY + 1.2)
          ..lineTo(cx + rx + 3, cy + ry + 3)
          ..lineTo(cx - rx - 3, cy + ry + 3)
          ..close(),
      );
    }

    canvas.drawOval(rect, _inkPaint);
    // Reflet : quand la paupière descend, il glisse juste sous elle et
    // rapetisse.
    final low = ((lidY - 79) / 4).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 0.3, math.max(84.8, lidY + 2.6)),
        width: 3 - 0.6 * low,
        height: 6 - 3.4 * low,
      ),
      _whitePaint,
    );

    if (lid > 0.02) {
      canvas.restore();
      canvas.drawPath(lidLine, _lidLine);
    }
  }

  static void _paintSweat(Canvas canvas, double sweat, double weight) {
    // La goutte glisse de quelques pixels, s'efface puis revient ; elle
    // n'apparaît que peu à peu quand Foxito devient inquiet.
    final fadeIn = (sweat / 0.15).clamp(0.0, 1.0);
    final fadeOut = ((1 - sweat) / 0.2).clamp(0.0, 1.0);
    final alpha = math.min(fadeIn, fadeOut) * weight;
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
  /// [rest] : 1 pour la queue au repos (profil de l'image d'origine), 0
  /// pour la queue relevée (profil plein).
  ///
  /// [wave] : écarts à la forme de base, répartis de la base au bout.
  _TailSpine(
    double angle,
    double curl,
    double droop,
    double rest,
    List<double> wave,
  ) {
    const n = FoxitoArt._tailSteps;
    const ds = FoxitoArt._tailLength / n;
    double waveAt(double t) {
      if (wave.length < 2) return 0;
      final f = t.clamp(0.0, 1.0) * (wave.length - 1);
      final i = math.min(f.floor(), wave.length - 2);
      return wave[i] + (wave[i + 1] - wave[i]) * (f - i);
    }

    double angleAt(double t) =>
        angle + curl * t * t + droop * t * t * t + waveAt(t);
    var x = FoxitoArt._tailBase.dx, y = FoxitoArt._tailBase.dy;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      if (i > 0) {
        final am = angleAt((i - 0.5) / n);
        x += math.cos(am) * ds;
        y += math.sin(am) * ds;
      }
      final a = angleAt(t);
      _x[i] = x;
      _y[i] = y;
      _nx[i] = math.sin(a);
      _ny[i] = -math.cos(a);
      final raised = FoxitoArt._tailRaised(t);
      _top[i] = raised + (FoxitoArt._tailTop(t) - raised) * rest;
      _bottom[i] = raised + (FoxitoArt._tailBottom(t) - raised) * rest;
    }
  }

  final _x = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _y = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _nx = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _ny = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _top = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _bottom = List<double>.filled(FoxitoArt._tailSteps + 1, 0);

  /// Point à la fraction [t] de la longueur (0 = base, 1 = bout) et à la
  /// fraction [s] de la demi-épaisseur (1 = bord du dessus, -1 = bord du
  /// dessous).
  Offset at(double t, double s) {
    final f = t.clamp(0.0, 1.0) * FoxitoArt._tailSteps;
    final i = math.min(f.floor(), FoxitoArt._tailSteps - 1);
    final u = f - i;
    double lerp(List<double> v) => v[i] + (v[i + 1] - v[i]) * u;
    final h = s * (s >= 0 ? lerp(_top) : lerp(_bottom));
    return Offset(lerp(_x) + lerp(_nx) * h, lerp(_y) + lerp(_ny) * h);
  }
}
