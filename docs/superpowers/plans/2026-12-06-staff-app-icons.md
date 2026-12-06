# Staff app icons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give each club's staff app its own icon (shared clipboard + white tick + club mark on the club accent) on the launcher, Android's launch moment and every in-app logo.

**Architecture:** One Pillow script renders every bitmap from the club marks and the colours already in `lib/tenant.dart`; Android resources per flavor pick them up; `TenantConfig.logo` points at the rendered in-app icon so `BrandLogo` changes everywhere without code-path changes. A Dart test pins the Android resources to the tenant colours and sizes.

**Tech Stack:** Python 3 + Pillow (generator, dev-only), Flutter/Dart tests, Android resources (adaptive icons, `values-v31` splash attributes).

**Spec:** `docs/superpowers/specs/2026-12-06-staff-app-icons-design.md`

## Global Constraints

- Colours come from `TenantConfig` only: owest ink `#1D2749` accent `#229BA8`; ryze ink `#032F39` accent `#F69F12`; kode ink `#234EA2` accent `#F26522`.
- Tick: white with an ink edge, in the board's top half; club mark in the bottom half; they never cross.
- Adaptive foreground is 108 dp; everything visible sits inside the central 66 dp circle.
- Densities: mdpi 1x, hdpi 1.5x, xhdpi 2x, xxhdpi 3x, xxxhdpi 4x.
- The club art `assets/tenants/<club>/<club>.png` stays as the generator's source.
- No iOS, no monochrome layer, no portal change.

## Review Focus

- Round launcher masks (Pixel circle, Samsung squircle): tick tip and clip must not be cut. Test: foreground alpha is zero outside the 66 dp circle.
- Android 7 (API 24–25) has no adaptive icons: legacy `ic_launcher.png` must still exist per density. Test: legacy files exist at 48 dp × density.
- Dark mode at launch: `values-night/styles.xml` must not fall back to white. Test: both `values` and `values-night` LaunchTheme use `@drawable/launch_background`, which uses `@color/launch_background`.
- A colour edited in `tenant.dart` but not re-rendered: Android colours drift from the app. Test: `ic_launcher_background` = accent and `launch_background` = ink per flavor.
- The 44 px header corner: the new icon must still fit `BrandLogo`'s box (square PNG). Test: the in-app icon is square, ≥ 384 px, transparent corners.

---

### Task 1: Generator, launcher icons and in-app logo

**Files:**
- Create: `tool/staff_icons.py`
- Create (generated): `android/app/src/<club>/res/mipmap-<d>/{ic_launcher,ic_launcher_foreground}.png`, `android/app/src/<club>/res/mipmap-anydpi-v26/ic_launcher.xml`, `android/app/src/<club>/res/values/colors.xml`, `assets/tenants/<club>/<club>_app_icon.png`, `tool/staff_icons_out/<club>-play-512.png`
- Modify: `lib/tenant.dart` (the three `logo:` values and the `logo` doc comment)
- Test: `test/launcher_icons_test.dart` (new), `test/tenant_test.dart` (logo path)

**Interfaces:**
- Produces: `python tool/staff_icons.py` (no args, run from `o_house_app/`) writes all files above; `colors.xml` defines `ic_launcher_background` (accent) and `launch_background` (ink); `drawable-<d>/launch_image.png` (112 dp, used by Task 2).

- [ ] **Step 1:** Write `test/launcher_icons_test.dart`: for each `Tenant.values` (flavor = `t.name`): `ic_launcher.xml` exists and names `@color/ic_launcher_background` and `@mipmap/ic_launcher_foreground`; per density the foreground PNG is `108*k` px and the legacy one `48*k` px (read width/height from the PNG IHDR bytes 16–23); the xxxhdpi foreground's alpha is 0 at every pixel farther than `33*4` px from centre (decode with `package:image` if already a dependency, else sample through `dart:ui` `instantiateImageCodec`); `colors.xml` values equal the tenant's accent and ink as `#RRGGBB`; `<club>_app_icon.png` is square, ≥ 384 px, corner pixel alpha 0.
- [ ] **Step 2:** Run `flutter test test/launcher_icons_test.dart`. Expected: FAIL (files missing).
- [ ] **Step 3:** Implement `tool/staff_icons.py` from the approved B+C white-tick geometry in `../design/staff-icons/concepts.py` (`_clipboard_tick`): `CLUBS` colours parsed from `lib/tenant.dart` (regex on each `TenantConfig` block), so they cannot drift; foreground = artwork without the accent ground, scaled to fit the 66 dp circle; legacy and in-app icon = full artwork with rounded transparent corners (radius 22 %); launch image = the in-app icon at 112 dp.
- [ ] **Step 4:** Point each `logo:` in `lib/tenant.dart` at `assets/tenants/<club>/<club>_app_icon.png`; update the doc comment (it is now the staff app icon, rendered by `tool/staff_icons.py`). Update `tenant_test.dart` if it hard-codes a path.
- [ ] **Step 5:** Run `python tool/staff_icons.py`, then `flutter test`. Expected: all pass.
- [ ] **Step 6:** Commit (`tool/`, `android/app/src/*/res`, `assets/tenants`, `lib/tenant.dart`, tests).

### Task 2: Android launch screen in the club's ink

**Files:**
- Modify: `android/app/src/main/res/drawable/launch_background.xml`, `drawable-v21/launch_background.xml`, `values/styles.xml`, `values-night/styles.xml`
- Create: `android/app/src/main/res/values-v31/styles.xml`, `values-night-v31/styles.xml`
- Test: `test/launcher_icons_test.dart` (extend)

**Interfaces:**
- Consumes: `@color/launch_background`, `@drawable/launch_image` from Task 1 (per flavor).

- [ ] **Step 1:** Add tests: both `launch_background.xml` files use `@color/launch_background` and `@drawable/launch_image`; `values`/`values-night` LaunchTheme and NormalTheme backgrounds don't use white or `?android:colorBackground`; both v31 files set `android:windowSplashScreenBackground` to `@color/launch_background`.
- [ ] **Step 2:** Run the test. Expected: FAIL.
- [ ] **Step 3:** Edit the XML: layer-list = colour item + centred `<bitmap android:gravity="center" android:src="@drawable/launch_image"/>`; NormalTheme window background `@color/launch_background`; v31 LaunchTheme adds `windowSplashScreenBackground` (system draws the adaptive icon).
- [ ] **Step 4:** Run `flutter test`. Expected: PASS.
- [ ] **Step 5:** Commit.

### Task 3: Docs and on-device check

**Files:**
- Modify: `CLAUDE.md` (§10 Icon column, §10 "Assets" line), `../CLAUDE.md` (open decision "own icons" → decided 6 Dec)

- [ ] **Step 1:** Update both docs.
- [ ] **Step 2:** `flutter analyze` clean; `flutter test` green.
- [ ] **Step 3:** From the Terminal panel (Gradle can't run from Claude's command tool): build a debug APK per flavor; on a connected phone install `owest` and check launcher, launch moment, splash, Login header, Home/Profile corner. Expected: the new icon everywhere, no white flash.
- [ ] **Step 4:** Commit.
