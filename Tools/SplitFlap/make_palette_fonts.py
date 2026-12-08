"""Generate colour fonts, or pass --mechanical for the split-blade artwork."""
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
destination = sources.parents[1] / "TheKitchenClockLiveActivity" / "FlapFrames"


# Keep the original 60-pose hinge position when exporting a shorter prefix.
mechanical_frames = 60
exported_blades = 40


def clock_digits(remaining):
    hours, minutes = divmod(remaining, 60)
    return hours // 10, hours % 10, minutes // 10, minutes % 10


def make_frame(frame, artwork, mechanical):
    family = f"FlapBlade{frame}" if mechanical else f"FlapFrame{frame}"
    font = FontBuilder(1152, isTTF=True)
    strike = Strike(ppem=288)
    cmap = {code: "empty" for code in range(32, 127)}
    cmap.update({code: "empty" for code in (0xA0, 0x2009, 0x202F)})
    clock_width = 4 * 768 + 288
    metrics = {".notdef": (0, 0), "empty": (0, 0), "clearFlap": (768, 0), "clearColon": (288, 0)}
    for digit in range(10):
        cmap[ord(str(digit))] = f"input{digit}"
        metrics[f"input{digit}"] = (clock_width // 3, 0)
    # A half-height strike still uses the full 288 px em. Place its bottom
    # edge at the hinge (+96) or at the bottom of the original digit (-48).
    upper = mechanical and frame <= mechanical_frames // 2
    offset = 96 if upper else -48
    for digit in range(10 if mechanical else 11):
        name = f"tile{digit}"
        metrics[name] = (768, 0)
        strike.glyphs[name] = Glyph(glyphName=name, originOffsetY=offset, graphicType="png ",
                                    imageData=(artwork / f"{digit}-{frame}.png").read_bytes())

    # Share identical transition rows and reuse each PNG across positions.
    combine, expand, patterns = [], [], {}
    for elapsed in range(601):
        remaining = 600 - elapsed
        before = clock_digits(remaining)
        after = clock_digits(max(0, remaining - 1))
        row = []
        for index, (old, new) in enumerate(zip(before, after)):
            if index == 2:
                row.append("clearColon")
            if old == new:
                row.append("clearFlap")
            elif mechanical:
                # Frame zero holds the incoming top. The moving front carries
                # the outgoing digit, and the reverse carries the incoming one.
                row.append(f"tile{old if upper and frame > 0 else new}")
            else:
                row.append(f"tile{10 if (old, new) == (0, 5) else old}")
        pattern = " ".join(row)
        if pattern not in patterns:
            name = f"row{len(patterns)}"
            patterns[pattern] = name
            metrics[name] = (clock_width, 0)
            expand.append(f"sub {name} by {pattern};")
        digits = " ".join(f"input{d}" for d in str(elapsed + 100))
        combine.append(f"sub {digits} by {patterns[pattern]};")
    rules = ["feature rlig {", "lookup Combine {", *combine, "} Combine;",
             "lookup Expand {", *expand, "} Expand;", "} rlig;"]
    font.setupGlyphOrder(list(metrics))
    font.setupCharacterMap(cmap)
    font.setupGlyf({name: TTGlyphPen(None).glyph() for name in metrics})
    font.setupHorizontalMetrics(metrics)
    font.setupHorizontalHeader(ascent=960, descent=-192)
    version = "1.5" if mechanical else "1.2"
    font.setupNameTable({
        "familyName": family, "styleName": "Regular",
        "uniqueFontIdentifier": f"{family}-Regular-{version}",
        "fullName": f"{family} Regular", "psName": f"{family}-Regular",
        "version": f"Version {version}00",
    })
    font.setupOS2(sTypoAscender=960, sTypoDescender=-192, usWinAscent=960, usWinDescent=192,
                  sCapHeight=960, sxHeight=720)
    font.setupPost()
    font.font["sbix"] = newTable("sbix")
    font.font["sbix"].strikes[strike.ppem] = strike
    addOpenTypeFeaturesFromString(font.font, "\n".join(rules))
    font.save(destination / f"{family}-Regular.ttf")


parser = ArgumentParser(description=__doc__)
parser.add_argument("--mechanical", action="store_true")
mechanical = parser.parse_args().mechanical
frames = range(exported_blades + 1) if mechanical else range(1, 31)
options = ["--mechanical"] if mechanical else ["--palettes", str(len(frames))]
destination.mkdir(exist_ok=True)
with TemporaryDirectory() as temp:
    run(["xcrun", "swift", "-module-cache-path", str(Path(temp) / "cache"),
         str(sources / "DrawGlyphs.swift"), *options], cwd=temp, check=True)
    for frame in frames:
        make_frame(frame, Path(temp), mechanical)
