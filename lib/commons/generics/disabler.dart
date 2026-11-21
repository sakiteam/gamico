import 'package:material_ui/material_ui.dart';

class GamicoDisabler extends StatelessWidget {
  final Widget? child;
  final bool disabled;
  final double opacity;

  const GamicoDisabler({
    super.key,
    this.child,
    this.opacity = 0.5,
    this.disabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: disabled,
      child: disabled
          ? Opacity(
              opacity: opacity,
              child: child,
            )
          : child,
    );
  }
}
