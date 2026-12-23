# Redrawing the pixel art

These scripts draw everything in `Reaper Practice/coach/art/`: the backgrounds, characters, icons, title and fonts.
They need Python 3 with `numpy` and `pillow`, and three fonts from [Google Fonts](https://github.com/google/fonts/tree/main/ofl).

From this folder:

```sh
for f in pressstart2p/PressStart2P-Regular jersey10/Jersey10-Regular metalmania/MetalMania-Regular; do
  curl -fL --create-dirs -o "fonts/$f.ttf" "https://raw.githubusercontent.com/google/fonts/main/ofl/$f.ttf"
done
python3 bg.py          # bg0.png to bg3.png
python3 sprites.py     # actors.png
python3 ui.py          # icons.png, font_big.png, font_body.png and art.lua
cp *.png art.lua "../../Reaper Practice/coach/art/"
```

`lib.py` holds the shared noise, palettes and dithering. Copy `art.lua` together with the pictures, because it says where each one sits.

`symbols.py` cuts `coach/symbols.png` and `symbols.lua` from Bravura, for imported songs. Its first lines say how to run it.
The other music symbols, in `coach/glyphs.png`, come from `tools/test/make_glyphs.py`.
