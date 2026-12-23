# Cuts the music symbols that only imported songs need out of Bravura (SIL Open Font License).
# Writes symbols.png and symbols.lua, laid out like glyphs.png: one row for each ink color.
#   python3 symbols.py path/to/Bravura.otf
import sys
from PIL import Image, ImageDraw, ImageFont

SPACE = 16  # pixels in one staff space
NAMES = dict(
    bassclef=0xE064, doubleflat=0xE264, doublesharp=0xE263, doublewhole=0xE0A0,
    xwhole=0xE0A7, xhalf=0xE0A8, xblack=0xE0A9, diamondwhole=0xE0D8, diamondhalf=0xE0D9, diamondblack=0xE0DB,
    parenleft=0xE0F5, parenright=0xE0F6, rest32=0xE4E8, rest64=0xE4E9,
    flag32up=0xE244, flag32down=0xE245, flag64up=0xE246, flag64down=0xE247,
    accent=0xE4A0, marcato=0xE4AC, tremolo1=0xE220, tremolo2=0xE221, tremolo3=0xE222, trill=0xE566)
INKS = [(20, 20, 22), (214, 84, 0), (140, 140, 144), (236, 236, 232)]

font = ImageFont.truetype(sys.argv[1], SPACE * 4)
cells, x, tall = [], 2, 0
for name, code in NAMES.items():
    b = font.getbbox(chr(code), anchor="ls")
    b = (b[0] - 1, b[1] - 1, b[2] + 1, b[3] + 1)
    w, h = b[2] - b[0], b[3] - b[1]
    cells.append((name, code, b, x, w, h))
    x, tall = x + w + 3, max(tall, h)
row = tall + 3
sheet = Image.new("RGBA", (x, row * len(INKS)), (0, 0, 0, 0))
mask = Image.new("L", (x, row), 0)
draw = ImageDraw.Draw(mask)
for name, code, b, cx, w, h in cells:
    draw.text((cx - b[0], -b[1]), chr(code), fill=255, font=font, anchor="ls")
for i, ink in enumerate(INKS):
    strip = Image.new("RGBA", (x, row), ink + (0,))
    strip.putalpha(mask)
    sheet.paste(strip, (0, i * row))
sheet.save("symbols.png")
with open("symbols.lua", "w") as out:
    out.write("-- Where each music symbol sits in symbols.png. Made by tools/art/symbols.py; see glyphs.lua.\n")
    out.write("return {space=%d, row=%d, glyphs={\n" % (SPACE, row))
    for name, code, b, cx, w, h in cells:
        out.write("  %s={x=%d, w=%d, h=%d, ox=%d, oy=%d},\n" % (name, cx, w, h, b[0], b[1]))
    out.write("}}\n")
print(sheet.size)
