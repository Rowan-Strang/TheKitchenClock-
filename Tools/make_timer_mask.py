"""Generate the 20-minute drift mask with fonttools. No emoji artwork is included."""

from pathlib import Path

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

output = Path(__file__).resolve().parents[1] / "TheKitchenClockLiveActivity" / "TimerColumns-Regular.ttf"
minutes = 20
strip_width = minutes * 100
font = FontBuilder(1000, isTTF=True)
characters = {ord(" "): "space", ord(":"): "colon"}
characters.update({ord(str(i)): f"digit{i}" for i in range(10)})
glyphs = {}
metrics = {}


def stripe(column):
    pen = TTGlyphPen(None)
    left = column * 100
    pen.moveTo((left, -200))
    pen.lineTo((left, 800))
    pen.lineTo((left + 100, 800))
    pen.lineTo((left + 100, -200))
    pen.closePath()
    return pen.glyph()


# The final MM:SS occupies five character widths, even with a leading hour's
# worth of minutes or a single minute digit in the first ten minutes.
for name in [".notdef", *characters.values()]:
    glyphs[name] = TTGlyphPen(None).glyph()
    metrics[name] = (strip_width // 5, 0)

for minute in range(minutes):
    glyphs[f"minute{minute}"] = TTGlyphPen(None).glyph()
    metrics[f"minute{minute}"] = (3 * strip_width // 5, 0)

for column in range(minutes):
    glyphs[f"stripe{column}"] = stripe(column)
    metrics[f"stripe{column}"] = (strip_width, column * 100)

font.setupGlyphOrder(list(glyphs))
font.setupCharacterMap(characters)
font.setupGlyf(glyphs)
font.setupHorizontalMetrics(metrics)
font.setupHorizontalHeader(ascent=800, descent=-200)
font.setupNameTable({
    "familyName": "Timer Orbit Stepped",
    "styleName": "Regular",
    "uniqueFontIdentifier": "TimerOrbitStepped-Regular-1.0",
    "fullName": "Timer Orbit Stepped Regular",
    "psName": "TimerOrbitStepped-Regular",
    "version": "Version 1.000",
})
font.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200)
font.setupPost()

# With hours hidden, the last two minute digits determine the loop phase
# because 100 is divisible by 20. Match MM: before falling back to M:.
rules = ["feature rlig {", "lookup MinutePair {"]
for minute in range(100):
    rules.append(f"sub digit{minute // 10} digit{minute % 10} colon by minute{minute % minutes};")
rules.extend(["} MinutePair;", "lookup SingleMinute {"])
for minute in range(10):
    rules.append(f"sub digit{minute} colon by minute{minute};")
rules.extend(["} SingleMinute;", "lookup Orbit {"])
for minute in range(minutes):
    for second in range(60):
        rules.append(f"sub minute{minute} digit{second // 10} digit{second % 10} by stripe{minute};")
rules.extend(["} Orbit;", "} rlig;"])
addOpenTypeFeaturesFromString(font.font, "\n".join(rules))
font.save(output)
