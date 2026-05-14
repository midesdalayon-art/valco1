import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/services.dart';

import '../state/auth_controller.dart';
import '../services/api_service.dart';
import '../services/facebook_auth_initializer.dart';
import '../widgets/google_continue_button.dart';
import 'account_screen.dart';
import 'admin/admin_shell_screen.dart';
import 'barista/barista_shell_screen.dart';
import 'cashier_shell_screen.dart';
import 'delivery/delivery_shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authController});

  static const routeName = '/login';

  final AuthController authController;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class LoginScreenArgs {
  const LoginScreenArgs({this.redirectRouteName, this.redirectArguments});

  final String? redirectRouteName;
  final Object? redirectArguments;
}

class _LoginScreenState extends State<LoginScreen> {
  static const _googleClientId =
      '378079385099-il67pe9plqbpmrj1pboj5pv01312i1o0.apps.googleusercontent.com';
  static Future<void>? _googleInitialization;
  static Future<void>? _facebookInitialization;

  final _signInKey = GlobalKey<FormState>();
  final _signUpKey = GlobalKey<FormState>();

  final _signInEmailController = TextEditingController();
  final _signInPasswordController = TextEditingController();
  final _signUpNameController = TextEditingController();
  final _signUpPhoneController = TextEditingController();
  final _signUpEmailController = TextEditingController();
  final _signUpPasswordController = TextEditingController();
  final _signUpConfirmPasswordController = TextEditingController();

  bool _showSignUp = false;
  bool _agreed = false;
  bool _signInPasswordVisible = false;
  bool _googleReady = false;
  bool _googleLoginInProgress = false;
  bool _facebookLoginInProgress = false;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleAuthSubscription;

  bool get _supportsFacebookLogin =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  bool get _supportsGoogleLogin =>
      !kIsWeb && GoogleSignIn.instance.supportsAuthenticate();

  @override
  void initState() {
    super.initState();
    _initializeGoogleSignIn();
  }

  @override
  void dispose() {
    _googleAuthSubscription?.cancel();
    _signInEmailController.dispose();
    _signInPasswordController.dispose();
    _signUpNameController.dispose();
    _signUpPhoneController.dispose();
    _signUpEmailController.dispose();
    _signUpPasswordController.dispose();
    _signUpConfirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _initializeGoogleSignIn() async {
    _googleInitialization ??= GoogleSignIn.instance.initialize(
      clientId: _googleClientId,
    );

    try {
      await _googleInitialization;
    } catch (error) {
      if (!mounted) {
        return;
      }

      widget.authController.setError(
        error.toString().replaceFirst('Exception: ', ''),
      );
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _googleReady = true;
    });

    _googleAuthSubscription = GoogleSignIn.instance.authenticationEvents.listen(
      _handleGoogleAuthenticationEvent,
      onError: (Object error) {
        widget.authController.setError(
          error.toString().replaceFirst('Exception: ', ''),
        );
      },
    );
  }

  Future<void> _handleGoogleAuthenticationEvent(
    GoogleSignInAuthenticationEvent event,
  ) async {
    if (event is! GoogleSignInAuthenticationEventSignIn) {
      return;
    }

    final idToken = event.user.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      widget.authController.setError(
        'Google did not return a valid sign-in token.',
      );
      return;
    }

    await widget.authController.loginWithGoogle(idToken: idToken);

    if (!mounted) {
      return;
    }

