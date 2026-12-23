import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_svg/flutter_svg.dart";

import "../base/resizer/fetch_pixels.dart";
import "../resources/resources.dart";

/// The app's standard rounded input.
///
/// The field grows to fit its validation message (up to three lines)
/// instead of squeezing into a fixed height, so errors are always readable.
/// When [isPassword] is true the text is obscured and an eye button toggles
/// visibility; that state lives inside the field, so every password field is
/// independent.
class MyTextField extends StatefulWidget {
  final bool isPassword;

  /// Shortcut for [textInputAction]: Next when true, Done when false.
  final bool moveNext;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final String? prefixSvgIconPath;

  /// Plain text before the input, such as a currency symbol. Ignored when
  /// [prefixSvgIconPath] is set.
  final String? prefixText;
  final Color? prefixSvgIconColor;
  final double? prefixSvgIconSize;

  /// Design width in mockup pixels; the field fills its parent when null.
  final double? textFormFieldWidth;
  final ValueChanged<String>? onChanged;
  final String? showText;
  final String? helperText;
  final bool readOnly;
  final FormFieldSetter<String>? onSaved;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final BuildContext context;
  final FormFieldValidator<String> validator;
  final Iterable<String>? autofillHints;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;

  const MyTextField({
    super.key,
    this.isPassword = false,
    this.moveNext = true,
    this.textInputAction,
    this.onFieldSubmitted,
    this.prefixSvgIconPath,
    this.prefixText,
    this.prefixSvgIconColor,
    this.prefixSvgIconSize,
    this.textFormFieldWidth,
    this.onChanged,
    this.showText,
    this.helperText,
    this.readOnly = false,
    this.onSaved,
    this.controller,
    this.focusNode,
    required this.context,
    required this.validator,
    this.autofillHints,
    this.keyboardType = TextInputType.text,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
  });

  @override
  State<MyTextField> createState() => _MyTextFieldState();
}

class _MyTextFieldState extends State<MyTextField> {
  late bool _obscured = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final iconSize = FetchPixels.getPixelHeight(widget.prefixSvgIconSize ?? 18);
    final field = TextFormField(
      onChanged: widget.onChanged,
      controller: widget.controller,
      focusNode: widget.focusNode,
      maxLines: 1,
      readOnly: widget.readOnly,
      obscureText: _obscured,
      enableSuggestions: !widget.isPassword,
      autocorrect: !widget.isPassword,
      keyboardType: widget.isPassword
          ? TextInputType.visiblePassword
          : widget.keyboardType,
      textCapitalization: widget.textCapitalization,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onFieldSubmitted,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      textInputAction:
          widget.textInputAction ??
          (widget.moveNext ? TextInputAction.next : TextInputAction.done),
      style: R.textStyle.regularInter().copyWith(fontSize: 15),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(18),
          vertical: FetchPixels.getPixelHeight(18),
        ),
        prefixIcon: widget.prefixSvgIconPath == null
            ? null
            : Padding(
                padding: EdgeInsets.only(
                  left: FetchPixels.getPixelWidth(18),
                  right: FetchPixels.getPixelWidth(10),
                ),
                child: SvgPicture.asset(
                  widget.prefixSvgIconPath!,
                  height: iconSize,
                  width: iconSize,
                  colorFilter: ColorFilter.mode(
                    widget.prefixSvgIconColor ?? R.colors.iconColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 48),
        prefixText: widget.prefixSvgIconPath == null ? widget.prefixText : null,
        prefixStyle: R.textStyle.mediumInter().copyWith(
          color: R.colors.dimTextColor,
          fontSize: 15,
        ),
        suffixIcon: widget.isPassword
            ? Padding(
                padding: EdgeInsets.only(right: FetchPixels.getPixelWidth(6)),
                child: IconButton(
                  tooltip: _obscured ? "Show password" : "Hide password",
                  onPressed: () => setState(() => _obscured = !_obscured),
                  icon: SvgPicture.asset(
                    _obscured ? R.icons.eyeOffIcon : R.icons.eyeIcon,
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      R.colors.textColor,
                      BlendMode.srcIn,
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
          fontSize: 15,
        ),
        helperText: widget.helperText,
        helperMaxLines: 2,
        helperStyle: R.textStyle.regularInter().copyWith(
          color: R.colors.dimTextColor,
          fontSize: 12,
        ),
        errorMaxLines: 3,
        errorStyle: R.textStyle.mediumInter().copyWith(
          color: R.colors.redColor,
          fontSize: 12,
        ),
      ),
      onSaved: widget.onSaved,
    );

    final width = widget.textFormFieldWidth;
    return width == null
        ? field
        : SizedBox(width: FetchPixels.getPixelWidth(width), child: field);
  }
}
