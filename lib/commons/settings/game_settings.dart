import 'package:material_ui/material_ui.dart';

@immutable
class GameSettings {
  final int playMinimumCoins;
  final bool ignoreMinimumCoinsToPlay;

  const GameSettings({
    this.playMinimumCoins = 3,
    this.ignoreMinimumCoinsToPlay = false,
  });
}
