import 'package:material_ui/material_ui.dart';

/// Dessins que l'app peut fournir en code à la place des images
/// d'interface attendues par gamico dans ses assets.
///
/// Chaque champ laissé à `null` garde l'image d'origine.
@immutable
class ArtworkSettings {
  /// Remplace `assets/images/victory_black_ribbon.png` (ruban sous les
  /// étoiles de la fenêtre de fin de partie), à la largeur [width].
  final Widget Function(double width)? victoryRibbon;

  /// Remplace `assets/images/unlocked_card_background.jpg` (reflet des
  /// boutons non surélevés). Le widget remplit toute la place donnée.
  final WidgetBuilder? buttonBackground;

  /// Remplace les étoiles vides `left_star_placeholder.png` (index 0),
  /// `middle_star_placeholder.png` (1) et `right_star_placeholder.png` (2),
  /// à la largeur [width] (taille de l'image d'origine si `null`).
  final Widget Function(int index, double? width)? starPlaceholder;

  /// Remplace l'étoile pleine `middle_star.png` des étoiles en jeu.
  final WidgetBuilder? goldStar;

  /// Remplace les étoiles gagnées de la fenêtre de fin `good_left_star.png`
  /// (index 0), `good_middle_star.png` (1) et `good_right_star.png` (2), à
  /// la largeur [width].
  final Widget Function(int index, double width)? goodStar;

  /// Remplace la couronne `golden_crown.png` du bouton de profil, cerclée de
  /// noir comme `GamicoOutlinedImage`, à la largeur [width].
  final Widget Function(double width)? goldenCrown;

  const ArtworkSettings({
    this.victoryRibbon,
    this.buttonBackground,
    this.starPlaceholder,
    this.goldStar,
    this.goodStar,
    this.goldenCrown,
  });
}
