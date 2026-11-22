import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gamico/commons/generics/foxito/foxito_art.dart';
import 'package:gamico/commons/generics/foxito/foxito_motion.dart';

export 'package:gamico/commons/generics/foxito/foxito_motion.dart'
    show FeelingType;

/// Foxito dessiné en code et animé en continu à chaque image (queue qui
/// fouette, clignements, respiration), sans aucune image préchargée.
///
/// Remplit la place qu'on lui donne en gardant ses proportions (carré).
class GamicoFoxito extends StatefulWidget {
  final FeelingType feeling;

  /// À false, l'animation s'arrête sur la pose courante (rien ne tourne).
  final bool playing;

  const GamicoFoxito({
    super.key,
    this.feeling = FeelingType.normal,
    this.playing = true,
  });

  @override
  State<GamicoFoxito> createState() => _GamicoFoxitoState();
}

class _GamicoFoxitoState extends State<GamicoFoxito>
    with SingleTickerProviderStateMixin {
  final FoxitoMotion _motion = FoxitoMotion();
  late final ValueNotifier<FoxitoPose> _pose = ValueNotifier(
    _motion.update(0, widget.feeling),
  );
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.playing) _ticker.start();
  }

  @override
  void didUpdateWidget(covariant GamicoFoxito oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing != oldWidget.playing) {
      if (widget.playing) {
        _last = Duration.zero;
        _ticker.start();
      } else {
        _ticker.stop();
      }
    }
    if (!widget.playing && widget.feeling != oldWidget.feeling) {
      _pose.value = _motion.update(0, widget.feeling);
    }
  }

  void _tick(Duration elapsed) {
    final dt =
        (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    _pose.value = _motion.update(dt, widget.feeling);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pose.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _FoxitoPainter(_pose),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _FoxitoPainter extends CustomPainter {
  _FoxitoPainter(this.pose) : super(repaint: pose);

  final ValueListenable<FoxitoPose> pose;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / FoxitoArt.size;
    canvas.save();
    canvas.translate(
      (size.width - FoxitoArt.size * scale) / 2,
      (size.height - FoxitoArt.size * scale) / 2,
    );
    canvas.scale(scale);
    FoxitoArt.paint(canvas, pose.value);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FoxitoPainter oldDelegate) =>
      oldDelegate.pose != pose;
}
