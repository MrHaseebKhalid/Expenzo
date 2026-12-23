import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/provider/expense_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/services/expense_export.dart";
import "package:expenzo/services/firebase_service.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/confirm_dialog.dart";
import "package:expenzo/widgets/preference_pickers.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

/// App preferences (currency, date format), data export, account settings
/// and logout.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  Future<void> _exportExpenses() async {
    final transactions = context.read<ExpenseProvider>().transactions;
    final currency = context.read<SettingsProvider>().currency;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final shared = await ExpenseExport.share(transactions, currency);
      if (!shared) {
        messenger.showSnackBar(
          const SnackBar(content: Text("There are no expenses to export yet")),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: const Text("Couldn't export your expenses"),
          backgroundColor: R.colors.redColor,
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showConfirmDialog(
      context: context,
      title: "Logout",
      message: "Are you sure you want to sign out of your account?",
      confirmLabel: "Logout",
      destructive: true,
    );

    if (!shouldLogout || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    try {
      await authProvider.signOut();
      if (mounted) {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.opener, (route) => false);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authProvider.errorMessage ?? "Failed to sign out"),
            backgroundColor: R.colors.redColor,
          ),
        );
      }
    }
  }

  Widget _buildSettingTile({
    required String svgIconPath,
    required String title,
    String? value,
    bool showChevron = false,
    Color? iconColor,
    Color? titleColor,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        borderRadius: 10,
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(20),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        child: Row(
          children: [
            SvgPicture.asset(
              svgIconPath,
              width: FetchPixels.getPixelWidth(20),
              height: FetchPixels.getPixelHeight(20),
              colorFilter: ColorFilter.mode(
                iconColor ?? R.colors.primaryColor,
                BlendMode.srcIn,
              ),
            ),
            getHorSpace(15),
            Expanded(
              child: simpleText(
                title,
                style: R.textStyle.semiBoldInter().copyWith(
                  fontSize: 15,
                  color: titleColor ?? R.colors.textColor,
                ),
              ),
            ),
            if (value != null) ...[
              simpleText(
                value,
                style: R.textStyle.mediumInter().copyWith(
                  fontSize: 14,
                  color: valueColor ?? R.colors.dimTextColor,
                ),
              ),
              getHorSpace(8),
            ],
            if (showChevron)
              SvgPicture.asset(
                R.icons.forwardArrowIcon,
                width: FetchPixels.getPixelWidth(14),
                height: FetchPixels.getPixelHeight(14),
                colorFilter: ColorFilter.mode(
                  R.colors.primaryColor,
                  BlendMode.srcIn,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: R.colors.bgColor,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: FetchPixels.getPixelHeight(10),
              left: FetchPixels.getPixelWidth(20),
              bottom: FetchPixels.getPixelHeight(10),
            ),
            child: MyAppBar1(titleText: "Settings", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(30),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSettingTile(
                    svgIconPath: R.icons.currencyChangeIcon,
                    title: "Currency",
                    value: settings.currency.label,
                    showChevron: true,
                    onTap: () => pickCurrency(context),
                  ),
                  _buildSettingTile(
                    svgIconPath: R.icons.calenderIcon,
                    title: "Date format",
                    value: settings.dateFormat.label,
                    showChevron: true,
                    onTap: () => pickDateFormat(context),
                  ),
                  // Firebase accounts are backed up automatically (CloudSync);
                  // accounts created without Firebase stay on this phone.
                  _buildSettingTile(
                    svgIconPath: R.icons.securitySettingsIcon,
                    title: "Cloud backup",
                    value: FirebaseService.isAvailable
                        ? "On"
                        : "This phone only",
                    valueColor: FirebaseService.isAvailable
                        ? R.colors.secondaryColor
                        : null,
                  ),
                  _buildSettingTile(
                    svgIconPath: R.icons.financeDetailsIcon,
                    title: "Export expenses (CSV)",
                    showChevron: true,
                    onTap: _exportExpenses,
                  ),
                  _buildSettingTile(
                    svgIconPath: R.icons.accountSettingsIcon,
                    title: "Account settings",
                    showChevron: true,
                    onTap: () {
                      Constant.navigateToRoute(context, Routes.accountSettings);
                    },
                  ),
                  getVerSpace(15),
                  _buildSettingTile(
                    svgIconPath: R.icons.logoutIcon,
                    title: "Logout",
                    iconColor: R.colors.redColor,
                    titleColor: R.colors.redColor,
                    onTap: _confirmLogout,
                  ),
                  getVerSpace(30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
