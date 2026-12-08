"""Generate 20 pre-rendered PNG scenes in one clock font using fontTools."""
from pathlib import Path
from struct import pack
from zlib import compress, crc32

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
from fontTools.ttLib.tables.sbixGlyph import Glyph
from fontTools.ttLib.tables.sbixStrike import Strike

# Alternate warm and cool palettes to make minute boundaries conspicuous.
palettes = [
    ("FFCB68", "FF6947", "C12B68"), ("5BF1E2", "268ADD", "40269C"),
    ("FFC3D6", "FB6197", "842FC3"), ("D8F889", "40CD99", "096B79"),
    ("FFE9AB", "F7A32D", "BE4325"), ("9CDEFF", "6663FC", "36216C"),
    ("FFE2BB", "ED8694", "8D3D83"), ("8CECE6", "19B6C1", "064580"),
    ("EFCEFF", "BA75F9", "6431B9"), ("F6F598", "9ACF4C", "207C61"),
    ("FFC180", "FA4B4B", "9B124E"), ("9CF1FF", "3283FF", "22326F"),
    ("FF98C8", "DB3891", "571256"), ("A8FFD1", "00B995", "075C57"),
    ("FFF5B1", "FFBE50", "DB6450"), ("B6BDFF", "7050D1", "291945"),
    ("FFD3B1", "FF866A", "C23C42"), ("AAFFEA", "21BCE3", "4644B7"),
    ("FFC2F4", "CD59EC", "583798"), ("BDFFBD", "36C8A5", "125B83"),
]
width, height = 384, 144


def chunk(tag, data):
    return pack(">I", len(data)) + tag + data + pack(">I", crc32(tag + data))


def gradient_png(palette):
    # Sample the diagonal once. Each successive row starts one pixel further along it.
    colors = [bytes.fromhex(value) for value in palette]
    ramp = bytearray()
    for index in range(width + height - 1):
        position = 2 * index / (width + height - 2)
        start = min(int(position), 1)
        t = position - start
        ramp.extend(round(a + (b - a) * t) for a, b in zip(colors[start], colors[start + 1]))
    rows = b"".join(b"\0" + ramp[3*y:3*(y + width)] for y in range(height))
    header = pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", compress(rows, 9)) + chunk(b"IEND", b""))


# Match the elapsed timer's last M:SS or MM:SS, including after 100 minutes.
# The leading hundreds digit is blank. A minute's 60 timestamps share one PNG.
strike = Strike(ppem=height)
font = FontBuilder(height * 5, isTTF=True)
cmap = {ord(" "): "space", ord(":"): "colon"}
cmap.update({ord(str(i)): f"digit{i}" for i in range(10)})
metrics = {name: (width, 0) for name in [".notdef", *cmap.values()]}
rules = ["feature rlig {", "lookup MinutePair {"]
for minute in range(100):
    rules.append(f"sub digit{minute // 10} digit{minute % 10} colon by minute{minute % 20};")
rules.extend(["} MinutePair;", "lookup SingleMinute {"])
for minute in range(10):
    rules.append(f"sub digit{minute} colon by minute{minute};")
rules.extend(["} SingleMinute;", "lookup Scene {"])
for minute, palette in enumerate(palettes):
    name = f"scene{minute}"
    metrics[f"minute{minute}"] = (width * 3, 0)
    metrics[name] = (width * 5, 0)
    strike.glyphs[name] = Glyph(glyphName=name, originOffsetY=-24, graphicType="png ",
                                imageData=gradient_png(palette))
    for second in range(60):
        rules.append(f"sub minute{minute} digit{second // 10} digit{second % 10} by {name};")
rules.extend(["} Scene;", "} rlig;"])

font.setupGlyphOrder(list(metrics))
font.setupCharacterMap(cmap)
font.setupGlyf({name: TTGlyphPen(None).glyph() for name in metrics})
font.setupHorizontalMetrics(metrics)
font.setupHorizontalHeader(ascent=600, descent=-120)
font.setupNameTable({
    "familyName": "Gradient Clock",
    "styleName": "Regular",
    "uniqueFontIdentifier": "GradientClock-Regular-1.0",
    "fullName": "Gradient Clock Regular",
    "psName": "GradientClock-Regular",
    "version": "Version 1.000",
})
font.setupOS2(sTypoAscender=600, sTypoDescender=-120, usWinAscent=600, usWinDescent=120)
font.setupPost()
bitmaps = newTable("sbix")
bitmaps.strikes[height] = strike
font.font["sbix"] = bitmaps
addOpenTypeFeaturesFromString(font.font, "\n".join(rules))
font.save(Path(__file__).resolve().parents[1] / "TheKitchenClockLiveActivity" / "GradientClock-Regular.ttf")
