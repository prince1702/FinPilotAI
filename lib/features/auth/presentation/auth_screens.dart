import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_paths.dart';
import '../../../core/theme/app_colors.dart';
import 'auth_art.dart';
import 'auth_components.dart';
import 'providers/auth_providers.dart';
import 'utils/auth_validators.dart';

export 'auth_components.dart' show AuthFeedbackBanner, AuthThemeControl;

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return AuthLayout(
      welcome: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: (height * .36).clamp(190, 310),
            child: const AuthIllustration(AuthArt.welcome),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Take Control of\n'),
                        const TextSpan(text: 'Your '),
                        TextSpan(
                          text: 'Finances',
                          style: TextStyle(color: theme.colorScheme.primary),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayLarge?.copyWith(
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Track spending, plan budgets and reach your goals with AI-powered insights.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              AuthAction(
                'Get Started',
                () => context.go(RoutePaths.register),
                arrow: true,
              ),
              const SizedBox(height: 12),
              AuthAction(
                'Sign In',
                () => context.go(RoutePaths.login),
                secondary: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_FormType.login);
}

class RegistrationScreen extends StatelessWidget {
  const RegistrationScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _AccountForm(_FormType.registration);
}

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});
  final String email;
  @override
  Widget build(BuildContext context) =>
      _AccountForm(_FormType.forgot, email: email);
}

