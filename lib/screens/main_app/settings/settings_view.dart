import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  String _selectedTheme = "Light";
  String _selectedCurrency = "\$USD";
  String _selectedDateFormat = "DD/MM/YYYY";

  Future<void> _pickPreference({
    required String title,
    required List<SelectionOption<String>> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      title: title,
      options: options,
      selectedValue: currentValue,
    );
    if (picked != null && mounted) {
      setState(() => onSelected(picked));
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: R.colors.whiteColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(16)),
        ),
        title: simpleText(
          "Logout",
          style: R.textStyle.boldInter().copyWith(
            fontSize: 17,
            color: R.colors.textColor,
          ),
        ),
        content: simpleText(
          "Are you sure you want to sign out of your account?",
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
              "Logout",
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 14,
                color: R.colors.redColor,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    try {
      await authProvider.signOut();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          Routes.opener,
          (route) => false,
        );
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
                    svgIconPath: R.icons.colorPaletteIcon,
                    title: "Theme",
                    value: _selectedTheme,
                    showChevron: true,
                    onTap: () => _pickPreference(
                      title: "Select Theme",
                      currentValue: _selectedTheme,
                      options: const [
                        SelectionOption(
                          value: "Light",
                          label: "Light",
                          icon: Icons.light_mode_outlined,
                        ),
                        SelectionOption(
                          value: "Dark",
                          label: "Dark",
                          icon: Icons.dark_mode_outlined,
                        ),
                        SelectionOption(
                          value: "System",
                          label: "System Default",
                          icon: Icons.settings_brightness_outlined,
                        ),
                      ],
                      onSelected: (value) => _selectedTheme = value,
                    ),
                  ),
                  _buildSettingTile(
                    svgIconPath: R.icons.currencyChangeIcon,
                    title: "Currency",
                    value: _selectedCurrency,
                    showChevron: true,
                    onTap: () => _pickPreference(
                      title: "Select Currency",
                      currentValue: _selectedCurrency,
                      options: const [
                        SelectionOption(
                          value: "\$USD",
                          label: "US Dollar (\$USD)",
                          icon: Icons.attach_money,
                        ),
                        SelectionOption(
                          value: "€EUR",
                          label: "Euro (€EUR)",
                          icon: Icons.euro,
                        ),
                        SelectionOption(
                          value: "£GBP",
                          label: "British Pound (£GBP)",
                          icon: Icons.currency_pound,
                        ),
                        SelectionOption(
                          value: "PKR",
                          label: "Pakistani Rupee (PKR)",
                          icon: Icons.payments_outlined,
                        ),
                      ],
                      onSelected: (value) => _selectedCurrency = value,
                    ),
                  ),
                  _buildSettingTile(
                    svgIconPath: R.icons.clockIcon,
                    title: "Time format",
                    value: _selectedDateFormat,
                    showChevron: true,
                    onTap: () => _pickPreference(
                      title: "Select Date Format",
                      currentValue: _selectedDateFormat,
                      options: const [
                        SelectionOption(
                          value: "DD/MM/YYYY",
                          label: "DD/MM/YYYY",
                          subtitle: "e.g., 28/01/2025",
                          icon: Icons.calendar_today_outlined,
                        ),
                        SelectionOption(
                          value: "MM/DD/YYYY",
                          label: "MM/DD/YYYY",
                          subtitle: "e.g., 01/28/2025",
                          icon: Icons.calendar_today_outlined,
                        ),
                        SelectionOption(
                          value: "YYYY-MM-DD",
                          label: "YYYY-MM-DD",
                          subtitle: "e.g., 2025-01-28",
                          icon: Icons.calendar_today_outlined,
                        ),
                      ],
                      onSelected: (value) => _selectedDateFormat = value,
                    ),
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
