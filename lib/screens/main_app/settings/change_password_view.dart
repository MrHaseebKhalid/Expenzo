import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/validator.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

/// Lets a signed-in user replace their password.
///
/// The current password is asked for again so a borrowed, unlocked phone
/// can't be used to take over the account (and because Firebase requires a
/// recent sign-in for this change).
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await auth.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Password changed"),
          backgroundColor: Colors.green,
        ),
      );
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? "Couldn't change the password"),
          backgroundColor: R.colors.redColor,
        ),
      );
    }
  }

  Widget _label(String text) => Padding(
    padding: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(10)),
    child: simpleText(
      text,
      style: R.textStyle.semiBoldInter().copyWith(fontSize: 15),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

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
            child: MyAppBar1(titleText: "Change Password", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(20),
                vertical: FetchPixels.getPixelHeight(30),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label("Current Password"),
                    MyTextField(
                      context: context,
                      controller: _currentController,
                      isPassword: true,
                      prefixSvgIconPath: R.icons.passwordIcon,
                      showText: "Enter your current password",
                      autofillHints: const [AutofillHints.password],
                      validator: (value) =>
                          (value ?? "").isEmpty ? "Password is required" : null,
                    ),
                    getVerSpace(20),
                    _label("New Password"),
                    MyTextField(
                      context: context,
                      controller: _newController,
                      isPassword: true,
                      prefixSvgIconPath: R.icons.passwordIcon,
                      showText: "At least 6 characters",
                      autofillHints: const [AutofillHints.newPassword],
                      validator: (value) {
                        final error = FieldValidator.validatePassword(
                          value ?? "",
                        );
                        if (error != null) return error;
                        return value == _currentController.text
                            ? "Choose a password you haven't used here"
                            : null;
                      },
                    ),
                    getVerSpace(20),
                    _label("Confirm New Password"),
                    MyTextField(
                      context: context,
                      controller: _confirmController,
                      isPassword: true,
                      moveNext: false,
                      prefixSvgIconPath: R.icons.passwordIcon,
                      showText: "Type the new password again",
                      validator: (value) =>
                          FieldValidator.validatePasswordMatch(
                            value ?? "",
                            _newController.text,
                          ),
                    ),
                    getVerSpace(40),
                    MyButton(
                      buttonText: isLoading ? "Saving..." : "Change Password",
                      onTap: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
