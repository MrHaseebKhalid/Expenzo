import "package:expenzo/base/constant.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../../base/resizer/fetch_pixels.dart";
import "../../../resources/resources.dart";

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          // Keep the button at the bottom on tall phones and scroll on short
          // ones, instead of a fixed gap that overflows small screens.
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: FetchPixels.getPixelHeight(20),
                    horizontal: FetchPixels.getPixelWidth(25),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Spacer(),
                      Image.asset(
                        R.images.appLogo,
                        scale: FetchPixels.getScale(),
                        height: FetchPixels.getPixelHeight(150),
                      ),
                      getSimpleRichText([
                        TextSpan(
                          text: "WELCOME TO ",
                          style: R.textStyle.boldInter().copyWith(
                            fontSize: 14.5,
                            letterSpacing: 3.0,
                          ),
                        ),
                        TextSpan(
                          text: R.strings.appName.toUpperCase(),
                          style: R.textStyle.boldInter().copyWith(
                            fontSize: 14.5,
                            color: R.colors.primaryColor,
                            letterSpacing: 3.0,
                          ),
                        ),
                      ]),
                      getVerSpace(25),
                      Padding(
                        padding: EdgeInsets.only(
                          left: FetchPixels.getPixelWidth(28),
                        ),
                        child: getSimpleRichText([
                          TextSpan(
                            text: "“",
                            style: R.textStyle.boldInter().copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                          TextSpan(
                            text:
                                "Discover Expenzo – take control of your finances. ",
                            style: R.textStyle.regularInter().copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                          TextSpan(
                            text: "Track Smarter. Spend Better.”",
                            style: R.textStyle.boldInter().copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                        ]),
                      ),

                      const Spacer(flex: 2),
                      MyButton(
                        buttonText: "Let’s Go",
                        onTap: () async {
                          await context.read<SettingsProvider>().update(
                            (s) => s.copyWith(onboardingComplete: true),
                          );
                          if (context.mounted) {
                            Constant.resetToRoute(context, Routes.appView);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
