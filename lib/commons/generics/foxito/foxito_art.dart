import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:gamico/commons/generics/foxito/foxito_motion.dart';

/// Foxito tracé en code, dans le repère 250 × 250 des anciennes images
/// (`assets/images/foxito/<humeur>/NN.png`) : même silhouette, même palette.
///
/// Les ombres sont peintes en multiplication et en dégradé, sans flou : un
/// roux profond sur l'orange, un gris lavande sur le blanc, plus fortes au
/// creux (sous la tête, entre les pattes, sous la queue) et qui s'effacent
/// vers la lumière, venue d'en haut à gauche.
abstract final class FoxitoArt {
  /// Côté du repère de dessin.
  static const double size = 250;

  static const Color _fur = Color(0xFFED7D31);
  static const Color _furDeep = Color(0xFFC55A11);

  /// Presque noir, un peu chaud : moins dur que le noir pur sur l'orange.
  static const Color _ink = Color(0xFF1C100A);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _mouthLine = Color(0xFF2E1A12);
  static const Color _blushColor = Color(0xCCF2552C);

  /// Ombre sur le pelage orange, en multiplication : l'orange `#ED7D31` y
  /// devient un roux profond (`#BD4112`) plutôt qu'un brun terne.
  static const Color _warmShade = Color(0xFFCC8460);

  /// Ombre sur le blanc, en multiplication : un gris lavande froid.
  static const Color _coolShade = Color(0xFFCAC4DE);

  static const double _line = 1.95;

  static final Paint _furPaint = Paint()..color = _fur;
  static final Paint _furDeepPaint = Paint()..color = _furDeep;
  static final Paint _whitePaint = Paint()..color = _white;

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
  static final Paint _mouthStroke = _stroke(1.5, _mouthLine);
  static final Paint _socket = _stroke(1, _furDeep);
  static final Paint _sweatOutline = _stroke(1.2, const Color(0xFF3A5A8C));

  // ─────────────────────────── Ombres et lumières ──────────────────────────

  /// [shade] à la force [k] (0 = rien, 1 = pleine), pour la multiplication.
  static Color _shadeAt(Color shade, double k) => Color.lerp(_white, shade, k)!;

  /// Peinture qui multiplie ce qu'elle recouvre par [shader].
  static Paint _multiply(Shader shader) => Paint()
    ..blendMode = BlendMode.multiply
    ..shader = shader;

  /// Ombre en dégradé linéaire, de la force [a] en [from] à [b] en [to].
  static Paint _fade(
    Offset from,
    Offset to,
    Color shade, [
    double a = 1,
    double b = 0,
  ]) => _multiply(
    Gradient.linear(from, to, [_shadeAt(shade, a), _shadeAt(shade, b)]),
  );

  /// Matrice qui étire un dégradé de [sx] × [sy] autour de [c].
  static Float64List _stretch(Offset c, double sx, double sy) =>
      Float64List.fromList([
        sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, 1, 0, //
        c.dx - sx * c.dx, c.dy - sy * c.dy, 0, 1,
      ]);

  /// Modelé en dégradé radial : clair autour de [c] (la lumière vient d'en
  /// haut à gauche), [shade] à la force [k] sur les bords.
  static Paint _volume(
    Offset c,
    double radius,
    double sy,
    Color shade,
    double k,
  ) => _multiply(
    Gradient.radial(
      c,
      radius,
      [_white, _white, _shadeAt(shade, k)],
      const [0, 0.5, 1],
      TileMode.clamp,
      _stretch(c, 1, sy),
    ),
  );

  static final Paint _bodyVolume = _volume(
    const Offset(114, 160),
    60,
    1.25,
    _warmShade,
    0.8,
  );
  static final Paint _headVolume = _volume(
    const Offset(114, 72),
    64,
    0.95,
    _warmShade,
    0.6,
  );

  /// Reflet doux sur le front.
  static final Paint _headSheen = Paint()
    ..shader = Gradient.radial(const Offset(110, 63), 26, const [
      Color(0x47FFF3E6),
      Color(0x00FFF3E6),
    ]);

  /// Ombre de la tête sur les épaules, dans le repère de la tête : forte au
  /// ras du menton, elle s'efface en descendant.
  static final Paint _headDrop = _fade(
    const Offset(0, 112),
    const Offset(0, 133),
    _warmShade,
  );

  /// Même ombre sur le plastron, en gris lavande.
  static final Paint _chinDrop = _fade(
    const Offset(0, 127),
    const Offset(0, 141),
    _coolShade,
    1,
    0,
  );

