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

  /// Part de chaque humeur dans le visage (0 → 1), qui glisse d'une humeur
  /// à l'autre ; l'humeur normale a le reste. Par défaut, celle de
  /// [feeling] seule.
  final double happy;
  final double sad;
  final double anxious;

  /// Écart de la queue à sa forme de base, en radians, à intervalles
  /// réguliers de la base (indice 0, toujours nul) au bout : le retard du
  /// bout sur la base, ses rebonds et ses pichenettes.
  final List<double> tailWave;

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
    double? happy,
    double? sad,
    double? anxious,
    this.tailWave = const [],
  }) : happy = happy ?? (feeling == FeelingType.happy ? 1 : 0),
       sad = sad ?? (feeling == FeelingType.sad ? 1 : 0),
       anxious = anxious ?? (feeling == FeelingType.anxious ? 1 : 0);

  /// Part de l'humeur normale dans le visage.
  double get normal => math.max(0, 1 - happy - sad - anxious);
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
    this.earDroop = 0,
    this.headY = 0,
    this.bounce = 0,
    this.shiver = 0,
  });

  static const normal = _Mood(period: 3.2, rest: 0.12, raise: 0.46, curl: 1.3);

  static const happy = _Mood(
    period: 1.25,
    rest: 0.06,
    raise: 0.6,
    curl: 1.35,
    earDroop: -0.04,
    bounce: 1.3,
  );

  static const sad = _Mood(
    period: 5,
    rest: 0.22,
    raise: 0.1,
    curl: 0.45,
    earDroop: 0.16,
    headY: 1.6,
  );

  static const anxious = _Mood(
    period: 0.8,
    rest: 0.14,
    raise: 0.16,
    curl: 0.55,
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

  // Boucle des anciennes images (14 images de 0,125 s) : la tête s'abaisse
  // de quelques pixels puis remonte, et Foxito cligne lentement à la fin.
  static const double _loop = 1.75;
  double _loopT = 0;

  /// Décalage de la tête (px) à chaque image de la boucle.
  static const List<double> _bob = [0, 0, 2, 2, 3, 3, 3, 3, 2, 2, 3, 3, 2, 2];

  /// Paupières à chaque image de la boucle : un clignement lent en quatre
  /// temps (mi-clos, fermé, mi-clos, presque ouvert).
  static const List<double> _lids = [
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.46, 1, 0.46, 0.31, //
  ];

  /// Valeur de [frames] à l'image (non entière) [u] de la boucle, fondue
  /// entre deux images.
  static double _frame(List<double> frames, double u) {
    final i = u.floor() % frames.length;
    final j = (i + 1) % frames.length;
    final f = u - u.floor();
    final k = f * f * (3 - 2 * f);
    return frames[i] + (frames[j] - frames[i]) * k;
  }

  // Visage : part de chaque humeur.
  double _happy = 0, _sad = 0, _anxious = 0;

  // Queue. Une queue touffue ne serpente pas : elle pivote d'un bloc depuis
  // sa naissance et ne se plie que dans un sens à la fois. Deux degrés de
  // liberté seulement, chacun un ressort amorti :
  // - la flexion : la direction du bout suit celle de la base avec retard
  //   (le bout traîne quand la queue se lève, puis la rattrape) ;
  // - la pichenette : seul le dernier tiers se recourbe un instant, de
  //   temps en temps.
  double _tipAngle = 0.12, _tipSpeed = 0;
  double _flick = 0, _flickSpeed = 0;
  bool _tailStarted = false;
  double _sinceFlick = 0;
  late double _nextFlick = 3 + _random.nextDouble() * 4;

  // Ampleur du battement en cours : chaque battement diffère un peu du
  // précédent, pour que la queue ne batte pas comme un métronome.
  double _beatAmp = 1, _nextBeatAmp = 1;

  /// Nombre d'échantillons de [FoxitoPose.tailWave], de la base au bout.
  static const int _waveSamples = 13;

  // Oreille qui frémit.
  double _sinceTwitch = 0;
  late double _nextTwitch;
  double _twitchT = -1;
  bool _twitchLeft = true;

  static const double _twitchDuration = 0.32;

  /// Avance la flexion et la pichenette de [dt] ; la base de la queue est
  /// à l'angle [base], levée de [lift]. Rend l'écart de la queue à sa
  /// forme de base, de la base au bout.
  List<double> _stepTail(double dt, double base, double lift) {
    if (!_tailStarted) {
      _tipAngle = base;
      _tailStarted = true;
    }
    if (dt > 0) {
      // Pichenette du bout de temps en temps (plus rare et plus molle quand
      // Foxito est triste).
      _sinceFlick += dt;
      if (_sinceFlick >= _nextFlick) {
        _sinceFlick = 0;
        _nextFlick = (3 + _random.nextDouble() * 4) * (1 + _sad * 1.5);
        _flickSpeed -= (4.5 + _random.nextDouble() * 2.5) * (1 - 0.6 * _sad);
      }

      // Une queue d'humeur calme est plus lourde, donc plus lente.
      final calm = (1.3 / math.max(_curl, 0.3)).clamp(1.0, 3.0);
      final bendW = 2 * math.pi * 1.25 / math.sqrt(calm);
      const flickW = 2 * math.pi * 2.4;
      final steps = (dt * 240).ceil();
      final h = dt / steps;
      for (var s = 0; s < steps; s++) {
        // Flexion : amortie à 45 %, elle rattrape la base sans osciller.
        final accel =
            bendW * bendW * (base - _tipAngle) - 2 * 0.45 * bendW * _tipSpeed;
        _tipSpeed += accel * h;
        _tipAngle += _tipSpeed * h;
        // Pichenette : plus vive et moins amortie (elle rebondit une fois).
        final flickAccel =
            -flickW * flickW * _flick - 2 * 0.32 * flickW * _flickSpeed;
        _flickSpeed += flickAccel * h;
        _flick += _flickSpeed * h;
      }
    }

    // Le sol : couchée, la queue ne peut pas plier plus bas que sa forme
    // de repos.
    final floor = 0.06 + 0.7 * lift.clamp(0.0, 1.0);
    var bend = _tipAngle - base;
    if (bend > floor) {
      bend = floor;
      _tipAngle = base + floor;
      if (_tipSpeed > 0) _tipSpeed = 0;
    }
    final flick = math.min(_flick, math.max(0.0, floor - bend));
    return [
      for (var i = 0; i < _waveSamples; i++)
        // La flexion se répartit sur toute la queue (t²), la pichenette ne
        // touche que le bout (t⁴).
        _bendAt(i / (_waveSamples - 1), bend, flick),
    ];
  }

  static double _bendAt(double t, double bend, double flick) =>
      1.5 * bend * t * t + flick * t * t * t * t;

  FoxitoPose _pose = const FoxitoPose();
  FoxitoPose get pose => _pose;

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

    // Visage : la bouche, les joues et la goutte passent d'une humeur à
    // l'autre en fondu (aussitôt si l'animation est arrêtée).
    final f = dt == 0 ? 1.0 : 1 - math.exp(-dt * 7);
    double toward(double from, bool on) => from + ((on ? 1 : 0) - from) * f;
    _happy = toward(_happy, feeling == FeelingType.happy);
    _sad = toward(_sad, feeling == FeelingType.sad);
    _anxious = toward(_anxious, feeling == FeelingType.anxious);

    // Queue : la base se lève sans à-coup et retombe doucement, avec une
    // ampleur qui varie d'un battement à l'autre et un lent balancement en
    // plus. Le bout suit avec retard (voir [_stepTail]).
    final before = _tailPhase;
    _tailPhase = (_tailPhase + dt / _period) % 1;
    if (_tailPhase < before) {
      _nextBeatAmp = 0.78 + _random.nextDouble() * 0.36;
    }
    _beatAmp = ease(_beatAmp, _nextBeatAmp);
    final wave = 2 * math.pi * _tailPhase;
    // Levée lente, pose un peu plus longue en bas (puissance > 1).
    final lift =
        math.pow(0.5 - 0.5 * math.cos(wave), 1.35).toDouble() * _beatAmp;
    final sway = 0.03 * math.sin(2 * math.pi * _time / 4.3);
    final tailAngle = _rest - _raise * lift + sway;
    final tailWave = _stepTail(dt, tailAngle, lift);

    // Boucle : tête qui s'abaisse et clignement.
    _loopT = (_loopT + dt) % _loop;
    final frame = _loopT / _loop * _bob.length;
    final bob = _frame(_bob, frame);
    final blink = _frame(_lids, frame);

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

    final headY = _headY + bob - _bounce * (0.5 - 0.5 * math.cos(2 * wave));
    final shiverX =
        _shiver *
        math.sin(2 * math.pi * 11 * _time) *
        (0.6 + 0.4 * math.sin(2 * math.pi * 0.7 * _time));

    _pose = FoxitoPose(
      feeling: feeling,
      tailAngle: tailAngle,
      tailWave: tailWave,
      lid: blink,
      leftEar: _earDroop + (_twitchLeft ? twitch : 0),
      rightEar: _earDroop + (_twitchLeft ? 0 : twitch),
      breath: math.sin(2 * math.pi * _time / 3.2),
      headY: headY,
      shiverX: shiverX,
      sweat: (_time / 1.8) % 1,
      happy: _happy,
      sad: _sad,
      anxious: _anxious,
    );
    return _pose;
  }
}
