import 'package:material_ui/material_ui.dart';

@immutable
class MusicSettings {
  final String mainMusicAsset;
  final String gameMusicAsset;
  final String victoryMusicAsset;
  final String defeatMusicAsset;

  /// Music under the end-of-game screen after a draw. Null for a game where a
  /// match never ends without a winner: the current track is then kept.
  final String? drawMusicAsset;

  /// Sting played when a draw is announced. Null: no sound.
  final String? drawBruitageAsset;

  const MusicSettings({
    this.mainMusicAsset = "assets/musics/main.opus",
    this.gameMusicAsset = "assets/musics/game.opus",
    this.victoryMusicAsset = "assets/musics/victory.opus",
    this.defeatMusicAsset = "assets/musics/defeat.opus",
    this.drawMusicAsset = "assets/musics/draw.opus",
    this.drawBruitageAsset = "assets/bruitages/draw.opus",
  });
}

const defaultMusicSettings = MusicSettings();
