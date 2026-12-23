import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/auth/widgets/auth_scaffold.dart";
import "package:expenzo/utils/validator.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

/// Sends a password reset link, then confirms where to look for it.
class ForgetPasswordEmailView extends StatefulWidget {
  const ForgetPasswordEmailView({super.key});

  @override
  State<ForgetPasswordEmailView> createState() =>
      _ForgetPasswordEmailViewState();
}

class _ForgetPasswordEmailViewState extends State<ForgetPasswordEmailView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  /// The address the link was sent to; switches the screen to its
  /// "check your inbox" state.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    try {
      await auth.sendPasswordResetEmail(email);
      if (mounted) setState(() => _sentTo = email);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? "Couldn't send the reset link"),
          backgroundColor: R.colors.redColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    final sentTo = _sentTo;

    if (sentTo != null) {
      return AuthScaffold(
        showBack: true,
        title: "Check your email",
        subtitle:
            "If an account uses $sentTo, a link to reset the password is on "
            "its way. It can take a minute, and sometimes lands in Spam.",
        children: [
          MyButton(
            buttonText: "Back to sign in",
            onTap: () => Navigator.of(context).pop(),
          ),
          getVerSpace(8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => setState(() => _sentTo = null),
            child: simpleText(
              "Use a different email",
              style: R.textStyle.semiBoldInter().copyWith(
                fontSize: 15,
                color: R.colors.primaryColor,
              ),
            ),
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: AuthScaffold(
        showBack: true,
        title: "Reset your password",
        subtitle:
            "Enter your account's email and we'll send you a link to "
            "choose a new password.",
        children: [
          const AuthFieldLabel("Email"),
          MyTextField(
            context: context,
            controller: _emailController,
            moveNext: false,
            showText: "you@example.com",
            prefixSvgIconPath: R.icons.mailIcon,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _submit(),
            validator: (value) =>
                FieldValidator.validateEmail((value ?? "").trim()),
          ),
          getVerSpace(28),
          MyButton(
            buttonText: "Send reset link",
            isLoading: isLoading,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}
