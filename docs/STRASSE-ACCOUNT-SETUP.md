# Strasse account setup

StrasseBrowser uses Supabase Auth as the Strasse account identity. Google is an OAuth sign-in provider; the stable Supabase user UUID is the account identifier shared by Strasse apps.

## Supabase Auth redirect

In the Supabase Dashboard for project `Pyramid888`:

1. Open **Authentication → URL Configuration**.
2. Add `http://127.0.0.1:43829/auth-callback` to **Redirect URLs**. This loopback callback is used by the Windows desktop build.
3. Under **Authentication → Sign In / Providers → Google**, keep Google enabled and configure the Google OAuth client ID and client secret on the Supabase server.

On Android and iOS, StrasseBrowser uses the native Google Sign-In SDK and sends the ID token to Supabase Auth. On Windows, it uses browser-based OAuth PKCE with a local loopback callback at `127.0.0.1:43829`; the running app receives the code without launching a second instance. The Google client secret must stay in Supabase's provider configuration. Do not add it to Flutter code, app assets, GitHub Actions variables embedded in a build, or the Windows installer.

## Account and sync data

- `public.strasse_accounts` stores the display name and avatar for each authenticated Strasse user. RLS restricts each row to its owner.
- `public.sync_items` stores encrypted StrasseBrowser sync chunks under `kind = 'browser'`. Existing Strasse Maps kinds remain unchanged.
- The sync passphrase is separate from the Google login. It derives the local AES-256-GCM key and must be identical on each device. The plaintext passphrase and encryption key are never sent to Supabase.
