import "dart:async";

import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/screens/auth/widgets/auth_scaffold.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/my_button.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:provider/provider.dart";

/// Shown after sign-up (or sign-in to an unverified account) until the
/// address is confirmed.
///
/// The screen checks by itself every few seconds and whenever the app comes
/// back to the foreground (for example after tapping the link in the mail
/// app), so the person never has to guess when to press a button.
class EmailVerificationSentView extends StatefulWidget {
  final String email;

  const EmailVerificationSentView({super.key, required this.email});

  @override
  State<EmailVerificationSentView> createState() =>
      _EmailVerificationSentViewState();
}

class _EmailVerificationSentViewState extends State<EmailVerificationSentView>
    with WidgetsBindingObserver {
  static const _pollEvery = Duration(seconds: 4);
  static const _resendCooldown = 60;

  Timer? _pollTimer;
  Timer? _cooldownTimer;
  int _cooldownLeft = 0;
  bool _checking = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The sign-up flow has just sent one email, so start with a cooldown.
    _startCooldown();
    _pollTimer = Timer.periodic(_pollEvery, (_) => _check(silent: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(silent: true);
  }

  /// Asks the backend whether the address is verified; enters the app if so.
  Future<void> _check({required bool silent}) async {
    if (_checking || _leaving) return;
    final auth = context.read<AuthProvider>();
    if (!silent) setState(() => _checking = true);
    final verified = await auth.refreshEmailVerified();
    if (!mounted) return;
    if (!silent) setState(() => _checking = false);
    if (verified) {
      _leaving = true;
      _pollTimer?.cancel();
      AppRoutes.enterApp(context);
    } else if (!silent) {
      _snack(
        "Not verified yet. Open the link in the email, then come back here.",
      );
    }
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownLeft = _resendCooldown);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _cooldownLeft--);
      if (_cooldownLeft <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    if (_cooldownLeft > 0) return;
    final auth = context.read<AuthProvider>();
    try {
      await auth.sendEmailVerification();
      if (!mounted) return;
      _startCooldown();
      _snack("We sent a new link to ${widget.email}.");
    } catch (_) {
      if (mounted) _snack(auth.errorMessage ?? "Couldn't send the email");
    }
  }

  /// Signs out so a mistyped address can be replaced with a new account.
  Future<void> _useDifferentEmail() async {
    _leaving = true;
    _pollTimer?.cancel();
    await context.read<AuthProvider>().signOut();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(Routes.signUp, (route) => false);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = R.textStyle.semiBoldInter().copyWith(
      fontSize: 15,
      color: R.colors.primaryColor,
    );

    return AuthScaffold(
      title: "Verify your email",
      subtitle:
          "We sent a link to ${widget.email}. Open it on this phone and "
          "you'll be signed in here automatically.",
      footer: TextButton(
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _useDifferentEmail,
        child: simpleText("Use a different email", style: linkStyle),
      ),
      children: [
        Center(
          child: Container(
            width: FetchPixels.getPixelWidth(96),
            height: FetchPixels.getPixelWidth(96),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: R.colors.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              R.icons.mailIcon,
              width: FetchPixels.getPixelWidth(40),
              height: FetchPixels.getPixelWidth(40),
              colorFilter: ColorFilter.mode(
                R.colors.primaryColor,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
        getVerSpace(20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: R.colors.primaryColor,
              ),
            ),
            getHorSpace(10),
            Flexible(
              child: simpleText(
                "Waiting for you to verify",
                style: R.textStyle.mediumInter().copyWith(
                  fontSize: 14,
                  color: R.colors.dimTextColor,
                ),
              ),
            ),
          ],
        ),
        getVerSpace(12),
        simpleText(
          "Can't find it? Check your Spam or Promotions folder.",
          textAlign: TextAlign.center,
          style: R.textStyle.regularInter().copyWith(
            fontSize: 14,
            color: R.colors.dimTextColor,
          ),
        ),
        getVerSpace(28),
        MyButton(
          buttonText: "I've verified",
          isLoading: _checking,
          onTap: () => _check(silent: false),
        ),
        getVerSpace(12),
        MyButton(
          buttonText: _cooldownLeft > 0
              ? "Resend email in ${_cooldownLeft}s"
              : "Resend email",
          outlined: true,
          onTap: _cooldownLeft > 0 ? null : _resend,
        ),
      ],
    );
  }
}
