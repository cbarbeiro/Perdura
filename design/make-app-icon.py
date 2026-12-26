#!/usr/bin/env python3
"""Draw Perdura's logo as its app icons: a letter P torn off like a receipt, with a tick cut out of it.

There are three versions, one for each look of the iPhone's Home Screen: light, dark and tinted. The script uses only
the standard library and writes opaque PNGs, as the App Store asks of an icon.

Run from the Developer-iOS project folder:

    python3 -I apps/Perdura/design/make-app-icon.py --overwrite
"""

import argparse
import math
import struct
import sys
import zlib
from pathlib import Path

# ---------------------------------------------------------------------------
# CONFIGURATION
# ---------------------------------------------------------------------------

# Where the icons go, relative to this script.
DEFAULT_FOLDER = Path("../Perdura/Assets.xcassets/AppIcon.appiconset")

# The icons' side, in pixels; iOS scales this one size down for every use.
DEFAULT_SIZE = 1024

# Each version's file and colours (background top, background bottom, letter), as red, green and blue from 0 to 255.
# The tinted one is in greys: iOS colours it itself.
VERSIONS = {
    "AppIcon.png": ((32, 168, 156), (11, 92, 88), (255, 255, 255)),
    "AppIcon-Dark.png": ((24, 44, 43), (8, 18, 18), (45, 212, 191)),
    "AppIcon-Tinted.png": ((36, 36, 36), (10, 10, 10), (240, 240, 240)),
}

# The letter's height as a share of the icon's side; the rest is margin.
LETTER_HEIGHT_SHARE = 0.62

# The grid the letter is drawn on.
GRID_WIDTH = 140.0
GRID_HEIGHT = 200.0

# The letter: its round top left corner, its bowl, its stem, and the teeth of its torn foot.
CORNER_RADIUS = 16.0
BOWL_RADIUS = 63.0
STEM_WIDTH = 60.0
TOOTH_COUNT = 3
TOOTH_HEIGHT = 15.0

# How far the letter moves to the right to look centred: its foot leaves the lower right empty.
OPTICAL_SHIFT = 4.0

# The tick, cut out as two thick strokes with round ends: its corner points and half its thickness.
TICK = [(41.0, 65.0), (62.0, 86.0), (100.0, 42.0)]
TICK_RADIUS = 10.0

# How many lines are sampled in each row of pixels to smooth the edges.
ROW_SAMPLES = 8


def arc(centre, radius, first_angle, last_angle, step):
    """List the points of an arc.

    Args:
        centre (tuple[float, float]): The arc's centre.
        radius (float): The arc's radius.
        first_angle (float): Where the arc starts, in degrees.
        last_angle (float): Where the arc ends, in degrees.
        step (int): The degrees between two points.

    Returns:
        list[tuple[float, float]]: The points, both ends included.
    """
    count = round((last_angle - first_angle) / step)
    angles = [math.radians(first_angle + index * step) for index in range(count + 1)]
    return [(centre[0] + radius * math.cos(angle), centre[1] + radius * math.sin(angle)) for angle in angles]


def letter_outline():
    """Trace the letter: a round corner, the bowl, and a stem that ends in teeth.

    Returns:
        list[tuple[float, float]]: The outline's points on the grid, in order.
    """
    points = arc((CORNER_RADIUS, CORNER_RADIUS), CORNER_RADIUS, 180, 270, 3)
    points += arc((GRID_WIDTH - BOWL_RADIUS, BOWL_RADIUS), BOWL_RADIUS, 270, 450, 2)
    points.append((STEM_WIDTH, 2 * BOWL_RADIUS))
    tooth_width = STEM_WIDTH / TOOTH_COUNT
    for tooth in range(TOOTH_COUNT):
        right = STEM_WIDTH - tooth * tooth_width
        points.append((right, GRID_HEIGHT - TOOTH_HEIGHT))
        points.append((right - tooth_width / 2, GRID_HEIGHT))
    points.append((0.0, GRID_HEIGHT - TOOTH_HEIGHT))
    return points


def outline_spans(outline, y):
    """Find where a horizontal line crosses a closed outline.

    Args:
        outline (list[tuple[float, float]]): The outline's points, in order.
        y (float): The line's height on the grid.

    Returns:
        list[tuple[float, float]]: The stretches of the line that lie inside the outline.
    """
    crossings = []
    for index, (x0, y0) in enumerate(outline):
        x1, y1 = outline[(index + 1) % len(outline)]
        if y0 == y1 or not (min(y0, y1) <= y < max(y0, y1)):
            continue
        crossings.append(x0 + (y - y0) * (x1 - x0) / (y1 - y0))
    crossings.sort()
    return list(zip(crossings[0::2], crossings[1::2]))


def stroke_outline(start, end, radius):
    """Trace a thick straight stroke with round ends.

    Args:
        start (tuple[float, float]): Where the stroke starts.
        end (tuple[float, float]): Where the stroke ends.
        radius (float): Half the stroke's thickness.

    Returns:
        list[tuple[float, float]]: The outline's points on the grid, in order.
    """
    direction = math.degrees(math.atan2(end[1] - start[1], end[0] - start[0]))
    return arc(end, radius, direction - 90, direction + 90, 6) + arc(start, radius, direction + 90, direction + 270, 6)


def cut(pieces, gap):
    """Take a gap out of some stretches of a line.

    Args:
        pieces (list[tuple[float, float]]): The stretches.
        gap (tuple[float, float]): The stretch to take out.

    Returns:
        list[tuple[float, float]]: What is left of the stretches.
    """
    return [
        piece
        for start, end in pieces
        for piece in ((start, min(end, gap[0])), (max(start, gap[1]), end))
        if piece[1] > piece[0]
    ]


