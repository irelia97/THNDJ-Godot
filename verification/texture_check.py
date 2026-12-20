"""Validate HD texture dimensions, protected bases and optional archived originals."""
import hashlib
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root/"tools"))
from runtime_images import INDICES, check

check()
glyphs = json.loads((root/"dialogue_font/glyphs.json").read_bytes())
required = {c for folder in ("assets", "text/zh_CN") for path in (root/folder).glob("*.json")
            for c in str(json.loads(path.read_bytes())) if "\u4e00" <= c <= "\u9fff"}
missing = required - glyphs.keys()
assert not missing, "Run dialogue_font.py and hd_font.py for " + "".join(sorted(missing))
hd = root / "hd_ch1"
rows = json.loads((hd / "index.json").read_bytes())
for index in INDICES:
    for key, row in json.loads(index.read_bytes())["hd"].items():
        assert rows.setdefault(key, row) == row, key
        assert not (hd/row[0]).with_suffix(".webp" if row[0].endswith(".png") else ".png").exists(), key
exact = set()
for key, row in rows.items():
    if isinstance(row[-1], dict) and "xor" in row[-1]:
        exact.update((key, row[-1]["xor"]))
for key in exact:
    assert key in rows, key
for key, row in rows.items():
    name, width, height, scale, kind = row[:5]
    path = hd / name
    assert path.is_file(), key
    if kind == "video":
        continue
    with Image.open(path) as img:
        assert img.size == (width * scale, height * scale), key
    if key in exact and path.suffix == ".webp":
        with path.open("rb") as f:
            assert f.read(16)[12:] == b"VP8L", key
for path in (root / "art").rglob("*.webp"):
    assert not path.with_suffix(".png").exists(), path
print("HD index OK", len(rows), "protected", len(exact))

if len(sys.argv) > 1:
    archive = Path(sys.argv[1])
    plan = json.loads((archive / "plan.json").read_bytes())
    saved = 0
    for key, (dest, before, after, quality, size, encoded) in plan.items():
        src, dst = archive / key, root / dest
        assert hashlib.sha256(src.read_bytes()).hexdigest() == before, key
        assert hashlib.sha256(dst.read_bytes()).hexdigest() == after, dest
        assert dst.stat().st_size == encoded < size == src.stat().st_size, key
        with Image.open(src) as a, Image.open(dst) as b:
            assert a.size == b.size, key
            if "A" in a.getbands() or "A" in b.getbands() or "transparency" in a.info:
                alpha = a.convert("RGBA").getchannel("A")
                result = b.convert("RGBA").getchannel("A")
                assert ImageChops.difference(alpha, result).getbbox() is None, key
        saved += size - encoded
    print("Verified size, hashes and alpha", len(plan), "saved", saved)
