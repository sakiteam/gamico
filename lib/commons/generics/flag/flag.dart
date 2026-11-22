import 'package:material_ui/material_ui.dart';
import 'package:gamico/commons/generics/flag/flag_art.dart';

/// Drapeau d'une langue de gamico, dessiné en code : il remplit toute la
/// place disponible (comme l'ancien `Image.asset(fit: BoxFit.fill)`).
class GamicoFlag extends StatelessWidget {
  /// Code de langue (`fr`, `en`, `zh`…), voir [FlagArt.languageCodes].
  final String languageCode;

  const GamicoFlag(this.languageCode, {super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : (constraints.hasBoundedHeight
                  ? constraints.maxHeight * 1.5
                  : 60.0);
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : width / 1.5;
        return CustomPaint(
          size: Size(width, height),
          painter: _FlagPainter(languageCode),
        );
      },
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter(this.languageCode);

  final String languageCode;

  @override
  void paint(Canvas canvas, Size size) =>
      FlagArt.paint(canvas, size, languageCode);

  @override
  bool shouldRepaint(covariant _FlagPainter oldDelegate) =>
      oldDelegate.languageCode != languageCode;
}
