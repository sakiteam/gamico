import 'package:meta/meta.dart';

/// Active le personnage de gamico (Foxito, dessiné en code par
/// `GamicoFoxito`). Sans réglage, aucun personnage n'apparaît.
@immutable
class CharacterSettings {
  /// Nom du personnage. Seul « foxito » existe ; il ne sert plus à charger
  /// d'images.
  final String name;

  const CharacterSettings({
    required this.name,
  });
}
