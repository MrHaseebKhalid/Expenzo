import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "../resources/resources.dart";
import "resizer/fetch_pixels.dart";

// To add Vertical Space:
Widget getVerSpace(double value) {
  return SizedBox(height: FetchPixels.getPixelHeight(value));
}

// To add horizontal Space:
Widget getHorSpace(double value) {
  return SizedBox(width: FetchPixels.getPixelWidth(value));
}

Widget simpleText(
  String text, {
  TextStyle? style,
  bool? softWrap,
  int? maxLines,
  TextOverflow? overflow,
  TextAlign? textAlign,
}) {
  return Text(
    text,
    textScaler: TextScaler.linear(FetchPixels.getTextScale()),
    style: style ?? R.textStyle.regularInter(),
    softWrap: softWrap,
    maxLines: maxLines,
    overflow: overflow,
    textAlign: textAlign,
  );
}

Widget getSimpleRichText(List<InlineSpan> children) {
  return RichText(
    textScaler: TextScaler.linear(FetchPixels.getTextScale()),

    text: TextSpan(style: R.textStyle.regularInter(), children: children),
  );
}

Widget getTextFieldText(String text) {
  return Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: EdgeInsets.only(left: FetchPixels.getPixelWidth(10)),
      child: Text(
        text,
        textScaler: TextScaler.linear(FetchPixels.getTextScale()),
        style: R.textStyle.mediumInter().copyWith(fontSize: 14),
      ),
    ),
  );
}

Widget circularIcon({
  required String iconPath,
  required GestureTapCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,

    child: Padding(
      padding: EdgeInsets.all(FetchPixels.getPixelWidth(5)),
      child: Container(
        padding: EdgeInsets.all(FetchPixels.getPixelHeight(8)),
        height: FetchPixels.getPixelHeight(40),
        width: FetchPixels.getPixelWidth(40),
        decoration: BoxDecoration(
          color: R.colors.lightGreyColor,
          shape: BoxShape.circle,
        ),
        child: SvgPicture.asset(iconPath),
      ),
    ),
  );
}
