import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Disc golf basket + flying disc logo loaded from SVG asset.
/// Edit assets/disc_golf_logo.svg to change the design without rebuilding.
class DiscGolfLogoWidget extends StatelessWidget {
  final double size;
  const DiscGolfLogoWidget({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/disc_golf_logo.svg',
      width: size,
      height: size,
    );
  }
}