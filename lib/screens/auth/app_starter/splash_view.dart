import "dart:async";

import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/screens/auth/email_verification/email_verification_sent_view.dart";
import "package:expenzo/services/auth_service.dart";
import "package:expenzo/utils/routes.dart";
import "package:firebase_auth/firebase_auth.dart" show User;
import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../../resources/resources.dart";

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  bool _hasNavigated = false;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  void _navigateForUser(User? user) {
    if (!mounted || _hasNavigated) return;

    _hasNavigated = true;
    _authSubscription?.cancel();

    if (user != null) {
      if (user.emailVerified) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          Routes.appView,
          (route) => false,
        );
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => EmailVerificationSentView(email: user.email ?? ''),
          ),
          (route) => false,
        );
      }
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil(
        Routes.opener,
        (route) => false,
      );
    }
  }

  Future<void> _checkAuthAndNavigate() async {
    final authProvider = context.read<AuthProvider>();
    final authService = AuthService.instance;

    // Wait for Firebase Auth to restore the persisted session before routing.
    _authSubscription = authService.authStateChanges.listen(_navigateForUser);

    // Fallback: if no auth event arrives within 5 seconds, route from current state.
    Future.delayed(const Duration(seconds: 5), () {
      if (!mounted || _hasNavigated) return;
      _navigateForUser(authProvider.user);
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    FetchPixels(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: FetchPixels.getPixelWidth(270),
                  height: FetchPixels.getPixelHeight(200),
                ),
                Image.asset(
                  R.images.appLogo,
                  scale: FetchPixels.getScale(),
                  height: FetchPixels.getPixelHeight(200),
                ),
                Positioned(
                  bottom: 5,
                  right: 7,

                  child: simpleText(
                    R.strings.appLogoText,

                    style: R.textStyle.boldInter().copyWith(
                      color: R.colors.secondaryColor,
                      fontSize: 13,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ],
            ),
            getVerSpace(120),
          ],
        ),
      ),
    );
  }
}
