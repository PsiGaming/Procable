"""Draws Procable's reticle arc textures (original art, generated here) as 32-bit TGA files.

    python3 -I plan/tools/make_arcs.py            # writes Media/ReticleArc*.tga (each a Right and a Left one)

The arc is a slice of a large ring whose centre lies to the left of the image, so it bows outwards to the right
(the left one is its mirror). White with soft (antialiased) edges and ends that fade out; the game tints it with
the bar colour. Used as a vertical status bar's texture: the game reveals it from the bottom up as the value rises,
so a full arc drains from the top down.

  ReticleArc        the plain arc
  ReticleArc4       the same arc in four pieces with gaps at each quarter of the height (a bar at 1, 2 or 3 of 4 ends
                    inside a gap), its ends cut straight
  ReticleArcTimer   a thin arc along ReticleArc4's outer edge, on the same ring centre. It lies outside that image, so
                    it's drawn TIMER_SHIFT pixels further in, and Reticle.lua moves the bar out by as much
"""
import math
import os
import struct

WIDTH, HEIGHT = 64, 256           # powers of two, as the game prefers
CENTER_X, CENTER_Y = -130.0, 128.0
INNER, OUTER = 180.0, 192.0       # ring radii: the arc is OUTER - INNER pixels thick
FADE_START, FADE_END = 104.0, 126.0  # vertical distance from the middle where the ends fade out
SAMPLES = 4                       # per pixel and axis, for smooth edges
CUT = 122.0                       # ReticleArc4 and ReticleArcTimer end here, vertically from the middle
HALF_GAP = 3.5                    # half the gap between ReticleArc4's pieces
TIMER_INNER, TIMER_OUTER = 197.0, 202.0
TIMER_SHIFT = 9.0                 # Reticle.lua's TIMER_SHIFT


def cut_coverage(px, py, inner, outer, center_x, gaps):
    """As coverage(), for a ring slice with straight ends, with or without the gaps at the quarters."""
    hits = 0
    for sx in range(SAMPLES):
        for sy in range(SAMPLES):
            y = py + (sy + 0.5) / SAMPLES
            r = math.hypot(px + (sx + 0.5) / SAMPLES - center_x, y - CENTER_Y)
            if inner <= r <= outer and abs(y - CENTER_Y) <= CUT:
                if not gaps or all(abs(y - HEIGHT * q / 4) >= HALF_GAP for q in (1, 2, 3)):
                    hits += 1
    return hits / (SAMPLES * SAMPLES)


def coverage(px, py):
    """How much of pixel (px, py) the arc covers, 0..1 (supersampled)."""
    hits = 0.0
    for sx in range(SAMPLES):
        for sy in range(SAMPLES):
            x = px + (sx + 0.5) / SAMPLES
            y = py + (sy + 0.5) / SAMPLES
            r = math.hypot(x - CENTER_X, y - CENTER_Y)
            if INNER <= r <= OUTER:
                dy = abs(y - CENTER_Y)
                if dy <= FADE_START:
                    hits += 1.0
                elif dy < FADE_END:
                    hits += (FADE_END - dy) / (FADE_END - FADE_START)
    return hits / (SAMPLES * SAMPLES)


def write_tga(path, alpha_rows, mirror):
    # Uncompressed true-colour TGA, 32 bits, origin top left (descriptor bit 5) with 8 alpha bits.
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, WIDTH, HEIGHT, 32, 0x28)
    data = bytearray()
    for row in alpha_rows:
        cells = list(reversed(row)) if mirror else row
        for a in cells:
            data += bytes((255, 255, 255, a))  # B, G, R, A
    with open(path, "wb") as f:
        f.write(header)
        f.write(data)


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    media = os.path.join(root, "Media")
    os.makedirs(media, exist_ok=True)
    arcs = {
        "ReticleArc": coverage,
        "ReticleArc4": lambda x, y: cut_coverage(x, y, INNER, OUTER, CENTER_X, True),
        "ReticleArcTimer": lambda x, y: cut_coverage(x, y, TIMER_INNER, TIMER_OUTER, CENTER_X - TIMER_SHIFT, False),
    }
    for name, cover in arcs.items():
        rows = [[round(255 * cover(x, y)) for x in range(WIDTH)] for y in range(HEIGHT)]
        write_tga(os.path.join(media, name + "Right.tga"), rows, mirror=False)
        write_tga(os.path.join(media, name + "Left.tga"), rows, mirror=True)
    print("wrote", media)


if __name__ == "__main__":
    main()
