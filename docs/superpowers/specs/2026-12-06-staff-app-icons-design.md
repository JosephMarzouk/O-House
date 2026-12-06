# Staff app icons: clipboard + tick + club mark (6 Dec 2026)

Short design, approved in conversation.

## Why

The staff apps reused the members' app icons (O West, RYZE) or something very
close (KODE's K on blue), so a phone with both apps showed the same icon twice.
Each staff app must differ from the other clubs' staff apps and from its own
club's members' app.

## Goals / non-goals

- Goal: one shared product mark across clubs (the clipboard), the club's own mark
  inside it, the club's colours around it.
- Goal: the same icon on the Android launcher, Android's launch moment, the app's
  splash, Login's header, and the Home / Profile header corners.
- Non-goal: iOS (no iOS build yet), the portal's favicon, Play listing artwork beyond
  the 512 px icon, Android 13 themed (monochrome) icons.
- Anti-goal: a mark that crops badly on round launchers, or a tick that cuts through
  the club mark.

## Approaches considered

- A, badge: the members' icon plus a small checkbox badge. Too close to the members'
  icon at home-screen size. Rejected.
- B, clipboard: a shared white clipboard holding the club mark on the club's accent.
- C, checkbox frame: the club mark in a checkbox whose tick breaks out of it. The
  tick crossed the mark. Rejected on its own.
- **Picked: B with C's tick, white with an ink edge.** Clipboard = product, club mark =
  club, accent ground = clearly not the members' app. An accent tick was rejected: on
  an accent ground it relies entirely on its white edge.
- For the in-app logo: (a) the new icon on splash + Login only, crossfading to the club
  logo in Home's corner, vs **(b) the new icon everywhere the logo appears (picked)**.
  The literal logo glide in `home_header.dart` stays one widget.

## Design

- **Artwork:** accent background; white-outlined ink clipboard with a white clip; the
  club's mark (`assets/tenants/<club>/<club>.png`, unchanged) in the board's bottom
  half; a white tick with an ink edge in the top half, its tip past the board's right
  edge. Club colours from `TenantConfig` (`ink`, `accent`).
- **Generator:** `tool/staff_icons.py` (Pillow) renders everything below from the
  club marks and colours, so a new club or a new mark is one re-run.
- **Android launcher:** adaptive icon per flavor (`mipmap-anydpi-v26/ic_launcher.xml`,
  `ic_launcher_foreground.png` at 108 dp, background `@color/ic_launcher_background` =
  accent), the composition scaled into the 66 dp safe circle so no launcher mask cuts
  the tick; legacy `ic_launcher.png` (48 dp) for Android below 8.
- **Android launch:** `LaunchTheme` shows the club's ink with the icon centred
  (`launch_background.xml`, per-flavor `@color/launch_background` and
  `drawable-*/launch_image.png`) instead of white; on Android 12+ `values-v31` sets
  `windowSplashScreenBackground` to the same ink and the system draws the adaptive icon.
- **In app:** `TenantConfig.logo` points at the rendered icon
  (`assets/tenants/<club>/<club>_app_icon.png`, transparent rounded corners); every
  `BrandLogo` (splash, Login, Home and Profile corners) shows it with no code-path change.
- **Play listing:** a 512 px PNG per club, not shipped in the app.

## Left to the builder

Exact pixel geometry, corner radius of the in-app icon, density list, file names.
