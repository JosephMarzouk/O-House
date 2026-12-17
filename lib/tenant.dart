import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Every club has its own app — its own package name, name, icon, colours
/// and logo, backed by its own Supabase project behind the API — built from
/// this one codebase. The same tenant
/// method as the members' app: an Android flavor per club for the native
/// identity, and a [TenantConfig] entry here for everything Dart needs.
///
///     flutter run --flavor owest --dart-define=TENANT_NAME=OWEST --dart-define=ENVIRONMENT=dev
///
/// The tenant comes from the flavor itself (Flutter's [appFlavor]), so the
/// two can never disagree. TENANT_NAME is accepted for the members' app's CI
/// conventions and must match; nothing ever silently defaults to a club.
enum Tenant { owest, ryze, kode }

/// Only public values. The app never talks to Supabase: sign-in and every
/// read and write go through the O House API, which holds each club's
/// Supabase URL and keys (its CLUBS registry). Nothing of Supabase ships here.
class TenantConfig {
  const TenantConfig({
    required this.clubSlug,
    required this.appNameEn,
    required this.appNameAr,
    required this.clubNameEn,
    required this.clubNameAr,
    required this.ink,
    required this.accent,
    required this.accentDark,
    required this.accentTint,
    required this.onAccent,
    required this.logo,
    required this.apiUrl,
  });

  /// The API registry key, sent as `X-Club` on every call.
  final String clubSlug;

  /// This club's deployed API (https), the one a release build talks to.
  /// Each club runs its own Railway project with its own API (decided
  /// 19 Oct: one Railway per club), so this is per club, not one URL for all.
  /// Set it to the club's API domain once its Railway project exists.
  final String apiUrl;
  final String appNameEn;
  final String appNameAr;
  final String clubNameEn;
  final String clubNameAr;

  /// Brand colours: the header ink and the accent family. Magenta (alarms)
  /// and the neutrals are shared by every club (theme.dart).
  ///
  /// Taken from the members' app palettes (br-clubs-mobile-app colors.dart)
  /// by one rule, so a new club is a lookup, not a design job:
  ///   ink        = primary 500
  ///   accent     = secondary 500
  ///   accentDark = the lightest secondary shade from 600 that reaches 4.5:1
  ///                on paper (it carries text)
  ///   accentTint = secondary 50
  ///   onAccent   = text on an accent fill: white unless that is under 3:1
  ///                (RYZE's orange is 2.1:1 with white), then ink.
  /// tenant_test.dart checks the contrasts for every club.
  final Color ink;
  final Color accent;
  final Color accentDark;
  final Color accentTint;
  final Color onAccent;

  /// The staff app's icon (clipboard + tick + the club's mark, 6 Dec 2026),
  /// the same picture as the launcher icon: `BrandLogo` shows it on the
  /// splash, Login and the Home / Profile header corner. Rendered with the
  /// Android icons by `tool/staff_icons.py` from the club's own mark,
  /// `assets/tenants/<tenant>/<tenant>.png`, which is never shown on its own
  /// any more. A separate icon from the members' app on purpose: a phone with
  /// both showed the same icon twice.
  final String logo;

  String appName(String languageCode) => languageCode == 'ar' ? appNameAr : appNameEn;
  String clubName(String languageCode) =>
      languageCode == 'ar' ? clubNameAr : clubNameEn;
}

/// The Railway test project's API, which serves all three clubs during the
/// pilot (from 20 Oct 2026; RYZE and KODE through CLUB_ALIASES on O House's
/// database).
/// ponytail: every club points here until its own Railway project is up; then
/// replace that club's `apiUrl` with its own domain and build its app again.
const pilotApiUrl = 'https://o-house-api-production.up.railway.app';

