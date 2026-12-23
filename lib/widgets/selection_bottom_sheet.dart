import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/resources/resources.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";

/// Represents a selectable item displayed inside [showSelectionBottomSheet].
class SelectionOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final String? svgIconPath;
  final IconData? icon;
  final Color? color;

  const SelectionOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.svgIconPath,
    this.icon,
    this.color,
  });
}

/// Returns the standard Expenzo expense/reminder categories for picker sheets.
List<SelectionOption<String>> buildCategorySelectionOptions() {
  return [
    SelectionOption(
      value: "Food",
      label: "Food",
      svgIconPath: R.icons.foodIcon,
      color: R.colors.foodColor,
    ),
    SelectionOption(
      value: "Transport",
      label: "Transport",
      svgIconPath: R.icons.transportIcon,
      color: R.colors.transportColor,
    ),
    SelectionOption(
      value: "Bills",
      label: "Bills",
      svgIconPath: R.icons.billsIcon,
      color: R.colors.billsColor,
    ),
    SelectionOption(
      value: "Shopping",
      label: "Shopping",
      svgIconPath: R.icons.shoppingIcon,
      color: R.colors.shoppingColor,
    ),
    SelectionOption(
      value: "Health",
      label: "Health",
      svgIconPath: R.icons.healthIcon,
      color: R.colors.healthColor,
    ),
    SelectionOption(
      value: "Entertainment",
      label: "Entertainment",
      svgIconPath: R.icons.entertainmentIcon,
      color: R.colors.entertainmentColor,
    ),
    SelectionOption(
      value: "Others",
      label: "Others",
      svgIconPath: R.icons.othersIcon,
      color: R.colors.othersColor,
    ),
  ];
}

/// Shows a modal bottom sheet allowing the user to pick one [SelectionOption].
Future<T?> showSelectionBottomSheet<T>({
  required BuildContext context,
  required String title,
  required List<SelectionOption<T>> options,
  T? selectedValue,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: R.colors.whiteColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(FetchPixels.getPixelWidth(24)),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: FetchPixels.getPixelWidth(20),
            vertical: FetchPixels.getPixelHeight(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: FetchPixels.getPixelWidth(40),
                  height: FetchPixels.getPixelHeight(4),
                  decoration: BoxDecoration(
                    color: R.colors.lightGreyColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              getVerSpace(16),
              simpleText(
                title,
                style: R.textStyle.boldInter().copyWith(
                  fontSize: 17,
                  color: R.colors.textColor,
                ),
              ),
              getVerSpace(12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, __) => getVerSpace(6),
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final isSelected = option.value == selectedValue;
                    final accent = option.color ?? R.colors.primaryColor;

                    return InkWell(
                      borderRadius: BorderRadius.circular(
                        FetchPixels.getPixelWidth(14),
                      ),
                      onTap: () => Navigator.of(sheetContext).pop(option.value),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: FetchPixels.getPixelWidth(14),
                          vertical: FetchPixels.getPixelHeight(12),
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accent.withValues(alpha: 0.1)
                              : R.colors.bgColor,
                          borderRadius: BorderRadius.circular(
                            FetchPixels.getPixelWidth(14),
                          ),
                          border: Border.all(
                            color: isSelected ? accent : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (option.svgIconPath != null ||
                                option.icon != null) ...[
                              Container(
                                width: FetchPixels.getPixelWidth(36),
                                height: FetchPixels.getPixelHeight(36),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(
                                    FetchPixels.getPixelWidth(10),
                                  ),
                                ),
                                child: Center(
                                  child: option.svgIconPath != null
                                      ? SvgPicture.asset(
                                          option.svgIconPath!,
                                          width: FetchPixels.getPixelWidth(18),
                                          height: FetchPixels.getPixelHeight(
                                            18,
                                          ),
                                          colorFilter: ColorFilter.mode(
                                            accent,
                                            BlendMode.srcIn,
                                          ),
                                        )
                                      : Icon(
                                          option.icon,
                                          size: FetchPixels.getPixelHeight(18),
                                          color: accent,
                                        ),
                                ),
                              ),
                              getHorSpace(12),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  simpleText(
                                    option.label,
                                    style: R.textStyle.semiBoldInter().copyWith(
                                      fontSize: 14,
                                      color: R.colors.textColor,
                                    ),
                                  ),
                                  if (option.subtitle != null) ...[
                                    getVerSpace(2),
                                    simpleText(
                                      option.subtitle!,
                                      style: R.textStyle
                                          .regularInter()
                                          .copyWith(
                                            fontSize: 12,
                                            color: R.colors.dimTextColor,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: accent,
                                size: FetchPixels.getPixelHeight(20),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
