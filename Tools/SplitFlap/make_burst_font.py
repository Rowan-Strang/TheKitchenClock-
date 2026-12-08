"""Run swift DrawGlyphs.swift --frames, then this script with fontTools."""
from pathlib import Path

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.sbixGlyph import Glyph
from fontTools.ttLib.tables.sbixStrike import Strike

sources = Path(__file__).resolve().parent
destination = sources.parents[1] / "TheKitchenClockLiveActivity" / "FlapBurst-Regular.ttf"
strike = Strike(ppem=288)
font = FontBuilder(1152, isTTF=True)
cmap = {code: "empty" for code in range(32, 127)}
cmap.update({code: "empty" for code in (0xA0, 0x2009, 0x202F)})
metrics = {".notdef": (0, 0), "empty": (0, 0)}
clock_width = 4 * 768 + 288


def bitmap(name, path, width=768):
    metrics[name] = (width, 0)
    strike.glyphs[name] = Glyph(glyphName=name, originOffsetY=-48, graphicType="png ",
                                imageData=(sources / path).read_bytes())


for digit in range(10):
    cmap[ord(str(digit))] = f"input{digit}"
    metrics[f"input{digit}"] = (clock_width // 3, 0)
    bitmap(f"flap{digit}", f"{digit}.png")
bitmap("lights", "colon.png", 288)
for frame in range(1, 16):
    cmap[0xE000 + frame] = f"frame{frame}"
    bitmap(f"frame{frame}", f"Frames/{frame}.png")

# Shared time codes 100...700 represent 10:00...00:00. The standard eight-hour
# test starts at 220. The four-flap diagnostic starts at 100.
combine, expand = [], []
for elapsed in range(601):
    name = f"time{elapsed}"
    metrics[name] = (clock_width, 0)
    digits = " ".join(f"input{d}" for d in str(elapsed + 100))
    hours, minutes = divmod(600 - elapsed, 60)
    combine.append(f"sub {digits} by {name};")
    expand.append(f"sub {name} by flap{hours // 10} flap{hours % 10} lights flap{minutes // 10} flap{minutes % 10};")

font.setupGlyphOrder(list(metrics))
font.setupCharacterMap(cmap)
font.setupGlyf({name: TTGlyphPen(None).glyph() for name in metrics})
font.setupHorizontalMetrics(metrics)
font.setupHorizontalHeader(ascent=960, descent=-192)
font.setupNameTable({
    "familyName": "Flap Burst", "styleName": "Regular",
    "uniqueFontIdentifier": "FlapBurst-Regular-1.1",
    "fullName": "Flap Burst Regular", "psName": "FlapBurst-Regular",
    "version": "Version 1.100",
})
font.setupOS2(sTypoAscender=960, sTypoDescender=-192, usWinAscent=960, usWinDescent=192,
              sCapHeight=960, sxHeight=720)
font.setupPost()
font.font["sbix"] = newTable("sbix")
font.font["sbix"].strikes[strike.ppem] = strike
addOpenTypeFeaturesFromString(font.font, "\n".join([
    "feature rlig {", "lookup Combine {", *combine, "} Combine;",
    "lookup Expand {", *expand, "} Expand;", "} rlig;",
]))
font.save(destination)