    _redirectAfterAuthentication();
  }

  Future<void> _handleGoogleSignIn() async {
    if (_googleLoginInProgress || !_supportsGoogleLogin) {
      return;
    }

    setState(() {
      _googleLoginInProgress = true;
    });

    try {
      // GoogleSignIn.instance.authenticate() must be triggered from a user
      // gesture on supported mobile platforms. The authenticationEvents stream
      // still handles the actual backend login once Google returns the token.
      await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (!mounted ||
          error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted ||
          error.code == GoogleSignInExceptionCode.uiUnavailable) {
        return;
      }

      widget.authController.setError(
        error.description?.trim().isNotEmpty == true
            ? error.description!.trim()
            : error.toString().replaceFirst('Exception: ', ''),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      widget.authController.setError(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _googleLoginInProgress = false;
        });
      }
    }
  }

  Future<void> _handleFacebookSignIn() async {
    if (!_supportsFacebookLogin) {
      return;
    }

    if (_facebookLoginInProgress) {
      return;
    }

    setState(() {
      _facebookLoginInProgress = true;
    });

    try {
      final facebookReady = await _ensureFacebookSdkInitialized();
      if (!facebookReady) {
        return;
      }

      final result = await FacebookAuth.instance.login(
        permissions: const ['email', 'public_profile'],
      );

      if (!mounted) {
        return;
      }

      switch (result.status) {
        case LoginStatus.success:
          final accessToken = result.accessToken?.tokenString;

          if (accessToken == null || accessToken.isEmpty) {
            widget.authController.setError(
              'Facebook did not return a valid access token.',
            );
            return;
          }

          await widget.authController.loginWithFacebook(
            accessToken: accessToken,
          );

          if (!mounted) {
            return;
          }

          _redirectAfterAuthentication();
          return;
        case LoginStatus.cancelled:
          return;
        case LoginStatus.operationInProgress:
          return;
        case LoginStatus.failed:
          final message = result.message?.trim();
          widget.authController.setError(
            message != null && message.isNotEmpty
                ? message
                : 'Facebook sign-in failed. Please try again.',
          );
          return;
      }
    } on MissingPluginException catch (_) {
      if (!mounted) {
        return;
      }

      widget.authController.setError(
        'Facebook login is not configured for this platform. '
        'Android and iOS need the Facebook app ID and client token in the native project.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      widget.authController.setError(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _facebookLoginInProgress = false;
        });
      }
    }
  }

  Future<bool> _ensureFacebookSdkInitialized() async {
    final isMobilePlatform =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    if (isMobilePlatform || FacebookAuth.i.isWebSdkInitialized) {
      return true;
    }

    if (!_supportsFacebookLogin) {
      return true;
    }

    _facebookInitialization ??= initializeFacebookAuthSdk();

    try {
      await _facebookInitialization;
      final initialized = FacebookAuth.i.isWebSdkInitialized;
      if (!initialized && mounted) {
        widget.authController.setError(
          'Facebook SDK is not available on this platform yet. '
          'Check the web/macOS configuration and try again.',
        );
      }
      return initialized;
    } catch (error) {
      _facebookInitialization = null;

      if (!mounted) {
        return false;
      }

      widget.authController.setError(
        'Facebook SDK initialization failed: '
        '${error.toString().replaceFirst('Exception: ', '')}',
      );
      return false;
    }
  }

  void _redirectAfterAuthentication() {
    if (!widget.authController.isAuthenticated) {
      return;
    }

    final args = ModalRoute.of(context)?.settings.arguments;
    final loginArgs = args is LoginScreenArgs ? args : null;
    final routeName = loginArgs?.redirectRouteName;

    if (kIsWeb && routeName != null && routeName.isNotEmpty) {
      Navigator.of(context).pushReplacementNamed(
        routeName,
        arguments: loginArgs?.redirectArguments,
      );
      return;
    }

    // Mobile builds should go straight to the signed-in role's shell so
    // delivery riders land in their delivery dashboard instead of the
    // customer account page first.
    Navigator.of(context).pushReplacementNamed(
      widget.authController.isAdmin
          ? AdminShellScreen.routeName
          : widget.authController.isCashier
          ? CashierShellScreen.routeName
          : widget.authController.isBarista
          ? BaristaShellScreen.routeName
          : widget.authController.isDeliveryRider
          ? DeliveryShellScreen.routeName
          : AccountScreen.routeName,
    );
  }

  Future<void> _submitSignIn() async {
    if (!_signInKey.currentState!.validate()) {
      return;
    }

    await widget.authController.login(
      email: _signInEmailController.text.trim(),
      password: _signInPasswordController.text,
    );

    if (!mounted) {
      return;
    }

    _redirectAfterAuthentication();
  }

  Future<void> _submitSignUp() async {
    if (!_signUpKey.currentState!.validate()) {
      return;
    }

    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please agree to the Terms & Conditions and Privacy Policy.',
          ),
        ),
      );
      return;
    }

    final otpRequested = await widget.authController.requestRegistrationOtp(
      name: _signUpNameController.text.trim(),
      email: _signUpEmailController.text.trim(),
      phone: _signUpPhoneController.text.trim().isEmpty
          ? null
          : _signUpPhoneController.text.trim(),
      password: _signUpPasswordController.text,
      passwordConfirmation: _signUpConfirmPasswordController.text,
    );

    if (!mounted) {
      return;
    }

    if (!otpRequested) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('We sent a 6-digit verification code to your email.'),
      ),
    );

    final otp = await _showSignUpOtpDialog();

    if (!mounted || otp == null) {
      return;
    }

    await widget.authController.register(
      name: _signUpNameController.text.trim(),
      email: _signUpEmailController.text.trim(),
      phone: _signUpPhoneController.text.trim().isEmpty
          ? null
          : _signUpPhoneController.text.trim(),
      password: _signUpPasswordController.text,
      passwordConfirmation: _signUpConfirmPasswordController.text,
      otp: otp,
    );

    if (!mounted) {
      return;
    }

    if (widget.authController.isAuthenticated) {
      _redirectAfterAuthentication();
    }
  }

  Future<String?> _showSignUpOtpDialog() {
    final otpController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A100C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Enter Verification Code',
            style: TextStyle(
              color: Color(0xFFF7EEDF),
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Check your Gmail inbox and enter the 6-digit code we sent to finish creating your account.',
                    style: TextStyle(
                      color: Color(0xD9F5EDE0),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: otpController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(
                      color: Color(0xFFF8EFE4),
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 3,
                    ),
                    decoration: InputDecoration(
                      hintText: '123456',
                      hintStyle: const TextStyle(
                        color: Color(0x57FFF0DB),
                        letterSpacing: 3,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF281914),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Colors.transparent),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0x29FFF2DF)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: Color(0xBFD7A04E),
                          width: 1.2,
                        ),
                      ),
                    ),
                    onFieldSubmitted: (_) {
                      if (formKey.currentState!.validate()) {
                        Navigator.of(
                          dialogContext,
                        ).pop(otpController.text.trim());
                      }
                    },
                    validator: (value) {
                      final otp = value?.trim() ?? '';
                      if (otp.isEmpty) {
                        return 'OTP is required.';
                      }
                      if (otp.length != 6) {
                        return 'OTP must be 6 digits.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop(otpController.text.trim());
                }
              },
              child: const Text('Verify'),
            ),
          ],
        );
      },
    ).whenComplete(otpController.dispose);
  }

  void _toggleMode() {
    setState(() {
      _showSignUp = !_showSignUp;
    });
  }

  Future<void> _showForgotPasswordDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return _ForgotPasswordDialog(
          apiService: widget.authController.apiService,
          initialEmail: _signInEmailController.text.trim(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 980;
    final isMobile = size.width < 640;
    final compactDesktop = isDesktop && size.height < 860;
    final shellWidth = isDesktop ? 1410.0 : 640.0;
    final googleButton = _googleReady
        ? (kIsWeb
              ? const GoogleContinueButton()
              : _supportsGoogleLogin
              ? GoogleContinueButton(
                  onPressed:
                      widget.authController.isBusy || _googleLoginInProgress
                      ? null
                      : () {
                          unawaited(_handleGoogleSignIn());
                        },
                  isBusy:
                      widget.authController.isBusy || _googleLoginInProgress,
                )
              : const _GoogleButtonPlaceholder())
        : const _GoogleButtonPlaceholder();

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFF080403)),
        child: Stack(
          children: [
            const Positioned.fill(child: _AuthBackdrop()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, viewportConstraints) {
                  final horizontalPadding = isMobile ? 14.0 : 24.0;
                  final topPadding = isDesktop
                      ? 72.0
                      : (isMobile ? 84.0 : 92.0);
                  final bottomPadding = isMobile ? 20.0 : 28.0;
                  final desktopShellHeight =
                      (viewportConstraints.maxHeight -
                              topPadding -
                              bottomPadding)
                          .clamp(
                            _showSignUp ? 620.0 : 500.0,
                            _showSignUp ? 760.0 : 620.0,
                          );

                  return Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        topPadding,
                        horizontalPadding,
                        bottomPadding,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: shellWidth),
                        child: isDesktop
                            ? SizedBox(
                                height: desktopShellHeight,
                                child: _DesktopAuthShell(
                                  showSignUp: _showSignUp,
                                  compact: compactDesktop,
                                  authPanel: _AuthPanel(
                                    showSignUp: _showSignUp,
                                    compact: compactDesktop,
                                    signInForm: _SignInForm(
                                      formKey: _signInKey,
                                      emailController: _signInEmailController,
                                      passwordController:
                                          _signInPasswordController,
                                      isPasswordVisible: _signInPasswordVisible,
                                      onPasswordVisibilityToggle: () {
                                        setState(() {
                                          _signInPasswordVisible =
                                              !_signInPasswordVisible;
                                        });
                                      },
                                      isBusy: widget.authController.isBusy,
                                      compact: compactDesktop,
                                      errorMessage: !_showSignUp
                                          ? widget.authController.errorMessage
                                          : null,
                                      onSubmit: _submitSignIn,
                                      onForgotPassword:
                                          _showForgotPasswordDialog,
                                      googleButton: googleButton,
                                      facebookButton: FacebookContinueButton(
                                        onPressed:
                                            _supportsFacebookLogin &&
                                                !widget.authController.isBusy &&
                                                !_facebookLoginInProgress
                                            ? () {
                                                unawaited(
                                                  _handleFacebookSignIn(),
                                                );
                                              }
                                            : null,
                                        isBusy:
                                            widget.authController.isBusy ||
                                            _facebookLoginInProgress,
                                      ),
                                    ),
                                    signUpForm: _SignUpForm(
                                      formKey: _signUpKey,
                                      nameController: _signUpNameController,
                                      phoneController: _signUpPhoneController,
                                      emailController: _signUpEmailController,
                                      passwordController:
                                          _signUpPasswordController,
                                      confirmPasswordController:
                                          _signUpConfirmPasswordController,
                                      agreed: _agreed,
                                      onAgreedChanged: (value) {
                                        setState(() {
                                          _agreed = value;
                                        });
                                      },
                                      isBusy: widget.authController.isBusy,
                                      compact: compactDesktop,
                                      errorMessage: _showSignUp
                                          ? widget.authController.errorMessage
                                          : null,
                                      onSubmit: _submitSignUp,
                                    ),
                                  ),
                                  onToggleMode: _toggleMode,
                                ),
                              )
                            : _CompactAuthShell(
                                showSignUp: _showSignUp,
                                authPanel: _AuthPanel(
                                  showSignUp: _showSignUp,
                                  compact: false,
                                  signInForm: _SignInForm(
                                    formKey: _signInKey,
                                    emailController: _signInEmailController,
                                    passwordController:
                                        _signInPasswordController,
                                    isPasswordVisible: _signInPasswordVisible,
                                    onPasswordVisibilityToggle: () {
                                      setState(() {
                                        _signInPasswordVisible =
                                            !_signInPasswordVisible;
                                      });
                                    },
                                    isBusy: widget.authController.isBusy,
                                    compact: false,
                                    errorMessage: !_showSignUp
                                        ? widget.authController.errorMessage
                                        : null,
                                    onSubmit: _submitSignIn,
                                    onForgotPassword: _showForgotPasswordDialog,
                                    googleButton: googleButton,
                                    facebookButton: FacebookContinueButton(
                                      onPressed:
                                          _supportsFacebookLogin &&
                                              !widget.authController.isBusy &&
                                              !_facebookLoginInProgress
                                          ? () {
                                              unawaited(
                                                _handleFacebookSignIn(),
                                              );
                                            }
                                          : null,
                                      isBusy:
                                          widget.authController.isBusy ||
                                          _facebookLoginInProgress,
                                    ),
                                  ),
                                  signUpForm: _SignUpForm(
                                    formKey: _signUpKey,
                                    nameController: _signUpNameController,
                                    phoneController: _signUpPhoneController,
                                    emailController: _signUpEmailController,
                                    passwordController:
                                        _signUpPasswordController,
                                    confirmPasswordController:
                                        _signUpConfirmPasswordController,
                                    agreed: _agreed,
                                    onAgreedChanged: (value) {
                                      setState(() {
                                        _agreed = value;
                                      });
                                    },
                                    isBusy: widget.authController.isBusy,
                                    compact: false,
                                    errorMessage: _showSignUp
                                        ? widget.authController.errorMessage
                                        : null,
                                    onSubmit: _submitSignUp,
                                  ),
                                ),
                                onToggleMode: _toggleMode,
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              top: isMobile ? 28 : 30,
              left: isMobile ? 18 : 32,
              child: _HomeButton(
                onPressed: () =>
                    Navigator.of(context).pushReplacementNamed('/'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopAuthShell extends StatelessWidget {
  const _DesktopAuthShell({
    required this.showSignUp,
    required this.compact,
    required this.authPanel,
    required this.onToggleMode,
  });

  final bool showSignUp;
  final bool compact;
  final Widget authPanel;
  final VoidCallback onToggleMode;

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 460);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF130A08),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: const Color(0x1FFFFFFF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0xB0000000),
            blurRadius: 70,
            offset: Offset(0, 30),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final halfWidth = constraints.maxWidth / 2;
            final promoLeft = showSignUp ? 0.0 : halfWidth;
            final formLeft = showSignUp ? halfWidth : 0.0;

            return Stack(
              children: [
                AnimatedPositioned(
                  duration: duration,
                  curve: Curves.easeInOutCubic,
                  left: formLeft,
                  top: 0,
                  bottom: 0,
                  width: halfWidth,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.06, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(showSignUp ? 'signup-form' : 'signin-form'),
                      child: authPanel,
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: duration,
                  curve: Curves.easeInOutCubic,
                  left: promoLeft,
                  top: 0,
                  bottom: 0,
                  width: halfWidth,
                  child: _PromoPanel(
                    showSignUp: showSignUp,
                    compact: compact,
                    onToggleMode: onToggleMode,
                    alignLeft: showSignUp,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CompactAuthShell extends StatelessWidget {
  const _CompactAuthShell({
    required this.showSignUp,
    required this.authPanel,
    required this.onToggleMode,
  });

  final bool showSignUp;
  final Widget authPanel;
  final VoidCallback onToggleMode;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 640;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF130A08),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x1FFFFFFF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x90000000),
            blurRadius: 48,
            offset: Offset(0, 24),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MobilePromoHeader(
            showSignUp: showSignUp,
            onToggleMode: onToggleMode,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              isMobile ? 18 : 24,
              18,
              isMobile ? 18 : 24,
              isMobile ? 20 : 24,
            ),
            child: authPanel,
          ),
        ],
      ),
    );
  }
}

class _HomeButton extends StatelessWidget {
  const _HomeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.home_outlined, size: 18),
      label: const Text('HOME'),
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFFF4ECDD),
        backgroundColor: const Color(0x26241A15),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        textStyle: const TextStyle(
          letterSpacing: 1.4,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: Color(0x35FFF1E0)),
        ),
      ),
    );
  }
}