enum _FormType { login, registration, forgot }

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm(this.type, {this.email = ''});
  final _FormType type;
  final String email;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.email);
  final password = TextEditingController();
  final confirm = TextEditingController();
  final name = TextEditingController();
  bool consent = false;
  bool showConsentError = false;

  bool get registration => widget.type == _FormType.registration;
  bool get forgot => widget.type == _FormType.forgot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(authControllerProvider.notifier).clearMessages();
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [email, password, confirm, name]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit({bool google = false}) async {
    final controller = ref.read(authControllerProvider.notifier);
    if (ref.read(authControllerProvider).isBusy) return;

    final valid = google || form.currentState!.validate();
    final consentInvalid = !google && registration && !consent;
    setState(() => showConsentError = consentInvalid);
    if (!valid || consentInvalid) return;

    FocusScope.of(context).unfocus();

    if (google) {
      final user = await controller.signInWithGoogle();
      if (!mounted || user == null) return;
      context.go(RoutePaths.authSuccess);
      return;
    }

    switch (widget.type) {
      case _FormType.login:
        final user = await controller.signIn(
          email: email.text,
          password: password.text,
        );
        if (!mounted || user == null) return;
        password.clear();
        if (user.emailVerified) {
          context.go(RoutePaths.authSuccess);
        } else {
          context.go(RoutePaths.verifyEmail, extra: user.email);
        }
      case _FormType.registration:
        final address = email.text.trim();
        final user = await controller.register(
          fullName: name.text,
          email: address,
          password: password.text,
        );
        if (!mounted || user == null) return;
        password.clear();
        confirm.clear();
        context.go(RoutePaths.verifyEmail, extra: user.email);
      case _FormType.forgot:
        final address = email.text.trim();
        final sent = await controller.sendPasswordReset(address);
        if (!mounted || !sent) return;
        context.go(RoutePaths.resetConfirmation, extra: address);
    }
  }

  void _policy(String title) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(
                'The official FinPilot AI $title document has not been published yet. '
                'No legal policy text is assumed or substituted here. Final terms will '
                'be provided before public account launch.',
              ),
              const SizedBox(height: 20),
              AuthAction('Close', () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final authState = ref.watch(authControllerProvider);
    final waiting = authState.isBusy;
    final primaryBusy = switch (widget.type) {
      _FormType.login => authState.activeAction == AuthActionType.login,
      _FormType.registration =>
        authState.activeAction == AuthActionType.register,
      _FormType.forgot =>
        authState.activeAction == AuthActionType.sendPasswordReset,
    };
    final googleBusy = authState.activeAction == AuthActionType.googleSignIn;

    final title = switch (widget.type) {
      _FormType.forgot => 'Forgot Password?',
      _FormType.login => 'Welcome Back',
      _FormType.registration => 'Create Account',
    };
    final label = forgot
        ? 'Send Reset Link'
        : registration
        ? 'Create Account'
        : 'Sign In';
    final description = forgot
        ? 'Enter the email address you used to sign up. We’ll send you a link to reset your password.'
        : registration
        ? null
        : 'Sign in to your FinPilot AI account.';

    return AuthLayout(
      onBack: waiting
          ? null
          : () => context.go(forgot ? RoutePaths.login : RoutePaths.welcome),
      child: Form(
        key: form,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: registration
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceEvenly,
          children: [
            if (!registration)
              SizedBox(
                height: forgot ? 172 : 114,
                child: AuthIllustration(
                  forgot ? AuthArt.recovery : AuthArt.login,
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                AuthHeading(title, description: description),
                if (authState.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  AuthFeedbackBanner(message: authState.errorMessage!),
                ],
                SizedBox(height: registration ? 18 : 24),
                if (registration) ...[
                  _Input(
                    'Full name',
                    name,
                    Icons.person_outline_rounded,
                    hint: 'Your full name',
                    enabled: !waiting,
                    keyboardType: TextInputType.name,
                    validator: AuthValidators.validateFullName,
                  ),
                  const SizedBox(height: 14),
                ],
                _Input(
                  'Email address',
                  email,
                  Icons.mail_outline_rounded,
                  hint: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  enabled: !waiting,
                  submit: forgot ? () => _submit() : null,
                  validator: AuthValidators.validateEmail,
                ),
                if (!forgot) ...[
                  const SizedBox(height: 14),
                  _Input(
                    'Password',
                    password,
                    Icons.lock_outline_rounded,
                    hint: registration
                        ? 'At least 8 characters'
                        : 'Enter your password',
                    secret: true,
                    enabled: !waiting,
                    submit: registration ? null : () => _submit(),
                    validator: (value) => AuthValidators.validatePassword(
                      value,
                      isRegistration: registration,
                    ),
                  ),
                  if (registration) ...[
                    const SizedBox(height: 8),
                    ValueListenableBuilder(
                      valueListenable: password,
                      builder: (_, value, _) => _PasswordStrength(value.text),
                    ),
                    const SizedBox(height: 12),
                    _Input(
                      'Confirm password',
                      confirm,
                      Icons.lock_outline_rounded,
                      hint: 'Re-enter your password',
                      secret: true,
                      enabled: !waiting,
                      submit: () => _submit(),
                      validator: (value) =>
                          AuthValidators.validateConfirmPassword(
                            value,
                            password.text,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Checkbox(
                          semanticLabel:
                              'Agree to the Terms and Privacy Policy',
                          isError: showConsentError,
                          value: consent,
                          onChanged: waiting
                              ? null
                              : (value) => setState(() {
                                  consent = value ?? false;
                                  showConsentError = !consent;
                                }),
                        ),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('I agree to the'),
                              AuthLink('Terms', () => _policy('Terms')),
                              const Text('and'),
                              AuthLink(
                                'Privacy Policy',
                                () => _policy('Privacy Policy'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (showConsentError)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          AuthValidators.validateConsent(false)!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                  ] else
                    Align(
                      alignment: Alignment.centerRight,
                      child: AuthLink(
                        'Forgot Password?',
                        waiting
                            ? null
                            : () => context.go(
                                RoutePaths.forgotPassword,
                                extra: email.text.trim(),
                              ),
                      ),
                    ),
                ] else
                  const SizedBox(height: 24),
                AuthAction(
                  label,
                  waiting ? null : () => _submit(),
                  busy: primaryBusy,
                ),
                if (!forgot) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text('or', style: theme.textTheme.bodyMedium),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                  ),
                  AuthAction(
                    'Continue with Google',
                    waiting ? null : () => _submit(google: true),
                    google: true,
                    busy: googleBusy,
                  ),
                ],
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: forgot
                    ? AuthLink(
                        'Back to Sign In',
                        waiting ? null : () => context.go(RoutePaths.login),
                      )
                    : Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            registration
                                ? 'Already have an account?'
                                : 'New to FinPilot AI?',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          AuthLink(
                            registration ? 'Sign In' : 'Create Account',
                            waiting
                                ? null
                                : () => context.go(
                                    registration
                                        ? RoutePaths.login
                                        : RoutePaths.register,
                                  ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Input extends StatefulWidget {
  const _Input(
    this.label,
    this.controller,
    this.icon, {
    required this.hint,
    required this.validator,
    required this.enabled,
    this.secret = false,
    this.keyboardType = TextInputType.text,
    this.submit,
  });
  final String label, hint;
  final IconData icon;
  final TextEditingController controller;
  final String? Function(String) validator;
  final bool secret, enabled;
  final TextInputType keyboardType;
  final VoidCallback? submit;

  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  bool visible = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        Semantics(
          label: widget.label,
          child: TextFormField(
            controller: widget.controller,
            enabled: widget.enabled,
            validator: (value) => widget.validator(value ?? ''),
            keyboardType: widget.secret
                ? TextInputType.visiblePassword
                : widget.keyboardType,
            textCapitalization: widget.keyboardType == TextInputType.name
                ? TextCapitalization.words
                : TextCapitalization.none,
            obscureText: widget.secret && !visible,
            autocorrect: false,
            enableSuggestions: !widget.secret,
            textInputAction: widget.submit == null
                ? TextInputAction.next
                : TextInputAction.done,
            onFieldSubmitted: widget.submit == null
                ? null
                : (_) => widget.submit!(),
            style: theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: theme.textTheme.bodyLarge?.copyWith(color: muted),
              prefixIcon: Icon(widget.icon, size: 20, color: muted),
              errorMaxLines: 3,
              suffixIcon: widget.secret
                  ? IconButton(
                      tooltip: visible ? 'Hide password' : 'Show password',
                      onPressed: widget.enabled
                          ? () => setState(() => visible = !visible)
                          : null,
                      icon: Icon(
                        visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 21,
                        color: muted,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength(this.value);
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strength = AuthValidators.evaluatePasswordStrength(value);
    final color = switch (strength) {
      PasswordStrengthLevel.weak => theme.colorScheme.error,
      PasswordStrengthLevel.strong =>
        theme.brightness == Brightness.dark
            ? AppColors.incomeDark
            : AppColors.incomeLight,
      _ => theme.colorScheme.primary,
    };
    return Row(
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Container(
              height: 4,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: i < strength.bars
                    ? color
                    : theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        const SizedBox(width: 6),
        Flexible(
          flex: 5,
          child: Text(
            strength.label,
            semanticsLabel: strength == PasswordStrengthLevel.empty
                ? strength.label
                : 'Password strength, ${strength.label}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: strength == PasswordStrengthLevel.empty ? null : color,
            ),
          ),
        ),
      ],
    );
  }
}

class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({super.key, required this.email});
  final String email;
  @override
  Widget build(BuildContext context) =>
      _EmailStatus(email: email, verification: true);
}

class PasswordResetConfirmationScreen extends StatelessWidget {
  const PasswordResetConfirmationScreen({super.key, required this.email});
  final String email;
  @override
  Widget build(BuildContext context) =>
      _EmailStatus(email: email, verification: false);
}

class _EmailStatus extends ConsumerStatefulWidget {
  const _EmailStatus({required this.email, required this.verification});
  final String email;
  final bool verification;

  @override
  ConsumerState<_EmailStatus> createState() => _EmailStatusState();
}

class _EmailStatusState extends ConsumerState<_EmailStatus> {
  Future<void> _backToSignIn() async {
    if (widget.verification) {
      final signedOut =
          await ref.read(authControllerProvider.notifier).signOut();
      if (!signedOut || !mounted) return;
    }
    if (mounted) {
      context.go(RoutePaths.login);
    }
  }

  Future<void> _checkVerified() async {
    final user = await ref
        .read(authControllerProvider.notifier)
        .checkEmailVerified();
    if (!mounted || user == null) return;
    context.go(RoutePaths.authSuccess);
  }

  Future<void> _resend(String address) async {
    final controller = ref.read(authControllerProvider.notifier);
    if (widget.verification) {
      await controller.resendVerificationEmail();
    } else {
      await controller.sendPasswordReset(address, isResend: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final verification = widget.verification;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final authState = ref.watch(authControllerProvider);
    final user = ref.watch(currentAuthUserProvider);
    final displayEmail = widget.email.trim().isNotEmpty
        ? widget.email.trim()
        : (user?.email ?? '');
    final waiting = authState.isBusy;
    final checking =
        authState.activeAction == AuthActionType.checkVerification;
    final sending = verification
        ? authState.activeAction == AuthActionType.resendVerification
        : authState.activeAction == AuthActionType.resendPasswordReset;
    final cooldown = authState.resendCooldownSeconds;
    final resendLabel = cooldown > 0
        ? (verification
            ? 'Resend Verification Email (${cooldown}s)'
            : 'Resend Email (${cooldown}s)')
        : (verification ? 'Resend Verification Email' : 'Resend Email');

    return AuthLayout(
      onBack: waiting ? null : _backToSignIn,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 218,
            child: AuthIllustration(
              verification ? AuthArt.verification : AuthArt.sent,
            ),
          ),
          Column(
            children: [
              AuthHeading(
                verification ? 'Verify Your Email' : 'Check Your Inbox',
                center: true,
              ),
              const SizedBox(height: 16),
              Text(
                verification
                    ? 'We sent a verification link to'
                    : 'If an account matches the email below, we’ve sent a password reset link to',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (displayEmail.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  displayEmail,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ],
              const SizedBox(height: 16),
              Text(
                verification
                    ? 'Open the link in your inbox, then come back here and tap the button below to refresh your status.'
                    : 'Check your inbox and follow the link to choose a new password. Check your spam folder if it hasn’t arrived.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (authState.errorMessage != null) ...[
                const SizedBox(height: 16),
                AuthFeedbackBanner(message: authState.errorMessage!),
              ] else if (authState.infoMessage != null) ...[
                const SizedBox(height: 16),
                AuthFeedbackBanner(
                  message: authState.infoMessage!,
                  isError: false,
                ),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Column(
              children: [
                if (verification) ...[
                  AuthAction(
                    'I’ve Verified My Email',
                    waiting ? null : _checkVerified,
                    busy: checking,
                  ),
                  const SizedBox(height: 12),
                  AuthAction(
                    resendLabel,
                    waiting || cooldown > 0
                        ? null
                        : () => _resend(displayEmail),
                    secondary: true,
                    busy: sending,
                  ),
                  const SizedBox(height: 8),
                  AuthLink('Back to Sign In', waiting ? null : _backToSignIn),
                ] else ...[
                  AuthAction(
                    'Back to Sign In',
                    waiting ? null : _backToSignIn,
                  ),
                  const SizedBox(height: 10),
                  AuthLink(
                    sending ? 'Resending…' : resendLabel,
                    waiting || cooldown > 0 || displayEmail.isEmpty
                        ? null
                        : () => _resend(displayEmail),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
