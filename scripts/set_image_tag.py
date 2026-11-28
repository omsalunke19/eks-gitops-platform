#!/usr/bin/env python3
"""Set image.tag in a Helm values file without touching any other line (used by the release workflow)."""
import re
import sys

path, tag = sys.argv[1], sys.argv[2]
if not re.fullmatch(r"[A-Za-z0-9._-]{1,128}", tag):
    sys.exit(f"refusing suspicious tag: {tag!r}")

with open(path) as f:
    text = f.read()

if re.search(r"(?m)^image:\s*$", text):
    text, n = re.subn(r"(?m)^(  tag:\s*).*$", rf'\g<1>"{tag}"', text, count=1)
    if n == 0:
        text = re.sub(r"(?m)^image:\s*$", f'image:\n  tag: "{tag}"', text, count=1)
else:
    text = text.rstrip("\n") + f'\nimage:\n  tag: "{tag}"\n'

with open(path, "w") as f:
    f.write(text)
print(f"{path}: image.tag -> {tag}")
