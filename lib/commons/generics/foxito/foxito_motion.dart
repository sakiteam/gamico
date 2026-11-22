import 'dart:math' as math;

/// Humeur de Foxito.
enum FeelingType { sad, happy, normal, anxious }

/// Une image de Foxito : tout ce que `FoxitoArt` doit savoir pour la dessiner.
class FoxitoPose {
  /// Humeur affichée (bouche, joues, goutte de sueur).
  final FeelingType feeling;

  /// Direction de la naissance de la queue, en radians : 0 = couchée vers la
  /// droite, négatif = relevée.
  final double tailAngle;

  /// Courbure ajoutée vers le bout de la queue, en radians (positif = le bout
  /// retombe, négatif = il se recourbe vers le haut).
  final double tailCurl;

  /// Paupières : 0 = yeux ouverts, 1 = fermés.
  final double lid;

  /// Rotation des oreilles vers l'extérieur, en radians.
  final double leftEar;
  final double rightEar;

  /// Respiration, de -1 à 1.
  final double breath;

  /// Décalage vertical de la tête (positif = vers le bas).
  final double headY;

  /// Décalage horizontal de tout le corps (tremblement).
  final double shiverX;

  /// Avancée de la goutte de sueur sur sa course (0 → 1).
  final double sweat;

  const FoxitoPose({
    this.feeling = FeelingType.normal,
    this.tailAngle = 0.12,
    this.tailCurl = 0,
    this.lid = 0,
    this.leftEar = 0,
    this.rightEar = 0,
    this.breath = 0,
    this.headY = 0,
    this.shiverX = 0,
    this.sweat = 0,
  });
}

/// Réglages d'une humeur ; [FoxitoMotion] glisse de l'une à l'autre.
class _Mood {
  /// Durée d'un battement de queue (s).
  final double period;

  /// Angle de la queue au repos et hauteur à laquelle elle se relève.
  final double rest;
  final double raise;

  /// Fouet du bout de la queue.
  final double curl;

  /// Intervalle moyen entre deux clignements (s).
  final double blinkEvery;

  /// Oreilles qui tombent vers l'extérieur.
  final double earDroop;

  /// Tête baissée et petits hochements de joie.
  final double headY;
  final double bounce;

  /// Amplitude du tremblement.
  final double shiver;

  const _Mood({
    required this.period,
    required this.rest,
    required this.raise,
    required this.curl,
    required this.blinkEvery,
    this.earDroop = 0,
    this.headY = 0,
    this.bounce = 0,
    this.shiver = 0,
  });

  static const normal = _Mood(
    period: 1.5,
    rest: 0.12,
    raise: 0.62,
    curl: 1.3,
    blinkEvery: 3.75,
  );

  static const happy = _Mood(
    period: 0.9,
    rest: 0.06,
    raise: 0.7,
    curl: 1.35,
    blinkEvery: 3.75,
    earDroop: -0.04,
    bounce: 1.3,
  );

  static const sad = _Mood(
    period: 2.6,
    rest: 0.22,
    raise: 0.16,
    curl: 0.45,
    blinkEvery: 4.5,
    earDroop: 0.16,
    headY: 1.6,
  );

  static const anxious = _Mood(
    period: 0.6,
    rest: 0.14,
    raise: 0.2,
    curl: 0.55,
    blinkEvery: 2.3,
    earDroop: 0.08,
    headY: 0.3,
    shiver: 0.45,
  );

  static _Mood of(FeelingType feeling) => switch (feeling) {
    FeelingType.normal => normal,
    FeelingType.happy => happy,
    FeelingType.sad => sad,
    FeelingType.anxious => anxious,
  };
}

/// Anime Foxito en continu : chaque appel à [update] avance le temps et rend
/// la pose du moment. Les changements d'humeur sont lissés (la queue ne saute
/// jamais d'une position à l'autre).
class FoxitoMotion {
  FoxitoMotion({int seed = 7}) : _random = math.Random(seed) {
    _nextBlink = _jitter(_Mood.normal.blinkEvery);
    _nextTwitch = 4 + _random.nextDouble() * 3;
  }

