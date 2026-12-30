import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_flow_service.dart';

enum _Step { password, register, signupCode }

class AuthScreen extends StatefulWidget {
  final AuthFlowService service;
  final ValueChanged<bool>? onAuthBusy;
  final ValueChanged<bool>? onThemeChanged;

  const AuthScreen({
    super.key,
    this.service = const SupabaseAuthFlowService(),
    this.onAuthBusy,
    this.onThemeChanged,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  final code = TextEditingController();
  _Step step = _Step.password;
  bool busy = false;
  bool hidePassword = true;
  String? message;
  bool error = false;
  String verificationEmail = '';
  int seconds = 0;
  Timer? timer;

  bool get isCode => step == _Step.signupCode;
  bool get isRegister => step == _Step.register;
  bool get usesPassword => step == _Step.password || isRegister;

  @override
  void dispose() {
    timer?.cancel();
    email.dispose();
    password.dispose();
    confirm.dispose();
    code.dispose();
    super.dispose();
  }

  void changeStep(_Step next) {
    if (busy) return;
    timer?.cancel();
    setState(() {
      step = next;
      message = null;
      error = false;
      password.clear();
      confirm.clear();
      code.clear();
      seconds = 0;
      hidePassword = true;
    });
  }

  void showMessage(String text, {bool failure = true}) {
    if (!mounted) return;
    setState(() {
      message = text;
      error = failure;
    });
  }

  void cooldown() {
    timer?.cancel();
    if (!mounted) return;
    final until = DateTime.now().add(const Duration(seconds: 60));
    setState(() => seconds = 60);
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      if (!mounted) {
        tick.cancel();
        return;
      }
      final remaining = until.difference(DateTime.now()).inMilliseconds;
      setState(() => seconds = remaining <= 0 ? 0 : (remaining / 1000).ceil());
      if (seconds == 0) tick.cancel();
    });
  }

  void beginVerification(String address, _Step next, {bool sent = true}) {
    if (!mounted) return;
    setState(() {
      verificationEmail = address;
      step = next;
      password.clear();
      confirm.clear();
      code.clear();
      seconds = 0;
      message = sent
          ? 'Check your inbox and spam folder for the code.'
          : 'Verify your email to continue. Request a new code if needed.';
      error = false;
    });
    if (sent) cooldown();
  }

