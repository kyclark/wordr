#!/usr/bin/env python3
"""
Draws wordr's app icon: the two marks, a white square (right place) and
a marigold circle (elsewhere), on indigo. Writes a 1024x1024 PNG with
the standard library only:

    python3 -I tools/make-icon.py ios/Wordr/Wordr/Assets.xcassets/AppIcon.appiconset/icon-1024.png
"""

import struct
import sys
import zlib

SIZE = 1024
INDIGO = (0x3A, 0x43, 0xA8)
WHITE = (0xFF, 0xFF, 0xFF)
MARIGOLD = (0xF0, 0xB4, 0x29)

# The square: left side, rounded corners; the circle: right side
SQ = (196, 372, 476, 652, 44)  # x0, y0, x1, y1, corner radius
CIRCLE = (688, 512, 140)  # cx, cy, r


def in_square(x, y):
    x0, y0, x1, y1, r = SQ
    if not (x0 <= x <= x1 and y0 <= y <= y1):
        return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def in_circle(x, y):
    cx, cy, r = CIRCLE
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def pixel(px, py):
    # 4x4 samples a pixel, for smooth edges
    total = [0, 0, 0]
    for sy in range(4):
        for sx in range(4):
            x, y = px + (sx + 0.5) / 4, py + (sy + 0.5) / 4
            c = WHITE if in_square(x, y) else MARIGOLD if in_circle(x, y) else INDIGO
            for i in range(3):
                total[i] += c[i]
    return bytes(round(t / 16) for t in total)


def near_edge(px, py):
    x0, y0, x1, y1, _ = SQ
    cx, cy, r = CIRCLE
    near_sq = x0 - 2 <= px <= x1 + 2 and y0 - 2 <= py <= y1 + 2
    d = ((px - cx) ** 2 + (py - cy) ** 2) ** 0.5
    return near_sq or abs(d - r) < 3


def main():
    rows = []
    for py in range(SIZE):
        row = bytearray(b"\x00")  # filter: none
        for px in range(SIZE):
            if near_edge(px, py):
                row += pixel(px, py)
            else:
                x, y = px + 0.5, py + 0.5
                c = WHITE if in_square(x, y) else MARIGOLD if in_circle(x, y) else INDIGO
                row += bytes(c)
        rows.append(bytes(row))

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(b"".join(rows), 9))
    png += chunk(b"IEND", b"")
    with open(sys.argv[1], "wb") as f:
        f.write(png)


if __name__ == "__main__":
    main()
