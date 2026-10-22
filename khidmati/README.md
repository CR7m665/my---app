# khidmati

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Google sign-in

Google sign-in uses Supabase Auth OAuth. No phone number, SMS provider, or
Google Sign-In client secret in the app is required.

1. In Supabase, open **Authentication → Sign In / Providers → Google**, enable
   Google, and enter the OAuth Web client ID and client secret from Google
   Cloud.
2. In Google Cloud, add this authorized redirect URI to the OAuth Web client:
   `https://ghzvzlijmvojjwasslpp.supabase.co/auth/v1/callback`
3. In Supabase **Authentication → URL Configuration → Redirect URLs**, allow:
   - `khidmati://login-callback` for Android and iOS.
   - `http://localhost:8080/**` and `http://localhost:8081/**` for local web
     testing.
   - The deployed web app URL when hosting the web build.

Keep the Google client secret in Supabase Dashboard only. The app uses the
publishable Supabase key and the registered redirect URLs.
