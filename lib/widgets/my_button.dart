import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:flutter/material.dart";

import "../resources/resources.dart";

/// The app's full-width pill button.
///
/// - [onTap] `null` shows the button as disabled.
/// - [isLoading] swaps the label for a spinner and ignores taps, so an
///   action can't be sent twice while it runs.
/// - [outlined] is the secondary style, for the less important of two
///   actions on a screen.
class MyButton extends StatelessWidget {
  final String buttonText;
  final TextStyle? buttonTextStyle;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool outlined;

  const MyButton({
    super.key,
    required this.buttonText,
    required this.onTap,
    this.buttonTextStyle,
    this.isLoading = false,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !isLoading;
    final foreground = outlined
        ? R.colors.primaryColor
        : R.colors.whiteTextColor;
    final radius = BorderRadius.circular(100);

    return Semantics(
      button: true,
      enabled: enabled,
      label: buttonText,
      excludeSemantics: true,
      child: ConstrainedBox(
        // At least Material's 48dp touch target, and never wider than a
        // comfortable reading width on tablets.
        constraints: BoxConstraints(
          minHeight: FetchPixels.getPixelHeight(54).clamp(48, 64).toDouble(),
          maxWidth: 480,
        ),
        child: Material(
          color: outlined
              ? Colors.transparent
              : R.colors.primaryColor.withValues(alpha: enabled ? 1 : 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: outlined
                ? BorderSide(color: R.colors.primaryColor, width: 1.5)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onTap : null,
            child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(12),
              ),
              child: isLoading
                  ? SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: foreground,
                      ),
                    )
                  : simpleText(
                      buttonText,
                      textAlign: TextAlign.center,
                      style:
                          buttonTextStyle ??
                          R.textStyle.boldInter().copyWith(
                            color: foreground,
                            fontSize: 17,
                          ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
