"""Package the original split-flap PNGs. Run with Python 3 and fontTools."""
from pathlib import Path
from struct import unpack

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.sbixGlyph import Glyph
from fontTools.ttLib.tables.sbixStrike import Strike

sources = Path(__file__).resolve().parent
destination = sources.parents[1] / "TheKitchenClockLiveActivity" / "SplitFlap-Regular.ttf"
# Four font units per source pixel. Registration is relative to the baseline.
strike = Strike(ppem=288)
font = FontBuilder(1152, isTTF=True)
cmap = {ord(" "): "space", ord(":"): "colon"}
metrics = {".notdef": (768, 0), "space": (288, 0)}
punctuation = {":": "colon", "-": "dash"}
for symbol in "0123456789:-":
    name = punctuation.get(symbol, f"digit{symbol}")
    source = punctuation.get(symbol, symbol)
    data = (sources / f"{source}.png").read_bytes()
    width = 72 if symbol == ":" else 192
    if unpack(">II", data[16:24]) != (width, strike.ppem):
        raise ValueError(f"Expected {width} × {strike.ppem} pixels for {name}")
    cmap[ord(symbol)] = name
    metrics[name] = (width * 4, 0)
    strike.glyphs[name] = Glyph(glyphName=name, originOffsetY=-48, graphicType="png ", imageData=data)

# Keep seconds placeholders digit-width across common dash and minus variants.
cmap.update({ord(character): "dash" for character in "‐‑‒–—―−﹣－"})

font.setupGlyphOrder(list(metrics))
font.setupCharacterMap(cmap)
font.setupGlyf({name: TTGlyphPen(None).glyph() for name in metrics})
font.setupHorizontalMetrics(metrics)
font.setupHorizontalHeader(ascent=960, descent=-192)
font.setupNameTable({
    "familyName": "Split Flap",
    "styleName": "Regular",
    "uniqueFontIdentifier": "SplitFlap-Regular-1.1",
    "fullName": "Split Flap Regular",
    "psName": "SplitFlap-Regular",
    "version": "Version 1.100",
})
font.setupOS2(sTypoAscender=960, sTypoDescender=-192, usWinAscent=960, usWinDescent=192,
              sCapHeight=960, sxHeight=720)
font.setupPost()
bitmaps = newTable("sbix")
bitmaps.strikes[strike.ppem] = strike
font.font["sbix"] = bitmaps
font.save(destination)
