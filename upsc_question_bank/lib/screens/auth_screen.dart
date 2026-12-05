import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController(), password = TextEditingController();
  bool register = false, busy = false, hidePassword = true;
  String? message;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (!email.text.trim().contains('@') || password.text.length < 8) {
      setState(
        () =>
            message = 'Enter a valid email and at least 8 password characters.',
      );
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final auth = SupabaseService.client.auth;
      if (register) {
        final response = await auth.signUp(
          email: email.text.trim(),
          password: password.text,
          emailRedirectTo: 'com.upscquestionbank.app://login-callback/',
        );
        if (mounted && response.session == null)
          setState(() {
            register = false;
            message = 'Check your email, confirm your account, then sign in.';
          });
      } else {
        await auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on AuthException catch (e) {
      debugPrint('AUTH ERROR: $e');
      if (mounted) setState(() => message = e.message);
    } catch (_) {
      if (mounted) setState(() => message = 'Unable to connect. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('UPSC Question Bank')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(
            Icons.school_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            register ? 'Create your account' : 'Welcome back',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: password,
            obscureText: hidePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                onPressed: () => setState(() => hidePassword = !hidePassword),
                icon: Icon(
                  hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (message != null) Text(message!),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(
              busy
                  ? 'Please wait…'
                  : register
                  ? 'Register'
                  : 'Sign in',
            ),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    register = !register;
                    message = null;
                  }),
            child: Text(
              register ? 'Already registered? Sign in' : 'Create an account',
            ),
          ),
        ],
      ),
    ),
  );
}
