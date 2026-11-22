import 'dart:math' as math;
import 'dart:ui';

/// Drapeaux des langues de gamico tracés en code (ils remplacent les
/// anciens `assets/flags/<langue>.png`).
///
/// Comme l'ancien `Image.asset(fit: BoxFit.fill)`, un drapeau remplit tout le
/// rectangle donné ; seuls les emblèmes (disque, étoiles, roue, armoiries)
/// gardent leurs proportions.
abstract final class FlagArt {
  /// Langues dont le drapeau est dessiné.
  static const List<String> languageCodes = [
    'bn',
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'pt',
    'ru',
    'zh',
  ];

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _line(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  static void paint(Canvas canvas, Size size, String languageCode) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, h));
    switch (languageCode) {
      case 'fr':
        _bands(canvas, w, h, const [
          Color(0xFF002395),
          Color(0xFFFFFFFF),
          Color(0xFFED2939),
        ], vertical: true);
      case 'de':
        _bands(canvas, w, h, const [
          Color(0xFF000000),
          Color(0xFFDD0000),
          Color(0xFFFFCE00),
        ]);
      case 'ru':
        _bands(canvas, w, h, const [
          Color(0xFFFFFFFF),
          Color(0xFF0039A6),
          Color(0xFFD52B1E),
        ]);
      case 'hi':
        _india(canvas, w, h);
      case 'bn':
        _bangladesh(canvas, w, h);
      case 'zh':
        _china(canvas, w, h);
      case 'en':
        _unitedKingdom(canvas, w, h);
      case 'es':
        _spain(canvas, w, h);
      case 'pt':
        _portugal(canvas, w, h);
      default:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h),
          _fill(const Color(0xFF9E9E9E)),
        );
    }
    canvas.restore();
  }

  static void _bands(
    Canvas canvas,
    double w,
    double h,
    List<Color> colors, {
    bool vertical = false,
  }) {
    final n = colors.length;
    for (var i = 0; i < n; i++) {
      final rect = vertical
          ? Rect.fromLTRB(w * i / n, 0, w * (i + 1) / n, h)
          : Rect.fromLTRB(0, h * i / n, w, h * (i + 1) / n);
      // Léger recouvrement : pas de liseré d'anticrénelage entre deux bandes.
      canvas.drawRect(
        i < n - 1
            ? (vertical
                  ? Rect.fromLTRB(rect.left, 0, rect.right + 0.5, h)
                  : Rect.fromLTRB(0, rect.top, w, rect.bottom + 0.5))
            : rect,
        _fill(colors[i]),
      );
    }
  }

  static void _india(Canvas canvas, double w, double h) {
    _bands(canvas, w, h, const [
      Color(0xFFFF9933),
      Color(0xFFFFFFFF),
      Color(0xFF128807),
    ]);
    const navy = Color(0xFF000088);
    final r = math.min(h * 0.13, w * 0.087);
    final c = Offset(w / 2, h / 2);
    canvas.drawCircle(c, r, _line(navy, r * 0.1));
    canvas.drawCircle(c, r * 0.17, _fill(navy));
    final spoke = _line(navy, r * 0.05);
    for (var i = 0; i < 24; i++) {
      final a = 2 * math.pi * i / 24;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r * 0.17), c + d * (r * 0.95), spoke);
    }
  }

  static void _bangladesh(Canvas canvas, double w, double h) {
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _fill(const Color(0xFF006A4E)));
    canvas.drawCircle(
      Offset(w * 0.45, h / 2),
      math.min(w * 0.2, h / 3),
      _fill(const Color(0xFFF42A41)),
    );
  }

  static void _china(Canvas canvas, double w, double h) {
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _fill(const Color(0xFFDE2910)));
    final sx = w / 30, sy = h / 20, u = math.min(sx, sy);
    final gold = _fill(const Color(0xFFFFDE00));
    final big = Offset(5 * sx, 5 * sy);
    canvas.drawPath(_star(big, 3 * u, -math.pi / 2), gold);
    for (final (x, y) in const [
      (10.0, 2.0),
      (12.0, 4.0),
      (12.0, 7.0),
      (10.0, 9.0),
    ]) {
      final c = Offset(x * sx, y * sy);
      final toBig = math.atan2(big.dy - c.dy, big.dx - c.dx);
      canvas.drawPath(_star(c, u, toBig), gold);
    }
  }

  /// Étoile à cinq branches, une pointe dans la direction [angle].
  static Path _star(Offset c, double r, double angle) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = angle + math.pi * i / 5;
      final d = i.isEven ? r : r * 0.382;
      final p = c + Offset(math.cos(a), math.sin(a)) * d;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static void _unitedKingdom(Canvas canvas, double w, double h) {
    // Dessin officiel en 60 × 30, étiré au rectangle.
    canvas.save();
    canvas.scale(w / 60, h / 30);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 60, 30),
      _fill(const Color(0xFF012169)),
    );
    final saltire = Path()
      ..moveTo(0, 0)
      ..lineTo(60, 30)
      ..moveTo(60, 0)
      ..lineTo(0, 30);
    canvas.drawPath(saltire, _line(const Color(0xFFFFFFFF), 6));
    // Les bandes rouges en sautoir sont décalées dans le sens horaire.
    canvas.save();
    canvas.clipPath(
      Path()
        ..moveTo(30, 15)
        ..lineTo(60, 15)
        ..lineTo(60, 30)
        ..close()
        ..moveTo(30, 15)
        ..lineTo(30, 30)
        ..lineTo(0, 30)
        ..close()
        ..moveTo(30, 15)
        ..lineTo(0, 15)
        ..lineTo(0, 0)
        ..close()
        ..moveTo(30, 15)
        ..lineTo(30, 0)
        ..lineTo(60, 0)
        ..close(),
    );
    canvas.drawPath(saltire, _line(const Color(0xFFC8102E), 4));
    canvas.restore();
    final cross = Path()
      ..moveTo(30, 0)
      ..lineTo(30, 30)
      ..moveTo(0, 15)
      ..lineTo(60, 15);
    canvas.drawPath(cross, _line(const Color(0xFFFFFFFF), 10));
    canvas.drawPath(cross, _line(const Color(0xFFC8102E), 6));
    canvas.restore();
  }

  static const Color _gold = Color(0xFFFFC400);
  static const Color _heraldicRed = Color(0xFFC60B1E);

  static void _spain(Canvas canvas, double w, double h) {
    _bands(canvas, w, h, const [_heraldicRed, _gold, _gold, _heraldicRed]);

    // Armoiries simplifiées, dans un repère où la hauteur du drapeau vaut 100.
    final e = math.min(h / 100, w / 150);
    canvas.save();
    canvas.translate(w / 3, h / 2);
    canvas.scale(e);

    final ink = _line(const Color(0xFF5C3A00), 0.5);
    final gold = _fill(_gold);
    final red = _fill(_heraldicRed);
    final white = _fill(const Color(0xFFF2F2F2));
    final blue = _fill(const Color(0xFF0039A6));

    // Colonnes d'Hercule et leur ruban.
    for (final side in const [-1.0, 1.0]) {
      final x = side * 15;
      final column = Rect.fromLTRB(x - 2, -6, x + 2, 14);
      canvas.drawRect(column, white);
      canvas.drawRect(column, ink);
      for (final band in [
        Rect.fromLTRB(x - 3.2, -9, x + 3.2, -6),
        Rect.fromLTRB(x - 3.2, 14, x + 3.2, 16),
      ]) {
        canvas.drawRect(band, gold);
        canvas.drawRect(band, ink);
      }
      final crown = Path()
        ..moveTo(x - 2.6, -9)
        ..lineTo(x - 2.6, -11.5)
        ..lineTo(x - 1.3, -10.3)
        ..lineTo(x, -12.5)
        ..lineTo(x + 1.3, -10.3)
        ..lineTo(x + 2.6, -11.5)
        ..lineTo(x + 2.6, -9)
        ..close();
      canvas.drawPath(crown, gold);
      canvas.drawPath(crown, ink);
      canvas.drawRect(Rect.fromLTRB(x - 3.2, 16, x + 3.2, 18.5), blue);
      final ribbon = Path()
        ..moveTo(x - side * 4.5, -1)
        ..quadraticBezierTo(x, 1.5, x + side * 4.5, 4)
        ..lineTo(x + side * 4.5, 6.5)
        ..quadraticBezierTo(x, 4, x - side * 4.5, 1.5)
        ..close();
      canvas.drawPath(ribbon, red);
      canvas.drawPath(ribbon, ink);
    }

    // Écu écartelé.
    final shield = Path()
      ..moveTo(-10, -6)
      ..lineTo(10, -6)
      ..lineTo(10, 8)
      ..quadraticBezierTo(10, 16, 0, 16)
      ..quadraticBezierTo(-10, 16, -10, 8)
      ..close();
    canvas.save();
    canvas.clipPath(shield);
    canvas.drawRect(const Rect.fromLTRB(-10, -6, 0, 5), red);
    canvas.drawRect(const Rect.fromLTRB(0, -6, 10, 5), white);
    canvas.drawRect(const Rect.fromLTRB(-10, 5, 0, 16), gold);
    canvas.drawRect(const Rect.fromLTRB(0, 5, 10, 16), red);
    // Castille : un château d'or.
    final castle = Path()
      ..moveTo(-7.5, 2.5)
      ..lineTo(-7.5, -1.5)
      ..lineTo(-6.5, -1.5)
      ..lineTo(-6.5, -3.5)
      ..lineTo(-3.5, -3.5)
      ..lineTo(-3.5, -1.5)
      ..lineTo(-2.5, -1.5)
      ..lineTo(-2.5, 2.5)
      ..close();
    canvas.drawPath(castle, gold);
    // León : un lion pourpre.
    canvas.drawOval(
      const Rect.fromLTRB(2.5, -3.5, 7.5, 2.8),
      _fill(const Color(0xFF9B2C7A)),
    );
    // Aragon : pals de gueules.
    for (var i = 0; i < 4; i++) {
      final x = -9 + i * 2.4;
      canvas.drawRect(Rect.fromLTRB(x, 5, x + 1.2, 16), red);
    }
    // Navarre : chaînes d'or.
    final chains = _line(_gold, 0.8);
    canvas.drawRect(const Rect.fromLTRB(2, 7, 8, 13), chains);
    canvas.drawLine(const Offset(2, 7), const Offset(8, 13), chains);
    canvas.drawLine(const Offset(8, 7), const Offset(2, 13), chains);
    canvas.restore();
    canvas.drawPath(shield, ink);
    // Écusson des Bourbons au centre.
    canvas.drawOval(const Rect.fromLTRB(-2.6, 1.6, 2.6, 7.6), red);
    canvas.drawOval(const Rect.fromLTRB(-1.9, 2.3, 1.9, 6.9), blue);

    // Couronne royale.
    final crown = Path()
      ..moveTo(-9, -6)
      ..lineTo(-9, -8.5)
      ..quadraticBezierTo(-8, -14.5, 0, -15)
      ..quadraticBezierTo(8, -14.5, 9, -8.5)
      ..lineTo(9, -6)
      ..close();
    canvas.drawPath(crown, gold);
    canvas.drawPath(
      Path()
        ..moveTo(-6.5, -8.5)
        ..quadraticBezierTo(-5.5, -12.8, 0, -13.2)
        ..quadraticBezierTo(5.5, -12.8, 6.5, -8.5)
        ..close(),
      red,
    );
    canvas.drawRect(const Rect.fromLTRB(-9, -8.5, 9, -6), gold);
    canvas.drawPath(crown, ink);
    canvas.drawLine(const Offset(-9, -8.5), const Offset(9, -8.5), ink);
    final cross = _line(_gold, 1.2);
    canvas.drawLine(const Offset(0, -15), const Offset(0, -18.5), cross);
    canvas.drawLine(const Offset(-1.3, -17.2), const Offset(1.3, -17.2), cross);

    canvas.restore();
  }

  static void _portugal(Canvas canvas, double w, double h) {
    canvas.drawRect(
      Rect.fromLTRB(0, 0, w * 0.4 + 0.5, h),
      _fill(const Color(0xFF006600)),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.4, 0, w, h),
      _fill(const Color(0xFFFF0000)),
    );

    // Sphère armillaire et écu, dans un repère où la hauteur vaut 100.
    final e = math.min(h / 100, w / 150);
    canvas.save();
    canvas.translate(w * 0.4, h / 2);
    canvas.scale(e);

    const yellow = Color(0xFFFFFF00);
    const black = Color(0xFF000000);
    void band(Path path) {
      canvas.drawPath(path, _line(black, 3.6));
      canvas.drawPath(path, _line(yellow, 2.6));
    }

    band(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 24)));
    band(Path()..addArc(const Rect.fromLTRB(-24, -10, 24, 10), 0, math.pi));
    band(
      Path()..addArc(
        const Rect.fromLTRB(-23, -22, 23, -2),
        math.pi * 0.08,
        math.pi * 0.84,
      ),
    );
    band(
      Path()..addArc(
        const Rect.fromLTRB(-23, 2, 23, 22),
        math.pi * 1.08,
        math.pi * 0.84,
      ),
    );
    band(
      Path()
        ..moveTo(-20, -13)
        ..quadraticBezierTo(0, 4, 20, 13),
    );

    // Écu : bordure rouge aux sept châteaux, champ blanc aux cinq quinas.
    Path shieldPath(
      double halfWidth,
      double top,
      double bottom, [
      double x = 0,
    ]) => Path()
      ..moveTo(x - halfWidth, top)
      ..lineTo(x + halfWidth, top)
      ..lineTo(x + halfWidth, bottom - halfWidth)
      ..quadraticBezierTo(x + halfWidth, bottom, x, bottom)
      ..quadraticBezierTo(
        x - halfWidth,
        bottom,
        x - halfWidth,
        bottom - halfWidth,
      )
      ..close();

    final outer = shieldPath(14, -16, 17);
    final inner = shieldPath(9.5, -11.5, 12.5);
    final ink = _line(black, 0.6);
    canvas.drawPath(outer, _fill(const Color(0xFFFF0000)));
    canvas.drawPath(outer, ink);
    canvas.drawPath(inner, _fill(const Color(0xFFFFFFFF)));
    canvas.drawPath(inner, ink);

    final castle = _fill(yellow);
    for (final (x, y) in const [
      (-11.8, -13.8),
      (0.0, -13.8),
      (11.8, -13.8),
      (-11.8, -1.0),
      (11.8, -1.0),
      (-9.0, 11.0),
      (9.0, 11.0),
    ]) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: 3, height: 3),
        castle,
      );
    }

    final quina = _fill(const Color(0xFF003399));
    final dot = _fill(const Color(0xFFFFFFFF));
    for (final (x, y) in const [
      (0.0, -6.0),
      (-5.5, 0.0),
      (0.0, 0.0),
      (5.5, 0.0),
      (0.0, 6.0),
    ]) {
      canvas.drawPath(shieldPath(2.1, y - 2.6, y + 2.8, x), quina);
      canvas.drawCircle(Offset(x, y), 0.55, dot);
    }

    canvas.restore();
  }
}
