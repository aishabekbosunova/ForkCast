"""Draws the Forkcast icon: a white fork in front of a rising sun.

Usage: py tool/make_icon.py assets/icon   then   dart run flutter_launcher_icons
"""
import sys, math
from PIL import Image, ImageDraw

out = sys.argv[1]
CORAL = (229, 83, 61, 255)   # AppTheme.seed
SUN = (255, 205, 112, 255)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)
S = 4096  # drawn large, scaled down for smooth edges


def glyph(height, sun_color):
    """The glyph, centred, `height` = share of the canvas it fills."""
    im = Image.new('RGBA', (S, S), CLEAR)
    d = ImageDraw.Draw(im)
    u = height * S / 111            # the glyph is 111 units high
    cx, top = S / 2, S / 2 - 48.5 * u

    # Sun with twelve short rays, behind the tines.
    sx, sy, r = cx, top + 30 * u, 24 * u
    for i in range(12):
        a = math.radians(i * 30)
        p1 = (sx + math.cos(a) * (r + 5 * u), sy + math.sin(a) * (r + 5 * u))
        p2 = (sx + math.cos(a) * (r + 13 * u), sy + math.sin(a) * (r + 13 * u))
        d.line([p1, p2], fill=sun_color, width=int(4.5 * u))
    d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=sun_color)

    # Fork parts: four tines, the head, a tapering neck, the handle.
    tw, gap, tl = 4.6 * u, 3.4 * u, 26 * u
    total = 4 * tw + 3 * gap
    x0, ty = cx - total / 2, top + 12 * u
    tines = [(x0 + i * (tw + gap), ty, x0 + i * (tw + gap) + tw, ty + tl + 4 * u)
             for i in range(4)]
    head = (x0, ty + tl, x0 + total, ty + tl + 12 * u)
    handle = (cx - 4.2 * u, ty + tl + 8 * u, cx + 4.2 * u, ty + tl + 66 * u)
    neck = [(x0 + 2 * u, ty + tl + 10 * u), (x0 + total - 2 * u, ty + tl + 10 * u),
            (cx + 4.2 * u, ty + tl + 24 * u), (cx - 4.2 * u, ty + tl + 24 * u)]

    def parts(fill, grow):
        for b in tines:
            d.rounded_rectangle([b[0] - grow, b[1] - grow, b[2] + grow, b[3] + grow],
                                tw / 2 + grow, fill=fill)
        d.rounded_rectangle([head[0] - grow, head[1] - grow, head[2] + grow, head[3] + grow],
                            6 * u + grow, fill=fill)
        d.rounded_rectangle([handle[0] - grow, handle[1] - grow, handle[2] + grow, handle[3] + grow],
                            4.2 * u + grow, fill=fill)
        d.polygon(neck, fill=fill)

    parts(CLEAR, 2.4 * u)   # a gap between sun and fork, so they read apart
    parts(WHITE, 0)
    return im


def save(im, name):
    im.resize((1024, 1024), Image.LANCZOS).save(f'{out}/{name}')


full = Image.new('RGBA', (S, S), CORAL)
full.alpha_composite(glyph(0.80, SUN))
save(full, 'icon.png')                      # legacy icon and store image
save(glyph(0.82, SUN), 'foreground.png')    # adaptive; the generator adds a 16% inset
save(glyph(0.82, WHITE), 'monochrome.png')  # themed icon and notification icon
print('ok')
