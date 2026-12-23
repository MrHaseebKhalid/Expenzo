import "dart:math" as math;

import "package:flutter/material.dart";

/// Converts sizes from the 390 × 844 dp design mockup to the current screen.
///
/// Every dimension, horizontal or vertical, is multiplied by the same factor,
/// derived from the screen width and clamped to [minScale]–[maxScale]. Using
/// one factor keeps shapes in proportion (a 50 × 50 circle stays round), and
/// the clamp stops layouts from shrinking on narrow phones or ballooning on
/// tablets. Screens that are taller than the viewport scroll; they never
/// squash to fit.
///
/// [update] runs from `MaterialApp.builder` on every layout change, so the
/// values are always those of the current window.
class FetchPixels {
  static const double mockupWidth = 390;
  static const double mockupHeight = 844;

  static const double minScale = 0.88;
  static const double maxScale = 1.12;

  /// Largest system font scale the layouts are designed to absorb.
  static const double maxTextScale = 1.3;

  static double height = mockupHeight;
  static double width = mockupWidth;
  static double _systemTextScale = 1;

  /// Records the current window size and the user's font-size setting.
  static void update(MediaQueryData data) {
    width = data.size.width;
    height = data.size.height;
    _systemTextScale = math.min(data.textScaler.scale(1), maxTextScale);
  }

  /// Uniform layout factor for this screen.
  static double get scale =>
      (width / mockupWidth).clamp(minScale, maxScale).toDouble();

  static double getHeightPercentSize(double percent) =>
      (percent * height) / 100;

  static double getWidthPercentSize(double percent) => (percent * width) / 100;

  static double getPixelHeight(double value) => value * scale;

  static double getPixelWidth(double value) => value * scale;

  static double getDefaultHorSpace(BuildContext context) => getPixelWidth(20);

  /// Text follows the layout factor and the user's font-size setting.
  static double getTextScale() => scale * _systemTextScale;
}
