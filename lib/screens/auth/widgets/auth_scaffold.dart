import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/widgets/my_back_button.dart";
import "package:flutter/material.dart";

/// Shared layout for the sign-in, sign-up, password and verification screens.
///
/// - Fills the screen and pins [footer] to the bottom on tall phones, and
///   scrolls on short ones or when the keyboard is open, so no field or
///   button can end up hidden behind the keyboard.
/// - Dragging the content closes the keyboard.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.showLogo = false,
    this.showBack = false,
    required this.children,
    this.footer,
  });

  final String title;

  /// Small label above the title, such as "Step 1 of 2".
  final String? eyebrow;
  final String? subtitle;
  final bool showLogo;
  final bool showBack;

  /// The form, between the heading and the [footer].
  final List<Widget> children;

  /// Bottom content, such as "Already have an account? Sign in".
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final horizontal = FetchPixels.getPixelWidth(24);
    final vertical = FetchPixels.getPixelHeight(16);

    return Scaffold(
      backgroundColor: R.colors.bgColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.symmetric(
              horizontal: horizontal,
              vertical: vertical,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - vertical * 2,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showBack)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: MyBackButton(
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    if (showLogo)
                      Center(
                        child: Image.asset(
                          R.images.appLogo,
                          height: FetchPixels.getPixelHeight(72),
                          semanticLabel: R.strings.appName,
                        ),
                      ),
                    getVerSpace(showBack || showLogo ? 24 : 32),
                    if (eyebrow != null) ...[
                      simpleText(
                        eyebrow!.toUpperCase(),
                        style: R.textStyle.semiBoldInter().copyWith(
                          fontSize: 12,
                          letterSpacing: 1.2,
                          color: R.colors.primaryColor,
                        ),
                      ),
                      getVerSpace(8),
                    ],
                    simpleText(
                      title,
                      style: R.textStyle.boldInter().copyWith(
                        fontSize: 26,
                        color: R.colors.textColor,
                      ),
                    ),
                    if (subtitle != null) ...[
                      getVerSpace(8),
                      simpleText(
                        subtitle!,
                        style: R.textStyle.regularInter().copyWith(
                          fontSize: 15,
                          color: R.colors.dimTextColor,
                          height: 1.4,
                        ),
                      ),
                    ],
                    getVerSpace(28),
                    ...children,
                    const Spacer(),
                    if (footer != null) ...[getVerSpace(16), footer!],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A "Question? Action" line, used at the bottom of the auth screens.
class AuthSwitchPrompt extends StatelessWidget {
  const AuthSwitchPrompt({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: onTap,
      child: getSimpleRichText([
        TextSpan(
          text: "$question ",
          style: R.textStyle.regularInter().copyWith(fontSize: 15),
        ),
        TextSpan(
          text: action,
          style: R.textStyle.semiBoldInter().copyWith(
            fontSize: 15,
            color: R.colors.primaryColor,
          ),
        ),
      ]),
    );
  }
}

/// Field label above an input.
class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: FetchPixels.getPixelWidth(4),
        bottom: FetchPixels.getPixelHeight(8),
      ),
      child: simpleText(
        text,
        style: R.textStyle.mediumInter().copyWith(fontSize: 14),
      ),
    );
  }
}
