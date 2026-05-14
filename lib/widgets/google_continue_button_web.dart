import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as google_web;

class GoogleContinueButton extends StatelessWidget {
  const GoogleContinueButton({super.key, this.onPressed, this.isBusy = false});

  final VoidCallback? onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rawWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth.clamp(0.0, 340.0).toDouble()
            : 340.0;
        final width = rawWidth > 8.0 ? rawWidth - 8.0 : rawWidth;

        return Center(
          child: SizedBox(
            width: width,
            child: google_web.renderButton(
              configuration: google_web.GSIButtonConfiguration(
                type: google_web.GSIButtonType.standard,
                theme: google_web.GSIButtonTheme.outline,
                size: google_web.GSIButtonSize.large,
                text: google_web.GSIButtonText.continueWith,
                shape: google_web.GSIButtonShape.pill,
                logoAlignment: google_web.GSIButtonLogoAlignment.left,
                minimumWidth: width,
                // Google Sign-In expects a full locale tag here. `en_US`
                // keeps the rendered button in English instead of falling
                // back to the browser's translated locale.
                locale: 'en_US',
              ),
            ),
          ),
        );
      },
    );
  }
}
