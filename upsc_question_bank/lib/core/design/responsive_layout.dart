import 'dart:math' as math;

import 'package:flutter/material.dart';

class DashboardLayout {
  static const double gap = 12;
  static const double iconSize = 40;
  static const double tileTop = 12;
  static const double tileBottom = 12;
  static const double labelGap = 8;
  static const double labelInset = 6;
  static const labelStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );
  final double sideInset, contentWidth, tileHeight;
  final int columns;
  const DashboardLayout(
    this.sideInset,
    this.contentWidth,
    this.columns,
    this.tileHeight,
  );

  factory DashboardLayout.from(
    BuildContext context,
    double width,
    List<String> titles,
  ) {
    final inset = math.max(16.0, (width - 900) / 2);
    final content = math.max(1.0, width - inset * 2);
    final scaler = MediaQuery.textScalerOf(context);
    final minimumWidth = math.max(100.0, scaler.scale(14) * 6.8);
    final columns = ((content + gap) / (minimumWidth + gap))
        .floor()
        .clamp(1, 5)
        .toInt();
    final cellWidth = (content - gap * (columns - 1)) / columns;
    double labelHeight = 0;
    for (final title in titles) {
      final painter = TextPainter(
        text: TextSpan(
          text: title,
          style: DefaultTextStyle.of(context).style.merge(labelStyle),
        ),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        locale: Localizations.maybeLocaleOf(context),
      )..layout(maxWidth: math.max(1.0, cellWidth - labelInset * 2));
      labelHeight = math.max(labelHeight, painter.height);
      painter.dispose();
    }
    final height = math.max(
      112.0,
      tileTop + iconSize + labelGap + labelHeight.ceilToDouble() + tileBottom,
    );
    return DashboardLayout(inset, content, columns, height);
  }
}
