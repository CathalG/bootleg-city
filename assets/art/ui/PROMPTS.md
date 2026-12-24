# UI art prompts (HUD, 1920s leather and brass)

The game already draws every piece below in code. When a file exists in
`assets/art/ui/` with the name given, the game uses it instead, so these
can arrive one at a time. Drafts can come from ChatGPT now. Do the finals in
the asset-generation pass with Nano Banana, using the same wording so the
set stays consistent.

**Style reference:** `assets/art/ui/reference/hud-mockup-chatgpt.png`
(project files: `ui/reference/hud-mockup-chatgpt.png`). Cathal's ChatGPT
mockup, approved 2026-12-17 as the target look: green leather and brass
panels, parchment ledger with a pinned photo, desk props (ashtray, coffee,
pen) with warm lamp shading. Attach it as an image reference when generating
UI art, and match its shading and materials.

**Shared style line (paste at the start of every prompt):**

> Art Deco era (1920s Chicago) game UI asset, painted semi-realistic style
> matching an isometric city builder. Materials: dark bottle-green tooled
> leather, aged polished brass with small domed rivets, cream parchment,
> dark walnut wood. Warm desk-lamp light from the top left, soft shadows.
> No text, no letters, no numbers, no watermark. Transparent background
> (or flat pure magenta #FF00FF if transparency is not available).

---

## 1. Icon sheet → `icons/<name>.png` (one 64x64 PNG each, I'll slice the sheet)

> [style line] A sprite sheet of 16 icons in a 4 by 4 grid, each centred in
> its own square cell with plenty of empty space round it, all the same size
> and line weight. Each icon is a small embossed brass emblem with a dark
> outline, readable at 32 pixels. In order, left to right and top to bottom:
> 1 a fedora hat, 2 a stack of gold coins, 3 a police badge star,
> 4 a desk calendar page, 5 a map pin, 6 a brass knuckle-duster,
> 7 a gun-sight crosshair, 8 a money bag, 9 a revolver in side view,
> 10 a watchful eye, 11 a baseball bat, 12 a flame, 13 a sealed envelope,
> 14 a leather ledger book, 15 a rubber stamp, 16 a compass rose.

Names in order: outfit, cash, heat, actions, territory, muscle, rivals,
extort, attack, intimidate, assault, torch, bribe, ledger, end-week, compass-small.

## 2. Leather panel frame → `frame-leather.png` (9-slice)

> [style line] One square UI panel, seen flat and front-on, filling the
> image: a dark bottle-green pebbled leather centre inside a thin polished
> brass frame with a fine inner brass pinstripe. Exactly one small domed
> brass rivet in each of the four corners and nowhere else. The border has
> the same thickness on all four sides (about 6 percent of the width), with
> no ornaments in the middle of the edges, so it can be stretched as a
> nine-slice. The leather texture is even, with no vignette.

## 3. Parchment page → `frame-parchment.png` (9-slice)

> [style line] One square sheet of aged cream ledger parchment, flat and
> front-on, filling the image. Slightly darker, worn edges and faint tea
> stains near the border, an even clean middle, gently uneven torn edges.
> The edge wear is the same on all four sides so it can be stretched as a
> nine-slice.

## 4. Map bezel → `frame-bezel.png` (9-slice)

> [style line] One square picture-frame border seen flat and front-on: dark
> walnut wood moulding with a thin polished brass inner lip and small brass
> corner brackets. The centre is plain flat black (it will be cut out). The
> border is the same thickness on all four sides, with no ornaments in the
> middle of the edges, so it can be stretched as a nine-slice.

## 5. Compass → `compass.png`

> [style line] A round brass compass rose medallion seen straight from above,
> eight points, the north point slightly longer and brighter, on a dark green
> enamel disc in a brass ring. Engraved N only (this one may have the letter N).

## 6. Desk props → `props/coffee.png`, `props/pen.png`, `props/ashtray.png`

> [style line] Three separate objects seen from above at a slight angle,
> each on its own, spaced apart: a white china cup of black coffee on a
> saucer, a black fountain pen with a gold nib lying diagonally, and a heavy
> cut-glass ashtray with a half-smoked cigar.

## 7. Business photo frame (optional) → `photo-frame.png`

> [style line] An empty white-bordered 1920s photograph print, slightly
> curled, with a steel paper clip at the top right. The picture area is flat
> mid grey (it will be replaced by a sepia building picture).

## 8. Lens card icon sheet → `icons/<name>.png` (2026-12-19, replaces stand-ins in PLACEHOLDERS.md)

> [style line] A sprite sheet of 16 icons in a 4 by 4 grid, each centred in
> its own square cell with plenty of empty space round it, all the same size
> and line weight as the first icon sheet. Each icon is a small embossed brass
> emblem with a dark outline, readable at 24 pixels. In order, left to right
> and top to bottom: 1 a police badge (shield with a star), 2 sandbags piled
> in a shop doorway, 3 a hammer crossed with a saw, 4 a magnifying glass over
> a folded street map, 5 a pair of dice, 6 a lipstick and a garter, 7 a rifle
> standing against a door, 8 a clenched fist, 9 a small pay envelope,
> 10 a brass cash register, 11 a lapel pin shaped like a star, 12 three
> fedoras in a row, 13 a crescent moon, 14 a sun, 15 a red ink "void" cross
> stamp mark, 16 an open notebook with a pencil.

Names in order: heat, fortify, upgrade, zoom, racket-gambling, racket-vice,
garrison, resistance, wage, income, captain, crew, night, day, cancel, history.

## 9. Portraits → `../portraits/<kind>-<n>-<skin>.png` (2026-12-19)

> [style line, but: sepia photograph, not brass] A 1920s studio portrait
> photograph, head and shoulders, three-quarter view, soft studio light,
> plain mottled grey backdrop, sepia toned, slight film grain. Subject: [a
> hard-faced Irish gangster in his twenties, dark overcoat and fedora | a
> stout businessman in a three-piece suit | a dock workman in a flat cap |
> a young woman in a cloche hat | an older woman in a shawl | a newsboy in a
> cap]. One portrait per image, square, 512 x 512.

Make several per kind and skin tone (light, olive, brown, dark) so two
brothers in the same crew don't share a face. Until these exist, cards cut
the face from the walk sheet (`scripts/ui/portraits.gd`).

---

**Getting them into the game:** save each image into the project chat or
the Desktop `gemini-sheets` folder, and tell me which prompt it answers.
I'll cut out the background, slice the icon sheet into 64x64 files, set the
nine-slice margins and put them in `assets/art/ui/`.
