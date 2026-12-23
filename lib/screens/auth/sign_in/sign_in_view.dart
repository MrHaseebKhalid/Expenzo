import "package:expenzo/base/constant.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/auth/email_verification/email_verification_sent_view.dart";
import "package:expenzo/screens/auth/widgets/auth_scaffold.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/utils/validator.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

/// Signs an existing account in with email and password.
class SignInView extends StatefulWidget {
  const SignInView({super.key});

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    try {
      await auth.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (auth.isEmailVerified) {
        AppRoutes.enterApp(context);
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => EmailVerificationSentView(email: email),
          ),
          (route) => false,
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? "Couldn't sign you in"),
          backgroundColor: R.colors.redColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: AuthScaffold(
          showLogo: true,
          title: "Welcome back",
          subtitle: "Sign in to pick up where you left off.",
          footer: AuthSwitchPrompt(
            question: "New to Expenzo?",
            action: "Create an account",
            onTap: () =>
                Navigator.of(context).pushReplacementNamed(Routes.signUp),
          ),
          children: [
            const AuthFieldLabel("Email"),
            MyTextField(
              context: context,
              controller: _emailController,
              showText: "you@example.com",
              prefixSvgIconPath: R.icons.mailIcon,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (value) =>
                  FieldValidator.validateEmail((value ?? "").trim()),
            ),
            getVerSpace(18),
            const AuthFieldLabel("Password"),
            MyTextField(
              context: context,
              controller: _passwordController,
              isPassword: true,
              moveNext: false,
              showText: "Your password",
              prefixSvgIconPath: R.icons.passwordIcon,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              validator: (value) =>
                  (value ?? "").isEmpty ? "Enter your password" : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Constant.navigateToRoute(
                  context,
                  Routes.forgetPasswordEmail,
                ),
                child: simpleText(
                  "Forgot password?",
                  style: R.textStyle.semiBoldInter().copyWith(
                    fontSize: 14,
                    color: R.colors.primaryColor,
                  ),
                ),
              ),
            ),
            getVerSpace(12),
            MyButton(
              buttonText: "Sign in",
              isLoading: isLoading,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
