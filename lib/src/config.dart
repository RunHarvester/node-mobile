/// The product site and support address shown in the app. Defaults are the real ones; a fork points them elsewhere
/// with `--dart-define=RH_SITE_URL=https://example.org --dart-define=RH_SUPPORT_EMAIL=help@example.org`.
const siteUrl = String.fromEnvironment('RH_SITE_URL', defaultValue: 'https://runharvester.com');
const supportEmail = String.fromEnvironment('RH_SUPPORT_EMAIL', defaultValue: 'support@runharvester.com');