  /// Côté droit du visage : déjà dans l'ombre au terminateur, plus sombre
  /// vers le bord.
  static final Paint _faceShadeWarm = _fade(
    const Offset(150, 0),
    const Offset(172, 0),
    _warmShade,
    0.75,
    1.05,
  );
  static final Paint _faceShadeCool = _fade(
    const Offset(150, 0),
    const Offset(172, 0),
    _coolShade,
    0.8,
    1.1,
  );

  /// Bas du museau blanc arrondi : il fonce un peu vers le menton.
  static final Paint _muzzleVolume = _fade(
    const Offset(0, 114),
    const Offset(0, 130),
    _coolShade,
    0,
    0.55,
  );

  /// Creux entre les jambes avant (repère de la jambe gauche).
  static final Paint _centerShadePaint = _fade(
    const Offset(122, 0),
    const Offset(113.6, 0),
    _warmShade,
    1.05,
    0,
  );

  static final Paint _legShadePaint = _stroke(3.4, _shadeAt(_warmShade, 0.85))
    ..blendMode = BlendMode.multiply;

  /// Ombre au sol, sous les pattes.
  static final Paint _groundShadow = Paint()
    ..shader = Gradient.radial(
      const Offset(125, 236),
      54,
      const [Color(0x36000000), Color(0x18000000), Color(0x00000000)],
      const [0, 0.58, 1],
      TileMode.clamp,
      _stretch(const Offset(125, 236), 1, 0.12),
    );

  /// Ombre portée de la queue au sol : dessinée dans un repère centré en `(0, 0)`
  /// de rayon 1, puis étirée et atténuée selon la hauteur réelle de la queue.
  static final Paint _tailGroundShadow = Paint()
    ..shader = Gradient.radial(
      Offset.zero,
      1,
      const [Color(0x2E000000), Color(0x14000000), Color(0x00000000)],
      const [0, 0.55, 1],
    );

  // ─────────────────────────────── Visage ───────────────────────────────

