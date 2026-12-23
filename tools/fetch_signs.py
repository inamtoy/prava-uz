"""Belgi rasmlarini Wikimedia Commons'dan oladi: `tools/signs_src/` (500px PNG) va `_litsenziya.json`.

Faqat yo'q fayllar olinadi, bittalab va sekin; server 429 bersa, aytgan vaqtigacha (Retry-After) kutadi.
"""

import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_signs import SRC_DIR, file_title, parse  # noqa: E402

API = "https://commons.wikimedia.org/w/api.php"
HEADERS = {"User-Agent": "sign-reference-builder/1.0"}


def get(url):
    for _ in range(8):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=40) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code != 429:
                raise
            wait = int(e.headers.get("Retry-After") or 60)
            print(f"429: {wait} s kutamiz", flush=True)
            time.sleep(wait + 5)
    sys.exit("Server hali ham cheklayapti — keyinroq qayta ishga tushiring.")


def main():
    SRC_DIR.mkdir(exist_ok=True)
    _, images = parse()
    titles = sorted({file_title(s.lstrip("~")) for s in images.values() if not s.startswith("@")})
    info = {}
    for i in range(0, len(titles), 50):
        query = urllib.parse.urlencode({
            "action": "query", "prop": "imageinfo", "iiprop": "url|extmetadata", "iiurlwidth": 500, "format": "json", "formatversion": 2,
            "iiextmetadatafilter": "LicenseShortName|Artist", "titles": "|".join("File:" + t for t in titles[i:i + 50]),
        })
        for page in json.loads(get(f"{API}?{query}"))["query"]["pages"]:
            data = page["imageinfo"][0]
            meta = data["extmetadata"]
            author = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", meta.get("Artist", {}).get("value", ""))).strip()
            info[page["title"][5:]] = {"license": meta["LicenseShortName"]["value"], "author": author, "thumb": data["thumburl"]}
    assert set(info) == set(titles), set(titles) - set(info)
    (SRC_DIR / "_litsenziya.json").write_text(
        json.dumps({t: {"license": info[t]["license"], "author": info[t]["author"]} for t in titles}, ensure_ascii=False, indent=1), encoding="utf-8")
    todo = [t for t in titles if not (SRC_DIR / f"{t}.png").exists()]
    print("olinadi:", len(todo), flush=True)
    for n, title in enumerate(todo, 1):
        body = get(info[title]["thumb"])
        assert body[:8] == b"\x89PNG\r\n\x1a\n", title
        (SRC_DIR / f"{title}.png").write_bytes(body)
        if n % 25 == 0:
            print(n, flush=True)
        time.sleep(2)
    print("TAYYOR", len(list(SRC_DIR.glob("*.png"))), "/", len(titles))


if __name__ == "__main__":
    main()
