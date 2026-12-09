#!/usr/bin/env python3
"""Build frontend/assets/sprites.png and sprites.json from frontend/art/sprites.txt.

Standard library only (writes the PNG with zlib). Edit the text file, run

    python3 frontend/tools/build_sprites.py

and reload the page. The source format is described at the top of
sprites.txt. Every sprite is a grid of characters; each character is a
colour from the palette.
"""

import argparse
import json
import struct
import sys
import zlib
from pathlib import Path

FRONTEND = Path(__file__).resolve().parent.parent
COLUMNS = 8          # sprites per row in the sheet


def parse_colour(text):
    if text == "transparent":
        return (0, 0, 0, 0)
    text = text.lstrip("#")
    if len(text) == 6:
        text += "ff"
    if len(text) != 8:
        raise ValueError("colour must be #RRGGBB or #RRGGBBAA")
    return tuple(int(text[i:i + 2], 16) for i in range(0, 8, 2))


def parse(path):
    """Returns (palette, sprites, size). sprites is a list of (group, name, rows)."""
    palette, sprites = {}, []
    size = None
    mode, group, name, rows = None, None, None, []

    def finish(line_no):
        nonlocal name, rows
        if name is None:
            return
        if len(rows) != size:
            fail(line_no, "sprite %s has %d rows, expected %d" % (name, len(rows), size))
        sprites.append((group, name, rows))
        name, rows = None, []

    def fail(line_no, message):
        sys.exit("%s:%d: %s" % (path.name, line_no, message))

    for line_no, raw in enumerate(path.read_text().splitlines(), 1):
        line = raw.split("//", 1)[0].rstrip()          # "//" starts a comment
        words = line.split()
        if not words:
            continue
        if words[0] == "size":
            size = int(words[1])
        elif words[0] == "palette":
            mode = "palette"
        elif words[0] == "end" and mode == "palette":
            mode = None
        elif mode == "palette":
            if len(words) < 2 or len(words[0]) != 1:
                fail(line_no, "palette lines look like:  k  #1b1420   name")
            palette[words[0]] = parse_colour(words[1])
        elif words[0] == "group":
            finish(line_no)
            group = words[1]
        elif words[0] == "sprite":
            finish(line_no)
            if size is None or group is None:
                fail(line_no, "declare 'size' and 'group' before the first sprite")
            name = words[1]
            if any(name == other for _, other, _ in sprites):
                fail(line_no, "duplicate sprite name " + name)
        elif name is not None:
            row = line.strip()
            if len(row) != size:
                fail(line_no, "row of %s has %d pixels, expected %d: %r"
                     % (name, len(row), size, row))
            unknown = set(row) - set(palette)
            if unknown:
                fail(line_no, "unknown colour(s) %s in %s" % ("".join(sorted(unknown)), name))
            rows.append(row)
        else:
            fail(line_no, "unexpected line: " + line.strip())
    finish(line_no)
    return palette, sprites, size


def layout(sprites, size):
    """Each group starts on a new row of the sheet. Returns {name: [x, y, w, h]}."""
    frames, y, x, current = {}, -size, 0, None
    for group, name, _ in sprites:
        if group != current or x >= COLUMNS * size:
            current, x, y = group, 0, y + size
        frames[name] = [x, y, size, size]
        x += size
    return frames, COLUMNS * size, y + size


def write_png(path, width, height, pixels):
    """pixels: list of rows, each a list of (r, g, b, a)."""
    raw = b"".join(b"\x00" + bytes(c for px in row for c in px) for row in pixels)

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)   # RGBA, 8 bit
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                     + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--src", default=str(FRONTEND / "art" / "sprites.txt"))
    parser.add_argument("--out", default=str(FRONTEND / "assets"))
    args = parser.parse_args()

    palette, sprites, size = parse(Path(args.src))
    frames, width, height = layout(sprites, size)
    pixels = [[(0, 0, 0, 0)] * width for _ in range(height)]
    for _, name, rows in sprites:
        x0, y0 = frames[name][:2]
        for dy, row in enumerate(rows):
            for dx, char in enumerate(row):
                pixels[y0 + dy][x0 + dx] = palette[char]

    # Tab icon: the hero facing the camera, 2x.
    hero = dict((name, rows) for _, name, rows in sprites).get("hero_south_0")
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    if hero:
        icon = [[palette[ch] for ch in row for _ in (0, 1)] for row in hero for _ in (0, 1)]
        write_png(out / "favicon.png", size * 2, size * 2, icon)
    write_png(out / "sprites.png", width, height, pixels)
    # One frame per line keeps the JSON readable and the git diffs small.
    lines = ['  "%s": %s' % (name, json.dumps(box)) for name, box in frames.items()]
    (out / "sprites.json").write_text(
        '{\n "image": "sprites.png",\n "size": %d,\n "frames": {\n%s\n }\n}\n'
        % (size, ",\n".join(" " + line for line in lines)))
    print("wrote %d sprites, %dx%d sheet, to %s" % (len(sprites), width, height, out))


if __name__ == "__main__":
    main()
