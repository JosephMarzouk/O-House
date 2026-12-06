"""Renders the staff app's icon for every club (6 Dec 2026).

    python tool/staff_icons.py        # from o_house_app/, needs Pillow

The icon: a white-outlined clipboard (the same for every club, the product
mark) holding the club's own mark in its bottom half, a white tick with an
ink edge in its top half breaking out past the board's right edge, all on the
club's accent colour. Picked over a corner badge (too close to the members'
icon at home-screen size) and a checkbox frame (its tick crossed the mark):
docs/superpowers/specs/2026-12-06-staff-app-icons-design.md.

Inputs, so nothing can drift: the club marks `assets/tenants/<club>/<club>.png`
and the `ink` / `accent` colours read out of lib/tenant.dart. A new club or a
new mark is one re-run; test/launcher_icons_test.dart fails until you do.

Writes, per club:
  android/app/src/<club>/res/mipmap-<d>/ic_launcher_foreground.png   108 dp, adaptive
  android/app/src/<club>/res/mipmap-<d>/ic_launcher.png              48 dp, Android 7
  android/app/src/<club>/res/mipmap-anydpi-v26/ic_launcher.xml
  android/app/src/<club>/res/drawable-<d>/launch_image.png           112 dp, launch screen
  android/app/src/<club>/res/values/colors.xml   ic_launcher_background, launch_background
  assets/tenants/<club>/<club>_app_icon.png       the in-app logo (BrandLogo)
  tool/staff_icons_out/<club>-play-512.png        the Play listing icon (not shipped)
and once for every club:
  android/app/src/main/res/drawable-<d>/ic_stat_notify.png  24 dp, the push icon
"""
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw

APP = Path(__file__).resolve().parents[1]
DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}
WHITE = "#FFFFFF"
G = 768          # the design grid every coordinate below is written in
SS = 2048        # rendered at this, then scaled down (smooth edges)


def club_colours() -> dict[str, dict[str, str]]:
    """{club: {ink, accent}} parsed from lib/tenant.dart's tenantConfigs."""
    src = (APP / "lib/tenant.dart").read_text(encoding="utf-8")
    clubs = {}
    for m in re.finditer(r"Tenant\.(\w+): TenantConfig\((.*?)\n  \),", src, re.S):
        body = m.group(2)
        colour = lambda k: "#" + re.search(rf"\b{k}: Color\(0xFF([0-9A-Fa-f]{{6}})\)", body).group(1).upper()
        clubs[m.group(1)] = {"ink": colour("ink"), "accent": colour("accent")}
    if not clubs:
        raise SystemExit("no TenantConfig found in lib/tenant.dart")
    return clubs


def club_mark(club: str) -> Image.Image:
    im = Image.open(APP / f"assets/tenants/{club}/{club}.png").convert("RGBA")
    return im.crop(im.getbbox())


def artwork(club: str, ink: str, accent: str) -> Image.Image:
    """The clipboard, mark and tick on a transparent SS×SS canvas (no ground)."""
    k = SS / G
    p = lambda *v: tuple(round(x * k) for x in v)
    im = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle(p(150, 150, 560, 650), radius=round(56 * k), fill=ink,
                        outline=WHITE, width=round(22 * k))
    d.rounded_rectangle(p(260, 108, 450, 196), radius=round(30 * k), fill=WHITE)
    d.ellipse(p(335, 128, 375, 168), fill=accent)

    # The mark owns the board's bottom half and the tick its top half: they
    # never cross (a first draft ran the tick through the O and the K).
    x0, y0, x1, y1 = p(200, 405, 510, 615)
    m = club_mark(club)
    r = min((x1 - x0) / m.width, (y1 - y0) / m.height)
    m = m.resize((round(m.width * r), round(m.height * r)), Image.LANCZOS)
    im.alpha_composite(m, (x0 + (x1 - x0 - m.width) // 2, y0 + (y1 - y0 - m.height) // 2))

    pts = [p(300, 275), p(380, 355), p(630, 120)]
    for width, fill in ((92, ink), (56, WHITE)):  # ink edge, then the white tick
        w = round(width * k)
        d.line(pts, fill=fill, width=w, joint="curve")
        for x, y in (pts[0], pts[-1]):
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=fill)
    return im


def notify_icon() -> Image.Image:
    """The status bar / notification small icon, SS×SS: the clipboard and tick
    as a white silhouette on transparent. Android draws a small icon from its
    alpha alone, so the club mark (colour artwork) has no place in it; the shape
    is the same for every club, and the manifest tints it with the club accent
    where Android shows colour."""
    k = SS / G
    p = lambda *v: tuple(round(x * k) for x in v)
    mask = Image.new("L", (SS, SS), 0)
    d = ImageDraw.Draw(mask)
    # Heavier strokes than the launcher artwork: it is shown at 24 dp.
    d.rounded_rectangle(p(150, 170, 560, 650), radius=round(70 * k), outline=255, width=round(64 * k))
    d.rounded_rectangle(p(250, 100, 460, 215), radius=round(36 * k), fill=255)
    pts = [p(290, 400), p(390, 500), p(650, 175)]
    for width, fill in ((190, 0), (90, 255)):  # cut a gap round the tick, then the tick
        w = round(width * k)
        d.line(pts, fill=fill, width=w, joint="curve")
        for x, y in (pts[0], pts[-1]):
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=fill)
    icon = Image.new("RGBA", (SS, SS), (255, 255, 255, 0))
    icon.putalpha(mask)
    return icon


