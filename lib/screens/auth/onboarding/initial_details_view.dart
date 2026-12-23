import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_list_tile.dart";
import "package:expenzo/widgets/preference_pickers.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:provider/provider.dart";

import "../../../base/constant.dart";
import "../../../base/resizer/fetch_pixels.dart";
import "../../../resources/resources.dart";

/// First onboarding step: the currency and date format the account uses.
///
/// Choices are saved immediately through [SettingsProvider], so they are
/// already applied when the user reaches the app.
class InitialDetailsView extends StatelessWidget {
  const InitialDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          // Fill the screen on tall phones (button at the bottom) and scroll
          // on short ones instead of overflowing.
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      getVerSpace(40),
                      Row(
                        children: [
                          simpleText(
                            "Set your preferences",
                            style: R.textStyle.semiBoldInter().copyWith(
                              fontSize: 19,
                            ),
                          ),
                          getHorSpace(10),
                          SvgPicture.asset(R.icons.parameterIcon, height: 15),
                        ],
                      ),
                      getVerSpace(10),
                      simpleText("Choose how amounts and dates are shown"),
                      getVerSpace(40),
                      MyListTile(
                        titleText: "Currency",
                        titleIconPath: R.icons.currencyChangeIcon,
                        trailingText: settings.currency.label,
                        onTap: () => pickCurrency(context),
                      ),
                      getVerSpace(5),
                      MyListTile(
                        titleText: "Date format",
                        titleIconPath: R.icons.clockIcon,
                        trailingText: settings.dateFormat.label,
                        onTap: () => pickDateFormat(context),
                      ),
                      getVerSpace(15),
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: getSimpleRichText([
                          TextSpan(
                            text: "Note: ",
                            style: R.textStyle.semiBoldInter().copyWith(
                              fontSize: 12,
                            ),
                          ),
                          TextSpan(
                            text: "You can change these later in Settings.",
                            style: R.textStyle.mediumInter().copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ]),
                      ),
                      const Spacer(),
                      getVerSpace(30),
                      MyButton(
                        buttonText: "Continue",
                        onTap: () => Constant.navigateToRoute(
                          context,
                          Routes.onboardingBudget,
                        ),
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
