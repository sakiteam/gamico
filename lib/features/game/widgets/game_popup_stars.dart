import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gamico/features/game/widgets/game_popup_stars_scaler.dart';
import 'package:gamico/features/game/cubits/game_cubit.dart';
import 'package:gamico/commons/global/gamico.dart';

class GamePopupStars extends StatelessWidget {
  const GamePopupStars({super.key});

  @override
  Widget build(BuildContext context) {
    final stars = context.select(
      (GamicoGameCubit gameCubit) => gameCubit.state.stars,
    );

    return Container(
      height: 100,
      alignment: Alignment.center,
      // color: Colors.red,
      padding: const EdgeInsets.only(top: 16),
      child: OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: Transform.translate(
          offset: Offset(0, 10),
          child: Stack(
            children: [
              Gamico.instance.artworkSettings.victoryRibbon?.call(350 + 10) ??
                  Image.asset(
                    "assets/images/victory_black_ribbon.png",
                    width: 350 + 10,
                  ),
              Positioned(
                left: 0,
                right: 0,
                top: 15,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _placeholder(0, "left", 50),
                    Transform.translate(
                      offset: const Offset(0, -6),
                      child: _placeholder(1, "middle", 60),
                    ),
                    _placeholder(2, "right", 50),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 15 + 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (stars >= 2)
                      GamicoGamePopupStarsScaler(
                        index: 0,
                        stars: stars,
                        child: _goodStar(0, "left", 50),
                      )
                    else
                      const SizedBox(width: 50),
                    if (stars == 1 || stars == 3)
                      GamicoGamePopupStarsScaler(
                        index: 1,
                        stars: stars,
                        child: Transform.translate(
                          offset: const Offset(0, -6),
                          child: _goodStar(1, "middle", 60),
                        ),
                      )
                    else
                      const SizedBox(width: 60),
                    if (stars >= 2)
                      GamicoGamePopupStarsScaler(
                        index: 2,
                        stars: stars,
                        child: _goodStar(2, "right", 50),
                      )
                    else
                      const SizedBox(width: 50),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Étoile gagnée de la fenêtre de fin : dessin fourni par l'app, sinon
  /// image.
  static Widget _goodStar(int index, String name, double width) {
    return Gamico.instance.artworkSettings.goodStar?.call(index, width) ??
        Image.asset(
          "assets/images/good_${name}_star.png",
          width: width,
          fit: BoxFit.fill,
        );
  }

  /// Étoile vide de la fenêtre de fin : dessin fourni par l'app, sinon image.
  static Widget _placeholder(int index, String name, double width) {
    return Gamico.instance.artworkSettings.starPlaceholder?.call(
          index,
          width,
        ) ??
        Image.asset(
          "assets/images/${name}_star_placeholder.png",
          width: width,
          fit: BoxFit.fill,
        );
  }
}
