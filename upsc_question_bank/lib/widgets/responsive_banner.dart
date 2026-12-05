import 'package:flutter/material.dart';

class ResponsiveBanner extends StatelessWidget {
  const ResponsiveBanner({super.key});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.asset(
        'assets/images/mpsc_banner.png',
        width: double.infinity,
        fit: BoxFit.fitWidth,
      ),
    );
  }
}
