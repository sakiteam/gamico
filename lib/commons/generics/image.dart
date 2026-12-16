import 'dart:io';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

class GamicoImage extends StatelessWidget {
  /// Draws the paths the app understands better than an address or a file —
  /// a player's own face (`moji:…`) — or returns null to leave the path to
  /// [GamicoImage]. Set once by the app at start.
  static Widget? Function(String path, double? width, double? height)?
  photoBuilder;

  /// Whether [path] is a player's own face rather than a picture.
  static bool isFace(String? path) => path?.startsWith("moji:") == true;

  final String path;
  final double? width;
  final double? height;
  final BoxFit? fit;

  const GamicoImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit,
  });

  @override
  Widget build(BuildContext context) {
    final double circleSize = min(
      40,
      (min(width ?? 40, height ?? 40) * 24 / 40).toDouble(),
    );

    final custom = photoBuilder?.call(path, width, height);
    if (custom != null) return custom;
    // A face this app cannot draw: no file by that name either.
    if (isFace(path)) {
      return SizedBox(
        width: width,
        height: height,
        child: const Icon(Icons.person),
      );
    }

    return (path.contains("http")
        ? CachedNetworkImage(
            imageUrl: path,
            width: width,
            height: height,
            fit: fit,
            errorListener: (_) {},
            progressIndicatorBuilder: (_, _, _) {
              return Center(
                child: SizedBox(
                  width: circleSize <= 40 ? 24.0 : circleSize,
                  height: circleSize <= 40 ? 24.0 : circleSize,
                  child: CircularProgressIndicator(
                    strokeWidth: circleSize <= 40 ? 2.0 : 4.0,
                  ),
                ),
              );
            },
            errorWidget: (_, _, _) {
              return const Icon(Icons.image_not_supported);
            },
          )
        : (path.contains("assets/images/")
              ? (path.endsWith("svg")
                    ? SvgPicture.asset(
                        path,
                        width: width,
                        height: height,
                        fit: fit ?? BoxFit.contain,
                      )
                    : Image.asset(path, width: width, height: height, fit: fit))
              : Image.file(
                  File(path),
                  width: width,
                  height: height,
                  fit: fit,
                )));
  }
}