  /// Œil : noir en haut, brun chaud en bas où la lumière se reflète.
  static final Paint _eyeFill = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 76.1),
      const Offset(0, 101.9),
      const [Color(0xFF000000), Color(0xFF140905), Color(0xFF55291A)],
      const [0, 0.5, 1],
    );
  static final Paint _eyeRim = _stroke(1.1, const Color(0xCCA8704E));
  static final Paint _eyeSpark = Paint()..color = const Color(0xD9FFFFFF);

  /// Truffe : arrondie en haut, pointue en bas.
  static final Path _nose = Path()
    ..moveTo(119.2, 103.7)
    ..cubicTo(119.2, 101.8, 129.6, 101.8, 129.6, 103.7)
    ..cubicTo(129.6, 105.7, 126.5, 108.3, 124.4, 108.3)
    ..cubicTo(122.3, 108.3, 119.2, 105.7, 119.2, 103.7)
    ..close();
  static final Paint _noseFill = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 102.2),
      const Offset(0, 108.3),
      const [Color(0xFF4B3129), Color(0xFF0E0705)],
    );
  static final Paint _noseShine = Paint()..color = const Color(0x99FFFFFF);

  static final Paint _mouthInsidePaint = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 113.6),
      const Offset(0, 125.8),
      const [Color(0xFF3F1307), Color(0xFF8E3A16)],
    );
  static final Paint _anxiousInsidePaint = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 113),
      const Offset(0, 122),
      const [Color(0xFF52240C), Color(0xFF9C5622)],
    );
  static final Paint _tonguePaint = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 121),
      const Offset(0, 128.4),
      const [Color(0xFFF4646A), Color(0xFFC81E2A)],
    );
  static final Paint _tongueLine = _stroke(0.8, const Color(0x99941520));

  /// Joues : un rose qui s'estompe sur les bords, et trois petits traits.
  static final List<Paint> _blushPaints = [
    for (final x in const [97.5, 152.5])
      Paint()
        ..shader = Gradient.radial(
          Offset(x, 107.2),
          9.5,
          [_blushColor, _blushColor, _blushColor.withValues(alpha: 0)],
          const [0, 0.5, 1],
          TileMode.clamp,
          _stretch(Offset(x, 107.2), 1, 0.42),
        ),
  ];
  static final Paint _blushHatch = _stroke(0.9, const Color(0xFFD9442A));

  static final Paint _sweatPaint = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 62),
      const Offset(0, 76.2),
      const [Color(0xFFD6E6FA), Color(0xFF7FA3DA)],
    );
  static final Paint _sweatShine = _stroke(1.2, const Color(0xE6FFFFFF));

  // ───────────────────────────── Formes fixes ─────────────────────────────

  /// Axe de symétrie du bas du corps : la moitié droite (jambe, pattes,
  /// ombres) est le reflet de la gauche.
  static const double _axis = 123.95;

  static const Color _pawColor = Color(0xFF9F480D);
  static const Color _pawInnerColor = Color(0xFF713309);
  static const Color _gapColor = Color(0xFF793F19);
  static final Paint _pawPaint = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 215),
      const Offset(0, 235),
      const [Color(0xFFB3560F), _pawColor, Color(0xFF853A0A)],
      const [0, 0.45, 1],
    );
  static final Paint _pawInnerPaint = Paint()..color = _pawInnerColor;
  static final Paint _gapPaint = Paint()..color = _gapColor;
  static final Paint _toeLine = _stroke(2.25);
  static final Paint _centerLinePaint = _stroke(1.9);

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
    ..moveTo(121, 187)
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

  /// Creux de l'oreille : blanc en haut, crème chaud au fond.
  static final Paint _earHollowPaint = Paint()
    ..shader = Gradient.linear(const Offset(0, 22), const Offset(0, 62), const [
      Color(0xFFF8F6F4),
      Color(0xFFF0D8C6),
    ]);

  /// Rabat : plus sombre au fond de l'oreille.
  static final Paint _earFlapPaint = Paint()
    ..shader = Gradient.linear(const Offset(0, 24), const Offset(0, 50), const [
      Color(0xFFD0661A),
      Color(0xFFB34E0D),
    ]);

  /// Touffe de poil blanc au fond de l'oreille : une masse duveteuse dont
  /// le haut se découpe en trois mèches souples.
  static final Path _earTufts = Path()
    ..moveTo(81.6, 64)
    ..quadraticBezierTo(81.2, 57, 83.4, 50.6)
    ..quadraticBezierTo(84.2, 55, 85.8, 56.4)
    ..quadraticBezierTo(86.4, 50.6, 88.6, 47.6)
    ..quadraticBezierTo(89.2, 52.6, 90.8, 54)
    ..quadraticBezierTo(92.4, 50.4, 95, 49.4)
    ..quadraticBezierTo(94.2, 53, 95.4, 55.6)
    ..lineTo(88, 66)
    ..close();
  static final Paint _earTuftLine = _stroke(0.8, const Color(0xFFE6C9B6));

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

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(125, 236), width: 108, height: 13),
      _groundShadow,
    );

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
    canvas.clipPath(_earHollowFront);
    canvas.drawPath(_earTufts, _whitePaint);
    canvas.drawPath(_earTufts, _earTuftLine);
    canvas.restore();
    canvas.restore();

    canvas.restore();
    canvas.restore();
  }

  // Queue : un panache touffu posé sur une colonne vertébrale dont la
  // courbure croît vers le bout. Plein vers le milieu, il s'affine en
  // pinceau jusqu'à une pointe fine ; quelques mèches découpent ses bords,
  // le bout blanc finit en flammes, le dessous est dans l'ombre.

  static const Offset _tailBase = Offset(148.1, 194);
  static const double _tailLength = 100.5;
  static const int _tailSteps = 64;

  /// Demi-épaisseurs (px) de la queue au repos, au-dessus et au-dessous de
  /// sa colonne, aux fractions de sa longueur (0 = base, 1 = bout). Les deux
  /// bords arrivent au bout avec des pentes voisines : une pointe de
  /// pinceau, jamais un bout tronqué.
  static const List<(double, double)> _restTopPts = [
    (0, 2.5),
    (0.12, 8.5),
    (0.3, 15.5),
    (0.5, 18.6),
    (0.66, 17.2),
    (0.8, 12.6),
    (0.91, 6.6),
    (1, 0),
  ];
  static const List<(double, double)> _restBottomPts = [
    (0, 19),
    (0.16, 21.5),
    (0.36, 23.2),
    (0.55, 22.4),
    (0.7, 18.4),
    (0.83, 11.8),
    (0.93, 5.2),
    (1, 0),
  ];

  /// Demi-épaisseur de la queue relevée, la même des deux côtés.
  static const List<(double, double)> _raisedPts = [
    (0, 11),
    (0.15, 16.5),
    (0.36, 20),
    (0.55, 20.4),
    (0.72, 17),
    (0.85, 11.2),
    (0.94, 5),
    (1, 0),
  ];

  static final List<double> _restTop = _sampleProfile(_restTopPts);
  static final List<double> _restBottom = _sampleProfile(_restBottomPts);
  static final List<double> _raisedWidth = _sampleProfile(_raisedPts);

  static List<double> _sampleProfile(List<(double, double)> pts) => [
    for (var i = 0; i <= _tailSteps; i++) _profileAt(pts, i / _tailSteps),
  ];

  /// Courbe lisse (Hermite, tangentes de Catmull-Rom) par les points [pts],
  /// à l'abscisse [s].
  static double _profileAt(List<(double, double)> pts, double s) {
    var k = 0;
    while (k < pts.length - 2 && s > pts[k + 1].$1) {
      k++;
    }
    double slope(int j) {
      final a = pts[math.max(0, j - 1)];
      final b = pts[math.min(pts.length - 1, j + 1)];
      return (b.$2 - a.$2) / (b.$1 - a.$1);
    }

    final (s0, v0) = pts[k];
    final (s1, v1) = pts[k + 1];
    final h = s1 - s0;
    final u = ((s - s0) / h).clamp(0.0, 1.0);
    final m0 = slope(k) * h;
    final m1 = slope(k + 1) * h;
    final u2 = u * u;
    final u3 = u2 * u;
    final v =
        (2 * u3 - 3 * u2 + 1) * v0 +
        (u3 - 2 * u2 + u) * m0 +
        (-2 * u3 + 3 * u2) * v1 +
        (u3 - u2) * m1;
    return math.max(0, v);
  }

  /// Mèches qui découpent les bords : (début, fin, saillie en px), sur le
  /// dos (dessus) puis sur le ventre (dessous). Chacune gonfle doucement et
  /// finit en crochet tourné vers le bout, comme les touffes du plastron.
  static const List<(double, double, double)> _topLocks = [
    (0.4, 0.58, 2.8),
    (0.62, 0.77, 2.4),
    (0.83, 0.91, 1.5),
  ];
  static const List<(double, double, double)> _bottomLocks = [
    (0.47, 0.65, 2.6),
    (0.71, 0.85, 2.1),
  ];

  /// Sous chaque pointe, le bord repart en arrière ([_lockHook], en fraction
  /// de la longueur) et rentre de [_lockNotch] px : la pointe surplombe.
  static const double _lockHook = 0.022;
  static const double _lockNotch = 1.3;

  /// Au repos, la queue part presque à plat et son bout retombe vers le sol ;
  /// relevée, elle dessine un panache doucement recourbé vers le haut (jamais
  /// un bâton raide).
  static const double _tailLift = 0.145;
  static const double _tailDroop = 0.92;
  static const double _tailPlumeCurl = 0.34;
  static const double _tailFloorY = 234.5;

  // Limite orange / blanc, du dessus (s = 1) au dessous (s = -1) : trois
  // mèches en flamme pointées vers la base, aux flancs creusés (la courbe
  // passe par ces points, lissée).
  static const List<(double, double)> _tipEdge = [
    (0.6, 1.25),
    (0.575, 0.86),
    (0.5, 0.66),
    (0.585, 0.55),
    (0.655, 0.4),
    (0.6, 0.24),
    (0.515, 0.08),
    (0.6, -0.05),
    (0.675, -0.22),
    (0.63, -0.42),
    (0.56, -0.58),
    (0.645, -0.68),
    (0.71, -0.82),
    (0.69, -1.25),
  ];

  /// Courbe lissée (Catmull-Rom) par les points de [pts], ajoutée à [path]
  /// depuis son point courant (qui doit être le premier de [pts]).
  static void _smoothThrough(Path path, List<Offset> pts) {
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[math.max(0, i - 1)];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = pts[math.min(pts.length - 1, i + 2)];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
  }

  /// Modelé de la queue, du dessus (s = 1) au dessous (s = -1) : rien en
  /// haut, l'ombre dès le milieu, pleine sur le ventre de la queue.
  static final List<(double, Color)> _tailShadeOrange = [
    (1.4, _white),
    (0.2, _white),
    (-0.3, _shadeAt(_warmShade, 0.55)),
    (-0.75, _shadeAt(_warmShade, 1)),
    (-1.4, _shadeAt(_warmShade, 1.15)),
  ];
  static final List<(double, Color)> _tailShadeWhite = [
    (1.4, _white),
    (0.2, _white),
    (-0.3, _shadeAt(_coolShade, 0.6)),
    (-0.75, _shadeAt(_coolShade, 1)),
    (-1.4, _shadeAt(_coolShade, 1.15)),
  ];

  /// Lumière sur le dos de la queue.
  static const List<(double, Color)> _tailLight = [
    (1.4, Color(0x00FFF0E0)),
    (0.92, Color(0x00FFF0E0)),
    (0.68, Color(0x52FFF0E0)),
    (0.36, Color(0x00FFF0E0)),
    (-1.4, Color(0x00FFF0E0)),
  ];

  /// Mèches de poil peintes dans la queue : (début, fin, hauteur s), en
  /// fractions ; chacune s'affine vers son bout.
  static const List<(double, double, double)> _tailStrands = [
    (0.12, 0.34, 0.42),
    (0.22, 0.46, 0.02),
    (0.16, 0.38, -0.42),
    (0.62, 0.84, 0.22),
    (0.68, 0.9, -0.28),
  ];
  static final Paint _strandOrange = Paint()
    ..color = _shadeAt(_warmShade, 0.62)
    ..blendMode = BlendMode.multiply;
  static final Paint _strandWhite = Paint()
    ..color = _shadeAt(_coolShade, 0.8)
    ..blendMode = BlendMode.multiply;
  static final Paint _meshPaint = Paint();

  /// Ombre du corps sur la naissance de la queue (centrée sur l'origine).
  static final Paint _tailRootShade = _multiply(
    Gradient.radial(
      Offset.zero,
      30,
      [_shadeAt(_warmShade, 1), _shadeAt(_warmShade, 0.35), _white],
      const [0, 0.45, 1],
    ),
  );
  static final Paint _meshMultiply = Paint()..blendMode = BlendMode.multiply;

  /// Maillage qui épouse la queue : une colonne de couleur par hauteur [s],
  /// interpolée d'une colonne à l'autre.
  static Vertices _tailMesh(_TailSpine spine, List<(double, Color)> columns) {
    final cols = columns.length;
    final positions = <Offset>[];
    final colors = <Color>[];
    for (var i = 0; i <= _tailSteps; i++) {
      for (final (s, color) in columns) {
        positions.add(spine.at(i / _tailSteps, s));
        colors.add(color);
      }
    }
    final indices = <int>[];
    for (var i = 0; i < _tailSteps; i++) {
      for (var c = 0; c < cols - 1; c++) {
        final v = i * cols + c;
        indices.addAll([v, v + 1, v + cols + 1, v, v + cols + 1, v + cols]);
      }
    }
    return Vertices(
      VertexMode.triangles,
      positions,
      colors: colors,
      indices: indices,
    );
  }

  static void _drawMesh(
    Canvas canvas,
    _TailSpine spine,
    List<(double, Color)> columns,
    Paint paint,
  ) {
    final mesh = _tailMesh(spine, columns);
    canvas.drawVertices(mesh, BlendMode.dst, paint);
    mesh.dispose();
  }

  /// Trait de pinceau le long de [pts] : épais de [width] au départ, il
  /// s'effile jusqu'à rien au dernier point.
  static void _addTaper(Path path, List<Offset> pts, double width) {
    final n = pts.length;
    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i < n; i++) {
      final a = pts[math.max(0, i - 1)];
      final b = pts[math.min(n - 1, i + 1)];
      final d = b - a;
      final len = d.distance;
      if (len == 0) continue;
      final k = 1 - i / (n - 1);
      // Départ arrondi, fin effilée.
      final w = width * 0.5 * math.sqrt(k) * math.min(1, (i + 0.6) / 1.6);
      final nx = -d.dy / len * w;
      final ny = d.dx / len * w;
      left.add(pts[i] + Offset(nx, ny));
      right.add(pts[i] - Offset(nx, ny));
    }
    if (left.length < 2) return;
    path.moveTo(left.first.dx, left.first.dy);
    _smoothThrough(path, left);
    final back = right.reversed.toList();
    path.lineTo(back.first.dx, back.first.dy);
    _smoothThrough(path, back);
    path.close();
  }

  /// Mèches intérieures et prolongement des pointes du bord vers la base.
  static Path _strandsPath(_TailSpine spine) {
    final path = Path();
    for (final (t0, t1, s) in _tailStrands) {
      _addTaper(path, [
        for (var k = 0; k <= 8; k++)
          // La mèche s'écarte un peu de sa ligne vers le bout.
          spine.at(t0 + (t1 - t0) * k / 8, s + 0.14 * k / 8),
      ], 1.5);
    }
    for (final (locks, side) in [(_topLocks, 1.0), (_bottomLocks, -1.0)]) {
      for (final (s0, s1, _) in locks) {
        // Depuis le creux de l'encoche, la mèche rentre dans la queue.
        final len = (s1 - s0) * 0.85;
        _addTaper(path, [
          for (var k = 0; k <= 8; k++)
            spine.at(s1 - len * k / 8, side * (0.97 - 0.3 * k / 8)),
        ], 1.6);
      }
    }
    return path;
  }

  /// Saillie des mèches de [locks] à la fraction [t] (px).
  static double _lockBump(double t, List<(double, double, double)> locks) {
    var e = 0.0;
    for (final (s0, s1, b) in locks) {
      if (t >= s0 && t <= s1) e += b * math.pow((t - s0) / (s1 - s0), 1.7);
    }
    return e;
  }

  /// Bord [side] (1 dessus, -1 dessous) de la base au bout, découpé par
  /// [locks] : les arcs des mèches sont lissés, leurs pointes restent nettes.
  static List<List<Offset>> _edgeRuns(
    _TailSpine spine,
    double side,
    List<(double, double, double)> locks, {
    double scale = 1,
  }) {
    final ends = [for (final (_, s1, _) in locks) s1];
    final ts = <double>{
      for (var i = 0; i <= _tailSteps; i++) i / _tailSteps,
      ...ends,
    }.toList()..sort();
    final runs = <List<Offset>>[];
    var run = <Offset>[];
    // Creux sous la dernière pointe : il se referme en avançant.
    var hollow = -1.0;
    const close = 0.075;
    for (final t in ts) {
      var extra = _lockBump(t, locks) * scale;
      if (hollow >= 0) {
        final u = (t - hollow) / close;
        if (u < 1) extra -= _lockNotch * scale * (1 - u) * (1 - u);
      }
      run.add(spine.edge(t, side, extra));
      if (ends.any((s1) => (s1 - t).abs() < 1e-9)) {
        // Pointe : la course s'arrête net, la suivante part du creux, un peu
        // en arrière et en dessous.
        runs.add(run);
        hollow = t - _lockHook * scale;
        run = [spine.edge(hollow, side, -_lockNotch * scale)];
      }
    }
    runs.add(run);
    return runs;
  }

  /// Ajoute les courses [runs] à [path] (déjà placé sur le premier point).
  static void _addRuns(Path path, List<List<Offset>> runs) {
    for (final run in runs) {
      if (run.isEmpty) continue;
      path.lineTo(run.first.dx, run.first.dy);
      _smoothThrough(path, run);
    }
  }

  static void _paintTail(Canvas canvas, FoxitoPose pose) {
    final lowered = ((pose.tailAngle + 0.48) / 0.60).clamp(0.0, 1.0);
    final raised = 1 - lowered;
    final baseOrigin = Offset(_tailBase.dx, _tailBase.dy - 0.48 * pose.breath);
    final spine = _TailSpine(
      baseOrigin,
      pose.tailAngle - _tailLift,
      pose.tailCurl - _tailPlumeCurl * raised * raised,
      _tailDroop * lowered,
      lowered,
      pose.tailWave,
    );

    // Ombre portée dynamique de la queue au sol : se resserre et s'éclaircit
    // naturellement à mesure que la queue se lève.
    final midBottom = spine.at(0.55, -1);
    final tipBottom = spine.at(0.92, -0.5);
    final shadowCenterX = (midBottom.dx * 0.62 + tipBottom.dx * 0.38).clamp(
      152.0,
      216.0,
    );
    final avgHeight =
        ((_tailFloorY - midBottom.dy) * 0.6 +
                (_tailFloorY - tipBottom.dy) * 0.4)
            .clamp(0.0, 110.0);
    final proximity = (1 - avgHeight / 105).clamp(0.18, 1.0);
    final shadowRx = (tipBottom.dx - _tailBase.dx).abs() * 0.48 + 18;
    final shadowRy = 4.6 + 2.2 * proximity;
    canvas.save();
    canvas.translate(shadowCenterX, 236);
    canvas.scale(shadowRx, shadowRy);
    _tailGroundShadow.color = Color.fromRGBO(0, 0, 0, proximity);
    canvas.drawCircle(Offset.zero, 1, _tailGroundShadow);
    canvas.restore();

    // Contour : le dos de la base au bout, puis le ventre du bout à la base.
    final upper = _edgeRuns(spine, 1, _topLocks);
    final lower = [
      // Posé au sol, le ventre de la queue s'écrase : ses mèches s'aplatissent.
      for (final run in _edgeRuns(
        spine,
        -1,
        _bottomLocks,
        scale: 0.3 + 0.7 * raised,
      ).reversed)
        run.reversed.toList(),
    ];
    final start = upper.first.first;
    final outline = Path()..moveTo(start.dx, start.dy);
    _addRuns(outline, upper);
    _addRuns(outline, lower);
    outline.close();

    canvas.drawPath(outline, _furPaint);

    canvas.save();
    canvas.clipPath(outline);
    _drawMesh(canvas, spine, _tailShadeOrange, _meshMultiply);

    // Le corps fait de l'ombre à la naissance de la queue.
    final root = spine.at(0.02, -0.1);
    canvas.save();
    canvas.translate(root.dx, root.dy);
    canvas.drawCircle(Offset.zero, 30, _tailRootShade);
    canvas.restore();

    final strands = _strandsPath(spine);
    canvas.drawPath(strands, _strandOrange);

    final edgePts = [for (final (t, s) in _tipEdge) spine.at(t, s)];
    final tip = Path();
    final first = spine.at(_tipEdge.first.$1, 1.4);
    tip
      ..moveTo(first.dx, first.dy)
      ..lineTo(edgePts.first.dx, edgePts.first.dy);
    _smoothThrough(tip, edgePts);
    for (var t = _tipEdge.last.$1; t <= 1.0001; t += 0.04) {
      final p = spine.at(math.min(t, 1), -1.4);
      tip.lineTo(p.dx, p.dy);
    }
    for (var t = 1.0; t >= _tipEdge.first.$1; t -= 0.04) {
      final p = spine.at(t, 1.4);
      tip.lineTo(p.dx, p.dy);
    }
    tip.close();
    canvas.drawPath(tip, _whitePaint);

    // Le bout blanc a son ombre à lui, lavande.
    canvas.save();
    canvas.clipPath(tip);
    _drawMesh(canvas, spine, _tailShadeWhite, _meshMultiply);
    canvas.drawPath(strands, _strandWhite);
    canvas.restore();

    _drawMesh(canvas, spine, _tailLight, _meshPaint);

    // Limite orange / blanc, coupée net par le contour.
    final edge = Path()..moveTo(edgePts.first.dx, edgePts.first.dy);
    _smoothThrough(edge, edgePts);
    canvas.drawPath(edge, _fineOutline);
    canvas.restore();

    canvas.drawPath(outline, _outline);
  }

  static void _paintBody(Canvas canvas, double headY) {
    canvas.drawPath(_body, _furPaint);
    canvas.save();
    canvas.clipPath(_body);
    canvas.drawPath(_body, _bodyVolume);
    // Ombre portée de la tête sur les épaules.
    canvas.save();
    canvas.translate(0, headY + 5);
    canvas.drawPath(_head, _headDrop);
    canvas.restore();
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
    canvas.translate(0, headY);
    canvas.drawPath(_chinShadow, _chinDrop);
    canvas.restore();
    canvas.drawPath(bib, _outline);
  }

  /// Jambe avant et patte arrière gauches (la droite est leur reflet).
  static void _paintLeg(Canvas canvas) {
    canvas.save();
    canvas.clipPath(_body);
    canvas.drawPath(_centerShade, _centerShadePaint);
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
    canvas.drawPath(_earFlap, _earFlapPaint);
    canvas.save();
    canvas.clipPath(_earHollow);
    canvas.drawPath(_earTufts, _whitePaint);
    canvas.drawPath(_earTufts, _earTuftLine);
    canvas.restore();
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
    canvas.drawPath(_head, _headVolume);
    canvas.drawPath(_head, _headSheen);
    canvas.drawPath(_crest, _crestPaint);
    canvas.drawPath(_crestRight, _crestRightPaint);
    canvas.drawPath(_faceShade, _faceShadeWarm);
    canvas.drawPath(_muzzle, _whitePaint);
    canvas.clipPath(_muzzle);
    canvas.drawPath(_muzzle, _muzzleVolume);
    canvas.drawPath(_faceShade, _faceShadeCool);
    canvas.restore();
    canvas.save();
    canvas.clipPath(_headLineClip);
    canvas.drawPath(_head, _outline);
    canvas.restore();
    canvas.drawPath(_tuft, _whitePaint);
    canvas.drawPath(_tuftLine, _outline);

    // Joues qui rosissent avec la joie.
    if (pose.happy > 0.01) {
      final alpha = pose.happy.clamp(0.0, 1.0);
      for (final blush in _blushPaints) {
        blush.color = Color.fromRGBO(0, 0, 0, alpha);
      }
      _blushHatch.color = _blushHatch.color.withValues(alpha: 0.75 * alpha);
      final hatch = Path();
      for (var i = 0; i < 2; i++) {
        final x = const [97.5, 152.5][i];
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 107.2), width: 19, height: 8),
          _blushPaints[i],
        );
        for (final dx in const [-3.6, 0.0, 3.6]) {
          hatch
            ..moveTo(x + dx + 0.6, 105.2)
            ..lineTo(x + dx - 0.9, 109);
        }
      }
      canvas.drawPath(hatch, _blushHatch);
    }

    _paintEye(canvas, 103.9, pose.lid);
    _paintEye(canvas, 144.4, pose.lid);

    canvas.drawPath(_nose, _noseFill);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(122.7, 103.8),
        width: 3.8,
        height: 1.5,
      ),
      _noseShine,
    );
    canvas.drawCircle(const Offset(126.7, 103.6), 0.55, _noseShine);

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
      canvas.drawLine(
        const Offset(125, 122.6),
        const Offset(125, 125.4),
        _tongueLine,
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

    canvas.drawOval(rect, _eyeFill);
    // Lumière renvoyée par la joue, en croissant au bas de l'œil.
    canvas.drawArc(
      rect.deflate(1.7),
      math.pi * 0.2,
      math.pi * 0.6,
      false,
      _eyeRim,
    );
    // Reflet : quand la paupière descend, il glisse juste sous elle et
    // rapetisse.
    final low = ((lidY - 79) / 4).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 0.3, math.max(84.8, lidY + 2.6)),
        width: 3.2 - 0.6 * low,
        height: 6.2 - 3.4 * low,
      ),
      _whitePaint,
    );
    // Second petit reflet, en bas à gauche.
    canvas.drawCircle(Offset(cx - 2.5, cy + 5.6), 1.1, _eyeSpark);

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
    canvas.drawPath(
      Path()
        ..moveTo(153.2, 69.4)
        ..quadraticBezierTo(153, 72.6, 155, 73.8),
      _sweatShine,
    );
    canvas.drawPath(_sweatDrop, _sweatOutline);
    canvas.restore();
    canvas.restore();
  }
}

