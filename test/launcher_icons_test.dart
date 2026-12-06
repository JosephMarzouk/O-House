import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:o_house/tenant.dart';
import 'package:o_house/theme.dart';

/// The staff app's icon (clipboard + tick + club mark, 6 Dec 2026), as the
/// Android build and the app ship it. Every bitmap here is rendered by
/// `tool/staff_icons.py` from `assets/tenants/<club>/<club>.png` and the
/// colours in tenant.dart; these tests catch a colour edited in one place
/// and not re-rendered, a size Android would rescale, and a mark that a
/// round launcher would crop. Spec: docs/superpowers/specs/2026-12-06-*.
const densities = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};

String res(Tenant t, String path) => 'android/app/src/${t.name}/res/$path';

/// Width and height from a PNG's IHDR chunk (bytes 16–23, big-endian).
(int, int) pngSize(String path) {
  final b = ByteData.sublistView(File(path).readAsBytesSync());
  return (b.getUint32(16), b.getUint32(20));
}

String hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

Future<(int, int, Uint8List)> rgba(WidgetTester tester, String path) async {
  return (await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    return (image.width, image.height, data!.buffer.asUint8List());
  }))!;
}

void main() {
  // Decided 18 Oct (F-10): Android 8+ for the store release. Flutter's own
  // default is 24 (Android 7), so the build must say 26 itself.
  test('the app needs Android 8 (API 26) or later', () {
    expect(File('android/app/build.gradle.kts').readAsStringSync(), contains('minSdk = 26'));
  });

  // Android draws a notification's small icon from its alpha alone, filled
  // white: the colour launcher icon came out as a plain white square, so a
  // push didn't say which app it was from (6 Dec).
  group('status bar icon for pushes', () {
    String main(String path) => 'android/app/src/main/res/$path';

    test('exists at 24 dp in every density', () {
      densities.forEach((d, k) {
        expect(pngSize(main('drawable-$d/ic_stat_notify.png')),
            ((24 * k).round(), (24 * k).round()), reason: d);
      });
    });

    testWidgets('is white on transparent: Android uses only its shape', (tester) async {
      final (w, h, px) = await rgba(tester, main('drawable-xxxhdpi/ic_stat_notify.png'));
      var opaque = 0, coloured = 0;
      for (var i = 0; i < w * h; i++) {
        if (px[i * 4 + 3] == 0) continue;
        opaque++;
        if (px[i * 4] < 250 || px[i * 4 + 1] < 250 || px[i * 4 + 2] < 250) coloured++;
      }
      expect(coloured, 0);
      expect(opaque, greaterThan(w * h ~/ 8), reason: 'a visible shape, not an empty file');
      expect(px[3], 0, reason: 'corners stay transparent');
    });

    test('Firebase uses it, tinted with the club accent', () {
      final s = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(s, contains('android:name="com.google.firebase.messaging.default_notification_icon"'));
      expect(s, contains('android:resource="@drawable/ic_stat_notify"'));
      expect(s, contains('android:name="com.google.firebase.messaging.default_notification_color"'));
      expect(s, contains('android:resource="@color/ic_launcher_background"'));
    });
  });

  group('Android launch screen: the club\'s ink and icon, never white', () {
    String main(String path) => File('android/app/src/main/res/$path').readAsStringSync();

    test('the launch drawable is the club colour with the icon centred', () {
      for (final f in ['drawable/launch_background.xml', 'drawable-v21/launch_background.xml']) {
        final s = main(f);
        expect(s, contains('@color/launch_background'), reason: f);
        expect(s, contains('@drawable/launch_image'), reason: f);
        expect(s, isNot(contains('@android:color/white')), reason: f);
      }
    });

    test('light and dark themes both open on it', () {
      for (final f in ['values/styles.xml', 'values-night/styles.xml']) {
        expect(main(f),
            contains('<item name="android:windowBackground">@drawable/launch_background</item>'),
            reason: f);
      }
    });

    // Behind Flutter while the app runs (NormalTheme) the window shows through
    // on surface changes: back from the camera, the keyboard resizing Login.
    // The ink there flashed over the paper screens (final review, 6 Dec), the
    // OS default flashed white in dark mode: it is the app's own paper.
    test('behind the running app the window is the app\'s paper, not the ink', () {
      for (final f in ['values/styles.xml', 'values-night/styles.xml']) {
        final s = main(f);
        expect(s, contains('<item name="android:windowBackground">@color/window_background</item>'),
            reason: '$f NormalTheme');
        expect(s, isNot(contains('@color/launch_background</item>')), reason: f);
      }
      expect(main('values/colors.xml'),
          contains('<color name="window_background">${hex(AppColors.paper)}</color>'));
    });

    test('Android 12+ draws its own splash: the same ink behind the icon', () {
      for (final f in ['values-v31/styles.xml', 'values-night-v31/styles.xml']) {
        expect(main(f),
            contains('<item name="android:windowSplashScreenBackground">@color/launch_background</item>'),
            reason: f);
      }
    });
  });

  for (final t in Tenant.values) {
    final c = tenantConfigs[t]!;

    group('${t.name} launcher icon', () {
      test('is an adaptive icon: foreground on the accent colour', () {
        final xml = File(res(t, 'mipmap-anydpi-v26/ic_launcher.xml'));
        expect(xml.existsSync(), isTrue);
        final s = xml.readAsStringSync();
        expect(s, contains('@color/ic_launcher_background'));
        expect(s, contains('@mipmap/ic_launcher_foreground'));
      });

      test('has every density at the size Android expects', () {
        densities.forEach((d, k) {
          expect(pngSize(res(t, 'mipmap-$d/ic_launcher_foreground.png')),
              ((108 * k).round(), (108 * k).round()), reason: '$d foreground');
          // The legacy icon stays for tools that ask for a plain one (minSdk 26).
          expect(pngSize(res(t, 'mipmap-$d/ic_launcher.png')),
              ((48 * k).round(), (48 * k).round()), reason: '$d legacy');
          expect(pngSize(res(t, 'drawable-$d/launch_image.png')),
              ((112 * k).round(), (112 * k).round()), reason: '$d launch image');
        });
      });

      test('Android colours are the club\'s own (accent behind, ink at launch)', () {
        final s = File(res(t, 'values/colors.xml')).readAsStringSync();
        expect(s, contains('<color name="ic_launcher_background">${hex(c.accent)}</color>'));
        expect(s, contains('<color name="launch_background">${hex(c.ink)}</color>'));
      });

      testWidgets('nothing sits outside the 66 dp circle a launcher keeps',
          (tester) async {
        final (w, h, px) =
            await rgba(tester, res(t, 'mipmap-xxxhdpi/ic_launcher_foreground.png'));
        final r = 33 * w / 108; // 66 dp of the 108 dp canvas
        var outside = 0;
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final dx = x + .5 - w / 2, dy = y + .5 - h / 2;
            if (sqrt(dx * dx + dy * dy) > r && px[(y * w + x) * 4 + 3] > 8) outside++;
          }
        }
        expect(outside, 0);
      });

      testWidgets('the in-app icon is square, sharp enough, rounded corners',
          (tester) async {
        expect(c.logo, 'assets/tenants/${t.name}/${t.name}_app_icon.png');
        final (w, h, px) = await rgba(tester, c.logo);
        expect(w, h);
        expect(w, greaterThanOrEqualTo(384));
        expect(px[3], 0, reason: 'top-left corner is transparent');
      });
    });
  }
}
