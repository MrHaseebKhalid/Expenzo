import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_svg/svg.dart";

/// One category line on the budget form: tinted icon, name, amount field.
///
/// Laid out as a single row whose name column flexes, so it fits narrow
/// phones and large font sizes without overflowing.
class SubCategoryBox extends StatelessWidget {
  final String iconPath;
  final String text;
  final Color color;
  final String hintText;
  final String currencySymbol;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;

  const SubCategoryBox({
    super.key,
    required this.iconPath,
    required this.text,
    required this.color,
    required this.hintText,
    required this.currencySymbol,
    this.controller,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final chip = FetchPixels.getPixelWidth(40);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: FetchPixels.getPixelHeight(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: chip,
            height: chip,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(chip * 0.3),
            ),
            child: SvgPicture.asset(iconPath, height: chip * 0.55),
          ),
          getHorSpace(12),
          Expanded(
            child: simpleText(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
            ),
          ),
          getHorSpace(8),
          SizedBox(
            width: FetchPixels.getPixelWidth(132),
            child: MyTextField(
              controller: controller,
              context: context,
              prefixText: currencySymbol,
              showText: hintText,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r"[0-9.,]")),
              ],
              validator: validator ?? (_) => null,
            ),
          ),
        ],
      ),
    );
  }
}
