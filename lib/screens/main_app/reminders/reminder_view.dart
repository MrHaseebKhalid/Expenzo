import "package:dotted_border/dotted_border.dart";
import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/reminder_model.dart";
import "package:expenzo/provider/reminder_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";
import "package:provider/provider.dart";

class ReminderView extends StatefulWidget {
  const ReminderView({super.key});

  @override
  State<ReminderView> createState() => _ReminderViewState();
}

class _ReminderViewState extends State<ReminderView> {
  Widget _buildCheckbox({
    required bool isChecked,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: FetchPixels.getPixelWidth(24),
        height: FetchPixels.getPixelHeight(24),
        decoration: BoxDecoration(
          color: isChecked ? R.colors.primaryColor : R.colors.transparent,
          border: Border.all(color: R.colors.primaryColor, width: 1.5),
          borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(6)),
        ),
        child: isChecked
            ? Icon(
                Icons.check,
                color: R.colors.bgColor,
                size: FetchPixels.getPixelHeight(16),
              )
            : null,
      ),
    );
  }

  Widget _buildReminderCard(
    Reminder reminder,
    ReminderProvider reminderProvider,
  ) {
    final liveStatus = ReminderProvider.resolveStatus(reminder);
    IconData? statusIcon;
    Color statusIconColor = R.colors.dimTextColor;

    switch (liveStatus) {
      case ReminderStatus.completed:
        statusIcon = Icons.check_box;
        statusIconColor = R.colors.secondaryColor;
        break;
      case ReminderStatus.pending:
        statusIcon = null;
        break;
      case ReminderStatus.overdue:
        statusIcon = Icons.warning;
        statusIconColor = const Color(0xFFFFC107);
        break;
    }

    final formattedDate = context.date(reminder.finalDate);
    final dueLabel = ReminderProvider.daysLeftLabel(reminder);
    final dueColor = liveStatus == ReminderStatus.completed
        ? R.colors.secondaryColor
        : R.colors.redColor;

    return Dismissible(
      key: ValueKey(reminder.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(20),
        ),
        decoration: BoxDecoration(
          color: R.colors.redColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline, color: R.colors.redColor),
      ),
      onDismissed: (_) => reminderProvider.deleteReminder(reminder.id),
      child: GestureDetector(
        onTap: () {
          Navigator.pushNamed(
            context,
            Routes.reminderDetails,
            arguments: reminder,
          );
        },
        child: MyContainer(
          padding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(15),
            vertical: FetchPixels.getPixelHeight(15),
          ),
          margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
          child: Row(
            children: [
              _buildCheckbox(
                isChecked: reminder.isChecked,
                onTap: () => reminderProvider.toggleReminder(reminder.id),
              ),
              getHorSpace(15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    simpleText(
                      reminder.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: R.textStyle.boldInter().copyWith(fontSize: 14),
                    ),
                    getVerSpace(5),
                    Row(
                      children: [
                        simpleText(
                          "Status: ",
                          style: R.textStyle.mediumInter().copyWith(
                            fontSize: 12,
                            color: R.colors.dimTextColor,
                          ),
                        ),
                        if (statusIcon != null) ...[
                          Icon(
                            statusIcon,
                            size: FetchPixels.getPixelHeight(14),
                            color: statusIconColor,
                          ),
                          getHorSpace(4),
                        ],
                        Flexible(
                          child: simpleText(
                            liveStatus.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: R.textStyle.mediumInter().copyWith(
                              fontSize: 12,
                              color: statusIconColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              getHorSpace(10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  simpleText(
                    "Due $formattedDate",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 11,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                  getVerSpace(4),
                  simpleText(
                    dueLabel,
                    style: R.textStyle.boldInter().copyWith(
                      fontSize: 12,
                      color: dueColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddReminderButton() {
    return DottedBorder(
      options: RoundedRectDottedBorderOptions(
        color: R.colors.primaryColor,

        strokeWidth: 1.5,
        dashPattern: [7, 4],
        padding: EdgeInsets.zero,
        radius: Radius.circular(FetchPixels.getPixelWidth(12)),
      ),
      child: GestureDetector(
        onTap: () {
          Constant.navigateToRoute(context, Routes.addReminder);
        },
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            vertical: FetchPixels.getPixelHeight(14),
          ),
          decoration: BoxDecoration(
            color: R.colors.primaryColor.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(12)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add,
                color: R.colors.primaryColor,
                size: FetchPixels.getPixelHeight(20),
              ),
              getHorSpace(8),
              simpleText(
                "Add Reminder",
                style: R.textStyle.semiBoldInter().copyWith(
                  fontSize: 14,
                  color: R.colors.primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reminderProvider = context.watch<ReminderProvider>();
    final reminders = reminderProvider.reminders;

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
            child: MyAppBar1(titleText: "Reminders", titleFontSize: 19),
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
                        "Set reminders to be timely",
                        style: R.textStyle.mediumInter().copyWith(fontSize: 14),
                      ),
                      getHorSpace(5),
                      SvgPicture.asset(
                        R.icons.clockIcon,
                        colorFilter: ColorFilter.mode(
                          R.colors.primaryColor,
                          BlendMode.srcIn,
                        ),
                        width: FetchPixels.getPixelWidth(18),
                        height: FetchPixels.getPixelHeight(18),
                      ),
                    ],
                  ),
                  getVerSpace(25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      simpleText(
                        "Your Reminders",
                        style: R.textStyle.boldInter().copyWith(
                          fontSize: 18,
                          color: R.colors.primaryColor,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Constant.navigateToRoute(context, Routes.addReminder);
                          // TODO: Navigate to add reminder screen
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(15.0),
                          child: SvgPicture.asset(
                            R.icons.plusIcon,
                            colorFilter: ColorFilter.mode(
                              R.colors.primaryColor,
                              BlendMode.srcIn,
                            ),
                            width: FetchPixels.getPixelWidth(18),
                            height: FetchPixels.getPixelHeight(18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  getVerSpace(8),
                  simpleText(
                    "Latest",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 12,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                  getVerSpace(10),
                  if (reminders.isEmpty)
                    MyContainer(
                      padding: EdgeInsets.symmetric(
                        horizontal: FetchPixels.getPixelWidth(20),
                        vertical: FetchPixels.getPixelHeight(24),
                      ),
                      margin: EdgeInsets.zero,
                      child: Center(
                        child: simpleText(
                          "No reminders yet. Add one below to stay on top of upcoming bills.",
                          style: R.textStyle.mediumInter().copyWith(
                            fontSize: 13,
                            color: R.colors.dimTextColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...reminders.map(
                      (reminder) =>
                          _buildReminderCard(reminder, reminderProvider),
                    ),
                  getVerSpace(20),
                  _buildAddReminderButton(),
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
