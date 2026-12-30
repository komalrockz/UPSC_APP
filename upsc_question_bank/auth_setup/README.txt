MPSC PYQ Mantra — Email verification setup

Before testing registration, in the SAME Supabase project used by the APK:
1. Authentication > Sign In / Providers > Email: enable Confirm email.
   Keep the Email provider and new user signups enabled. Save changes.
2. Authentication > Email Templates > Confirm signup:
   Back up the existing template.
   Subject: MPSC PYQ Mantra verification code
   Paste the entire HTML from confirm_signup.html into the template body and save.
3. Authentication > Email Templates > Magic Link:
   Back up the existing template.
   Subject: MPSC PYQ Mantra sign-in code
   Paste the entire HTML from magic_link.html into the template body and save.
4. Keep email OTP length at six digits if the dashboard exposes a length setting.
   The app expects exactly six digits. Do not remove the {{ .Token }} expression.
5. Configure custom SMTP before testing with real students. Supabase's default SMTP
   restricts recipients to organization/team addresses and is not for production.
6. Use a fresh email address to register and confirm. Test wrong code, expired code,
   resend, password sign-in, existing-user email-code sign-in and both theme modes.

Changes to email templates are project-wide. If another app relies on clickable
confirmation or magic links for this same project, assess that integration before
replacing the templates. These templates use manual codes, not links.
Existing confirmed accounts stay confirmed. There is no SQL migration.
This is signup verification and optional passwordless sign-in, not two-factor auth.
