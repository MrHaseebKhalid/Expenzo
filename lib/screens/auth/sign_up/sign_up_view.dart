import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/auth/email_verification/email_verification_sent_view.dart";
import "package:expenzo/screens/auth/widgets/auth_scaffold.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/utils/validator.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:expenzo/widgets/my_text_field.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

/// Creates an account: name, email and a password typed twice.
class SignUpView extends StatefulWidget {
  const SignUpView({super.key});

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    try {
      await auth.registerWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
        displayName: _nameController.text.trim(),
      );
      if (!mounted) return;
      // Backends without email verification sign the account straight in.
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
      final alreadyRegistered = auth.errorCode == 'email-already-in-use';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? "Couldn't create your account"),
          backgroundColor: R.colors.redColor,
          action: alreadyRegistered
              ? SnackBarAction(
                  label: "Sign in",
                  textColor: Colors.white,
                  onPressed: () =>
                      Navigator.of(context).pushReplacementNamed(Routes.signIn),
                )
              : null,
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
          title: "Create your account",
          subtitle: "Track every expense and stay on budget.",
          footer: AuthSwitchPrompt(
            question: "Already have an account?",
            action: "Sign in",
            onTap: () =>
                Navigator.of(context).pushReplacementNamed(Routes.signIn),
          ),
          children: [
            const AuthFieldLabel("Name"),
            MyTextField(
              context: context,
              controller: _nameController,
              showText: "Your name",
              prefixSvgIconPath: R.icons.profileIcon,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              validator: (value) =>
                  (value ?? "").trim().isEmpty ? "Enter your name" : null,
            ),
            getVerSpace(18),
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
              showText: "Create a password",
              helperText: FieldValidator.newPasswordHint,
              prefixSvgIconPath: R.icons.passwordIcon,
              autofillHints: const [AutofillHints.newPassword],
              validator: FieldValidator.validateNewPassword,
            ),
            getVerSpace(18),
            const AuthFieldLabel("Confirm password"),
            MyTextField(
              context: context,
              controller: _confirmController,
              isPassword: true,
              moveNext: false,
              showText: "Type the password again",
              prefixSvgIconPath: R.icons.passwordIcon,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) => FieldValidator.validatePasswordMatch(
                value ?? "",
                _passwordController.text,
              ),
            ),
            getVerSpace(28),
            MyButton(
              buttonText: "Create account",
              isLoading: isLoading,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
