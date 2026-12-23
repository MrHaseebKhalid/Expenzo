import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/resources/resources.dart";
import "package:flutter/material.dart";

/// Shows the app's standard confirmation dialog and resolves to `true` only
/// when the user taps [confirmLabel]. Use [destructive] for irreversible
/// actions so the confirm button is red.
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: R.colors.whiteColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(16)),
      ),
      title: simpleText(
        title,
        style: R.textStyle.boldInter().copyWith(
          fontSize: 17,
          color: R.colors.textColor,
        ),
      ),
      content: simpleText(
        message,
        style: R.textStyle.regularInter().copyWith(
          fontSize: 14,
          color: R.colors.dimTextColor,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: simpleText(
            "Cancel",
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 14,
              color: R.colors.dimTextColor,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: simpleText(
            confirmLabel,
            style: R.textStyle.semiBoldInter().copyWith(
              fontSize: 14,
              color: destructive ? R.colors.redColor : R.colors.primaryColor,
            ),
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
