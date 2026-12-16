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
  /// réguliers de la base (indice 0, toujours nul) au bout : le retard de
  /// chaque point sur la base (l'onde du geste) et les gestes du bout.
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

  /// Part du cycle passée posée en bas avant la prochaine levée (0 → 0,45).
  final double pause;

  const _Mood({
    required this.period,
    required this.rest,
    required this.raise,
    required this.curl,
    this.pause = 0,
    this.earDroop = 0,
    this.headY = 0,
    this.bounce = 0,
    this.shiver = 0,
  });

  static const normal = _Mood(
    period: 3.6,
    rest: 0.13,
    raise: 0.44,
    curl: 1.0,
    pause: 0.22,
  );

  static const happy = _Mood(
    period: 0.96,
    rest: -0.22,
    raise: 0.44,
    curl: 1.45,
    earDroop: -0.04,
    bounce: 1.35,
  );

  static const sad = _Mood(
    period: 5.6,
    rest: 0.24,
    raise: 0.08,
    curl: 0.35,
    pause: 0.36,
    earDroop: 0.16,
    headY: 1.6,
  );

  static const anxious = _Mood(
    period: 0.92,
    rest: 0.05,
    raise: 0.14,
    curl: 0.95,
    pause: 0.18,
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
  double _pause = _Mood.normal.pause;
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

  // Queue : chaque point de la queue reprend l'angle qu'avait la base un
  // peu plus tôt, d'autant plus tard qu'il est loin de la base. Le geste
  // court de la base au bout comme une onde : le bout traîne à la levée,
  // flotte au sommet, se pose après le reste, sans ressort qui résonne ni
  // à-coup. Historique de l'angle de la base, échantillonné à 120 Hz.
  static const double _histStep = 1 / 120;
  static const int _histSize = 96;
  final List<double> _hist = List<double>.filled(_histSize, 0);
  int _histHead = 0;

  /// Temps écoulé depuis l'échantillon le plus récent.
  double _histAge = 0;
  double _lastBase = 0;
  bool _tailStarted = false;

  // Gestes du bout de la queue : une enveloppe lisse (en cloche), sans
  // ressort, donc sans rebond sec. Au calme, le panache blanc se recourbe un
  // instant vers le haut ; inquiet, il frémit par petits coups.
  double _sinceFlick = 0;
  late double _nextFlick = 2.6 + _random.nextDouble() * 3.4;
  double _flickAge = -1;
  double _flickDuration = 0.9;
  double _flickTarget = 0;
  int _flickChain = 0;

  // Ampleur et rythme du battement en cours : varient doucement d'un cycle à
  // l'autre pour éviter l'effet métronome.
  double _beatAmp = 1, _nextBeatAmp = 1;
  double _beatTempo = 1, _nextBeatTempo = 1;

  /// Nombre d'échantillons de [FoxitoPose.tailWave], de la base au bout.
  static const int _waveSamples = 17;

  // Oreille qui frémit.
  double _sinceTwitch = 0;
  late double _nextTwitch;
  double _twitchT = -1;
  bool _twitchLeft = true;

  static const double _twitchDuration = 0.32;

  /// Saturation symétrique douce dans `[-limit, limit]`.
  static double _softSym(double value, double limit) {
    if (limit <= 0) return 0;
    final x = (value / limit).clamp(-10.0, 10.0);
    final e = math.exp(2 * x);
    return limit * (e - 1) / (e + 1);
  }

  /// Cloche lisse sur `[0, 1]`, nulle et plate aux deux bouts.
  static double _bell(double u) {
    final s = math.sin(math.pi * u.clamp(0.0, 1.0));
    return s * s;
  }

  /// Démarre un geste du bout : un enroulement souple vers le haut, ou un
  /// petit frémissement nerveux (parfois en doublet) quand Foxito est
  /// inquiet.
  void _triggerFlick() {
    if (_anxious > 0.45) {
      _flickDuration = 0.34 + _random.nextDouble() * 0.12;
      final sign = _flickChain > 0 ? 1.0 : -1.0;
      _flickTarget = sign * (0.12 + _random.nextDouble() * 0.08);
      if (_flickChain > 0) {
        _flickChain--;
        _nextFlick = _flickDuration * 0.7;
      } else {
        _flickChain = _random.nextDouble() < 0.55 ? 1 : 0;
        _nextFlick = 1.2 + _random.nextDouble() * 1.6;
      }
    } else {
      final calm = (1 - 0.72 * _sad).clamp(0.2, 1.0);
      _flickChain = 0;
      _flickDuration = 0.85 + _random.nextDouble() * 0.4;
      _flickTarget = -(0.2 + _random.nextDouble() * 0.14) * calm;
      _nextFlick = (3.2 + _random.nextDouble() * 3.8) * (1 + _sad * 1.8);
    }
    _flickAge = 0;
  }

  /// Ajoute à l'historique l'angle [base] de la base, atteint au bout de
  /// [dt] secondes (les échantillons intermédiaires sont interpolés).
  void _record(double dt, double base) {
    if (!_tailStarted) {
      _hist.fillRange(0, _histSize, base);
      _histAge = 0;
      _lastBase = base;
      _tailStarted = true;
      return;
    }
    if (dt <= 0) return;
    final previous = _lastBase;
    var age = _histAge + dt;
    while (age >= _histStep) {
      age -= _histStep;
      // Cet échantillon tombe `age` secondes avant maintenant.
      final f = (1 - age / dt).clamp(0.0, 1.0);
      _histHead = (_histHead + 1) % _histSize;
      _hist[_histHead] = previous + (base - previous) * f;
    }
    _histAge = age;
    _lastBase = base;
  }

  /// Angle de la base il y a [delay] secondes.
  double _baseAgo(double delay) {
    if (delay <= _histAge) {
      if (_histAge <= 0) return _lastBase;
      return _lastBase + (_hist[_histHead] - _lastBase) * delay / _histAge;
    }
    final j = math.min((delay - _histAge) / _histStep, _histSize - 1.001);
    final i = j.floor();
    final a = _hist[(_histHead - i) % _histSize];
    final b = _hist[(_histHead - i - 1) % _histSize];
    return a + (b - a) * (j - i);
  }

  /// Avance la queue de [dt] ; la base est à l'angle [base]. Rend l'écart
  /// angulaire de la queue à sa forme de base, de la base au bout.
  List<double> _stepTail(double dt, double base) {
    _record(dt, base);

    var gesture = 0.0;
    if (dt > 0) {
      _sinceFlick += dt;
      if (_flickAge < 0 && _sinceFlick >= _nextFlick) {
        _sinceFlick = 0;
        _triggerFlick();
      }
      if (_flickAge >= 0) {
        _flickAge += dt;
        if (_flickAge >= _flickDuration) _flickAge = -1;
      }
    }
    if (_flickAge >= 0) {
      gesture = _flickTarget * _bell(_flickAge / _flickDuration);
    }

    // Retard du bout sur la base : une part du battement, pour que l'onde
    // garde la même allure quel que soit le tempo.
    final lag = (0.15 * _period * _beatTempo).clamp(0.13, 0.5);

    // Vie lente du panache, même immobile.
    final life =
        0.03 * math.sin(2 * math.pi * _time / 4.3 + 1.1) +
        0.018 * math.sin(2 * math.pi * _time / 2.7);

    return [
      for (var i = 0; i < _waveSamples; i++)
        _waveAt(i / (_waveSamples - 1), base, lag, gesture, life),
    ];
  }

  double _waveAt(
    double s,
    double base,
    double lag,
    double gesture,
    double life,
  ) {
    // Le bout se plie plus que le corps (fouet de l'humeur) : il amplifie
    // son retard.
    final whip = 0.4 * _curl.clamp(0.3, 1.6);
    final trail =
        (_baseAgo(lag * math.pow(s, 1.25)) - base) * (1 + whip * s * s);
    final tip = s * s * s;
    return _softSym(trail + gesture * tip * math.sqrt(s) + life * tip, 0.55);
  }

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
    _pause = ease(_pause, mood.pause);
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

    final breath = math.sin(2 * math.pi * _time / 3.2);

    // Queue : rythme organique avec de légères variations d'amplitude et de
    // tempo, une courte pause naturelle au repos (sauf en joie) et une courbe
    // asymétrique (levée franche, flottement souple au sommet, retombée
    // posée). La respiration la berce doucement en continu.
    final before = _tailPhase;
    _tailPhase = (_tailPhase + dt / (_period * _beatTempo)) % 1;
    if (_tailPhase < before) {
      _nextBeatAmp = 0.72 + _random.nextDouble() * 0.42;
      _nextBeatTempo = 0.88 + _random.nextDouble() * 0.26;
    }
    _beatAmp = ease(_beatAmp, _nextBeatAmp);
    _beatTempo = ease(_beatTempo, _nextBeatTempo);

    final activeSpan = math.max(0.45, 1 - _pause);
    final activePhase = (_tailPhase / activeSpan).clamp(0.0, 1.0);
    final wave = 2 * math.pi * activePhase;
    // Courbe asymétrique : montée légèrement plus vive, léger flottement au
    // sommet, descente plus ample et détendue.
    final asym = 0.5 - 0.5 * math.cos(wave - 0.28 * math.sin(wave));
    final lift = math.pow(asym, 1.3).toDouble() * _beatAmp;
    final sway =
        0.024 * breath + 0.018 * math.sin(2 * math.pi * _time / 5.1 + 0.7);
    // Légère tension nerveuse irrégulière quand Foxito est inquiet.
    final nervous =
        _anxious *
        0.022 *
        math.sin(2 * math.pi * 3.7 * _time) *
        (0.5 + 0.5 * math.sin(2 * math.pi * 0.9 * _time));
    // Seul le geste lent court le long de la queue : le frémissement nerveux
    // la secoue d'un bloc (sinon elle ondulerait comme un ver).
    final carried = _rest - _raise * lift + sway;
    final tailAngle = carried + nervous;
    final tailWave = _stepTail(dt, carried);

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
      breath: breath,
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
