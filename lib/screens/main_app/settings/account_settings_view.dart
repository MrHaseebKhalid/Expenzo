import "package:expenzo/base/constant.dart";
import "package:expenzo/base/resizer/fetch_pixels.dart";
import "package:expenzo/base/widget_utils.dart";
import "package:expenzo/provider/auth_provider.dart";
import "package:expenzo/resources/resources.dart";
import "package:expenzo/utils/routes.dart";
import "package:expenzo/widgets/confirm_dialog.dart";
import "package:expenzo/widgets/my_app_bar1.dart";
import "package:expenzo/widgets/my_container.dart";
import "package:flutter/material.dart";
import "package:flutter_svg/flutter_svg.dart";
import "package:provider/provider.dart";

/// Profile, password and account-deletion entry points.
class AccountSettingsView extends StatelessWidget {
  const AccountSettingsView({super.key});

  /// Two-step deletion: an explicit warning, then the password, so the
  /// account can't be erased by a stray tap.
  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: "Delete account?",
      message:
          "Your account and every expense, budget and reminder in it will be "
          "permanently deleted from this phone and from the cloud backup. "
          "This can't be undone.",
      confirmLabel: "Continue",
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _PasswordPromptDialog(),
    );
    if (password == null || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await auth.deleteAccount(password: password);
      navigator.pushNamedAndRemoveUntil(Routes.opener, (route) => false);
      messenger.showSnackBar(
        const SnackBar(content: Text("Your account was deleted")),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? "Couldn't delete the account"),
          backgroundColor: R.colors.redColor,
        ),
      );
    }
  }

  Widget _buildSettingTile({
    required String svgIconPath,
    required String title,
    String? value,
    bool showChevron = false,
    Color? iconColor,
    Color? titleColor,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: MyContainer(
        borderRadius: 10,
        padding: EdgeInsets.symmetric(
          horizontal: FetchPixels.getPixelWidth(20),
          vertical: FetchPixels.getPixelHeight(15),
        ),
        margin: EdgeInsets.only(bottom: FetchPixels.getPixelHeight(12)),
        child: Row(
          children: [
            SvgPicture.asset(
              svgIconPath,
              width: FetchPixels.getPixelWidth(18),
              height: FetchPixels.getPixelHeight(18),
              colorFilter: ColorFilter.mode(
                iconColor ?? R.colors.primaryColor,
                BlendMode.srcIn,
              ),
            ),
            getHorSpace(15),
            Expanded(
              child: simpleText(
                title,
                style: R.textStyle.semiBoldInter().copyWith(
                  fontSize: 15,
                  color: titleColor ?? R.colors.textColor,
                ),
              ),
            ),
            if (value != null) ...[
              simpleText(
                value,
                style: R.textStyle.mediumInter().copyWith(
                  fontSize: 14,
                  color: valueColor ?? R.colors.dimTextColor,
                ),
              ),
              getHorSpace(8),
            ],

            if (showChevron)
              SvgPicture.asset(
                R.icons.forwardArrowIcon,
                width: FetchPixels.getPixelWidth(14),
                height: FetchPixels.getPixelHeight(14),
                colorFilter: ColorFilter.mode(
                  R.colors.primaryColor,
                  BlendMode.srcIn,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            child: MyAppBar1(titleText: "Account settings", titleFontSize: 19),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: FetchPixels.getPixelWidth(30),
                vertical: FetchPixels.getPixelHeight(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSettingTile(
                    svgIconPath: R.icons.profileIcon1,
                    title: "Edit Profile",
                    showChevron: true,
                    onTap: () {
                      Constant.navigateToRoute(context, Routes.editProfile);
                    },
                  ),
                  _buildSettingTile(
                    svgIconPath: R.icons.passwordIcon,
                    title: "Change Password",
                    showChevron: true,
                    onTap: () {
                      Constant.navigateToRoute(context, Routes.changePassword);
                    },
                  ),
                  getVerSpace(15),
                  _buildSettingTile(
                    svgIconPath: R.icons.deleteIcon,
                    title: "Delete Account",
                    iconColor: R.colors.redColor,
                    titleColor: R.colors.redColor,
                    onTap: () => _deleteAccount(context),
                  ),
                  getVerSpace(30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for the current password and returns it, or `null` on cancel.
class _PasswordPromptDialog extends StatefulWidget {
  const _PasswordPromptDialog();

  @override
  State<_PasswordPromptDialog> createState() => _PasswordPromptDialogState();
}

class _PasswordPromptDialogState extends State<_PasswordPromptDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isEmpty) return;
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: R.colors.whiteColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FetchPixels.getPixelWidth(16)),
      ),
      title: simpleText(
        "Confirm your password",
        style: R.textStyle.boldInter().copyWith(
          fontSize: 17,
          color: R.colors.textColor,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: _obscure,
        autofillHints: const [AutofillHints.password],
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: "Password",
          suffixIcon: IconButton(
            tooltip: _obscure ? "Show password" : "Hide password",
            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: simpleText(
            "Cancel",
            style: R.textStyle.mediumInter().copyWith(
              fontSize: 14,
              color: R.colors.dimTextColor,
            ),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: simpleText(
            "Delete Account",
            style: R.textStyle.semiBoldInter().copyWith(
              fontSize: 14,
              color: R.colors.redColor,
            ),
          ),
        ),
      ],
    );
  }
}
