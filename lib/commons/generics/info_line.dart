import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:gamico/commons/global/gamico.dart';
import 'package:gamico/commons/utilities/couple/couple_utility.dart';
import 'package:gamico/commons/generics/poster.dart';

class GamicoInfoLine extends StatelessWidget {
  final GamicoCoupleUtility<String> coupleUtility;

  /// Place gardée au pointillé quand la description passe à la ligne.
  static const double _minSeparatorWidth = 16;

  const GamicoInfoLine({super.key, required this.coupleUtility});

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      fontSize: GamicoPoster.descriptionFontSize,
      color: Gamico.instance.aboutSettings?.infoLineTitleColor ?? Colors.black,
    );
    final descriptionStyle = TextStyle(
      fontSize: GamicoPoster.descriptionFontSize,
      color:
          Gamico.instance.aboutSettings?.infoLineDescriptionColor ??
          Colors.brown,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Mesure du titre sur une ligne : la description prend le reste et
        // passe à la ligne, alignée à droite, au lieu de déborder.
        final title = TextPainter(
          text: TextSpan(
            text: coupleUtility.first,
            style: DefaultTextStyle.of(context).style.merge(titleStyle),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final titleWidth = title.width;
        final lineHeight = title.height;
        title.dispose();

        final descriptionMaxWidth = math.max(
          0.0,
          constraints.maxWidth - titleWidth - _minSeparatorWidth,
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(coupleUtility.first, maxLines: 1, style: titleStyle),
            Expanded(
              child: Container(
                // Pointillé à la hauteur de la première ligne, comme avant.
                height: lineHeight / 2 + 5,
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 0.5,
                  color:
                      Gamico.instance.aboutSettings?.infoLineSeparatorColor ??
                      Colors.brown,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: descriptionMaxWidth),
              child: Text(
                coupleUtility.last,
                textAlign: TextAlign.right,
                style: descriptionStyle,
              ),
            ),
          ],
        );
      },
    );
  }
}
