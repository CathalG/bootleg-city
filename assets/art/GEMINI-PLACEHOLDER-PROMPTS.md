# Gemini prompts for every code-drawn placeholder

One paste-ready prompt per sheet, covering everything the game currently draws as
vectors in code or borrows from another sprite (the City and UI tables in
`assets/art/PLACEHOLDERS.md`, PRs #13, #14 and #15). Written 2026-12-19 for Gemini
(Nano Banana), app or paid API.

**How to run them**

- One prompt = one image. Attach the reference named in the heading every time.
- Every sprite prompt asks for a flat solid magenta `#FF00FF` background, lots of
  space between pieces and no text, so the slicer cuts them cleanly. Textures
  (#10, #16) fill the whole square instead.
- Download as PNG. Save into Desktop `gangsters-successor\gemini-sheets\` and tell
  Claude which number it answers; Claude cuts it, drops it at the path given and logs
  it in `AI-CONTENT-LOG.md` with this file as the prompt ref.
- Reference paths are in the repo (project-files copies are under `city-assets/reference/`
  and `ui/reference/`). City style master: `assets/art/reference/sheet-01.jpg`.
- All designs are original: no names, logos or layouts from any other game.

Skip list (meant to stay code): tram wires, selection outlines, territory paint,
extort drag ring, light glow, the "missing building" brown diamond.

---

## City

### 1. Traffic lights, 3 states (attach `reference/sheet-01.jpg`)
Cuts to `sprites/signals/traffic-light-green.png`, `-amber.png`, `-red.png`.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw a late-1920s American city TRAFFIC SIGNAL: a slim dark-green cast-iron post with a moulded base, topped by one signal head with three round lenses stacked vertically (red top, amber middle, green bottom), each under a small hood visor, the head facing down-left towards the viewer.

Draw it 3 times in one row with lots of space between them, identical except which lamp is lit: 1. green lit and glowing, red and amber dark; 2. amber lit, others dark; 3. red lit, others dark.

Tall and thin, about the height of a street lamp in the reference. Same size and position in every copy, bases on one ground line. No ground, no shadow, no text or labels. Flat solid magenta (#FF00FF) background.
```

### 2. Tram wire poles (attach `reference/sheet-01.jpg`)
Cuts to `sprites/tram/catenary-pole.png` (+ `-sign`, `-wood` variants).
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw a 1920s streetcar OVERHEAD-WIRE POLE standing on a kerb: a tall tapered steel pole painted dark green, a decorative cast-iron base collar, a ball finial on top, and just below the top a short crossarm running diagonally down-right across the image (along the isometric grid) carrying two small porcelain insulators.

Draw 3 variants in one row with lots of space between them: 1. the plain pole; 2. the same pole with an empty street-sign bracket halfway up; 3. a cheaper creosoted brown timber pole with the same crossarm, for poorer districts.

Each about twice the height of the street lamp in the reference, all the same height, bases on one ground line. No wires, no ground, no shadow, no text. Flat solid magenta (#FF00FF) background.
```

### 3. Destroyed building lots (attach `reference/sheet-01.jpg`)
Cuts to `sprites/rubble/rubble-1.png` ... `-4.png`.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw 4 DESTROYED BUILDING LOTS, each on exactly one square lot seen as a 2:1 diamond, the same lot size as the buildings in the reference:
1. a burnt-out brick shop: two blackened wall stubs one storey high, collapsed charred roof beams, heaps of scorched brick, wisps of smoke and glowing embers;
2. a bombed storefront: front blown out, rubble spilling across the pavement, a broken hanging sign with no lettering, shattered glass;
3. a cleared rubble lot: low heaps of brick and timber, one broken doorframe still standing, weeds starting;
4. a burnt-out timber-frame house: blackened frame, sagging roof, a chimney left standing.

Same lot size and scale for all four, in a 2 x 2 grid with lots of space between them. Nothing outside each lot's diamond, no shadow beyond it, no text. Flat solid magenta (#FF00FF) background.
```

### 4. Parish church filling a whole block (attach `reference/sheet-01.jpg`)
Cuts to `sprites/landmarks/church.png`. A block is 3 x 3 lots.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw ONE large 1920s American parish CHURCH that fills an entire city block: a square plot seen as a 2:1 diamond, exactly 3 times as wide as one building lot in the reference. Grey limestone, a long nave with a steep slate roof, short transepts, tall arched stained-glass windows, a square bell tower with a copper-green spire and cross at the front corner, main doors at its foot facing down-left. A small churchyard of grass, headstones and an iron fence fills the rest of the plot right to its edges.

The plot's diamond touches the left, right and bottom edges of the image (its bottom corner at the bottom of the image). No street, no shadow beyond the plot, no text or signs. Flat solid magenta (#FF00FF) background.
```

### 5. Factory filling a whole block (attach `reference/sheet-01.jpg`)
Cuts to `sprites/landmarks/factory.png`.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw ONE 1920s American FACTORY that fills an entire city block (a square plot seen as a 2:1 diamond, 3 times as wide as one lot in the reference): a long red-brick works with a sawtooth roof of glazed north lights, a three-storey brick office block with rows of windows along the down-left side, a tall round brick chimney at the near corner, loading doors, and a cinder yard with crates and a parked delivery truck filling the plot to its edges.

The plot's diamond touches the left, right and bottom edges of the image. No street, only a faint wisp of smoke, no text or company names. Flat solid magenta (#FF00FF) background.
```

### 6. Pier warehouse spanning two blocks (attach `reference/sheet-01.jpg`)
Cuts to `sprites/landmarks/pier-warehouse.png`. Footprint about 7.3 x 3 lots.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw ONE very long 1920s waterfront PIER WAREHOUSE on a rectangular plot seen in 2:1 isometric: about 7 lots long running from upper-left to lower-right (along the isometric grid) and 3 lots deep. A corrugated-iron and timber shed with a low pitched roof running the full length, a row of big sliding cargo doors along the down-left side with clerestory windows above, a gable end facing down-right with double cargo doors, a railway siding along the down-left edge, and a concrete apron filling the plot to its edges.

The plot's corners touch the left, right and bottom edges of the image. No water, no ships, no text or painted names. Flat solid magenta (#FF00FF) background.
```

### 7. Dockside warehouse, one lot, 3 variants (attach `reference/sheet-01.jpg`)
Cuts to `sprites/landmarks/dock-warehouse-1.png` ... `-3.png` (replaces the borrowed wholesale warehouse).
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw 3 variants of a small 1920s DOCKSIDE WAREHOUSE, each on exactly one square lot like the buildings in the reference, the building filling its lot to the edges:
1. three or four storeys of soot-stained brick, a hoist beam with a pulley over stacked loading doors, ground-floor cargo doors, barrels and crates on the pavement;
2. the same type with a blank painted wall sign and a timber water tank on the roof;
3. a single-storey timber-and-corrugated-iron store with a sliding door.

One row, lots of space between them. No text, no shadow beyond each lot. Flat solid magenta (#FF00FF) background.
```

### 8. Park railings and gates (attach `reference/sheet-01.jpg`)
Cuts to `sprites/park/railing.png`, `railing-post.png`, `gates.png`.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw park ironwork as separate pieces with lots of space between them:
1. a short straight run of black wrought-iron railing (spear-topped bars between two rails, about waist high on a person) running down-right along the isometric grid, with clean cut ends so runs join end to end;
2. the same run running down-left;
3. a matching square stone gate post with a ball finial;
4. a pair of open iron park gates between two such posts.

No ground, no shadow, no text. Flat solid magenta (#FF00FF) background.
```

### 9. Elevated highway deck and piers (attach `reference/sheet-01.jpg`)
Cuts to `sprites/motorway/deck.png` (tiling strip) and `sprites/motorway/pier.png`.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw pieces of a late-1920s ELEVATED CITY HIGHWAY, lots of space between them:
1. a straight section of deck running down-right along the isometric grid: four lanes of grey asphalt with white lane lines, low concrete parapets with recessed decorative panels on both edges, and a deep concrete fascia beam under the near edge. Both cut ends are clean straight lines so sections tile end to end.
2. the same section running down-left.
3. a single square concrete support pier with a flared cap, tall enough for a streetcar to pass under.

No ground, no shadow, no cars, no text. Flat solid magenta (#FF00FF) background.
```

### 10. Harbour water texture (no reference)
Saves to `assets/art/ground/water.png`.
```
A seamless, tileable TOP-DOWN texture of dark harbour water in a 1920s port: grey-green, slightly oily, small choppy ripples and a few lighter glints, no boats, debris or objects. Hand-painted pixel-art look, muted palette, even flat lighting. Square image; the edges must wrap seamlessly left-right and top-bottom. No text.
```

### 11. Quay edge, wharf and pier planks (attach `reference/sheet-01.jpg`)
Cuts to `sprites/harbour/quay-edge.png`, `pier-planks.png`, `bollard.png`.
```
Using the attached image as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw harbour pieces with lots of space between them:
1. a long straight granite QUAY EDGE running down-right along the isometric grid: dressed stone blocks on top, a sheer stone face dropping to the waterline with iron mooring rings and weed at the bottom; clean cut ends so pieces tile end to end;
2. a TIMBER PIER section running down-right: weathered planks laid across, timber piles below the deck down to the waterline; clean cut ends;
3. a cast-iron mooring bollard;
4. a coil of rope and a stack of two crates on a pallet.

No water, no ground, no shadow, no text. Flat solid magenta (#FF00FF) background.
```

### 12-15. Boats in 8 headings (attach `reference/sheet-01.jpg` and `reference/new/veh-sedan-black.jpg`)
One sheet per boat. Cuts to `sprites/boats/<kind>/<s|sw|w|nw|n|ne|e|se>.png`. Run the prompt 4 times, swapping the BOAT line.
```
Using the attached images as the exact style reference (same 2:1 isometric camera from the south, same hand-painted pixel-art look, dark outlines, muted 1920s palette, light from the upper left), draw the same harbour boat 8 times in a 4 x 2 grid with lots of space between them, one per compass heading.
Row 1, left to right: bow towards the viewer (south), south-west, west (side view pointing left), north-west.
Row 2, left to right: bow away from the viewer (north), north-east, east (side view pointing right), south-east.

BOAT: [paste one line below]

Exactly the same boat, size and scale in every view, the hull cut off cleanly at the waterline. No water, no wake, no shadow, no text or names on the hull. Flat solid magenta (#FF00FF) background.
```
- **12 tug**: a 1920s harbour tugboat, black hull with a red boot-top stripe, rope fender on the bow, white wheelhouse, tall black funnel with a red band.
- **13 barge**: a long flat-bottomed coal barge, black hull, low timber deckhouse at the stern, heaped coal cargo.
- **14 lighter**: a low covered lighter, dark hull, cargo of crates under a lashed green tarpaulin.
- **15 steamer**: a small coastal steamer, black hull, white two-deck superstructure with portholes, two buff funnels, a short mast fore and aft.

### 16. Back-yard dirt texture (no reference)
Replaces the self-painted `assets/art/ground/yard.png`.
```
A seamless, tileable TOP-DOWN texture of a 1920s city back yard: packed grey-brown dirt with cinders, a few cracked flagstones half sunk in the mud, puddle stains, scattered gravel and straw. Hand-painted pixel-art look, muted palette, even flat lighting with no shadows or highlights that would repeat visibly when tiled, nothing taller than a pebble. Square image; the edges must wrap seamlessly left-right and top-bottom. No text.
```

### 17. Map pins, flag and map toggles (attach `ui/reference/chatgpt-2026-12-17/bootleg_city_ui_sprite_atlas.png`)
Cuts to `assets/art/ui/icons/pin-gang.png`, `pin-front`, `pin-warning`, `pin-destroyed`, `pin-order`, `flag`, `sound-on`, `sound-off`, `day`, `night`, `add` (the Ctrl "+" badge).
```
Using the attached icon sheet as the exact style reference (same engraved brass-and-ink 1920s look, same line weight), draw 11 small game icons, each readable at 24 pixels, centred in its own square cell with lots of space around it, in a neat grid of 4 columns:
1 a round map pin with a plain white centre; 2 a diamond-shaped map pin with a plain white centre; 3 a round amber warning pin with an exclamation mark; 4 a red X made of two crossed splintered planks; 5 a small round yellow order pin; 6 a small pennant flag on a thin pole with plain white cloth; 7 a brass speaker horn; 8 the same horn with a small red cross; 9 a sun; 10 a crescent moon; 11 a small round brass button with a raised plus sign.
No text or labels. Flat solid magenta (#FF00FF) background.
```

---

## UI

Shared style line, already pasted into each prompt below. Attach
`assets/art/ui/reference/hud-mockup-chatgpt.png` and
`assets/art/ui/reference/chatgpt-2026-12-17/bootleg_city_ui_sprite_atlas.png` every time.

### 18. Lens card icons, 16 (replaces every `HudBrass.STANDIN`)
Cuts to `assets/art/ui/icons/<name>.png`, 64 x 64. Names in order: heat, fortify, upgrade, zoom, racket-gambling, racket-vice, garrison, resistance, wage, income, captain, crew, night, day, cancel, history.
```
Art Deco era (1920s Chicago) game UI asset, painted semi-realistic style matching an isometric city builder, matching the attached mockup and icon sheet. Materials: dark bottle-green tooled leather, aged polished brass with small domed rivets, cream parchment, dark walnut wood. Warm desk-lamp light from the top left, soft shadows. No text, no letters, no numbers, no watermark.

A sprite sheet of 16 icons in a 4 by 4 grid, each centred in its own square cell with plenty of empty space round it, all the same size and line weight as the attached icon sheet. Each icon is a small embossed brass emblem with a dark outline, readable at 24 pixels. Left to right, top to bottom: 1 a police badge (shield with a star), 2 sandbags piled in a shop doorway, 3 a hammer crossed with a saw, 4 a magnifying glass over a folded street map, 5 a pair of dice, 6 a lipstick and a garter, 7 a rifle standing against a door, 8 a clenched fist, 9 a small pay envelope, 10 a brass cash register, 11 a star-shaped lapel pin, 12 three fedoras in a row, 13 a crescent moon, 14 a sun, 15 a red ink cross stamp mark, 16 an open notebook with a pencil.

Flat solid magenta (#FF00FF) background.
```

### 19. Card bits: tags, bars, meter, arrows, label boxes
Cuts to `assets/art/ui/tag.png` (9-slice, tinted per status in code), `bar-empty.png`, `bar-fill.png`, `meter-on.png`, `meter-off.png`, `arrow-up.png`, `arrow-down.png`, `label-box.png`, `toast-box.png`.
```
Art Deco era (1920s Chicago) game UI asset, painted semi-realistic style matching an isometric city builder, matching the attached mockup and icon sheet. Materials: dark bottle-green tooled leather, aged polished brass with small domed rivets, cream parchment, dark walnut wood. Warm desk-lamp light from the top left, soft shadows. No text, no letters, no numbers, no watermark.

A sprite sheet of small UI pieces laid out in rows with lots of empty space between every piece:
Row 1: a blank rectangular enamel label tag with a thin brass rim and rounded corners, plain off-white face (wide, short, empty so text can go on it); the same tag in plain cream paper with a slightly torn edge.
Row 2: an empty horizontal stat bar, a recessed groove in cream ledger paper with a thin ink border; the matching fill strip drawn in dark ink-blue wash, same length and height.
Row 3: a brass rifle cartridge standing upright, polished and lit; the same cartridge spent, dull and dark.
Row 4: a small brass up-arrow with a green enamel inlay; a small brass down-arrow with a red enamel inlay.
Row 5: a blank rectangular parchment label box with a thin brass frame (empty, for a name tooltip); a wider blank parchment banner box with brass corner pieces (empty, for a pop-up message).

Every piece flat-on to the camera, no perspective. Flat solid magenta (#FF00FF) background.
```

### 20. Card picture backdrops
Cuts to `assets/art/ui/backdrop-studio.png`, `backdrop-sky.png`, `photo-corners.png`.
```
Art Deco era (1920s Chicago) game UI asset, painted semi-realistic style matching an isometric city builder, matching the attached mockup. No text, no letters, no numbers, no watermark.

Three separate pieces side by side with lots of empty space between them:
1. a square 1920s photographer's studio backdrop: soft mottled grey painted canvas, gently lighter in the centre, faint film grain, sepia toned, nothing in front of it;
2. a square sepia photographic print of an empty overcast city sky with soft clouds, faint grain, slightly darker at the corners;
3. a set of four black paper photo-album corner mounts, arranged as if holding an invisible square photo, with the middle left empty.

Flat solid magenta (#FF00FF) background around the pieces.
```

### 21-26. Portraits (no magenta: square photo)
Save as `assets/art/portraits/<kind>-<n>-<skin>.png`, 512 x 512. Run each subject several times with skin tone light, olive, brown and dark, so brothers in one crew don't share a face.
```
A 1920s studio portrait photograph, head and shoulders, three-quarter view, soft studio light, plain mottled grey painted backdrop, sepia toned, slight film grain, painted semi-realistic style matching the attached game UI mockup. One person, square image, no frame, no text, no watermark. Subject: [paste one line below], [skin tone] skin.
```
- **21 gangster**: a hard-faced young man in his twenties, dark overcoat with the collar up, fedora tipped low, a scar or broken nose optional.
- **22 businessman**: a stout middle-aged man in a three-piece suit, watch chain, bowler hat, neat moustache.
- **23 workman**: a weathered dock worker in a flat cap, collarless shirt and braces, stubble.
- **24 woman**: a young woman with bobbed hair under a cloche hat, beaded necklace.
- **25 older-woman**: an older woman in a dark shawl and headscarf, lined face, kind eyes.
- **26 newsboy**: a boy of about twelve in a newsboy cap and jacket, cheeky grin.

---

**Next, when the big asset pass starts:** Cathal wants every building in terraced,
semi-detached and detached variants, business blocks filled to the edges of their
squares with alleys behind them, and damage states (torched, blown up, trashed) per
building. #3 covers generic destroyed lots only; the per-building damage and variant
sheets are separate prompts, still to be written with him.