/// Colonne vertébrale de la queue, échantillonnée une fois par image.
class _TailSpine {
  /// [origin] : attache dans le dos de Foxito (suit la respiration).
  /// [rest] : 1 pour la queue au repos, 0 pour la queue relevée.
  /// [wave] : écarts angulaires à la forme de base, répartis de la base au
  /// bout.
  _TailSpine(
    Offset origin,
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
      final u = f - i;
      // Fondu lisse d'un échantillon à l'autre (pas de cassure de courbure).
      final k = u * u * (3 - 2 * u);
      return wave[i] + (wave[i + 1] - wave[i]) * k;
    }

    // Courbure progressive : `droop` pèse surtout sur la seconde moitié au
    // repos, `curl` dessine un panache doux vers le haut quand la queue se
    // relève.
    double angleAt(double t) {
      final t2 = t * t;
      return angle +
          curl * t2 +
          droop * t2 * math.pow(t, 0.6).toDouble() +
          waveAt(t);
    }

    var x = origin.dx, y = origin.dy;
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
      final raised = FoxitoArt._raisedWidth[i];
      _top[i] = raised + (FoxitoArt._restTop[i] - raised) * rest;
      _bottom[i] = raised + (FoxitoArt._restBottom[i] - raised) * rest;
    }
  }

  final _x = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _y = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _nx = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _ny = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _top = List<double>.filled(FoxitoArt._tailSteps + 1, 0);
  final _bottom = List<double>.filled(FoxitoArt._tailSteps + 1, 0);

  /// Amortit en douceur toute ordonnée qui frôle le plan du sol (le ventre
  /// touffu s'écrase très légèrement contre le sol sans jamais le traverser).
  static double _cushionY(double y) {
    const floor = FoxitoArt._tailFloorY;
    const band = 5.0;
    const start = floor - band;
    if (y <= start) return y;
    final over = math.min((y - start) / band, 10.0);
    final e = math.exp(2 * over);
    return start + band * (e - 1) / (e + 1);
  }

  /// Point à la fraction [t] de la longueur (0 = base, 1 = bout), écarté de
  /// la colonne de [h] px le long de sa normale (vers le dos si positif).
  Offset _offset(double t, double h, bool below) {
    final f = t.clamp(0.0, 1.0) * FoxitoArt._tailSteps;
    final i = math.min(f.floor(), FoxitoArt._tailSteps - 1);
    final u = f - i;
    double lerp(List<double> v) => v[i] + (v[i + 1] - v[i]) * u;
    final py = lerp(_y) + lerp(_ny) * h;
    return Offset(lerp(_x) + lerp(_nx) * h, below ? _cushionY(py) : py);
  }

  double _width(double t, bool top) {
    final f = t.clamp(0.0, 1.0) * FoxitoArt._tailSteps;
    final i = math.min(f.floor(), FoxitoArt._tailSteps - 1);
    final v = top ? _top : _bottom;
    return v[i] + (v[i + 1] - v[i]) * (f - i);
  }

  /// Point à la fraction [t] de la longueur et à la fraction [s] de la
  /// demi-épaisseur (1 = bord du dessus, -1 = bord du dessous).
  Offset at(double t, double s) => _offset(t, s * _width(t, s >= 0), s < 0);

  /// Point du bord [side] (1 dessus, -1 dessous) à la fraction [t], écarté
  /// de [extra] px vers l'extérieur (mèches) ; jamais de l'autre côté de la
  /// colonne.
  Offset edge(double t, double side, double extra) {
    final w = math.max(0.0, _width(t, side > 0) + extra);
    return _offset(t, side * w, side < 0);
  }
}
