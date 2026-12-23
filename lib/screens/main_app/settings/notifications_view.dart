import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/app_settings.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/services/notification_service.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:expenzo/widgets/selection_bottom_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

/// Notification preferences, saved per account through [SettingsProvider].
class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  /// Saves one notification preference for the signed-in account.
  void _save(AppSettings Function(AppSettings current) change) {
    context.read<SettingsProvider>().update(change);
  }

  Future<void> _pickReminderTime(TimeOfDay current) async {
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked != null && mounted) {
      _save((s) => s.copyWith(reminderTime: picked));
    }
  }

  Future<void> _pickReminderLead(ReminderLead current) async {
    final picked = await showSelectionBottomSheet<ReminderLead>(
      context: context,
      title: "Remind me",
      selectedValue: current,
      options: [
        for (final lead in ReminderLead.values)
          SelectionOption(
            value: lead,
            label: lead.label,
            icon: Icons.event_outlined,
          ),
      ],
    );
    if (picked != null && mounted) {
      _save((s) => s.copyWith(reminderLead: picked));
    }
  }

  Future<void> _pickBudgetAlert(BudgetAlert current) async {
    final picked = await showSelectionBottomSheet<BudgetAlert>(
      context: context,
      title: "Budget alerts",
      selectedValue: current,
      options: [
        for (final alert in BudgetAlert.values)
          SelectionOption(
            value: alert,
            label: alert.label,
            icon: alert == BudgetAlert.off
                ? Icons.notifications_off_outlined
                : Icons.notifications_active_outlined,
          ),
      ],
    );
    if (picked != null && mounted) {
      _save((s) => s.copyWith(budgetAlert: picked));
    }
  }

  Widget _buildCustomSwitch({
    required bool isEnabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        simpleText(
          "off",
          style: R.textStyle.mediumInter().copyWith(
            fontSize: 12,
            color: isEnabled ? R.colors.dimTextColor : R.colors.textColor,
          ),
        ),
        getHorSpace(8),
        GestureDetector(
          onTap: () => onChanged(!isEnabled),
          child: Container(
            width: FetchPixels.getPixelWidth(40),
            height: FetchPixels.getPixelHeight(24),
            decoration: BoxDecoration(
              color: isEnabled ? R.colors.primaryColor : R.colors.transparent,
              border: Border.all(
                color: isEnabled ? R.colors.primaryColor : R.colors.textColor,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(
                FetchPixels.getPixelWidth(12),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(2),
              ),
              child: Row(
                mainAxisAlignment: isEnabled
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                children: [
                  Container(
                    width: FetchPixels.getPixelWidth(18),
                    height: FetchPixels.getPixelHeight(18),
                    decoration: BoxDecoration(
                      color: isEnabled ? R.colors.bgColor : R.colors.textColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        getHorSpace(8),
        simpleText(
          "on",
          style: R.textStyle.mediumInter().copyWith(
            fontSize: 12,
            color: isEnabled ? R.colors.textColor : R.colors.dimTextColor,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownCard({
    required String title,
    required String value,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        borderRadius: 10,
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(15),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            simpleText(
              title,
              style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
            ),
            Row(
              children: [
                simpleText(
                  value,
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 13,
                    color: R.colors.dimTextColor,
                  ),
                ),
                getHorSpace(8),
                SvgPicture.asset(
                  R.icons.downArrowIcon,
                  width: FetchPixels.getPixelWidth(8),
                  height: FetchPixels.getPixelHeight(8),
                  colorFilter: ColorFilter.mode(
                    R.colors.primaryColor,
                    BlendMode.srcIn,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleCard({
    required String title,
    required bool isEnabled,
    required ValueChanged<bool> onChanged,
  }) {
    return MyContainer(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(15),
        vertical: FetchPixels.getPixelHeight(15),
      ),
      margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          simpleText(
            title,
            style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
          ),
          _buildCustomSwitch(isEnabled: isEnabled, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildNavigationCard({required String title, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(15),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            simpleText(
              title,
              style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
            ),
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
    final settings = context.watch<SettingsProvider>().settings;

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
            child: MyAppBar1(titleText: "Notifications", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      simpleText(
                        "Customize your finance notifications",
                        style: R.textStyle.mediumInter().copyWith(fontSize: 14),
                      ),
                      getHorSpace(5),
                      SvgPicture.asset(
                        R.icons.financeNotificationLineIcon,

                        width: FetchPixels.getPixelWidth(18),
                        height: FetchPixels.getPixelHeight(18),
                      ),
                    ],
                  ),
                  getVerSpace(25),
                  _buildToggleCard(
                    title: "Notifications",
                    isEnabled: settings.notificationsEnabled,
                    onChanged: (value) {
                      _save((s) => s.copyWith(notificationsEnabled: value));
                      if (value) {
                        context.read<NotificationService>().requestPermission();
                      }
                    },
                  ),
                  // The detailed options only matter while notifications
                  // are on, so they are hidden rather than left inert.
                  if (settings.notificationsEnabled) ...[
                    _buildDropdownCard(
                      title: "Reminder time",
                      value: settings.reminderTime.format(context),
                      onTap: () => _pickReminderTime(settings.reminderTime),
                    ),
                    _buildDropdownCard(
                      title: "Remind me",
                      value: settings.reminderLead.label,
                      onTap: () => _pickReminderLead(settings.reminderLead),
                    ),
                    _buildDropdownCard(
                      title: "Budget alerts",
                      value: settings.budgetAlert.label,
                      onTap: () => _pickBudgetAlert(settings.budgetAlert),
                    ),
                  ],
                  getVerSpace(10),
                  _buildNavigationCard(
                    title: "Reminders",
                    onTap: () {
                      Constant.navigateToRoute(context, Routes.reminders);
                    },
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