def add_coverage(coverage, start, end, weight):
    """Add one stretch of a sampled line to a row's coverage.

    Args:
        coverage (list[float]): How much of each pixel in the row the letter covers; changed in place.
        start (float): Where the stretch starts, in pixels.
        end (float): Where the stretch ends, in pixels.
        weight (float): The share of the pixel's height that the sampled line stands for.

    Returns:
        None: The row is changed in place.
    """
    start = max(start, 0.0)
    end = min(end, float(len(coverage)))
    if end <= start:
        return
    first = int(start)
    last = min(int(end), len(coverage) - 1)
    for pixel in range(first, last + 1):
        overlap = min(end, pixel + 1.0) - max(start, float(pixel))
        if overlap > 0:
            coverage[pixel] += overlap * weight


def letter_coverage(size):
    """Work out how much of each pixel the letter covers.

    Args:
        size (int): The icon's side, in pixels.

    Returns:
        list[list[float]]: One row of shares, from 0 to 1, for each row of pixels.
    """
    letter = letter_outline()
    strokes = [stroke_outline(start, end, TICK_RADIUS) for start, end in zip(TICK, TICK[1:])]
    scale = size * LETTER_HEIGHT_SHARE / GRID_HEIGHT
    left = (size - GRID_WIDTH * scale) / 2 + OPTICAL_SHIFT * scale
    top = (size - GRID_HEIGHT * scale) / 2

    rows = []
    for row in range(size):
        coverage = [0.0] * size
        for sample in range(ROW_SAMPLES):
            y = (row + (sample + 0.5) / ROW_SAMPLES - top) / scale
            if not 0.0 <= y < GRID_HEIGHT:
                continue
            pieces = outline_spans(letter, y)
            for stroke in strokes:
                for gap in outline_spans(stroke, y):
                    pieces = cut(pieces, gap)
            for start, end in pieces:
                add_coverage(coverage, left + start * scale, left + end * scale, 1.0 / ROW_SAMPLES)
        rows.append(coverage)
    return rows


def paint(coverage_rows, colours):
    """Colour the letter and its background.

    Args:
        coverage_rows (list[list[float]]): How much of each pixel the letter covers.
        colours (tuple): The background's top and bottom colours and the letter's, each as red, green and blue.

    Returns:
        list[bytes]: The rows of the picture, each as red, green and blue bytes.
    """
    background_top, background_bottom, letter_colour = colours
    size = len(coverage_rows)
    rows = []
    for row, coverage in enumerate(coverage_rows):
        blend = row / (size - 1)
        background = [top + (bottom - top) * blend for top, bottom in zip(background_top, background_bottom)]
        pixels = bytearray(bytes(round(value) for value in background) * size)
        for pixel, share in enumerate(coverage):
            if share <= 0:
                continue
            share = min(share, 1.0)
            for channel in range(3):
                mixed = background[channel] + (letter_colour[channel] - background[channel]) * share
                pixels[pixel * 3 + channel] = round(mixed)
        rows.append(bytes(pixels))
    return rows


def png_chunk(kind, data):
    """Wrap data as one chunk of a PNG file.

    Args:
        kind (bytes): The chunk's four-letter type.
        data (bytes): The chunk's contents.

    Returns:
        bytes: The chunk, with its length and checksum.
    """
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def encode_png(rows, size):
    """Encode the picture as an opaque PNG in the sRGB colour space.

    Args:
        rows (list[bytes]): The rows of the picture, each as red, green and blue bytes.
        size (int): The picture's side, in pixels.

    Returns:
        bytes: The PNG file's contents.
    """
    header = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    scanlines = b"".join(b"\x00" + row for row in rows)
    return (
        b"\x89PNG\r\n\x1a\n"
        + png_chunk(b"IHDR", header)
        + png_chunk(b"sRGB", b"\x00")
        + png_chunk(b"IDAT", zlib.compress(scanlines, 9))
        + png_chunk(b"IEND", b"")
    )


def main():
    """Read the options, draw the icons and write them, refusing to replace a file unless asked.

    Returns:
        None: The icons are written as files.
    """
    parser = argparse.ArgumentParser(description="Draw Perdura's app icons as opaque PNGs.")
    parser.add_argument(
        "--folder",
        type=Path,
        default=Path(__file__).resolve().parent / DEFAULT_FOLDER,
        help="where to write the icons (default: the app's icon slot in its asset catalogue)",
    )
    parser.add_argument("--size", type=int, default=DEFAULT_SIZE, help="the icons' side in pixels (default: 1024)")
    parser.add_argument("--overwrite", action="store_true", help="replace the files that exist")
    arguments = parser.parse_args()

    if arguments.size < 16:
        sys.exit("make-app-icon: the size must be at least 16 pixels")
    if not arguments.folder.is_dir():
        sys.exit(f"make-app-icon: there is no folder {arguments.folder}")
    existing = [name for name in VERSIONS if (arguments.folder / name).exists()]
    if existing and not arguments.overwrite:
        sys.exit(f"make-app-icon: {', '.join(existing)} already there; pass --overwrite to replace")

    coverage_rows = letter_coverage(arguments.size)
    for name, colours in VERSIONS.items():
        path = arguments.folder / name
        path.write_bytes(encode_png(paint(coverage_rows, colours), arguments.size))
        print(f"make-app-icon: wrote {path} ({arguments.size} x {arguments.size} pixels)")


if __name__ == "__main__":
    main()
