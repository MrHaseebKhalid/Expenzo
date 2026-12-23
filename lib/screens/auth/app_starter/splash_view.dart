import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/screens/auth/email_verification/email_verification_sent_view.dart";
import "package:expenzo/utils/routes.dart";
import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../../resources/resources.dart";

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  late final AuthProvider _authProvider;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    // The auth backend restores the persisted session asynchronously; route
    // as soon as it reports, whether that happens before or after this frame.
    _authProvider = context.read<AuthProvider>();
    _authProvider.addListener(_routeWhenReady);
    WidgetsBinding.instance.addPostFrameCallback((_) => _routeWhenReady());
  }

  @override
  void dispose() {
    _authProvider.removeListener(_routeWhenReady);
    super.dispose();
  }

  void _routeWhenReady() {
    if (!mounted || _hasNavigated || !_authProvider.isInitialized) return;
    _hasNavigated = true;
    final navigator = Navigator.of(context);

    switch (_authProvider.accountState) {
      case AccountState.verified:
        navigator.pushNamedAndRemoveUntil(Routes.appView, (route) => false);
      case AccountState.unverified:
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) =>
                EmailVerificationSentView(email: _authProvider.userEmail),
          ),
          (route) => false,
        );
      case AccountState.guest:
        navigator.pushNamedAndRemoveUntil(Routes.opener, (route) => false);
    }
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
