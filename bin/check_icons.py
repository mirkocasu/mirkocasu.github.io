#!/usr/bin/env python3
"""Fail if a social icon path leaves its viewBox (a lost minus sign in the path data does this)."""
import re
import sys

ARGS = {"M": 2, "L": 2, "T": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "A": 7, "Z": 0}
NUMBER = re.compile(r"[\s,]*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)")
FLAG = re.compile(r"[\s,]*([01])")


def endpoints(path):
    x = y = start_x = start_y = 0.0
    for command, body in re.findall(r"([MLTHVCSQAZmlthvcsqaz])([^MLTHVCSQAZmlthvcsqaz]*)", path):
        kind, relative, pos = command.upper(), command.islower(), 0
        if kind == "Z":
            x, y = start_x, start_y
            continue
        first = True
        while body[pos:].strip(" ,\n\t"):
            values = []
            for index in range(ARGS[kind]):
                match = (FLAG if kind == "A" and index in (3, 4) else NUMBER).match(body, pos)
                if not match:
                    raise ValueError(f"malformed path near {body[pos:pos + 20]!r}")
                values.append(float(match.group(1)))
                pos = match.end()
            if kind == "H":
                x = values[0] + (x if relative else 0)
            elif kind == "V":
                y = values[0] + (y if relative else 0)
            else:
                x = values[-2] + (x if relative else 0)
                y = values[-1] + (y if relative else 0)
            if kind == "M" and first:
                start_x, start_y = x, y
            first = False
            yield x, y


source = open(sys.argv[1] if len(sys.argv) > 1 else "_includes/social/icon.liquid").read()
icons = re.findall(r"when '(\w+)' -%\}\s*<svg[^>]*viewBox=\"([^\"]+)\"[^>]*>(.*?)</svg>", source, re.S)
if not icons:
    sys.exit("No icons found: the template format changed, update this check.")
failed = False
for name, box, body in icons:
    left, top, width, height = map(float, box.split())
    for path in re.findall(r'\sd="([^"]+)"', body):
        outside = [p for p in endpoints(path) if not (left <= p[0] <= left + width and top <= p[1] <= top + height)]
        if outside:
            failed = True
            print(f"{name}: path leaves viewBox at {outside[0]}")
print(f"{len(icons)} icons checked")
sys.exit(failed)
