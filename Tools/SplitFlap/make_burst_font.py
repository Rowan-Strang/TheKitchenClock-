"""Build the day clock from the existing artwork, or render and package --night."""
from argparse import ArgumentParser
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.sbixGlyph import Glyph
from fontTools.ttLib.tables.sbixStrike import Strike

sources = Path(__file__).resolve().parent
parser = ArgumentParser(description=__doc__)
parser.add_argument("--night", action="store_true")
night = parser.parse_args().night
family = "Flap Night" if night else "Flap Burst"
postscript = family.replace(" ", "") + "-Regular"
destination = sources.parents[1] / "TheKitchenClockLiveActivity" / f"{postscript}.ttf"
strike = Strike(ppem=288)
font = FontBuilder(1152, isTTF=True)
cmap = {code: "empty" for code in range(32, 127)}
cmap.update({code: "empty" for code in (0xA0, 0x2009, 0x202F)})
metrics = {".notdef": (0, 0), "empty": (0, 0)}
clock_width = 4 * 768 + 288


def bitmap(name, path, width=768):
    metrics[name] = (width, 0)
    strike.glyphs[name] = Glyph(glyphName=name, originOffsetY=-48, graphicType="png ",
                                imageData=path.read_bytes())


def add_face(folder):
    for digit in range(10):
        cmap[ord(str(digit))] = f"input{digit}"
        metrics[f"input{digit}"] = (clock_width // 3, 0)
        bitmap(f"flap{digit}", folder / f"{digit}.png")
    bitmap("lights", folder / "colon.png", 288)


if night:
    # Isolate the night tiles from the original daylight PNGs.
    with TemporaryDirectory() as work:
        folder = Path(work)
        run(["xcrun", "swift", "-module-cache-path", str(folder / "cache"),
             str(sources / "DrawGlyphs.swift"), "--night"], cwd=folder, check=True)
        optimized = folder / "optimized"
        optimized.mkdir()
        tiles = [folder / f"{name}.png" for name in [*range(10), "colon", "dash"]]
        run(["xcrun", "pngcrush", "-q", "-d", optimized, *tiles], check=True)
        add_face(optimized)
        bitmap("dash", optimized / "dash.png")
        cmap[ord(":")] = "lights"
        cmap.update({ord(symbol): "dash" for symbol in "-‐‑‒–—―−﹣－"})
else:
    add_face(sources)
    for frame in range(1, 16):
        cmap[0xE000 + frame] = f"frame{frame}"
        bitmap(f"frame{frame}", sources / "Frames" / f"{frame}.png")

# Shared time codes 100...700 represent 10:00...00:00. The standard eight-hour
# test starts at 220. The four-flap diagnostic starts at 100.
combine, expand = [], []
literal_digits = []
if night:
    # Uncombined digits belong to the ordinary countdown used for finished
    # and long timers. A rounded 99:59:59 may begin with a literal "100:".
    metrics["hundredHours"] = (3 * 768 + 288, 0)
    combine.append("sub input1 input0 input0 lights by hundredHours;")
    expand.append("sub hundredHours by flap1 flap0 flap0 lights;")
    literal_digits = [f"sub input{digit} by flap{digit};" for digit in range(10)]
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
    "familyName": family, "styleName": "Regular",
    "uniqueFontIdentifier": f"{postscript}-1.1",
    "fullName": f"{family} Regular", "psName": postscript,
    "version": "Version 1.100",
})
font.setupOS2(sTypoAscender=960, sTypoDescender=-192, usWinAscent=960, usWinDescent=192,
              sCapHeight=960, sxHeight=720)
font.setupPost()
font.font["sbix"] = newTable("sbix")
font.font["sbix"].strikes[strike.ppem] = strike
addOpenTypeFeaturesFromString(font.font, "\n".join([
    "feature rlig {", "lookup Combine {", *combine, "} Combine;",
    "lookup Expand {", *expand, "} Expand;", *literal_digits, "} rlig;",
]))
font.save(destination)
