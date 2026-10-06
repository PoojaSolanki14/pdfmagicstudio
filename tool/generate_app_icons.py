#!/usr/bin/env python3
"""Rebuild every launcher and notification icon from `icon.png`.

    python tool/generate_app_icons.py

Run it after replacing `icon.png` at the repository root. It overwrites the
Android mipmaps and drawables and the iOS app icon set, and
`test/release/app_icons_test.dart` checks the result.

Python rather than Dart, and no `flutter_launcher_icons`, for one reason: the
source here is a *finished* launcher icon — a red rounded square on white, with
a wordmark along the bottom edge — and the generic tools treat a source like
that as a rectangle to scale. That produces two specific defects, both of which
this script exists to avoid:

  * White corners. iOS masks the icon with its own superellipse, which is
    rounder than the artwork's corners, so scaling the source as-is leaves white
    slivers where the two curves disagree. Here the corners are filled with the
    artwork's own red so the icon is full bleed and the mask has nothing to
    expose.

  * A cropped wordmark. An Android adaptive icon may be masked to a circle only
    66dp across on a 108dp canvas. At the usual 72dp the ends of "SMART PDF
    TOOLS" fall outside it; the foreground is laid out at 68dp instead, which is
    the largest size at which the whole wordmark survives a circular mask.

Needs Pillow and numpy:  python -m pip install pillow numpy
"""

from __future__ import annotations

import json
import os
import sys

try:
    from PIL import Image, ImageDraw, ImageFilter
    import numpy as np
except ImportError:  # pragma: no cover - a setup problem, not a code path
    sys.exit('needs Pillow and numpy: python -m pip install pillow numpy')

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, 'icon.png')
ANDROID_RES = os.path.join(ROOT, 'android/app/src/main/res')
IOS_ICONS = os.path.join(
    ROOT, 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
)

# Density buckets, and what one dp is worth in each.
DENSITIES = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}

LEGACY_DP = 48       # pre-Android-8 launcher icon
ADAPTIVE_DP = 108    # adaptive icon canvas
FOREGROUND_DP = 68   # artwork within it; see the note above
NOTIFICATION_DP = 24 # status bar glyph


def cut_out(source: Image.Image) -> tuple[Image.Image, tuple[int, int, int]]:
    """Return the artwork with transparent corners, and its edge colour.

    The background is found by flooding inward from the four corners over
    near-white pixels rather than by testing whiteness directly — the document
    in the middle of this artwork is white too, and a threshold would punch a
    hole through it. Flooding cannot reach it: it is enclosed by red.
    """
    w, h = source.size
    a = np.asarray(source).astype(np.int16)
    near_white = (
        (a[:, :, 0] > 240) & (a[:, :, 1] > 240) & (a[:, :, 2] > 240)
    ).astype(np.uint8) * 255

    # `.copy()` is load-bearing. An image built straight from a numpy buffer
    # takes no drawing writes here — `floodfill` returns cleanly and the seed
    # pixel is unchanged, so the mask comes back empty and everything
    # downstream is quietly wrong rather than broken.
    flooded = Image.fromarray(near_white, 'L').copy()
    for seed in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        ImageDraw.floodfill(flooded, seed, 128, thresh=0)
    outside = np.asarray(flooded) == 128
    if not outside.any():
        sys.exit('found no background around the artwork — is icon.png '
                 'already full bleed? This script expects a logo on white.')

    outside_img = Image.fromarray((outside * 255).astype(np.uint8), 'L')
    # Grown a little so the anti-aliased fringe against the white goes with it;
    # left behind, it becomes a pale halo once the corners are filled with red.
    grown = outside_img.filter(ImageFilter.MaxFilter(7))
    alpha = Image.eval(grown, lambda v: 255 - v).filter(
        ImageFilter.GaussianBlur(1.2)
    )

    ring = (
        np.asarray(outside_img.filter(ImageFilter.MaxFilter(41))) > 128
    ) & (np.asarray(grown) <= 128)
    edge = tuple(int(v) for v in np.median(np.asarray(source)[ring], axis=0))

    art = source.convert('RGBA')
    art.putalpha(alpha)
    return art, edge


def save(image: Image.Image, path: str, *, palette: str = 'dither') -> int:
    """Write a PNG at one of three encodings.

    Launcher icons ship in every APK and every one of these is drawn at 48dp or
    less, where a 256-colour palette is indistinguishable from truecolour and
    around five times smaller. Which palette depends on what the image is:

      `dither`  artwork — the error diffusion hides banding across the gradient
                and the noise it adds costs little at this size.
      `flat`    the adaptive background — a smooth field, where dithering would
                add noise that both shows and defeats PNG's compression.
      `none`    the 1024px store listing artwork, which is not shipped in the
                binary and should not be approximated at all.
    """
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if palette == 'none':
        image.save(path, 'PNG', optimize=True, compress_level=9)
    else:
        method = Image.FASTOCTREE if image.mode == 'RGBA' else Image.MEDIANCUT
        dither = Image.FLOYDSTEINBERG if palette == 'dither' else Image.NONE
        image.quantize(colors=256, method=method, dither=dither).save(
            path, 'PNG', optimize=True, compress_level=9
        )
    return os.path.getsize(path)