class _AuthBackdrop extends StatelessWidget {
  const _AuthBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF090403), Color(0xFF040202)],
              ),
            ),
          ),
        ),
        const _GlowOrb(
          alignment: Alignment(-1.15, -0.38),
          size: 1150,
          colors: [Color(0x332D160A), Color(0x00000000)],
        ),
        const _GlowOrb(
          alignment: Alignment(1.05, 0.7),
          size: 900,
          colors: [Color(0x1FA5672C), Color(0x00000000)],
        ),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.alignment,
    required this.size,
    required this.colors,
  });

  final Alignment alignment;
  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: colors),
          ),
        ),
      ),
    );
  }
}

class _PromoPanel extends StatelessWidget {
  const _PromoPanel({
    required this.showSignUp,
    required this.compact,
    required this.onToggleMode,
    required this.alignLeft,
  });

  final bool showSignUp;
  final bool compact;
  final VoidCallback onToggleMode;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: Radius.circular(alignLeft ? 34 : 0),
      bottomLeft: Radius.circular(alignLeft ? 34 : 0),
      topRight: Radius.circular(alignLeft ? 0 : 34),
      bottomRight: Radius.circular(alignLeft ? 0 : 34),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF70442A), Color(0xFFB2722F)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.1, -0.15),
                  radius: 1.05,
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: compact ? 430 : 520,
              height: compact ? 430 : 520,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x1EFFF4E8)),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 28 : 40,
              vertical: compact ? 24 : 34,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BrandWordmark(
                      size: compact ? 26 : 30,
                      italicSize: compact ? 27 : 31,
                      color: const Color(0xFFF6EFE5),
                      accent: const Color(0xFFE3B060),
                    ),
                    SizedBox(height: compact ? 18 : 28),
                    Text(
                      showSignUp ? 'Welcome Back!' : 'Hello, Friend!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFF8F0E7),
                        fontFamily: 'Georgia',
                        fontSize: compact ? 34 : 44,
                        height: 1.05,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: compact ? 18 : 26),
                    Text(
                      showSignUp
                          ? 'Already have an account? Sign in and continue your ValcoCafe experience.'
                          : 'New here? Create an account and discover the ValcoCafe experience.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xE9F1E7DB),
                        fontSize: compact ? 14 : 15.5,
                        height: compact ? 1.55 : 1.8,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: compact ? 22 : 32),
                    OutlinedButton(
                      onPressed: onToggleMode,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFF8F0E7),
                        side: const BorderSide(
                          color: Color(0x99F4E7D2),
                          width: 1.6,
                        ),
                        minimumSize: Size(
                          compact ? 176 : 196,
                          compact ? 56 : 64,
                        ),
                        textStyle: TextStyle(
                          fontSize: compact ? 14 : 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: compact ? 2.8 : 3.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(showSignUp ? 'SIGN IN' : 'SIGN UP'),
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

class _MobilePromoHeader extends StatelessWidget {
  const _MobilePromoHeader({
    required this.showSignUp,
    required this.onToggleMode,
  });

  final bool showSignUp;
  final VoidCallback onToggleMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF70442A), Color(0xFFB2722F)],
        ),
      ),
      child: Column(
        children: [
          _BrandWordmark(
            size: 24,
            italicSize: 25,
            color: const Color(0xFFF6EFE5),
            accent: const Color(0xFFE3B060),
          ),
          const SizedBox(height: 16),
          Text(
            showSignUp ? 'Welcome Back!' : 'Hello, Friend!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF8F0E7),
              fontFamily: 'Georgia',
              fontSize: 30,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            showSignUp
                ? 'Already have an account? Sign in and continue your ValcoCafe experience.'
                : 'New here? Create an account and discover the ValcoCafe experience.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xE9F1E7DB),
              fontSize: 14,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onToggleMode,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFF8F0E7),
              side: const BorderSide(color: Color(0x99F4E7D2), width: 1.4),
              minimumSize: const Size(168, 56),
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.8,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Text(showSignUp ? 'SIGN IN' : 'SIGN UP'),
          ),
        ],
      ),
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({
    required this.showSignUp,
    required this.compact,
    required this.signInForm,
    required this.signUpForm,
  });

  final bool showSignUp;
  final bool compact;
  final Widget signInForm;
  final Widget signUpForm;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 980;
    final horizontalPadding = isDesktop ? (compact ? 52.0 : 68.0) : 8.0;
    final topPadding = isDesktop
        ? (showSignUp ? (compact ? 16.0 : 22.0) : (compact ? 22.0 : 34.0))
        : 6.0;
    final title = showSignUp ? 'Join ValcoCafe' : 'Welcome Back';
    final subtitle = showSignUp
        ? 'Create your account — it\'s free'
        : 'Sign in to your account to continue';

    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF1A0E0A)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          topPadding,
          horizontalPadding,
          compact ? 22 : 34,
        ),
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 510),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BrandWordmark(
                    size: isDesktop ? (compact ? 27 : 31) : 28,
                    italicSize: isDesktop ? (compact ? 28 : 32) : 29,
                    color: const Color(0xFFF3EADF),
                    accent: const Color(0xFFD6A34D),
                  ),
                  SizedBox(height: compact ? 14 : (showSignUp ? 18 : 26)),
                  Text(
                    title,
                    style: TextStyle(
                      color: const Color(0xFFF6EDE3),
                      fontFamily: 'Georgia',
                      fontSize: isDesktop
                          ? (compact
                                ? (showSignUp ? 38 : 48)
                                : (showSignUp ? 46 : 58))
                          : (showSignUp ? 36 : 40),
                      height: 1.02,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  SizedBox(height: compact ? 6 : (showSignUp ? 8 : 14)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: const Color(0xAFCFB7A0),
                      fontSize: isDesktop
                          ? (compact ? 14 : (showSignUp ? 15 : 17))
                          : 15,
                      height: compact ? 1.35 : 1.45,
                    ),
                  ),
                  SizedBox(height: compact ? 18 : (showSignUp ? 22 : 34)),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.02, 0.04),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(
                        showSignUp ? 'signup-fields' : 'signin-fields',
                      ),
                      child: showSignUp ? signUpForm : signInForm,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignInForm extends StatelessWidget {
  const _SignInForm({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isPasswordVisible,
    required this.onPasswordVisibilityToggle,
    required this.isBusy,
    required this.compact,
    required this.errorMessage,
    required this.onSubmit,
    required this.onForgotPassword,
    required this.googleButton,
    required this.facebookButton,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isPasswordVisible;
  final VoidCallback onPasswordVisibilityToggle;
  final bool isBusy;
  final bool compact;
  final String? errorMessage;
  final Future<void> Function() onSubmit;
  final VoidCallback onForgotPassword;
  final Widget googleButton;
  final Widget facebookButton;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (errorMessage != null) ...[
            _ErrorMessage(message: errorMessage!),
            const SizedBox(height: 16),
          ],
          _FieldGroup(
            label: 'Email',
            bottomSpacing: compact ? 10 : 14,
            labelSpacing: compact ? 8 : 10,
            child: _AuthInput(
              controller: emailController,
              hintText: 'you@email.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              dense: compact,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required.';
                }
                return null;
              },
            ),
          ),
          SizedBox(height: compact ? 2 : 4),
          _FieldGroup(
            label: 'Password',
            bottomSpacing: compact ? 10 : 14,
            labelSpacing: compact ? 8 : 10,
            child: _AuthInput(
              controller: passwordController,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) {
                if (!isBusy) {
                  onSubmit();
                }
              },
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Center(
                  widthFactor: 1,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onPasswordVisibilityToggle,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          isPasswordVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: const Color(0xBFE8D3B7),
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              hintText: '••••••••',
              obscureText: !isPasswordVisible,
              dense: compact,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password is required.';
                }
                return null;
              },
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: isBusy ? null : onForgotPassword,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFD6A34D),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
                textStyle: TextStyle(
                  fontSize: compact ? 12 : 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Forgot password?'),
            ),
          ),
          SizedBox(height: compact ? 14 : 22),
          SizedBox(
            width: double.infinity,
            child: _PrimaryAuthButton(
              label: isBusy ? 'SIGNING IN...' : 'SIGN IN',
              onPressed: isBusy ? null : onSubmit,
              compact: compact,
            ),
          ),
          SizedBox(height: compact ? 12 : 16),
          Center(
            child: Text(
              'OR',
              style: TextStyle(
                color: const Color(0x8FF5EDE0),
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.4,
              ),
            ),
          ),
          SizedBox(height: compact ? 12 : 16),
          _SocialAuthButtonShell(child: googleButton),
          SizedBox(height: compact ? 12 : 14),
          _SocialAuthButtonShell(child: facebookButton),
        ],
      ),
    );
  }
}

