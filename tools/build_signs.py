"""Yo'l belgilari ma'lumotnomasini yig'adi: `savollar/belgilar.json` va `static/img/signs/*.webp`.

    .venv/Scripts/python tools/build_signs.py [--only-data]

Manbalar: `savollar/belgilar.txt` (raqam, nom, izoh, rasm), `tools/signs_src/` (repoda yo'q —
`tools/fetch_signs.py` oladi), `tools/sign_drawings.py` (o'zimiz chizganlar). Chizmalar uchun Chrome kerak (playwright, requirements-dev).
"""

import argparse
import io
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from sign_drawings import DRAWINGS  # noqa: E402

SOURCE = ROOT / "savollar" / "belgilar.txt"
DATA = ROOT / "savollar" / "belgilar.json"
SRC_DIR = ROOT / "tools" / "signs_src"
OUT_DIR = ROOT / "static" / "img" / "signs"
SIZE = 480  # uzun tomoni, piksel
SHORT = {"imtiyoz": "Imtiyoz", "axborot": "Axborot", "servis": "Servis", "qoshimcha": "Qoʻshimcha"}
LICENSE_URLS = {
    "CC BY-SA 3.0": "https://creativecommons.org/licenses/by-sa/3.0/",
    "CC BY-SA 4.0": "https://creativecommons.org/licenses/by-sa/4.0/",
    "CC0": "https://creativecommons.org/publicdomain/zero/1.0/",
}
PREFIXES = {"UZB": "{} Uzbekistan road sign.svg", "BEL": "{} Belarus road sign.svg"}


def file_title(ref):
    prefix, code = ref.split(" ", 1)
    return PREFIXES[prefix].format(code) if prefix in PREFIXES else f"{prefix} road sign {code}.svg"


def parse():
    groups, images = [], {}
    for line in SOURCE.read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("# "):
            continue
        cells = [c.strip() for c in line.split("|")]
        if line.startswith("## "):
            slug, name, summary = cells[0][3:].strip(), cells[1], cells[2]
            groups.append({"slug": slug, "name": name, "short": SHORT.get(slug, name.split()[0]), "summary": summary, "signs": []})
            continue
        code, name, text, refs = cells
        sign = {"code": code, "name": name, "text": text, "images": []}
        for ref in (r.strip() for r in refs.split(",")):
            label, _, source = ref.rpartition("=")
            label = label or code
            n = sum(1 for f in images if f == f"{label}.webp" or f.startswith(f"{label}-"))
            file = f"{label}-{n + 1}.webp" if n else f"{label}.webp"
            images[file] = source
            sign["images"].append({"code": label, "file": file})
        groups[-1]["signs"].append(sign)
    return groups, images


def render(images):
    from PIL import Image
    from playwright.sync_api import sync_playwright

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old in OUT_DIR.glob("*.webp"):
        if old.name not in images:
            old.unlink()
    drawn = {}
    with sync_playwright() as p:
        browser = p.chromium.launch(channel="chrome")
        page = browser.new_page(viewport={"width": 1000, "height": 1000})
        for name, markup in DRAWINGS.items():
            w, h = (int(v) for v in re.search(r"viewBox='0 0 (\d+) (\d+)'", markup).groups())
            k = 2 * SIZE / max(w, h)
            page.set_content("<style>html,body{margin:0;background:transparent}svg{display:block}</style>"
                             + markup.replace("<svg ", f"<svg width='{w * k:.0f}' height='{h * k:.0f}' ", 1))
            drawn[name] = page.locator("svg").screenshot(omit_background=True)
        browser.close()
    for file, source in images.items():
        name = source.lstrip("~")
        raw = io.BytesIO(drawn[name[1:]]) if name.startswith("@") else SRC_DIR / f"{file_title(name)}.png"
        image = Image.open(raw).convert("RGBA")
        image = image.crop(image.getbbox())
        image.thumbnail((SIZE, SIZE), Image.LANCZOS)
        if source.startswith("~"):
            image = swap_directions(image)
        image.save(OUT_DIR / file, "WEBP", quality=88, method=4)


def swap_directions(image):
    """5.10.2 -> 5.10.3: 180 gradusga aylantiramiz, keyin pastki yarmidagi avtobusni oyoqqa turg'izamiz."""
    from PIL import Image, ImageOps

    image = image.transpose(Image.ROTATE_180)
    w, h = image.size
    box = (int(w * .025), int(h * .53), int(w * .975), int(h * .965))
    image.paste(ImageOps.flip(image.crop(box)), box)
    blue, r = image.getpixel((w // 2, box[1] + 2)), int(w * .03)
    for x in (box[0] + int(w * .004), box[2] - r - int(w * .004)):  # ag'darilgan yumaloq burchak izi
        image.paste(blue, (x, box[1], x + r, box[1] + r))
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only-data", action="store_true", help="faqat JSON (rasmlar tayyor bo'lsa)")
    args = parser.parse_args()
    from PIL import Image

    groups, images = parse()
    if not args.only_data:
        render(images)
    for group in groups:
        for sign in group["signs"]:
            for image in sign["images"]:
                image["w"], image["h"] = Image.open(OUT_DIR / image["file"]).size
    licenses = json.loads((SRC_DIR / "_litsenziya.json").read_text(encoding="utf-8"))
    credits = []
    for file, source in images.items():
        code = re.sub(r"-\d+$", "", file[:-5])
        if source.startswith("@"):
            credits.append({"code": code, "title": "Oʻzimiz chizgan rasm", "author": "Prava Quiz", "license": "Erkin foydalanish mumkin (CC0)", "license_url": LICENSE_URLS["CC0"], "url": ""})
            continue
        title = file_title(source.lstrip("~"))
        info = licenses[title]
        credits.append({
            "code": code, "title": title + (" (oʻzgartirilgan)" if source.startswith("~") else ""),
            "author": info["author"] or "Muallif koʻrsatilmagan", "license": info["license"],
            "license_url": LICENSE_URLS.get(info["license"], ""), "url": "https://commons.wikimedia.org/wiki/File:" + title.replace(" ", "_"),
        })
    DATA.write_text(json.dumps({"groups": groups, "credits": credits}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(f"{sum(len(g['signs']) for g in groups)} ta karta, {len(images)} ta rasm, {sum(f.stat().st_size for f in OUT_DIR.glob('*.webp')) // 1024} KB")


if __name__ == "__main__":
    main()
