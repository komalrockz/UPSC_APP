import 'package:flutter/material.dart';

import '../core/design/design_tokens.dart';

class ResponsiveBanner extends StatelessWidget {
  const ResponsiveBanner({super.key});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
      child: AspectRatio(
        aspectRatio: 971 / 281, // intrinsic dimensions of the supplied banner
        child: Image.asset(
          'assets/images/mpsc_banner.png',
          width: double.infinity,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
