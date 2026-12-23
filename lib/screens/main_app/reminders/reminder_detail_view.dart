import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/models/reminder_model.dart";
import "package:expenzo/provider/reminder_provider.dart";
import "package:expenzo/provider/settings_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:intl/intl.dart";
import "package:provider/provider.dart";

class ReminderDetailView extends StatefulWidget {
  const ReminderDetailView({super.key});

  @override
  State<ReminderDetailView> createState() => _ReminderDetailViewState();
}

class _ReminderDetailViewState extends State<ReminderDetailView> {
  Widget _buildInfoCard({
    required String label,
    required String value,
    required String iconPath,
    Color? valueColor,
  }) {
    return MyContainer(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(20),
        vertical: FetchPixels.getPixelHeight(20),
      ),
      margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
      child: Row(
        children: [
          Container(
            width: FetchPixels.getPixelWidth(40),
            height: FetchPixels.getPixelHeight(40),
            decoration: BoxDecoration(
              color: R.colors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(
                FetchPixels.getPixelWidth(12),
              ),
            ),
            child: Center(
              child: SvgPicture.asset(
                iconPath,
                width: FetchPixels.getPixelWidth(20),
                height: FetchPixels.getPixelHeight(20),
                colorFilter: ColorFilter.mode(
                  R.colors.primaryColor,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          getHorSpace(15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                simpleText(
                  label,
                  style: R.textStyle.mediumInter().copyWith(
                    fontSize: 13,
                    color: R.colors.dimTextColor,
                  ),
                ),
                getVerSpace(4),
                simpleText(
                  value,
                  style: R.textStyle.boldInter().copyWith(
                    fontSize: 15,
                    color: valueColor ?? R.colors.textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(Reminder reminder, bool isCompleted) {
    return MyContainer(
      padding: EdgeInsets.symmetric(
        horizontal: FetchPixels.getPixelWidth(20),
        vertical: FetchPixels.getPixelHeight(25),
      ),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              simpleText(
                "Reminder Status",
                style: R.textStyle.semiBoldInter().copyWith(fontSize: 16),
              ),
              GestureDetector(
                onTap: () => context.read<ReminderProvider>().toggleReminder(
                  reminder.id,
                ),
                child: Container(
                  width: FetchPixels.getPixelWidth(24),
                  height: FetchPixels.getPixelHeight(24),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? R.colors.secondaryColor
                        : R.colors.transparent,
                    border: Border.all(
                      color: R.colors.primaryColor,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(
                      FetchPixels.getPixelWidth(6),
                    ),
                  ),
                  child: isCompleted
                      ? Icon(
                          Icons.check,
                          color: R.colors.bgColor,
                          size: FetchPixels.getPixelHeight(16),
                        )
                      : null,
                ),
              ),
            ],
          ),
          getVerSpace(20),
          Container(
            height: FetchPixels.getPixelHeight(6),
            decoration: BoxDecoration(
              color: R.colors.lightGreyColor,
              borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(3)),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: isCompleted ? 1.0 : 0.0,
              child: Container(
                decoration: BoxDecoration(
                  color: isCompleted
                      ? R.colors.secondaryColor
                      : R.colors.primaryColor,
                  borderRadius: BorderRadius.circular(
                    FetchPixels.getPixelWidth(3),
                  ),
                ),
              ),
            ),
          ),
          getVerSpace(12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              simpleText(
                isCompleted ? "Completed" : "Pending",
                style: R.textStyle.semiBoldInter().copyWith(
                  fontSize: 14,
                  color: isCompleted
                      ? R.colors.secondaryColor
                      : R.colors.primaryColor,
                ),
              ),
              simpleText(
                isCompleted ? "100%" : "0%",
                style: R.textStyle.boldInter().copyWith(
                  fontSize: 14,
                  color: isCompleted
                      ? R.colors.secondaryColor
                      : R.colors.primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeReminder =
        ModalRoute.of(context)?.settings.arguments as Reminder?;
    final reminderProvider = context.watch<ReminderProvider>();
    final reminder = routeReminder == null
        ? null
        : reminderProvider.reminders.firstWhere(
            (r) => r.id == routeReminder.id,
            orElse: () => routeReminder,
          );

    if (reminder == null) {
      return Scaffold(
        backgroundColor: R.colors.bgColor,
        body: Center(
          child: simpleText(
            "Reminder not found",
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 14,
              color: R.colors.dimTextColor,
            ),
          ),
        ),
      );
    }

    final liveStatus = ReminderProvider.resolveStatus(reminder);
    final isCompleted = liveStatus == ReminderStatus.completed;
    final formattedDate = DateFormat("dd/MM/yyyy").format(reminder.finalDate);
    final daysLeft = ReminderProvider.calculateDaysLeft(reminder.finalDate);
    final daysLeftValue = isCompleted
        ? "Completed"
        : daysLeft == 0
        ? "Due today"
        : daysLeft < 0
        ? "${-daysLeft} day${-daysLeft == 1 ? '' : 's'} overdue"
        : "$daysLeft day${daysLeft == 1 ? '' : 's'}";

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
            child: MyAppBar1(titleText: "Reminder details", titleFontSize: 19),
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
                  simpleText(
                    "${reminder.title} Reminder",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 14,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                  getVerSpace(25),
                  _buildStatusCard(reminder, isCompleted),
                  getVerSpace(25),
                  simpleText(
                    "Reminder Details",
                    style: R.textStyle.semiBoldInter().copyWith(fontSize: 17),
                  ),
                  getVerSpace(15),
                  _buildInfoCard(
                    label: "Reminder Name",
                    value: reminder.title,
                    iconPath: R.icons.alarmClockIcon,
                  ),
                  _buildInfoCard(
                    label: "Final Date",
                    value: formattedDate,
                    iconPath: R.icons.calenderIcon,
                  ),
                  _buildInfoCard(
                    label: "Days Remaining",
                    value: daysLeftValue,
                    iconPath: R.icons.clockIcon,
                    valueColor: isCompleted || daysLeft >= 0
                        ? R.colors.textColor
                        : R.colors.redColor,
                  ),
                  _buildInfoCard(
                    label: "Category",
                    value: reminder.category,
                    iconPath: R.icons.categoryIcon,
                  ),
                  if (reminder.amount case final amount?)
                    _buildInfoCard(
                      label: "Amount",
                      value: context.money(amount),
                      iconPath: R.icons.priceTagIcon,
                    ),
                  getVerSpace(20),
                  MyContainer(
                    padding: EdgeInsets.symmetric(
                      horizontal: FetchPixels.getPixelWidth(20),
                      vertical: FetchPixels.getPixelHeight(20),
                    ),
                    margin: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SvgPicture.asset(
                              R.icons.descriptionIcon,
                              width: FetchPixels.getPixelWidth(20),
                              height: FetchPixels.getPixelHeight(20),
                              colorFilter: ColorFilter.mode(
                                R.colors.primaryColor,
                                BlendMode.srcIn,
                              ),
                            ),
                            getHorSpace(10),
                            simpleText(
                              "Description",
                              style: R.textStyle.semiBoldInter().copyWith(
                                fontSize: 14,
                                color: R.colors.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        getVerSpace(12),
                        simpleText(
                          reminder.description?.isNotEmpty == true
                              ? reminder.description!
                              : "No description provided.",
                          style: R.textStyle.mediumInter().copyWith(
                            fontSize: 13,
                            color: R.colors.textColor,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  getVerSpace(30),
                  Row(
                    children: [
                      Expanded(
                        child: MyButton(
                          buttonTextStyle: R.textStyle.boldInter().copyWith(
                            fontSize: 15,
                            color: R.colors.whiteTextColor,
                          ),
                          buttonText: "Edit Reminder",
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              Routes.addReminder,
                              arguments: reminder,
                            );
                          },
                        ),
                      ),
                      getHorSpace(15),
                      Expanded(
                        child: MyButton(
                          buttonTextStyle: R.textStyle.boldInter().copyWith(
                            fontSize: 15,
                            color: R.colors.whiteTextColor,
                          ),
                          buttonText: isCompleted
                              ? "Mark Pending"
                              : "Mark Complete",
                          onTap: () => context
                              .read<ReminderProvider>()
                              .toggleReminder(reminder.id),
                        ),
                      ),
                    ],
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
