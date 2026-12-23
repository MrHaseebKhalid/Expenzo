import "dart:async";

import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:flutter/material.dart";

/// One intro slide: an illustration with a headline and a supporting line.
class _Slide {
  const _Slide(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;
}

/// First screen for signed-out users: intro slides, then sign up or sign in.
///
/// The illustration takes whatever height is left after the text and the
/// buttons, so the buttons stay on screen from small 640dp phones to tall
/// ones, and the page scrolls only if the font size is very large.
class OpenerView extends StatefulWidget {
  const OpenerView({super.key});

  @override
  State<OpenerView> createState() => _OpenerViewState();
}

class _OpenerViewState extends State<OpenerView> {
  static const _autoAdvanceInterval = Duration(seconds: 4);

  final _slides = [
    _Slide(
      R.images.firstOpenerImage,
      R.strings.firstOpenerTitle,
      R.strings.firstOpenerText,
    ),
    _Slide(
      R.images.secondOpenerImage,
      R.strings.secondOpenerTitle,
      R.strings.secondOpenerText,
    ),
  ];

  final PageController _pageController = PageController();
  Timer? _autoAdvance;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _startAutoAdvance();
  }

  // Rotates the slides; restarted after a manual swipe so the user gets a
  // full interval to read the slide they chose.
  void _startAutoAdvance() {
    _autoAdvance?.cancel();
    _autoAdvance = Timer.periodic(_autoAdvanceInterval, (_) {
      if (!_pageController.hasClients) return;
      _pageController.animateToPage(
        (_currentPage + 1) % _slides.length,
        duration: const Duration(milliseconds: 600),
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
    final horizontal = FetchPixels.getPixelWidth(24);

    return Scaffold(
      backgroundColor: R.colors.bgColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: SizedBox(
              // Below 560dp the illustration would be too small to read, so
              // the page scrolls instead of shrinking further.
              height: constraints.maxHeight < 560 ? 560 : constraints.maxHeight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  FetchPixels.getPixelHeight(12),
                  horizontal,
                  FetchPixels.getPixelHeight(20),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: NotificationListener<ScrollStartNotification>(
                        onNotification: (notification) {
                          if (notification.dragDetails != null) {
                            _startAutoAdvance();
                          }
                          return false;
                        },
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _slides.length,
                          onPageChanged: (page) =>
                              setState(() => _currentPage = page),
                          itemBuilder: (context, index) =>
                              _SlideView(slide: _slides[index]),
                        ),
                      ),
                    ),
                    getVerSpace(16),
                    _PageDots(count: _slides.length, current: _currentPage),
                    getVerSpace(24),
                    MyButton(
                      buttonText: "Get Started",
                      onTap: () =>
                          Constant.navigateToRoute(context, Routes.signUp),
                    ),
                    getVerSpace(8),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      onPressed: () =>
                          Constant.navigateToRoute(context, Routes.signIn),
                      child: getSimpleRichText([
                        TextSpan(
                          text: "Already have an account? ",
                          style: R.textStyle.regularInter().copyWith(
                            fontSize: 15,
                          ),
                        ),
                        TextSpan(
                          text: "Sign in",
                          style: R.textStyle.semiBoldInter().copyWith(
                            fontSize: 15,
                            color: R.colors.primaryColor,
                          ),
                        ),
                      ]),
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

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // The illustration shrinks to the space left by the text.
        Expanded(
          child: Image.asset(
            slide.image,
            fit: BoxFit.contain,
            semanticLabel: slide.title,
          ),
        ),
        getVerSpace(20),
        simpleText(
          slide.title,
          textAlign: TextAlign.center,
          style: R.textStyle.boldInter().copyWith(fontSize: 22),
        ),
        getVerSpace(8),
        simpleText(
          slide.subtitle,
          textAlign: TextAlign.center,
          style: R.textStyle.regularInter().copyWith(
            fontSize: 15,
            color: R.colors.dimTextColor,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Slide indicator: the current page is a wider pill.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var page = 0; page < count; page++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 8,
            width: page == current ? 24 : 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: page == current
                  ? R.colors.primaryColor
                  : R.colors.dimTextColor.withValues(alpha: 0.4),
            ),
          ),
      ],
    );
  }
}