def recentre(art: Image.Image, size: int, *, radius_frac=None, box_frac=None) -> Image.Image:
    """The artwork centred on a size×size transparent canvas, scaled so its
    farthest opaque pixel sits at radius_frac·size from the centre (adaptive
    icons: launchers crop to a circle) or its bounding box fills box_frac·size."""
    bbox = art.getbbox()
    a = art.crop(bbox)
    if radius_frac is not None:
        alpha = a.getchannel("A").resize((a.width // 8, a.height // 8))
        cx, cy = alpha.width / 2, alpha.height / 2
        far = max(math.hypot(x + .5 - cx, y + .5 - cy)
                  for y in range(alpha.height) for x in range(alpha.width)
                  if alpha.getpixel((x, y)) > 8) * 8 + 8
        scale = radius_frac * size / far
    else:
        scale = box_frac * size / max(a.width, a.height)
    a = a.resize((max(1, round(a.width * scale)), max(1, round(a.height * scale))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(a, ((size - a.width) // 2, (size - a.height) // 2))
    return out


def full_icon(art: Image.Image, accent: str, size: int, *, rounded: bool) -> Image.Image:
    """The artwork on the accent ground: a rounded square (in-app, legacy,
    launch) or the full square Google Play masks itself."""
    ground = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    gd = ImageDraw.Draw(ground)
    if rounded:
        gd.rounded_rectangle((0, 0, SS - 1, SS - 1), radius=round(SS * .22), fill=accent)
    else:
        gd.rectangle((0, 0, SS, SS), fill=accent)
    ground.alpha_composite(recentre(art, SS, box_frac=.80))
    return ground.resize((size, size), Image.LANCZOS)


ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Rendered by tool/staff_icons.py: don't edit by hand. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""

COLORS_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Rendered by tool/staff_icons.py from lib/tenant.dart: don't edit by hand. -->
<resources>
    <!-- The adaptive icon's back layer: the club's accent. -->
    <color name="ic_launcher_background">{accent}</color>
    <!-- Android's launch screen and the window behind Flutter: the club's ink,
         the colour the app's own splash opens on, so there is no white flash. -->
    <color name="launch_background">{ink}</color>
</resources>
"""


def write(path: Path, im: Image.Image | None = None, text: str | None = None):
    path.parent.mkdir(parents=True, exist_ok=True)
    if im is not None:
        im.save(path, optimize=True)
    else:
        path.write_text(text, encoding="utf-8", newline="\n")
    print(path.relative_to(APP))


def main():
    # One status bar icon for every club (main source set): 24 dp, 2 dp margin.
    notify = recentre(notify_icon(), SS, box_frac=20 / 24)
    for d, k in DENSITIES.items():
        small = notify.resize((round(24 * k),) * 2, Image.LANCZOS)
        # Resizing blends edge colours with the transparent ground: put them
        # back to pure white, the alpha alone carries the shape.
        white = Image.new("RGBA", small.size, (255, 255, 255, 0))
        white.putalpha(small.getchannel("A"))
        write(APP / f"android/app/src/main/res/drawable-{d}/ic_stat_notify.png", white)
    for club, c in club_colours().items():
        res = APP / f"android/app/src/{club}/res"
        art = artwork(club, c["ink"], c["accent"])
        # 32 of the 33 dp a launcher always keeps: a hair of margin.
        fg = recentre(art, SS, radius_frac=32 / 108)
        rounded = full_icon(art, c["accent"], SS, rounded=True)
        for d, k in DENSITIES.items():
            write(res / f"mipmap-{d}/ic_launcher_foreground.png",
                  fg.resize((round(108 * k),) * 2, Image.LANCZOS))
            write(res / f"mipmap-{d}/ic_launcher.png",
                  rounded.resize((round(48 * k),) * 2, Image.LANCZOS))
            write(res / f"drawable-{d}/launch_image.png",
                  rounded.resize((round(112 * k),) * 2, Image.LANCZOS))
        write(res / "mipmap-anydpi-v26/ic_launcher.xml", text=ADAPTIVE_XML)
        write(res / "values/colors.xml", text=COLORS_XML.format(**c))
        write(APP / f"assets/tenants/{club}/{club}_app_icon.png",
              rounded.resize((512, 512), Image.LANCZOS))
        write(APP / f"tool/staff_icons_out/{club}-play-512.png",
              full_icon(art, c["accent"], 512, rounded=False).convert("RGB"))


if __name__ == "__main__":
    main()
