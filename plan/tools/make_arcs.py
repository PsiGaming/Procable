"""Draws Procable's reticle arc textures (original art, generated here) as 32-bit TGA files.

    python3 -I plan/tools/make_arcs.py            # writes Media/ReticleArcRight.tga and Media/ReticleArcLeft.tga

The arc is a slice of a large ring whose centre lies to the left of the image, so it bows outwards to the right
(the left one is its mirror). White with soft (antialiased) edges and ends that fade out; the game tints it with
the bar colour. Used as a vertical status bar's texture: the game reveals it from the bottom up as the value rises,
so a full arc drains from the top down.
"""
import math
import os
import struct

WIDTH, HEIGHT = 64, 256           # powers of two, as the game prefers
CENTER_X, CENTER_Y = -130.0, 128.0
INNER, OUTER = 180.0, 192.0       # ring radii: the arc is OUTER - INNER pixels thick
FADE_START, FADE_END = 104.0, 126.0  # vertical distance from the middle where the ends fade out
SAMPLES = 4                       # per pixel and axis, for smooth edges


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
    rows = [[round(255 * coverage(x, y)) for x in range(WIDTH)] for y in range(HEIGHT)]
    write_tga(os.path.join(media, "ReticleArcRight.tga"), rows, mirror=False)
    write_tga(os.path.join(media, "ReticleArcLeft.tga"), rows, mirror=True)
    print("wrote", media)


if __name__ == "__main__":
    main()
