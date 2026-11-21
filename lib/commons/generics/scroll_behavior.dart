import 'package:material_ui/material_ui.dart';

class GamicoScrollBehavior extends ScrollBehavior {
  const GamicoScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics();
  }
}