const tenantConfigs = {
  Tenant.owest: TenantConfig(
    clubSlug: 'ohouse',
    appNameEn: 'O-House',
    appNameAr: 'أو هاوس',
    clubNameEn: 'O West Sports Club',
    clubNameAr: 'نادي أو ويست الرياضي',
    ink: Color(0xFF1D2749),
    accent: Color(0xFF229BA8),
    accentDark: Color(0xFF17717E),
    accentTint: Color(0xFFE5F4F5),
    onAccent: Color(0xFFFFFFFF),
    logo: 'assets/tenants/owest/owest_app_icon.png',
    apiUrl: pilotApiUrl, // TODO(club railway): O West's own API domain
  ),
  // R-House and K-House are the official names (6 Dec), for the app and the club.
  Tenant.ryze: TenantConfig(
    clubSlug: 'ryze',
    appNameEn: 'R-House',
    appNameAr: 'ار-هاوس',
    clubNameEn: 'R-House',
    clubNameAr: 'ار-هاوس',
    ink: Color(0xFF032F39),
    accent: Color(0xFFF69F12),
    accentDark: Color(0xFF87680A),
    accentTint: Color(0xFFF9F6ED),
    onAccent: Color(0xFF032F39),
    logo: 'assets/tenants/ryze/ryze_app_icon.png',
    // R-House's own Railway (project r-house on RYZE's account), live 17 Dec.
    apiUrl: 'https://o-house-api-production-c9a2ff9e.up.railway.app',
  ),
  Tenant.kode: TenantConfig(
    clubSlug: 'kode',
    appNameEn: 'K-House',
    appNameAr: 'ك-هاوس',
    clubNameEn: 'K-House',
    clubNameAr: 'ك-هاوس',
    ink: Color(0xFF234EA2),
    accent: Color(0xFFF26522),
    accentDark: Color(0xFFB34C1A),
    accentTint: Color(0xFFFDEBE1),
    onAccent: Color(0xFFFFFFFF),
    logo: 'assets/tenants/kode/kode_app_icon.png',
    // K-House's own Railway (project k-house on KODE's account), live 14 Dec.
    apiUrl: 'https://o-house-api-production-4a83cdd3.up.railway.app',
  ),
};

/// The flavor, checked against TENANT_NAME when that is given. Throws on a
/// missing or unknown flavor, or a mismatch. Pure, unit-tested.
Tenant resolveTenant(String? flavor, String tenantName) {
  final byName = {for (final t in Tenant.values) t.name: t};
  final t = byName[flavor?.toLowerCase()];
  if (t == null) {
    throw StateError(
      'Unknown or missing flavor "$flavor". Build with --flavor '
      '${Tenant.values.map((t) => t.name).join('|')}.',
    );
  }
  if (tenantName.isNotEmpty && tenantName.toLowerCase() != t.name) {
    throw StateError('TENANT_NAME=$tenantName does not match --flavor $flavor.');
  }
  return t;
}

/// Tests have no flavor; test/flutter_test_config.dart sets this first.
@visibleForTesting
Tenant? debugTenant;

final Tenant currentTenant =
    debugTenant ??
    resolveTenant(appFlavor, const String.fromEnvironment('TENANT_NAME'));

TenantConfig get tenant => tenantConfigs[currentTenant]!;

/// `dev` or `prod` (the ENVIRONMENT dart-define). A release build defaults to
/// prod, so a store or pilot APK built without defines can never point at
/// this computer (F-08); debug builds still default to dev.
const environment = String.fromEnvironment('ENVIRONMENT', defaultValue: kReleaseMode ? 'prod' : 'dev');

/// ENVIRONMENT=dev → the API on this computer, reached over USB: run
/// `adb reverse tcp:4000 tcp:4000` once per connection (a phone or the
/// emulator alike; tool/run_dev.ps1 does it). prod → this club's deployed
/// API ([TenantConfig.apiUrl]). API_URL overrides either.
String get apiBaseUrl => resolveApiUrl(
      environment: environment,
      override: const String.fromEnvironment('API_URL'),
      release: kReleaseMode,
      prodUrl: tenant.apiUrl,
    );

/// Pure, so the rules are tested without a release build. A release build
/// talks HTTPS only: staff passwords and tokens never go out in clear.
@visibleForTesting
String resolveApiUrl({
  required String environment,
  required String override,
  required bool release,
  required String prodUrl,
}) {
  final url = override.isNotEmpty
      ? override
      : switch (environment) {
          'dev' => 'http://127.0.0.1:4000',
          'prod' => prodUrl,
          _ => throw StateError('ENVIRONMENT must be dev or prod, not "$environment".'),
        };
  if (release && !url.startsWith('https://')) {
    throw StateError('A release build must use an https API, not "$url".');
  }
  return url;
}