  Future<void> perform(Future<void> Function() operation) async {
    if (busy) return;
    final notify = widget.onAuthBusy;
    setState(() {
      busy = true;
      error = false;
      message = null;
    });
    FocusScope.of(context).unfocus();
    notify?.call(true);
    try {
      await operation();
    } on VerificationConfigurationException {
      showMessage(
        'Email confirmation is not configured. Please contact support.',
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      final kind = e.code;
      if (kind == 'email_not_confirmed' && step == _Step.password) {
        beginVerification(email.text.trim(), _Step.signupCode, sent: false);
      } else if (kind == 'user_already_exists' ||
          e.message.toLowerCase().contains('already registered')) {
        showMessage('If you already have an account, select Sign in below.');
      } else if (kind == 'otp_expired' ||
          (isCode && kind == 'invalid_credentials')) {
        showMessage(
          'The code is invalid or expired. Request a new code and try again.',
        );
      } else if (kind == 'over_email_send_rate_limit' ||
          kind == 'over_request_rate_limit') {
        showMessage('Too many requests. Wait a minute before trying again.');
      } else if (kind == 'weak_password') {
        showMessage('Choose a stronger password and try again.');
      } else if (step == _Step.password) {
        showMessage('Unable to sign in. Check your email and password.');
      } else if (isCode) {
        showMessage(
          'Unable to verify the code. Check it or request a new one.',
        );
      } else {
        showMessage('Unable to continue. Check your details and try again.');
      }
    } catch (_) {
      showMessage(
        'Unable to connect or complete the request. Please try again.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
      notify?.call(false);
    }
  }

  Future<void> submit() async {
    if (busy) return;
    final address = email.text.trim();
    final validEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address);
    final current = step;
    if (!isCode && usesPassword && (!validEmail || password.text.length < 8)) {
      showMessage('Enter a valid email and at least 8 password characters.');
      return;
    }
    if (!isCode && !validEmail) {
      showMessage('Enter a valid email address.');
      return;
    }
    if (isRegister && password.text != confirm.text) {
      showMessage('Passwords do not match.');
      return;
    }
    if (isCode && !RegExp(r'^\d{6}$').hasMatch(code.text)) {
      showMessage('Enter the six-digit verification code.');
      return;
    }
    final secret = password.text;
    final token = code.text;
    await perform(() async {
      switch (current) {
        case _Step.password:
          await widget.service.signIn(address, secret);
          break;
        case _Step.register:
          await widget.service.register(address, secret);
          beginVerification(address, _Step.signupCode);
          break;
        case _Step.signupCode:
          await widget.service.verifyEmailCode(verificationEmail, token);
          break;
      }
    });
  }

  Future<void> resend() async {
    if (seconds > 0 || busy) return;
    await perform(() async {
      await widget.service.resendRegistrationCode(verificationEmail);
      if (!mounted) return;
      code.clear();
      cooldown();
      showMessage(
        'Check your inbox and spam folder for the new code.',
        failure: false,
      );
    });
  }

  Widget field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool secret = false,
    bool emailField = false,
    List<String>? hints,
  }) {
    return TextField(
      key: key,
      controller: controller,
      enabled: !busy,
      obscureText: secret && hidePassword,
      autocorrect: false,
      enableSuggestions: !secret,
      autofillHints: hints,
      keyboardType: emailField
          ? TextInputType.emailAddress
          : TextInputType.text,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: secret
            ? IconButton(
                tooltip: hidePassword ? 'Show password' : 'Hide password',
                onPressed: busy
                    ? null
                    : () => setState(() => hidePassword = !hidePassword),
                icon: Icon(
                  hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final title = switch (step) {
      _Step.password => 'Welcome back',
      _Step.register => 'Create your account',
      _Step.signupCode => 'Verify your email',
    };
    final subtitle = switch (step) {
      _Step.password => 'Continue your MPSC preparation.',
      _Step.register => 'Create an account, then verify your email.',
      _Step.signupCode => 'Enter the six-digit code for',
    };
    final action = switch (step) {
      _Step.password => 'Sign in',
      _Step.register => 'Register',
      _Step.signupCode => 'Verify email',
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AutofillGroup(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.school_outlined, size: 27),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'MPSC PYQ Mantra',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (widget.onThemeChanged != null)
                          IconButton(
                            tooltip: dark
                                ? 'Switch to light theme'
                                : 'Switch to dark theme',
                            onPressed: () => widget.onThemeChanged!(!dark),
                            icon: Icon(
                              dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? const [Color(0xFF303D73), Color(0xFF202B45)]
                              : const [Color(0xFF3344A1), Color(0xFF222C63)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              isCode
                                  ? Icons.mark_email_read_outlined
                                  : Icons.school_outlined,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            title,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: const Color(0xFFE2E7FF),
                            ),
                          ),
                          if (isCode) ...[
                            const SizedBox(height: 6),
                            Text(
                              verificationEmail,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!isCode)
                      field(
                        key: const ValueKey('auth-email'),
                        controller: email,
                        label: 'Email address',
                        icon: Icons.mail_outline,
                        emailField: true,
                        hints: const [AutofillHints.email],
                      ),
                    if (usesPassword) ...[
                      const SizedBox(height: 14),
                      field(
                        key: const ValueKey('auth-password'),
                        controller: password,
                        label: 'Password',
                        icon: Icons.lock_outline,
                        secret: true,
                        hints: [
                          isRegister
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                      ),
                    ],
                    if (isRegister) ...[
                      const SizedBox(height: 14),
                      field(
                        key: const ValueKey('auth-confirm'),
                        controller: confirm,
                        label: 'Confirm password',
                        icon: Icons.lock_outline,
                        secret: true,
                        hints: const [AutofillHints.newPassword],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Use at least 8 characters.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    if (isCode)
                      TextField(
                        key: const ValueKey('auth-code'),
                        controller: code,
                        enabled: !busy,
                        autofocus: false,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        onSubmitted: (_) => submit(),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          letterSpacing: 9,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Verification code',
                          hintText: '000000',
                        ),
                      ),
                    if (message != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: error
                              ? colors.errorContainer
                              : colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              error
                                  ? Icons.info_outline
                                  : Icons.mark_email_unread_outlined,
                              size: 20,
                              color: error
                                  ? colors.onErrorContainer
                                  : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                message!,
                                style: TextStyle(
                                  color: error
                                      ? colors.onErrorContainer
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 54),
                        ),
                        onPressed: busy ? null : submit,
                        child: busy
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(action),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (isCode) ...[
                      TextButton(
                        onPressed: busy || seconds > 0 ? null : resend,
                        child: Text(
                          seconds > 0
                              ? 'Resend code in ${seconds}s'
                              : 'Resend code',
                        ),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => changeStep(_Step.register),
                        child: const Text('Change email'),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => changeStep(_Step.password),
                        child: const Text('Already registered? Sign in'),
                      ),
                    ] else if (step == _Step.password) ...[
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => changeStep(_Step.register),
                        child: const Text('Create an account'),
                      ),
                    ] else
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => changeStep(_Step.password),
                        child: const Text('Already registered? Sign in'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
