import 'package:flutter/material.dart';

class Constant {
  static backToPrev(BuildContext context) {
    return Navigator.of(context).pop();
  }

  static moveToNext(BuildContext context, Widget nextScreen) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => nextScreen));
  }

  /// Pushes a named route, optionally passing [arguments] that the target
  /// screen reads with `ModalRoute.of(context)?.settings.arguments`.
  static Future<T?> navigateToRoute<T>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return Navigator.pushNamed<T>(context, routeName, arguments: arguments);
  }

  /// Replaces the whole stack with [routeName], so Back cannot return to
  /// the screens left behind (used when crossing the auth boundary).
  static void resetToRoute(BuildContext context, String routeName) {
    Navigator.of(context).pushNamedAndRemoveUntil(routeName, (_) => false);
  }

  static double getOpacityValues(double percentage) {
    return (percentage / 100);
  }
}
