/// Supabase project "english-app". The publishable key is meant to ship in
/// the app: what a user may read or change is decided by RLS on the server.
const supabaseUrl = 'https://YOUR-PROJECT-REF.supabase.co';
const supabasePublishableKey = 'YOUR_SUPABASE_PUBLISHABLE_KEY';

/// Centers hand out plain logins ("madina"); Supabase Auth needs an email,
/// so the app appends this domain. No mail is ever sent to it.
const loginEmailDomain = 'login.english-app.local';

String loginToEmail(String login) {
  final l = login.trim().toLowerCase();
  return l.contains('@') ? l : '$l@$loginEmailDomain';
}
