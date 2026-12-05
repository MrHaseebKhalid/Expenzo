import "dart:math" as math;

import "package:expenzo/base/constant.dart";
import "package:expenzo/utils/routes.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/svg.dart";

import "../../../base/resizer/fetch_pixels.dart";
import "../../../base/widget_utils.dart";
import "../../../resources/resources.dart";

class SemiCircle extends StatefulWidget {
  final bool isOpen;
  final VoidCallback? onItemSelected;

  const SemiCircle({super.key, required this.isOpen, this.onItemSelected});

  @override
  State<SemiCircle> createState() => SemiCircleState();
}

class SemiCircleState extends State<SemiCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController animationController;
  late Animation<double> scaleAnimation;
  late Animation<double> opacityAnimation;

  @override
  void didUpdateWidget(covariant SemiCircle oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isOpen != widget.isOpen) {
      if (widget.isOpen) {
        animationController.forward();
      } else {
        animationController.reverse();
      }
    }
  }

  @override
  void initState() {
    animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );

    scaleAnimation = Tween(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: animationController, curve: Curves.ease));

    opacityAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Interval(0.30, 0.95, curve: Curves.linear),
      ),
    );

    super.initState();
  }

  @override
  void dispose() {
    animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.isOpen,
      child: AnimatedBuilder(
        animation: animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: scaleAnimation.value,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(
                    FetchPixels.getPixelWidth(330),
                    FetchPixels.getPixelHeight(230),
                  ),
                  painter: MyPainter(),
                ),
                Positioned(
                  bottom: FetchPixels.getPixelHeight(165),
                  child: FadeTransition(
                    opacity: opacityAnimation,
                    child: Row(
                      spacing: FetchPixels.getPixelWidth(125),
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () {
                            widget.onItemSelected?.call();
                            Constant.navigateToRoute(context, Routes.setBudget);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SvgPicture.asset(R.icons.setBudgetIcon),
                              getVerSpace(5),
                              simpleText(
                                "Set Budget",
                                style: R.textStyle.regularInter().copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            widget.onItemSelected?.call();
                            Constant.navigateToRoute(
                              context,
                              Routes.addExpense,
                            );
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SvgPicture.asset(R.icons.addExpenseIcon),
                              getVerSpace(5),
                              simpleText(
                                "Add Expense",
                                style: R.textStyle.regularInter().copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class MyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = FetchPixels.getPixelWidth(95);
    final Paint shadowPaint = Paint()
      ..color = R.colors.blackColor.withValues(alpha: 0.14)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    final Paint paint = Paint()
      ..color = Colors.white
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final double maxWidth = size.width * FetchPixels.getPixelWidth(0.8);
    final double maxHeight = size.height;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final Rect arcRect = Rect.fromCenter(
      center: center,
      width: maxWidth,
      height: maxHeight,
    );

    canvas.drawArc(arcRect, math.pi, math.pi, false, shadowPaint);
    canvas.drawArc(arcRect, math.pi, math.pi, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
