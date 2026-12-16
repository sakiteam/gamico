import 'package:material_ui/material_ui.dart';

class AboutSettings {
  final Color? infoLineTitleColor;
  final Color? infoLineDescriptionColor;
  final Color? infoLineSeparatorColor;

  /// Music credit shown in the about popup. A game that uses music under an
  /// attribution licence (Creative Commons BY…) names its authors here.
  final String musicCredit;

  const AboutSettings({
    this.infoLineTitleColor,
    this.infoLineDescriptionColor,
    this.infoLineSeparatorColor,
    this.musicCredit = "RGP Music Pack — SVL",
  });
}
