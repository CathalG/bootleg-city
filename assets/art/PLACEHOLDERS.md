# Placeholders: code-drawn stand-ins that need real sprites

Everything the game draws in code (or with a borrowed sprite) where real art should go.
When a sprite lands, delete its row. Prompts live in `assets/art/PROMPTS.md` (city, by number)
and `assets/art/ui/PROMPTS.md` (UI). "Drop-in" means the code already loads the file if it
exists, so the sprite just needs saving at that path.

## City

2026-12-19: the Gemini sheets for GEMINI-PLACEHOLDER-PROMPTS.md #1-22 landed and
replaced the church, factory, pier warehouse, dock warehouses (3 looks), rubble,
traffic lights, tram poles, park railings, motorway deck and piers, harbour water,
yard dirt, boats (4 kinds x 8 headings), map pins, map toggles, every lens-card
icon, tags, bars, cartridge meter, arrows and card backdrops. Cut by
`assets/art/tools/cut_placeholder_sheets.py`. What is left:

| What | Where in code | Sprite needed | Prompt ref |
|---|---|---|---|
| Tram wires (contact wire over each track, span wires, hangers) | `iso_city_view.gd` `_build_wire_sprites()` | Probably keep as code: they're thin anti-aliased lines. Only replace if the art pass wants copper glints | none |
| Water edge: quay wall face, pier decks and side faces, bollards (flat colour quads; the water itself is now `ground/water.png`) | `IsoCityView._draw_harbour_ground()` | Cut but not placed yet: `sprites/harbour/quay-edge.png`, `pier-planks.png`, `bollard.png`, `rope-crates.png` (the quay and pier pieces run down-right, so they need fitting to the quay's geometry) | GEMINI-PLACEHOLDER-PROMPTS.md #11 |
| Park gates in the gap mid-side (left open) | `IsoCityView._park_props()` | Cut, not placed: `sprites/park/gates.png` (pair of open gates between two posts) | GEMINI-PLACEHOLDER-PROMPTS.md #8 |
| Block order flag (yellow pennant on a block with a queued order) | `iso_city_view.gd` `_draw_block_highlights()` | Cut, not wired: `ui/icons/flag.png` (white cloth for tinting) | GEMINI-PLACEHOLDER-PROMPTS.md #17 |
| Hover label box (citizen name/job), mood toast box, Ctrl "+" add badge | `iso_city_view.gd` `_draw_hover_citizen()`, `_draw_screen_layer()` | Cut, not wired: `ui/label-box.png`, `ui/toast-box.png`, `ui/icons/add.png` | GEMINI-PLACEHOLDER-PROMPTS.md #17, #19 |
| Dug-in businesses: the sandbag wall (stand-in: cut from the fortify icon and sheared onto the wall's angle) and the gunmen (stand-in: the walking gangster's standing pose) | `scripts/ui/order_map.gd` `_draw_bags()`, `_draw_man()` | Drop-in for the bags: `sprites/fortify/sandbags.png`, an isometric sandbag wall running down-right, bottom middle on the ground. Also a rifleman on lookout, idle and aiming, standing and crouched behind the wall | none yet: write with the watch-phase art |
| Police officers (stand-in: the businessman's walk sheet recoloured navy, by `tools/make_police_placeholders.py`) | `city_citizens.gd` `_look_for()`, `portraits.gd` | Drop-in: `sprites/citizens/police-1-<skin>.png` | PROMPTS.md #29 |
| Police stations (stand-in: the unused domed bank with a blue roof, lamp and sign, by the same tool) | `iso_city_view.gd` `ECON_ART` | Drop-in: `sprites/police/station.png` (+ `lights/`, `outline/` from `make_lights.py`) | PROMPTS.md #30 |
| Fire, the explosion, smoke, sparks, broken glass and coins in the watch phase (soft round dots and short lines) | `scripts/ui/watch_stage.gd` | Drop-in, 8 frames in a row each: `sprites/fx/explosion.png` and `sprites/fx/flame-window.png`. Smoke, sparks and glass can stay code | PROMPTS-watch.md W1; PROMPTS.md #28 (PR 27) |
| Burnt-out and smashed buildings (the building's own sprite, charred or with its windows blacked out by `tools/make_wrecks.py`) | `sprites/<sheet>/burnt/`, `broken/` | Painted versions of the buildings seen most | PROMPTS-watch.md W2, W3 |
| Men throwing, aiming, punching, falling and lying down (the walk and standing frames, tilted, with a drawn gun or bottle) | `watch_stage.gd` `draw_mover()` | Action sheets for gangsters, and an owner falling | PROMPTS.md #26, #27 (PR 27); shooting and being shot: PROMPTS-watch.md W4-W6; punching not written yet |
| Policemen in the watch phase (a gangster tinted blue) | `watch_stage.gd` `_police()` | A police walk sheet | PROMPTS.md #12 with a new character line |
| Dotted order lines, target icons' round backing, hatched ground you'd win | `scripts/ui/order_map.gd`, `territory_paint.gdshader` | None: overlays that are meant to be code | none |
| Missing building art (plain brown diamond) | `iso_city_view.gd` `_draw_building()` | None: only shows if a building's PNG is missing | none |
| Block selection outlines, territory paint, extort drag ring, light glow | `_draw_block_highlights()`, `territory_paint.gd`, `extort_area.gd`, `_build_glow()` | None: overlays that are meant to be code | none |

## UI

The game screen (2026-12-24: `scripts/ui/deco.gd` and the parts it lists). Rows marked
"stand-in" already show a real sprite, just one borrowed from something else
(`HudBrass.STANDIN` maps the missing icon names); dropping `icons/<name>.png`
in replaces it. Portraits: a painted `assets/art/portraits/<person_id>.png`
replaces the walk-sheet crop.

| What | Where in code | Sprite needed | Prompt ref |
|---|---|---|---|
| Person portraits on cards (painted for light-skinned gangsters and businessmen only; everyone else still a walk-sheet crop) | `scripts/ui/portraits.gd`: `assets/art/portraits/<person_id>.png`, then `portraits/kinds/<kind>-<n>-<skin>.png`, then the walk-sheet crop | More runs of GEMINI-PLACEHOLDER-PROMPTS.md #21-26: every kind (gangster, businessman, workman, woman, older-woman, newsboy) x skin (light, olive, brown, dark), several faces each so brothers differ | GEMINI-PLACEHOLDER-PROMPTS.md #21-26 |
| Racket icon for a racket with no category (stand-in: `safe`) | `HudBrass.STANDIN` `racket` | None needed unless a new category appears (Gambling and Vice have their own now) | n/a |
| Portrait fallback silhouette (fedora / cloche) | `scripts/ui/person_card.gd` `Portrait._draw_silhouette` (only when no walk sheet loads) | None once portraits exist; delete the code | n/a |

| Francie's portrait (stand-in: a generic painted gangster) | `scripts/ui/portraits.gd` `BOSS` | One portrait of Francie Hulahan, 29, just off the boat from Dublin | not written yet |
| Panels, paper pane and its side tabs, order cards, dials, action wheel, buttons (flat code-drawn shapes, as in the approved wireframe) | `scripts/ui/deco.gd`, `detail_pane.gd`, `order_bar.gd`, `crew_row.gd` | Paper and leather textures, if the flat look is to change | not written yet |
| Newspaper photographs (stand-in: the map itself or a painted portrait, printed as halftone) | `scripts/ui/newspaper_screen.gd` `_photograph()`, `newspaper_sheet.gd` | Press photographs of the big moments: a building on fire, a crime scene with police, a raid, a crowd at the docks, a mugshot | not written yet |
| The desk, the newspaper's paper and the ruled notepaper (code-drawn) | `desk_wood.gdshader`, `NewspaperSheet._draw()`, `WeekNote._draw()` | A desk top seen from above, a blank folded newspaper sheet, a sheet of notepaper | not written yet |
| Back room pictures, one per racket (18 stand-ins drawn in code) | `assets/art/rackets/<racket_id>.png`, shown by `detail_pane.gd` `_racket_head()` | A painted scene per racket, saved under the same name | `assets/art/rackets/PROMPTS.md` #1-18 |
| Business pictures (stand-in: the map sprite, tinted sepia) | `Deco.Picture`, kind `building` | A sepia street photograph per business type | not written yet |

Icons are sprite art. The weapons, cars and thugs ledger still has the older
brass and leather art (`hud_brass.gd`).