def notification_glyph(size: int) -> Image.Image:
    """A page with a folded corner, white on transparency.

    Android draws the status-bar icon as a silhouette — every non-transparent
    pixel becomes white — so this cannot be the launcher icon, which would
    render as a solid block. Drawn at 8x and downsampled to keep the diagonal
    and the rounded corners clean at 24dp.
    """
    s = size * 8
    im = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x0, x1, y0, y1 = 0.19 * s, 0.81 * s, 0.08 * s, 0.92 * s
    fold = 0.26 * (x1 - x0)

    d.rounded_rectangle((x0, y0, x1, y1), radius=0.05 * s, fill=(255,) * 4)
    d.polygon([(x1 - fold, y0 - 1), (x1 + 1, y0 - 1), (x1 + 1, y0 + fold)],
              fill=(0, 0, 0, 0))
    d.polygon([(x1 - fold, y0), (x1, y0 + fold), (x1 - fold, y0 + fold)],
              fill=(255,) * 4)

    line = 0.055 * s
    for top, width in ((0.46, 0.60), (0.58, 0.60), (0.70, 0.42)):
        y = y0 + top * (y1 - y0)
        x = x0 + 0.12 * (x1 - x0)
        d.rounded_rectangle((x, y, x + width * (x1 - x0), y + line),
                            radius=line / 2, fill=(0, 0, 0, 0))
    return im.resize((size, size), Image.LANCZOS)


def adaptive_background(art: Image.Image, canvas: int, inner: int) -> Image.Image:
    """The artwork's edge colours pushed outward, then blurred smooth.

    A flat colour cannot match an artwork whose edge is darker at the corners
    than along the sides: the launcher's mask then cuts a visible arc where the
    foreground meets the field behind it. Walking scaled copies outward puts
    whatever colour sits at the foreground's edge immediately outside it, the
    whole way round. The blur is what removes the concentric ripples each copy
    leaves, and it costs nothing — the launcher only ever shows a thin band of
    this layer, so it needs the right colour, not detail.
    """
    bg = Image.new('RGBA', (canvas, canvas), (0, 0, 0, 0))
    for step in range(40, -1, -1):
        size = int(round(inner + (canvas * 1.45 - inner) * (step / 40)))
        bg.alpha_composite(
            art.resize((size, size), Image.LANCZOS), ((canvas - size) // 2,) * 2
        )
    return bg.convert('RGB').filter(ImageFilter.GaussianBlur(canvas / 14))


def main() -> None:
    source = Image.open(SOURCE).convert('RGB')
    if source.size[0] != source.size[1]:
        sys.exit(f'{SOURCE} must be square, got {source.size}')
    if source.size[0] < 1024:
        sys.exit(f'{SOURCE} should be at least 1024px, got {source.size[0]}')

    art, edge = cut_out(source)
    print(f'source {source.size[0]}px, edge colour #{edge[0]:02X}{edge[1]:02X}'
          f'{edge[2]:02X}')

    def full_bleed(size: int) -> Image.Image:
        """Artwork over its own edge colour: no corners for a mask to expose."""
        base = Image.new('RGB', art.size, edge)
        base.paste(art, (0, 0), art)
        return base.resize((size, size), Image.LANCZOS)

    total = 0

    for name, factor in DENSITIES.items():
        px = int(LEGACY_DP * factor)
        total += save(art.resize((px, px), Image.LANCZOS),
                      f'{ANDROID_RES}/mipmap-{name}/ic_launcher.png')

        circle = full_bleed(px).convert('RGBA')
        mask = Image.new('L', (px, px), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, px - 1, px - 1), fill=255)
        circle.putalpha(mask)
        total += save(circle, f'{ANDROID_RES}/mipmap-{name}/ic_launcher_round.png')

        canvas = int(ADAPTIVE_DP * factor)
        inner = int(round(FOREGROUND_DP * factor))
        foreground = Image.new('RGBA', (canvas, canvas), (0, 0, 0, 0))
        foreground.paste(art.resize((inner, inner), Image.LANCZOS),
                         ((canvas - inner) // 2,) * 2)
        total += save(foreground,
                      f'{ANDROID_RES}/drawable-{name}/ic_launcher_foreground.png')
        total += save(adaptive_background(art, canvas, inner),
                      f'{ANDROID_RES}/drawable-{name}/ic_launcher_background.png',
                      palette='flat')

        # Left unquantised: it is a two-tone silhouette a few kilobytes in size,
        # and its edges are the only thing it has.
        total += save(notification_glyph(int(NOTIFICATION_DP * factor)),
                      f'{ANDROID_RES}/drawable-{name}/ic_notification.png',
                      palette='none')

    print(f'Android: {len(DENSITIES) * 5} files, {total / 1024:.0f} KB')

    with open(f'{IOS_ICONS}/Contents.json', encoding='utf-8') as f:
        spec = json.load(f)
    wanted: dict[str, int] = {}
    for image in spec['images']:
        if 'filename' not in image:
            continue
        base = float(image['size'].split('x')[0])
        wanted[image['filename']] = int(
            round(base * float(image['scale'].rstrip('x')))
        )

    ios_total = 0
    for filename, px in sorted(wanted.items()):
        # Opaque, always: App Store validation rejects an icon with an alpha
        # channel, and it rejects it after the upload rather than at build time.
        # The 1024 stays truecolour — it is the store listing artwork.
        ios_total += save(full_bleed(px), f'{IOS_ICONS}/{filename}',
                          palette='dither' if px < 1024 else 'none')
    print(f'iOS: {len(wanted)} files, {ios_total / 1024:.0f} KB')


if __name__ == '__main__':
    main()
