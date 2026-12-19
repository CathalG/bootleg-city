# Placeholders: code-drawn stand-ins that need real sprites

Everything the game draws in code (or with a borrowed sprite) where real art should go.
When a sprite lands, delete its row. Prompts live in `assets/art/PROMPTS.md` (city, by number)
and `assets/art/ui/PROMPTS.md` (UI). "Drop-in" means the code already loads the file if it
exists, so the sprite just needs saving at that path.

## City

| What | Where in code | Sprite needed | Prompt ref |
|---|---|---|---|
| Traffic lights (post + 3-lamp head, one per state) | `iso_city_view.gd` `_build_signal_sprites()`, drawn by `_draw_signal()` | Drop-in: `sprites/signals/traffic-light-green.png`, `-amber.png`, `-red.png` (same post, one lamp lit each). Then tune the lamp glow spots in `_draw_signal()` | PROMPTS.md #13 |
| Tram wire poles (borrowing the telephone pole) | `iso_city_view.gd` `POLE_ART` / `POLE_FALLBACK`, `_overhead()` | Drop-in: `sprites/tram/catenary-pole.png`, crossarm running down-right, sized like the telephone pole (span wire meets it under the arm) | PROMPTS.md #14 |
| Tram wires (contact wire over each track, span wires, hangers) | `iso_city_view.gd` `_build_wire_sprites()` | Probably keep as code: they're thin anti-aliased lines. Only replace if the art pass wants copper glints | none |
| Rubble of a destroyed building (dark diamond, brown bricks, orange glow) | `iso_city_view.gd` `_draw_rubble()` | Drop-in: `sprites/rubble/rubble-1.png`, `-2.png`... drawn on the lot like a building | PROMPTS.md #15 |
| Status pins over buildings (paying dot, front diamond, resisting "!", destroyed X, queued-order dot) | `iso_city_view.gd` `_draw_markers()` | Small icon set, about 24 px: coin/dot, front, warning, destroyed, order pin; gang colour tinted in code | PROMPTS.md #16 |
| Block order flag (yellow pennant on a block with a queued order) | `iso_city_view.gd` `_draw_block_highlights()` | Small pennant on a pole, white so code can tint it | PROMPTS.md #16 |
| Sound toggle (speaker, muted cross) and day/night cycle switch (sun, moon) on the map | `iso_city_view.gd` `MuteToggle._draw()`, `CycleToggle._draw()` | Icons: speaker on, speaker muted, sun, moon; could share the UI icon set | PROMPTS.md #16 |
| Hover label box (citizen name/job), mood toast box, Ctrl "+" add badge | `iso_city_view.gd` `_draw_hover_citizen()`, `_draw_screen_layer()` | Could reuse `ui/frame-parchment.png` 9-slice and a small "+" icon from the UI set | UI set |
| Inner-yard dirt texture (self-painted, not generated) | `assets/art/ground/yard.png` | Seamless top-down packed-dirt back-yard texture | PROMPTS.md #17 |
| Church (stone nave, transepts, west tower and copper spire, churchyard) filling a whole block | `scripts/ui/city_placeholders.gd` `church()`; loaded by `IsoCityView._build_big_standins()` | Drop-in: `sprites/landmarks/church.png` (+ optional `landmarks/outline/church.png`, `landmarks/lights/church.png`). Framed on the 3x3 footprint: image as wide as the block's diamond, bottom edge on its bottom corner, door facing down-left | PROMPTS.md #18 |
| Factory (sawtooth brick shed, office front, chimney, cinder yard) filling a dock block | `city_placeholders.gd` `factory()` | Drop-in: `sprites/landmarks/factory.png`, same 3x3 framing | PROMPTS.md #19 |
| Pier warehouse spanning two waterfront blocks and the street between (about 7.3 x 3 lots, long along the quay) | `city_placeholders.gd` `dock_shed()`; drawn in two slices by `_draw_big_part()` | Drop-in: `sprites/landmarks/pier-warehouse.png`, framed on the 7.3 x 3 footprint (long side running down-right), loading doors on the down-left face | PROMPTS.md #20 |
| Dock warehouse business (1 lot) (stand-in: `sheet-05/wholesale-warehouse`) | `IsoCityView.ECON_ART["WAREHOUSE"]` | A brick dockside store with a hoist beam and loading doors, 1 lot like the other businesses | PROMPTS.md #21 |
| Park railings: wrought-iron railing pieces and gate posts | `city_placeholders.gd` `railing()`, placed by `IsoCityView._park_props()` | Could stay code (thin lines). For the art pass: one 0.2-lot railing piece running down-right and one post with a ball finial, at 4x | PROMPTS.md #22 |
| Elevated motorway deck (concrete road on a fascia beam, parapets, lane lines) | `city_placeholders.gd` `deck_piece()`, sorted in pieces by `scripts/ui/city_motorway.gd` | Not a drop-in yet: a seamless deck strip texture would replace the code piece; tell Claude when it lands | PROMPTS.md #23 |
| Motorway piers (square concrete columns with caps) | `city_placeholders.gd` `deck_pillar()` | Drop-in: `sprites/motorway/pier.png`, foot at the bottom middle, about 0.46 lots wide | PROMPTS.md #23 |
| Water, quay wall, timber piers, wharf, bollards (flat colour quads) | `IsoCityView._draw_harbour_ground()` | Seamless top-down harbour water texture; quay stone edge strip; pier plank texture | PROMPTS.md #24 |
| Boats: tug, lighter, barge, steamer (flat-shaded solids painted every frame) | `scripts/ui/city_harbour.gd` `KINDS`, `_draw_boat()` | Boat sprites in 8 headings like the cars (`sprites/boats/<kind>/<dir>.png`); the code would then blit them instead | PROMPTS.md #25 |
| Missing building art (plain brown diamond) | `iso_city_view.gd` `_draw_building()` | None: only shows if a building's PNG is missing | none |
| Block selection outlines, territory paint, extort drag ring, light glow | `_draw_block_highlights()`, `territory_paint.gd`, `extort_area.gd`, `_build_glow()` | None: overlays that are meant to be code | none |

