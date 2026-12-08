"""Build the odd-minute mask used by MinuteBurstBall. Requires fontTools."""
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

# Sample the rightmost digit. Other characters in the English timer have no advance.
cmap = {code: "empty" for code in range(32, 127)}
cmap.update({code: "empty" for code in (0xA0, 0x2009, 0x202F)})
for digit in range(10):
    cmap[ord(str(digit))] = "odd" if digit % 2 else "even"

pen = TTGlyphPen(None)
pen.moveTo((0, -200))
pen.lineTo((0, 800))
pen.lineTo((1000, 800))
pen.lineTo((1000, -200))
pen.closePath()
glyphs = {name: TTGlyphPen(None).glyph() for name in (".notdef", "empty", "even")}
glyphs["odd"] = pen.glyph()

font = FontBuilder(1000, isTTF=True)
font.setupGlyphOrder(list(glyphs))
font.setupCharacterMap(cmap)
font.setupGlyf(glyphs)
font.setupHorizontalMetrics({name: (0 if name == "empty" else 1000, 0) for name in glyphs})
font.setupHorizontalHeader(ascent=800, descent=-200)
font.setupNameTable({
    "familyName": "Minute Gate",
    "styleName": "Regular",
    "uniqueFontIdentifier": "MinuteGate-Regular-1.0",
    "fullName": "Minute Gate Regular",
    "psName": "MinuteGate-Regular",
    "version": "Version 1.000",
})
font.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200)
font.setupPost()
font.save(Path(__file__).resolve().parents[1] / "TheKitchenClockLiveActivity" / "MinuteGate-Regular.ttf")