enum _PasswordResetStage { requestCode, resetPassword, done }

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({
    required this.apiService,
    required this.initialEmail,
  });

  final ApiService apiService;
  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _requestKey = GlobalKey<FormState>();
  final _resetKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _codeController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;
  _PasswordResetStage _stage = _PasswordResetStage.requestCode;
  bool _isBusy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
    _codeController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendResetCode() async {
    if (!_requestKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isBusy = true;
      _message = null;
    });

    try {
      final response = await widget.apiService.requestPasswordResetCode(
        email: _emailController.text.trim(),
      );
      final expiresInMinutes =
          response['expires_in_minutes']?.toString() ?? '60';

      if (!mounted) {
        return;
      }

      setState(() {
        _stage = _PasswordResetStage.resetPassword;
        _message =
            'If the email exists, we sent a 6-digit code that expires in $expiresInMinutes minutes.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    if (!_resetKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isBusy = true;
      _message = null;
    });

    try {
      await widget.apiService.resetPassword(
        email: _emailController.text.trim(),
        resetCode: _codeController.text.trim(),
        newPassword: _newPasswordController.text,
        newPasswordConfirmation: _confirmPasswordController.text,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _stage = _PasswordResetStage.done;
        _message = 'Your password has been reset. You can sign in now.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _message = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  void _goBackToEmailStep() {
    setState(() {
      _stage = _PasswordResetStage.requestCode;
      _message = null;
      _codeController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isResetStage = _stage == _PasswordResetStage.resetPassword;
    final isDoneStage = _stage == _PasswordResetStage.done;

    return AlertDialog(
      backgroundColor: const Color(0xFF1A100C),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        isDoneStage
            ? 'Password reset complete'
            : isResetStage
            ? 'Reset your password'
            : 'Forgot your password?',
        style: const TextStyle(
          color: Color(0xFFF7EEDF),
          fontWeight: FontWeight.w800,
        ),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isResetStage
                    ? 'Enter the code we emailed you, then choose a new password.'
                    : 'Enter your email address and we will send a reset code.',
                style: const TextStyle(
                  color: Color(0xD9F5EDE0),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF281914),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x29FFF2DF)),
                  ),
                  child: Text(
                    _message!,
                    style: const TextStyle(
                      color: Color(0xFFF1D6B0),
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (isDoneStage) ...[
                const SizedBox(height: 4),
                const Text(
                  'You can close this dialog and sign in with your new password.',
                  style: TextStyle(
                    color: Color(0xD9F5EDE0),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ] else if (!isResetStage) ...[
                Form(
                  key: _requestKey,
                  child: _AuthInput(
                    controller: _emailController,
                    hintText: 'you@email.com',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (!_isBusy) {
                        _sendResetCode();
                      }
                    },
                    dense: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Email is required.';
                      }
                      return null;
                    },
                  ),
                ),
              ] else ...[
                Form(
                  key: _resetKey,
                  child: Column(
                    children: [
                      _FieldGroup(
                        label: 'Email',
                        bottomSpacing: 10,
                        labelSpacing: 8,
                        child: _AuthInput(
                          controller: _emailController,
                          hintText: 'you@email.com',
                          keyboardType: TextInputType.emailAddress,
                          dense: true,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required.';
                            }
                            return null;
                          },
                        ),
                      ),
                      _FieldGroup(
                        label: 'Reset Code',
                        bottomSpacing: 10,
                        labelSpacing: 8,
                        child: _AuthInput(
                          controller: _codeController,
                          hintText: '123456',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          dense: true,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Reset code is required.';
                            }
                            if (value.trim().length != 6) {
                              return 'Reset code must be 6 digits.';
                            }
                            return null;
                          },
                        ),
                      ),
                      _FieldGroup(
                        label: 'New Password',
                        bottomSpacing: 10,
                        labelSpacing: 8,
                        child: _AuthInput(
                          controller: _newPasswordController,
                          hintText: 'Min. 8 chars',
                          obscureText: true,
                          dense: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password is required.';
                            }
                            if (value.length < 8) {
                              return 'Password must be at least 8 characters.';
                            }
                            return null;
                          },
                        ),
                      ),
                      _FieldGroup(
                        label: 'Confirm Password',
                        bottomSpacing: 0,
                        labelSpacing: 8,
                        child: _AuthInput(
                          controller: _confirmPasswordController,
                          hintText: 'Repeat password',
                          obscureText: true,
                          dense: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password confirmation is required.';
                            }
                            if (value != _newPasswordController.text) {
                              return 'Passwords do not match.';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
          child: Text(isDoneStage ? 'Close' : 'Cancel'),
        ),
        if (isResetStage)
          TextButton(
            onPressed: _isBusy ? null : _goBackToEmailStep,
            child: const Text('Use another email'),
          ),
        if (!isDoneStage)
          FilledButton(
            onPressed: _isBusy
                ? null
                : isResetStage
                ? _resetPassword
                : _sendResetCode,
            child: Text(
              _isBusy
                  ? 'Please wait...'
                  : isResetStage
                  ? 'Reset Password'
                  : 'Send Code',
            ),
          ),
      ],
    );
  }
}

