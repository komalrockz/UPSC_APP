import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Injectable interface makes authentication UI testable without a live project.
abstract interface class AuthFlowService {
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> resendRegistrationCode(String email);
  Future<void> verifyEmailCode(String email, String token);
}

class VerificationConfigurationException implements Exception {
  const VerificationConfigurationException();
}

class SupabaseAuthFlowService implements AuthFlowService {
  const SupabaseAuthFlowService();

  @override
  Future<void> signIn(String email, String password) async {
    await SupabaseService.client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<void> register(String email, String password) async {
    final auth = SupabaseService.client.auth;
    final response = await auth.signUp(email: email, password: password);
    // With Confirm email enabled a new signup must not receive a session.
    // Supabase's server configuration is the actual enforcement boundary.
    if (response.session != null) {
      await auth.signOut(scope: SignOutScope.local);
      throw const VerificationConfigurationException();
    }
  }

  @override
  Future<void> resendRegistrationCode(String email) async {
    await SupabaseService.client.auth.resend(type: OtpType.signup, email: email);
  }

  @override
  Future<void> verifyEmailCode(String email, String token) async {
    final response = await SupabaseService.client.auth.verifyOTP(
      email: email, token: token, type: OtpType.email,
    );
    if (response.session == null) throw StateError('Verification did not create a session.');
  }
}
