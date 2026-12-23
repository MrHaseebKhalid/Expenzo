import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";

class FAQsView extends StatefulWidget {
  const FAQsView({super.key});

  @override
  State<FAQsView> createState() => _FAQsViewState();
}

class _FAQsViewState extends State<FAQsView> {
  final Set<int> _expandedIndices = <int>{};
  // Answers describe where things live in this version of the app; keep
  // them in sync when screens move.
  static const List<FAQItem> _faqs = [
    FAQItem(
      question: "What is Expenzo?",
      answer:
          "Expenzo is a personal expense tracker. It helps you record what you spend, set monthly budgets and see where your money goes.",
    ),
    FAQItem(
      question: "How do I add an expense?",
      answer:
          "Tap the + button at the bottom of the app, then Add Expense. Enter the amount, category, payment method and date, and save. You can edit or delete it later from its transaction details.",
    ),
    FAQItem(
      question: "How do budgets work?",
      answer:
          "Set a total monthly budget and, optionally, a budget per category from + > Set Budget. The dashboard and analytics then show how much of each budget you have used this month.",
    ),
    FAQItem(
      question: "How do I change my password?",
      answer:
          "Go to Profile > Settings > Account settings > Change Password. Enter your current password, then the new one twice.",
    ),
    FAQItem(
      question: "Can I change the currency or date format?",
      answer:
          "Yes. Go to Profile > Settings and pick a currency and date format. Every amount and date in the app updates right away.",
    ),
    FAQItem(
      question: "How do I export my expenses?",
      answer:
          "Go to Profile > Settings > Export expenses (CSV). Expenzo creates a spreadsheet file of every expense, and you can save it to your files, email it or open it in Excel or Google Sheets.",
    ),
    FAQItem(
      question: "Is my data backed up?",
      answer:
          "Yes. Your expenses, budgets, reminders and settings are backed up to your account automatically. Sign in on a new phone, or after reinstalling, and everything comes back.",
    ),
    FAQItem(
      question: "Is my data shared between accounts?",
      answer:
          "No. Each account keeps its own expenses, budgets, reminders and settings, even when several accounts sign in on the same phone.",
    ),
  ];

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
            child: MyAppBar1(titleText: "FAQs", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(10),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  simpleText(
                    "Frequently Asked Questions (FAQs)",
                    style: R.textStyle.mediumInter().copyWith(
                      fontSize: 14,
                      color: R.colors.dimTextColor,
                    ),
                  ),
                  getVerSpace(10),
                  simpleText(
                    "Get Answer to your questions here ✨",
                    style: R.textStyle.boldInter().copyWith(fontSize: 15),
                  ),
                  getVerSpace(25),
                  ..._faqs.asMap().entries.map((entry) {
                    final index = entry.key;
                    final faq = entry.value;
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: FetchPixels.getPixelWidth(10),
                      ),
                      child: _buildFAQItem(faq, index),
                    );
                  }),
                  getVerSpace(30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem(FAQItem faq, int index) {
    final isExpanded = _expandedIndices.contains(index);
    return Container(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(16)),
      decoration: BoxDecoration(
        color: R.colors.whiteColor,
        borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(16)),
        border: Border.all(color: R.colors.primaryColor, width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(20),
            vertical: FetchPixels.getPixelHeight(5),
          ),
          childrenPadding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(20),
            vertical: FetchPixels.getPixelHeight(15),
          ),
          title: simpleText(
            faq.question,
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 15,
              color: R.colors.textColor,
            ),
          ),
          iconColor: R.colors.primaryColor,
          collapsedIconColor: R.colors.primaryColor,
          trailing: AnimatedRotation(
            turns: isExpanded ? 0.50 : 0,
            duration: const Duration(milliseconds: 300),
            child: SvgPicture.asset(
              R.icons.downArrowIcon,
              width: FetchPixels.getPixelWidth(8),
              height: FetchPixels.getPixelHeight(8),
              colorFilter: ColorFilter.mode(
                R.colors.primaryColor,
                BlendMode.srcIn,
              ),
            ),
          ),
          onExpansionChanged: (expanded) {
            setState(() {
              if (expanded) {
                _expandedIndices.add(index);
              } else {
                _expandedIndices.remove(index);
              }
            });
          },
          children: [
            simpleText(
              faq.answer,
              style: R.textStyle.mediumInter().copyWith(
                fontSize: 14,
                color: R.colors.dimTextColor,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FAQItem {
  final String question;
  final String answer;

  const FAQItem({required this.question, required this.answer});
}
