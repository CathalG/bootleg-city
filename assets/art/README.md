# Bootleg City art assets

Working folder for the isometric 1920s city: generated sheets in, cut sprites out, placed on a grid.

## Layout
- `reference/` raw Gemini (Nano Banana) sheets, named `sheet-NN.jpg|png`
- `sprites/sheet-NN/` transparent PNGs cut from each sheet, named by what they are
- `catalog.json` every sprite with kind (building, ground, vehicle, prop, structure), footprint in tiles, and where it came from
- `tools/slice_sheet.py` cuts a sheet into sprites: `python3 slice_sheet.py reference/sheet-02.png /tmp/out --prefix s02`
- `builder/index.html` the grid builder page (published as an artifact)

## Grid conventions
- 2:1 isometric diamonds, 128 x 64 px per tile at game scale
- Sheet-01 scale: one tile is about 145 px of sheet width, so everything is drawn at 128/145
- Buildings take a 2x2 footprint, street/sidewalk tiles 1x1, cars and props sit inside a tile
- Sprites are anchored at bottom-centre on the footprint's front corner
- Flipping a sprite horizontally swaps its iso axis, so one street tile covers both directions

## Style (from sheet-01)
Late-1920s American city, hand-drawn pixel-painterly look with dark outlines; brick reds, limestone, copper-green roofs, cobblestone and grey asphalt; warm window glow; light from the upper left; 2:1 isometric angle, camera from the south.

## Prompt template for new sheets
> Isometric 2:1 game asset sheet, 1920s American gangster-era city, same style as the reference image: hand-painted pixel-art look with dark outlines, muted brick, limestone and copper palette, light from the upper left. [LIST OF ASSETS, e.g. "a pawn shop, a pool hall, a police station, a church"]. Each asset on its own square sidewalk base, separated by generous empty space, no overlapping, no shadows reaching other assets, no text labels. **Plain solid magenta (#FF00FF) background, no grid.**

Attach sheet-01 as the style reference each time.

Why the background matters: sheet-01's teal background is close in colour to the green roofs and dark car bodies, so the cutter lost the el-station canopy and parts of the green car roofs. A flat magenta (or pure white) background cuts cleanly. Download as PNG if Gemini offers it; JPEG adds fringing.

## People
- `sprites/people/<id>_<dir>.png`, dir in s, sw, w, nw, n, ne, e, se (clockwise from facing the viewer)
- Sheet order Gemini gave for gangster-01 matched that order left to right; keep asking for it
- Grid moves map to facings: +x = se, -x = nw, +y = sw, -y = ne
- Cut magenta sheets with `--despill --join 10`
- No walk frames yet: figures glide with a small bob. Next prompt: same character, 3-frame walk cycle for the sw and se facings only (the other two diagonals are mirrors)

## Known gaps in sheet-01 cuts
- `el-station-partial`: canopy roof missing
- `sedan-green-a`, `pickup-green`: roofs partly missing
- `delivery-truck-crates` is merged with a telephone pole
- Fire hydrant and the small lamp post were not cut out
