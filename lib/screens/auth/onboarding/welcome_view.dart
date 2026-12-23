import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

/// Last onboarding step: confirms setup and says what to do first.
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  Future<void> _finish(BuildContext context) async {
    await context.read<SettingsProvider>().update(
      (s) => s.copyWith(onboardingComplete: true),
    );
    if (context.mounted) Constant.resetToRoute(context, Routes.appView);
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().user?.displayName.trim() ?? "";
    final firstName = name.split(" ").first;
    final horizontal = FetchPixels.getPixelWidth(24);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontal,
              vertical: FetchPixels.getPixelHeight(16),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    constraints.maxHeight - FetchPixels.getPixelHeight(32),
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(),
                    Center(
                      child: Image.asset(
                        R.images.appLogo,
                        height: FetchPixels.getPixelHeight(96),
                        semanticLabel: R.strings.appName,
                      ),
                    ),
                    getVerSpace(28),
                    simpleText(
                      firstName.isEmpty
                          ? "You're all set"
                          : "You're all set, $firstName",
                      textAlign: TextAlign.center,
                      style: R.textStyle.boldInter().copyWith(fontSize: 26),
                    ),
                    getVerSpace(8),
                    simpleText(
                      "Here's how to get the most out of Expenzo.",
                      textAlign: TextAlign.center,
                      style: R.textStyle.regularInter().copyWith(
                        fontSize: 15,
                        color: R.colors.dimTextColor,
                      ),
                    ),
                    getVerSpace(28),
                    const _Tip(
                      icon: Icons.add_circle_outline_rounded,
                      title: "Log as you spend",
                      text: "Tap + to add an expense in a few seconds.",
                    ),
                    const _Tip(
                      icon: Icons.pie_chart_outline_rounded,
                      title: "Watch your budget",
                      text: "See what's left for the month at a glance.",
                    ),
                    const _Tip(
                      icon: Icons.notifications_none_rounded,
                      title: "Never miss a bill",
                      text:
                          "Set reminders and get notified before they're due.",
                    ),
                    const Spacer(flex: 2),
                    getVerSpace(24),
                    MyButton(
                      buttonText: "Start tracking",
                      onTap: () => _finish(context),
                    ),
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

/// One "icon, title, one-line explanation" row on the welcome screen.
class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final chip = FetchPixels.getPixelWidth(44);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: FetchPixels.getPixelHeight(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: chip,
            height: chip,
            decoration: BoxDecoration(
              color: R.colors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(chip * 0.3),
            ),
            child: Icon(icon, color: R.colors.primaryColor, size: chip * 0.5),
          ),
          getHorSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                simpleText(
                  title,
                  style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
                ),
                getVerSpace(2),
                simpleText(
                  text,
                  style: R.textStyle.regularInter().copyWith(
                    fontSize: 14,
                    color: R.colors.dimTextColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
