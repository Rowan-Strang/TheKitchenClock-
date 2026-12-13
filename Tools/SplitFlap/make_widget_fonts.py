"""Package the existing flap bitmaps with a forward-running 12- and 24-hour clock mappings."""
from pathlib import Path

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont, newTable
from fontTools.ttLib.tables.sbixGlyph import Glyph
from fontTools.ttLib.tables.sbixStrike import Strike

extension = Path(__file__).resolve().parents[2] / "TheKitchenClockLiveActivity"
output = extension / "WallClockFonts"
output.mkdir(exist_ok=True)


def digits(minute, twelve_hour):
    hour, minute = divmod(minute % 1440, 60)
    if twelve_hour:
        hour = hour % 12 or 12
    return [hour // 10, hour % 10, minute // 10, minute % 10]


def build(pose=None):
    base = pose is None
    source = "FlapBurst-Regular.ttf" if base else f"FlapFrames/FlapBlade{pose}-Regular.ttf"
    family = "WallClockFace" if base else f"WallClockBlade{pose}"
    original = TTFont(extension / source)
    strike = Strike(ppem=288)
    metrics = {".notdef": (0, 0), "empty": (0, 0), "clearFlap": (768, 0), "clearColon": (288, 0)}
    tiles = {name: g for name, g in original["sbix"].strikes[288].glyphs.items() if g.imageData}
    for name, g in tiles.items():
        metrics[name] = original["hmtx"].metrics[name]
        strike.glyphs[name] = Glyph(glyphName=name, originOffsetX=g.originOffsetX,
                                    originOffsetY=g.originOffsetY, graphicType=g.graphicType, imageData=g.imageData)

    cmap = {code: "empty" for code in range(32, 127)}
    for d in range(10):
        cmap[48 + d] = f"input{d}"
        metrics[f"input{d}"] = (840, 0)

    # A four-digit elapsed-minute timer selects a clock face. The extra hour
    # keeps the previous entry running across the midnight timeline handoff.
    combine, expand, rows = [], [], {}
    for midnight_code in (1000, 3000):
        for minute in range(-1, 1501):
            code = midnight_code + minute
            before = digits(minute, midnight_code == 3000)
            after = digits(minute + 1, midnight_code == 3000)
            if base:
                row = [f"flap{d}" for d in before]
            else:
                outgoing = pose != 0 and tiles["tile0"].originOffsetY > 0
                row = ["clearFlap" if a == b else f"tile{a if outgoing else b}" for a, b in zip(before, after)]
            row.insert(2, "lights" if base else "clearColon")
            row = tuple(row)
            if row not in rows:
                name = f"row{len(rows)}"
                rows[row] = name
                metrics[name] = (3360, 0)
                expand.append(f"sub {name} by {' '.join(row)};")
            inputs = " ".join(f"input{d}" for d in str(code))
            combine.append(f"sub {inputs} by {rows[row]};")

    # The seconds widget reads the final two digits. Longer wall-clock
    # ligatures retain priority in the same lookup and share these PNGs.
    for second in range(60):
        # The delayed artwork timer holds the outgoing second for the entire flip.
        before = divmod(second, 10)
        after = divmod((second + 1) % 60, 10)
        if base:
            row = [f"flap{d}" for d in before]
        else:
            outgoing = pose != 0 and tiles["tile0"].originOffsetY > 0
            row = ["clearFlap" if a == b else f"tile{a if outgoing else b}" for a, b in zip(before, after)]
        name = f"seconds{second}"
        metrics[name] = (1536, 0)
        expand.append(f"sub {name} by {' '.join(row)};")
        combine.append(f"sub input{second // 10} input{second % 10} by {name};")

    font = FontBuilder(1152, isTTF=True)
    font.setupGlyphOrder(list(metrics))
    font.setupCharacterMap(cmap)
    font.setupGlyf({name: TTGlyphPen(None).glyph() for name in metrics})
    font.setupHorizontalMetrics(metrics)
    font.setupHorizontalHeader(ascent=960, descent=-192)
    font.setupNameTable({"familyName": family, "styleName": "Regular", "fullName": family,
                         "psName": family + "-Regular", "uniqueFontIdentifier": family + "-1"})
    font.setupOS2(sTypoAscender=960, sTypoDescender=-192, usWinAscent=960, usWinDescent=192,
                  sCapHeight=960, sxHeight=720)
    font.setupPost()
    font.font["sbix"] = newTable("sbix")
    font.font["sbix"].strikes[288] = strike
    addOpenTypeFeaturesFromString(font.font, "\n".join(["feature rlig {", "lookup Combine {", *combine,
        "} Combine;", "lookup Expand {", *expand, "} Expand;", "} rlig;"]))
    font.save(output / (family + "-Regular.ttf"))


build()
for frame in range(41):
    build(frame)
