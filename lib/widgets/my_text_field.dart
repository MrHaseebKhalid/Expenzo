import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";

import "../base/resizer/fetch_pixels.dart";
import "../resources/resources.dart";

/// The app's standard rounded input.
///
/// When [isPassword] is true the text is obscured and an eye button (enabled
/// once something is typed) toggles visibility. That state lives inside the
/// field, so every password field is independent.
class MyTextField extends StatefulWidget {
  final bool isPassword;
  final bool moveNext;
  final String? prefixSvgIconPath;
  final Color? prefixSvgIconColor;
  final double? prefixSvgIconSize;
  final double? textFormFieldWidth;
  final ValueChanged<String>? onChanged;
  final String? showText;
  final bool readOnly;
  final FormFieldSetter<String>? onSaved;
  final TextEditingController? controller;
  final BuildContext context;
  final FormFieldValidator<String> validator;
  final Iterable<String>? autofillHints;
  final TextInputType keyboardType;

  const MyTextField({
    super.key,
    this.isPassword = false,
    this.moveNext = true,
    this.prefixSvgIconPath,
    this.prefixSvgIconColor,
    this.prefixSvgIconSize,
    this.textFormFieldWidth,
    this.onChanged,
    this.showText,
    this.readOnly = false,
    this.onSaved,
    this.controller,
    required this.context,
    required this.validator,
    this.autofillHints,
    this.keyboardType = TextInputType.text,
  });

  @override
  State<MyTextField> createState() => _MyTextFieldState();
}

class _MyTextFieldState extends State<MyTextField> {
  late bool _obscured = widget.isPassword;
  late bool _hasText = widget.controller?.text.isNotEmpty ?? false;

  void _handleChanged(String value) {
    if (_hasText != value.isNotEmpty) {
      setState(() => _hasText = value.isNotEmpty);
    }
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: FetchPixels.getPixelWidth(widget.textFormFieldWidth ?? 350.0),
      height: FetchPixels.getPixelHeight(60),

      child: TextFormField(
        onChanged: _handleChanged,
        controller: widget.controller,
        maxLines: 1,
        readOnly: widget.readOnly,
        obscureText: _obscured,
        keyboardType: widget.keyboardType,
        autofillHints: widget.autofillHints,

        textAlign: TextAlign.start,
        validator: widget.validator,
        onTapOutside: (event) {
          FocusScope.of(context).unfocus();
        },
        textInputAction: (widget.moveNext) ? TextInputAction.next : null,
        style: R.textStyle.regularInter().copyWith(fontSize: 14),
        decoration: InputDecoration(
          prefixIcon: (widget.prefixSvgIconPath != null)
              ? Padding(
                  padding: EdgeInsets.all(FetchPixels.getPixelHeight(12)),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: FetchPixels.getPixelHeight(10),
                    ),
                    child: SvgPicture.asset(
                      widget.prefixSvgIconPath!,
                      height: FetchPixels.getPixelHeight(
                        widget.prefixSvgIconSize ?? 16,
                      ),
                      colorFilter: (widget.prefixSvgIconColor != null)
                          ? ColorFilter.mode(
                              widget.prefixSvgIconColor!,
                              BlendMode.srcIn,
                            )
                          : null,
                    ),
                  ),
                )
              : null,
          suffixIcon: (widget.isPassword)
              ? Padding(
                  padding: EdgeInsets.only(
                    right: FetchPixels.getPixelWidth(10.0),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(3),
                    child: IconButton(
                      onPressed: (_hasText)
                          ? () => setState(() => _obscured = !_obscured)
                          : null,
                      icon: (_hasText)
                          ? ((_obscured)
                                ? SvgPicture.asset(
                                    R.icons.eyeOffIcon,
                                    width: FetchPixels.getPixelWidth(20),
                                    height: FetchPixels.getPixelHeight(20),
                                    colorFilter: ColorFilter.mode(
                                      R.colors.textColor,
                                      BlendMode.srcIn,
                                    ),
                                  )
                                : SvgPicture.asset(
                                    R.icons.eyeIcon,
                                    width: FetchPixels.getPixelWidth(15),
                                    height: FetchPixels.getPixelHeight(15),
                                    colorFilter: ColorFilter.mode(
                                      R.colors.textColor,
                                      BlendMode.srcIn,
                                    ),
                                  ))
                          : SvgPicture.asset(
                              R.icons.eyeOffIcon,
                              width: FetchPixels.getPixelWidth(20),
                              height: FetchPixels.getPixelHeight(20),
                            ),
                    ),
                  ),
                )
              : null,
          enabledBorder: R.decoration.enabledBorder,
          focusedBorder: R.decoration.focusedBorder,
          errorBorder: R.decoration.errorBorder,
          focusedErrorBorder: R.decoration.errorBorder,

          filled: true,
          fillColor: R.colors.lightGreyColor,

          hintText: widget.showText,
          hintStyle: R.textStyle.regularInter().copyWith(
            color: R.colors.hintTextColor,
            fontSize: 14,
          ),
        ),
        onSaved: widget.onSaved,
      ),
    );
  }
}
