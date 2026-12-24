#!/usr/bin/env python3
"""The game's letters for the scripts Alegreya doesn't have: Chinese, Japanese, Korean, Arabic, Thai and Hindi.

From Sinoi the Fisherman's tools/game_fonts.py (a fix in one goes to the other). It's Python, unlike the other tools
here, because fontTools is what can cut a font. Nothing else needs it: run it only when `node tools/game-i18n.ts
--check` says a translation uses a letter its font lacks.

    pip install fonttools
    python3 tools/game_fonts.py          # rewrites game/assets/fonts/noto_sans_*.ttf and names.ttf

Whole Noto fonts are tens of megabytes, so each is cut to a fixed set of its script's common characters, plus whatever
else game/i18n/<language>.po and the names in game/world/names.json use (run node tools/world.ts first). The fixed set
keeps the files the same from one translation to the next. names.ttf has only the languages' own names, for the list in
Settings.

Every font gets Alegreya Sans's line (ascent 0.9 em, descent 0.3 em): Godot takes a line's height from the tallest font
in the chain, and Noto Sans Arabic's tall line would make every button taller.

Sources: Noto Sans (SIL Open Font License 1.1, see game/assets/fonts/OFL.txt) from https://github.com/google/fonts,
downloaded into --cache when missing.
"""
import argparse
import json
import re
import urllib.request
from pathlib import Path

from fontTools import merge, subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game" / "assets" / "fonts"
GOOGLE = "https://raw.githubusercontent.com/google/fonts/main/ofl/"
ASCENT, DESCENT = 0.9, 0.3


def codec(name: str, first: int, last: int) -> str:
    """Every character a two-byte codec has in these rows (lead bytes)."""
    return "".join(bytes([hi, lo]).decode(name, "ignore") for hi in range(first, last) for lo in range(0xA1, 0xFF))


def block(first: int, last: int) -> str:
    return "".join(chr(o) for o in range(first, last + 1))


# file -> (source, language, the characters it always has)
#   zh: GB 2312 level 1, the 3,755 common hanzi; ja: kana and JIS X 0208 level 1, 2,965 kanji;
#   ko: the 2,350 common hangul of KS X 1001; the others: their whole blocks.
FONTS = {
    "noto_sans_sc.ttf": ("notosanssc/NotoSansSC[wght].ttf", "zh", codec("gb2312", 0xA1, 0xA4) + codec("gb2312", 0xB0, 0xD8)),
    "noto_sans_jp.ttf": ("notosansjp/NotoSansJP[wght].ttf", "ja", codec("euc_jp", 0xA1, 0xA6) + codec("euc_jp", 0xB0, 0xD0)),
    "noto_sans_kr.ttf": ("notosanskr/NotoSansKR[wght].ttf", "ko", codec("euc_kr", 0xA1, 0xA4) + codec("euc_kr", 0xB0, 0xC9)),
    "noto_sans_arabic.ttf": ("notosansarabic/NotoSansArabic[wdth,wght].ttf", "ar", block(0x0600, 0x06FF)),
    "noto_sans_thai.ttf": ("notosansthai/NotoSansThai[wdth,wght].ttf", "th", block(0x0E00, 0x0E7F)),
    "noto_sans_devanagari.ttf": ("notosansdevanagari/NotoSansDevanagari[wdth,wght].ttf", "hi", block(0x0900, 0x097F)),
}


def used(lang: str) -> str:
    """What the translations of a language use, besides the fixed set."""
    po = ROOT / "game" / "i18n" / f"{lang}.po"
    names = ROOT / "game" / "world" / "names.json"
    text = "".join(re.findall(r'^msgstr(?:\[\d+\])? "(.*)"$', po.read_text("utf-8"), re.M)) if po.exists() else ""
    return text + ("".join(json.loads(names.read_text("utf-8")).get(lang, {}).values()) if names.exists() else "")


def cut(source: str, cache: Path, chars: str) -> TTFont:
    path = cache / source.split("/")[-1]
    if not path.exists():
        cache.mkdir(parents=True, exist_ok=True)
        urllib.request.urlretrieve(GOOGLE + urllib.request.quote(source), path)
    # Cut first: making one weight out of all 65,000 characters takes a minute.
    font = TTFont(path, recalcTimestamp=False)
    options = subset.Options(layout_features=["*"], name_IDs=["*"], notdef_outline=True, recalc_timestamp=False)
    options.drop_tables += ["DSIG", "vhea", "vmtx", "BASE"]   # nothing is written downwards
    cutter = subset.Subsetter(options)
    cutter.populate(unicodes={ord(c) for c in chars if ord(c) > 32})
    cutter.subset(font)
    font = instancer.instantiateVariableFont(font, {a.axisTag: {"wght": 500, "wdth": 100}[a.axisTag] for a in font["fvar"].axes})
    fit(font)
    return font


def fit(font: TTFont) -> None:
    """Alegreya Sans's line, and no date of today: the same characters give the same file, byte for byte."""
    upm = font["head"].unitsPerEm
    up, down = round(ASCENT * upm), round(DESCENT * upm)
    hhea, os2 = font["hhea"], font["OS/2"]
    hhea.ascent, hhea.descent, hhea.lineGap = up, -down, 0
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = up, -down, 0
    os2.usWinAscent, os2.usWinDescent = up, down
    font.recalcTimestamp = False
    font["head"].modified = font["head"].created


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--cache", default="/tmp/noto-fonts", type=Path)
    cache = ap.parse_args().cache
    languages = json.loads((ROOT / "game" / "data" / "languages.json").read_text("utf-8"))["languages"]
    pieces = []
    for name, (source, lang, common) in FONTS.items():
        font = cut(source, cache, common + used(lang))
        font.save(OUT / name)
        print(f"{name}: {len(font.getBestCmap())} characters, {(OUT / name).stat().st_size // 1024} KB")
        own = next(l["name"] for l in languages if l["id"] == lang)
        piece = cache / f"name-{lang}.ttf"
        cut(source, cache, own).save(piece)
        pieces.append(str(piece))
    names = merge.Merger().merge(pieces)
    names["head"].created = TTFont(pieces[0])["head"].created
    fit(names)
    names.save(OUT / "names.ttf")
    print(f"names.ttf: {len(names.getBestCmap())} characters, {(OUT / 'names.ttf').stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
