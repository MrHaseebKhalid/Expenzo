import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/auth/widgets/auth_scaffold.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/preference_pickers.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:provider/provider.dart";

/// First onboarding step: the currency and date format the account uses.
///
/// Choices are saved immediately through [SettingsProvider], so they are
/// already applied when the user reaches the app.
class InitialDetailsView extends StatelessWidget {
  const InitialDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return AuthScaffold(
      eyebrow: "Step 1 of 2",
      title: "Set your preferences",
      subtitle:
          "Choose how amounts and dates appear. You can change both later "
          "in Settings.",
      footer: MyButton(
        buttonText: "Continue",
        onTap: () => Constant.navigateToRoute(context, Routes.onboardingBudget),
      ),
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              _PreferenceRow(
                iconPath: R.icons.currencyChangeIcon,
                label: "Currency",
                value: settings.currency.label,
                onTap: () => pickCurrency(context),
              ),
              Divider(
                height: 1,
                indent: FetchPixels.getPixelWidth(68),
                color: R.colors.lightGreyColor,
              ),
              _PreferenceRow(
                iconPath: R.icons.clockIcon,
                label: "Date format",
                value: settings.dateFormat.label,
                onTap: () => pickDateFormat(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A tappable "label ... value >" line inside the preferences card.
class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.iconPath,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String iconPath;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chip = FetchPixels.getPixelWidth(40);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(14),
            vertical: FetchPixels.getPixelHeight(12),
          ),
          child: Row(
            children: [
              Container(
                width: chip,
                height: chip,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: R.colors.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(chip * 0.3),
                ),
                child: SvgPicture.asset(
                  iconPath,
                  height: chip * 0.45,
                  colorFilter: ColorFilter.mode(
                    R.colors.primaryColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              getHorSpace(14),
              simpleText(
                label,
                style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
              ),
              getHorSpace(8),
              Expanded(
                child: simpleText(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 14,
                    color: R.colors.dimTextColor,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: R.colors.dimTextColor),
            ],
          ),
        ),
      ),
    );
  }
}