## UI

Lens pane and cards (PR #14, `claude/project-thread-68c185`). Rows marked
"stand-in" already show a real sprite, just one borrowed from something else
(`HudBrass.STANDIN` maps the missing icon names); dropping `icons/<name>.png`
in replaces it. Portraits: a painted `assets/art/portraits/<person_id>.png`
replaces the walk-sheet crop.

| What | Where in code | Sprite needed | Prompt ref |
|---|---|---|---|
| Person portraits on every card (lens pane, Personnel screen, order cards) (stand-in: walk-sheet crop) | `scripts/ui/portraits.gd` crops the front idle frame of the person's walk sheet; a painted file at `assets/art/portraits/<person_id>.png` wins | Sepia studio head-and-shoulders portraits: a set per kind (gangster, businessman, workman, woman, older woman, newsboy) x skin tone, so brothers stop looking identical | ui/PROMPTS.md #9 |
| Portrait fallback silhouette (fedora / cloche) | `scripts/ui/person_card.gd` `Portrait._draw_silhouette` (only when no walk sheet loads) | None once portraits exist; delete the code | n/a |
| Fortify icon (stand-in: `muscle`) | `HudBrass.STANDIN` in `scripts/ui/hud_brass.gd`; action menu + business cards | Sandbagged doorway or barred shop door, brass icon style like `icons/*.png` | ui/PROMPTS.md #8 |
| Upgrade icon (stand-in: `stats`) | `HudBrass.STANDIN` | Hammer and saw, or a new shop awning | ui/PROMPTS.md #8 |
| Zoom-to / show-on-map icon (stand-in: `territory`) | `HudBrass.STANDIN`; every card's first action | Magnifying glass over a street map | ui/PROMPTS.md #8 |
| Racket icon (Gambling, Vice) (stand-in: `safe`) | `HudBrass.STANDIN` `racket`; `LensPane.racket_spec` | One icon per racket category: dice (Gambling), lipstick/garter (Vice); Liquor uses `crate`, Money uses `cash` for now | ui/PROMPTS.md #8 |
| Garrison icon (stand-in: `muscle`) | `HudBrass.STANDIN` | Rifle over crossed arms, or a guard at a door | ui/PROMPTS.md #8 |
| Resistance icon (stand-in: `rivals` crosshair) | `HudBrass.STANDIN`; business and person cards | Clenched fist or bolted door | ui/PROMPTS.md #8 |
| Wage / income icons (stand-in: `cash`) | `HudBrass.STANDIN` | Pay envelope (wage), till / cash register (income) | ui/PROMPTS.md #8 |
| Captain badge (stand-in: `outfit` crown) | `HudBrass.STANDIN` `captain`; portraits | A captain's lapel pin or star badge | ui/PROMPTS.md #8 |
| Crew icon (stand-in: `people`) | `HudBrass.STANDIN` `crew`; order card stats, Move button | Three fedoras in a row | ui/PROMPTS.md #8 |
| Police heat icon (badge star) | `HudBrass.Icon._shape` "heat"; top bar, racket and order cards | Police badge, brass icon style (the ChatGPT sheet had none without text) | ui/PROMPTS.md #8 (heat) |
| Night / Day switch on order cards, cancel cross (text only) | `LensPane.order_spec` actions | Moon and sun icons; a red "VOID" stamp or cross for cancel; same sun and moon as the City map switch | ui/PROMPTS.md #8 |
| Status tags on cards (YOUR FRONT, PAYS YOU, HOLDING OUT, LIQUOR...) (vector (flat coloured label)) | `LensCard._tag` | Small paper or enamel tag, 9-slice, tinted per status | ui/PROMPTS.md #8 |
| Card picture backdrop (studio grey behind portraits, sky behind buildings) | `LensCard.Picture._draw` | Photo-studio backdrop and a sepia sky print, or a photo-corner frame like `photo-frame.png` | ui/PROMPTS.md #8 |
| Attribute bars | `PersonCard.AttrBars.Bar` | Optional: ink bars on ledger paper | ui/PROMPTS.md #8 |
| Crew action meter | `PersonCard.ActionMeter` (bottom bar, Personnel lens header) | Brass ticket stubs or a row of bullets, lit / spent | ui/PROMPTS.md #8 |
| Trend arrows (heat, muscle) | `HudBrass.Trend` | Small up/down brass arrows, green and red | ui/PROMPTS.md #8 |

Everything else in the HUD (frames, folder pages and tabs, compass, clock, desk
props, most icons, building pictures on cards) is already sprite art.
