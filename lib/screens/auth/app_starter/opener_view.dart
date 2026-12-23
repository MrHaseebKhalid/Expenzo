import "dart:async";

import 'package:expenzo/utils/routes.dart';
import 'package:flutter/material.dart';
import '../../../base/constant.dart';
import '../../../base/resizer/fetch_pixels.dart';
import '../../../base/widget_utils.dart';
import '../../../resources/resources.dart';
import '../../../widgets/my_button.dart';

class OpenerView extends StatefulWidget {
  const OpenerView({super.key});

  @override
  State<OpenerView> createState() => _OpenerViewState();
}

class _OpenerViewState extends State<OpenerView> {
  static const _pageCount = 2;
  static const _autoAdvanceInterval = Duration(seconds: 3);

  final PageController _pageController = PageController();
  Timer? _autoAdvance;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    // Rotate the intro slides until the user leaves the screen.
    _autoAdvance = Timer.periodic(_autoAdvanceInterval, (_) {
      if (!_pageController.hasClients) return;
      _pageController.animateToPage(
        (_currentPage + 1) % _pageCount,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoAdvance?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            getVerSpace(80),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(right: 20.0),
                child: GestureDetector(
                  onTap: () {
                    Constant.navigateToRoute(context, Routes.signIn);
                  },
                  child: SizedBox(
                    height: FetchPixels.getPixelHeight(50),
                    width: FetchPixels.getPixelWidth(50),
                    child: simpleText(
                      "Skip",
                      style: R.textStyle.semiBoldInter().copyWith(
                        fontSize: 16,
                        color: R.colors.primaryColor,
                        decoration: TextDecoration.underline,
                        decorationColor: R.colors.primaryColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            getVerSpace(20),

            SizedBox(
              height: FetchPixels.getPixelHeight(500),
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  Column(
                    children: [
                      Image.asset(
                        R.images.firstOpenerImage,
                        scale: FetchPixels.getScale(),
                        height: 420,
                      ),
                      simpleText(
                        R.strings.firstOpenerText,
                        style: R.textStyle.mediumInter().copyWith(fontSize: 14),
                      ),
                      simpleText(
                        R.strings.firstOpenerTextBold,
                        style: R.textStyle.boldInter().copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Image.asset(
                        R.images.secondOpenerImage,
                        scale: FetchPixels.getScale(),
                        height: 420,
                      ),
                      simpleText(
                        R.strings.secondOpenerText,
                        style: R.textStyle.mediumInter().copyWith(fontSize: 14),
                      ),
                      simpleText(
                        R.strings.secondOpenerTextBold,
                        style: R.textStyle.boldInter().copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            getVerSpace(10),

            // Page indicator: the active dot is larger and highlighted.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 15,
              children: [
                for (var page = 0; page < _pageCount; page++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: FetchPixels.getPixelHeight(
                      page == _currentPage ? 12 : 9,
                    ),
                    width: FetchPixels.getPixelWidth(
                      page == _currentPage ? 12 : 9,
                    ),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: page == _currentPage
                          ? R.colors.primaryColor
                          : R.colors.dimTextColor,
                    ),
                  ),
              ],
            ),

            getVerSpace(60),
            MyButton(
              buttonText: "Get Started",
              onTap: () {
                Constant.navigateToRoute(context, Routes.signIn);
              },
            ),
            getVerSpace(20),
          ],
        ),
      ),
    );
  }
}