class _GoogleButtonPlaceholder extends StatelessWidget {
  const _GoogleButtonPlaceholder();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 30,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF281914),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x29FFF2DF)),
        ),
        child: const Center(
          child: Text(
            'Preparing Google sign-in...',
            style: TextStyle(
              color: Color(0xB3F5EDE0),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class FacebookContinueButton extends StatelessWidget {
  const FacebookContinueButton({
    super.key,
    required this.onPressed,
    required this.isBusy,
  });

  final VoidCallback? onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 30,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF1877F2),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF264B82),
          disabledForegroundColor: const Color(0xB3FFFFFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: EdgeInsets.zero,
          minimumSize: const Size.fromHeight(30),
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isBusy)
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  const Icon(Icons.facebook, size: 15),
                const SizedBox(width: 8),
                Text(
                  isBusy ? 'SIGNING IN...' : 'CONTINUE WITH FACEBOOK',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialAuthButtonShell extends StatelessWidget {
  const _SocialAuthButtonShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth < 260.0
            ? constraints.maxWidth
            : 260.0;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        );
      },
    );
  }
}

class _SignUpForm extends StatelessWidget {
  const _SignUpForm({
    required this.formKey,
    required this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.agreed,
    required this.onAgreedChanged,
    required this.isBusy,
    required this.compact,
    required this.errorMessage,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final bool agreed;
  final ValueChanged<bool> onAgreedChanged;
  final bool isBusy;
  final bool compact;
  final String? errorMessage;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 560;
    final compactGap = compact ? 0.0 : 2.0;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (errorMessage != null) ...[
            _ErrorMessage(message: errorMessage!),
            const SizedBox(height: 16),
          ],
          if (isWide) ...[
            Row(
              children: [
                Expanded(
                  child: _FieldGroup(
                    label: 'Full Name',
                    bottomSpacing: compact ? 8 : 10,
                    labelSpacing: compact ? 6 : 8,
                    child: _AuthInput(
                      controller: nameController,
                      hintText: 'Juan dela Cruz',
                      dense: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Full name is required.';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _FieldGroup(
                    label: 'Phone',
                    bottomSpacing: compact ? 8 : 10,
                    labelSpacing: compact ? 6 : 8,
                    child: _AuthInput(
                      controller: phoneController,
                      hintText: '09123456789',
                      keyboardType: TextInputType.phone,
                      // Keep the signup phone field digits-only so letters
                      // are stripped before the form is submitted. The length
                      // cap stops the user from entering more than 11 digits.
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      dense: true,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            _FieldGroup(
              label: 'Full Name',
              bottomSpacing: compact ? 8 : 10,
              labelSpacing: compact ? 6 : 8,
              child: _AuthInput(
                controller: nameController,
                hintText: 'Juan dela Cruz',
                dense: true,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Full name is required.';
                  }
                  return null;
                },
              ),
            ),
            SizedBox(height: compactGap),
            _FieldGroup(
              label: 'Phone',
              bottomSpacing: compact ? 8 : 10,
              labelSpacing: compact ? 6 : 8,
              child: _AuthInput(
                controller: phoneController,
                hintText: '09123456789',
                keyboardType: TextInputType.phone,
                // Keep the signup phone field digits-only so letters are
                // stripped before the form is submitted. The length cap stops
                // the user from entering more than 11 digits.
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ],
                dense: true,
              ),
            ),
          ],
          SizedBox(height: compactGap),
          _FieldGroup(
            label: 'Email',
            bottomSpacing: compact ? 8 : 10,
            labelSpacing: compact ? 6 : 8,
            child: _AuthInput(
              controller: emailController,
              hintText: 'you@email.com',
              keyboardType: TextInputType.emailAddress,
              dense: true,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required.';
                }
                return null;
              },
            ),
          ),
          SizedBox(height: compactGap),
          if (isWide) ...[
            Row(
              children: [
                Expanded(
                  child: _FieldGroup(
                    label: 'Password',
                    bottomSpacing: compact ? 8 : 10,
                    labelSpacing: compact ? 6 : 8,
                    child: _AuthInput(
                      controller: passwordController,
                      hintText: 'Min. 8 chars',
                      obscureText: true,
                      dense: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password is required.';
                        }
                        if (value.length < 8) {
                          return 'Password must be at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _FieldGroup(
                    label: 'Confirm',
                    bottomSpacing: compact ? 8 : 10,
                    labelSpacing: compact ? 6 : 8,
                    child: _AuthInput(
                      controller: confirmPasswordController,
                      hintText: 'Repeat',
                      obscureText: true,
                      dense: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password confirmation is required.';
                        }
                        if (value != passwordController.text) {
                          return 'Passwords do not match.';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            _FieldGroup(
              label: 'Password',
              bottomSpacing: compact ? 8 : 10,
              labelSpacing: compact ? 6 : 8,
              child: _AuthInput(
                controller: passwordController,
                hintText: 'Min. 8 chars',
                obscureText: true,
                dense: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password is required.';
                  }
                  if (value.length < 8) {
                    return 'Password must be at least 8 characters.';
                  }
                  return null;
                },
              ),
            ),
            SizedBox(height: compactGap),
            _FieldGroup(
              label: 'Confirm',
              bottomSpacing: compact ? 8 : 10,
              labelSpacing: compact ? 6 : 8,
              child: _AuthInput(
                controller: confirmPasswordController,
                hintText: 'Repeat',
                obscureText: true,
                dense: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password confirmation is required.';
                  }
                  if (value != passwordController.text) {
                    return 'Passwords do not match.';
                  }
                  return null;
                },
              ),
            ),
          ],
          SizedBox(height: compact ? 0 : 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: Offset(compact ? -10 : -8, compact ? -6 : -4),
                child: Checkbox(
                  value: agreed,
                  onChanged: (value) => onAgreedChanged(value ?? false),
                  side: const BorderSide(color: Color(0x6CF7E6CF), width: 1.35),
                  activeColor: const Color(0xFFD49A4B),
                  checkColor: const Color(0xFF150B08),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: compact ? 0 : 1),
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: Color(0xCFCBB6A0),
                        fontSize: compact ? 11.6 : 12.6,
                        height: compact ? 1.28 : 1.42,
                      ),
                      children: const [
                        TextSpan(text: 'I agree to the '),
                        TextSpan(
                          text: 'Terms & Conditions',
                          style: TextStyle(
                            color: Color(0xFFDAB06A),
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFFDAB06A),
                          ),
                        ),
                        TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: TextStyle(
                            color: Color(0xFFDAB06A),
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFFDAB06A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          SizedBox(
            width: double.infinity,
            child: _PrimaryAuthButton(
              label: isBusy ? 'CREATING...' : 'CREATE ACCOUNT',
              onPressed: isBusy ? null : onSubmit,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldGroup extends StatelessWidget {
  const _FieldGroup({
    required this.label,
    required this.child,
    this.bottomSpacing = 14,
    this.labelSpacing = 10,
  });

  final String label;
  final Widget child;
  final double bottomSpacing;
  final double labelSpacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xCDE7D6C4),
              fontSize: 12,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: labelSpacing),
          child,
        ],
      ),
    );
  }
}

class _AuthInput extends StatelessWidget {
  const _AuthInput({
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.textInputAction,
    this.onFieldSubmitted,
    this.suffixIcon,
    this.validator,
    this.dense = false,
  });

  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      style: const TextStyle(
        color: Color(0xFFF8EFE4),
        fontSize: 15,
        height: 1.35,
      ),
      cursorColor: const Color(0xFFD8A251),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0x57FFF0DB), fontSize: 15),
        filled: true,
        fillColor: const Color(0xFF281914),
        suffixIcon: suffixIcon,
        contentPadding: EdgeInsets.symmetric(
          horizontal: dense ? 18 : 20,
          vertical: dense ? 16 : 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0x29FFF2DF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xBFD7A04E), width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0x99CF6653)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xCFCF6653), width: 1.2),
        ),
      ),
    );
  }
}

class _PrimaryAuthButton extends StatelessWidget {
  const _PrimaryAuthButton({
    required this.label,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4FB66F1D),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFD59748),
          foregroundColor: const Color(0xFF1A100A),
          disabledBackgroundColor: const Color(0x8080512A),
          disabledForegroundColor: const Color(0xB31A100A),
          minimumSize: Size.fromHeight(compact ? 60 : 68),
          textStyle: TextStyle(
            fontSize: compact ? 14 : 15,
            fontWeight: FontWeight.w900,
            letterSpacing: compact ? 2.8 : 3.3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0x1CCD6956),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x44CF6956)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFFFFB0A1),
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
    );
  }
}

class _BrandWordmark extends StatelessWidget {
  const _BrandWordmark({
    required this.size,
    required this.italicSize,
    required this.color,
    required this.accent,
  });

  final double size;
  final double italicSize;
  final Color color;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'Valco',
            style: TextStyle(
              color: color,
              fontFamily: 'Georgia',
              fontSize: size,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: 'Cafe',
            style: TextStyle(
              color: accent,
              fontFamily: 'Georgia',
              fontSize: italicSize,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
