import 'package:material_ui/material_ui.dart';
import 'package:gamico/commons/generics/flag/flag.dart';

class HomeTranslationFlag extends StatelessWidget {
  /// Code de langue (`fr`, `en`, `zh`…) dont on dessine le drapeau.
  final String languageCode;
  final bool active;

  const HomeTranslationFlag({
    required this.languageCode,
    required this.active,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(opacity: active ? 1 : 0.5, child: GamicoFlag(languageCode));
  }
}