  final math.Random _random;

  double _time = 0;
  double _tailPhase = 0;

  // Réglages courants, lissés vers ceux de l'humeur demandée.
  double _period = _Mood.normal.period;
  double _rest = _Mood.normal.rest;
  double _raise = _Mood.normal.raise;
  double _curl = _Mood.normal.curl;
  double _earDroop = 0;
  double _headY = 0;
  double _bounce = 0;
  double _shiver = 0;

  // Clignement.
  double _sinceBlink = 0;
  late double _nextBlink;
  double _blinkT = -1;

  // Oreille qui frémit.
  double _sinceTwitch = 0;
  late double _nextTwitch;
  double _twitchT = -1;
  bool _twitchLeft = true;

  static const double _blinkDuration = 0.24;
  static const double _twitchDuration = 0.32;

  FoxitoPose _pose = const FoxitoPose();
  FoxitoPose get pose => _pose;

  double _jitter(double every) => every * (0.75 + _random.nextDouble() * 0.5);

  FoxitoPose update(double dt, FeelingType feeling) {
    dt = dt.clamp(0.0, 0.1);
    _time += dt;

    final mood = _Mood.of(feeling);
    final k = 1 - math.exp(-dt * 5);
    double ease(double from, double to) => from + (to - from) * k;

    _period = ease(_period, mood.period);
    _rest = ease(_rest, mood.rest);
    _raise = ease(_raise, mood.raise);
    _curl = ease(_curl, mood.curl);
    _earDroop = ease(_earDroop, mood.earDroop);
    _headY = ease(_headY, mood.headY);
    _bounce = ease(_bounce, mood.bounce);
    _shiver = ease(_shiver, mood.shiver);

    // Queue : elle se relève, le bout traîne en dessous ; elle retombe, le
    // bout se recourbe vers le haut — un fouet continu.
    _tailPhase = (_tailPhase + dt / _period) % 1;
    final wave = 2 * math.pi * _tailPhase;
    final lift = 0.5 - 0.5 * math.cos(wave);
    final tailAngle = _rest - _raise * lift;
    final tailCurl = _curl * math.sin(wave);

    // Clignement.
    _sinceBlink += dt;
    if (_blinkT < 0 && _sinceBlink >= _nextBlink) {
      _blinkT = 0;
      _sinceBlink = 0;
      _nextBlink = _jitter(mood.blinkEvery);
    }
    var blink = 0.0;
    if (_blinkT >= 0) {
      _blinkT += dt;
      if (_blinkT >= _blinkDuration) {
        _blinkT = -1;
      } else {
        blink = math.sin(math.pi * _blinkT / _blinkDuration);
      }
    }

    // Frémissement d'une oreille de temps en temps.
    _sinceTwitch += dt;
    if (_twitchT < 0 && _sinceTwitch >= _nextTwitch) {
      _twitchT = 0;
      _sinceTwitch = 0;
      _nextTwitch = 4 + _random.nextDouble() * 4;
      _twitchLeft = _random.nextBool();
    }
    var twitch = 0.0;
    if (_twitchT >= 0) {
      _twitchT += dt;
      if (_twitchT >= _twitchDuration) {
        _twitchT = -1;
      } else {
        twitch = 0.16 * math.sin(2 * math.pi * _twitchT / _twitchDuration);
      }
    }

    final headY = _headY - _bounce * (0.5 - 0.5 * math.cos(2 * wave));
    final shiverX =
        _shiver *
        math.sin(2 * math.pi * 11 * _time) *
        (0.6 + 0.4 * math.sin(2 * math.pi * 0.7 * _time));

    _pose = FoxitoPose(
      feeling: feeling,
      tailAngle: tailAngle,
      tailCurl: tailCurl,
      lid: blink,
      leftEar: _earDroop + (_twitchLeft ? twitch : 0),
      rightEar: _earDroop + (_twitchLeft ? 0 : twitch),
      breath: math.sin(2 * math.pi * _time / 3.2),
      headY: headY,
      shiverX: shiverX,
      sweat: (_time / 1.8) % 1,
    );
    return _pose;
  }
}
