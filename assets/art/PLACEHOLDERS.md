# Placeholders waiting for real art

Cathal's rule (2026-12-19): the game uses high-fidelity sprites wherever we have
them. Anything drawn in code (vectors), or a sprite standing in for a different
one, is a placeholder and is listed here until a proper sprite replaces it.
Each row says what to draw. When a sprite lands, delete its row (and log the
art in `AI-CONTENT-LOG.md`).

Two kinds of row:
- **Vector**: drawn in code with shapes; needs a sprite.
- **Stand-in**: already a real sprite, but borrowed from something else (an icon
  meant for another thing, or a portrait cut from a walk sheet).

## City

_Owned by the tram-cables thread (branch `claude/project-thread-e9sjk0`): tram
wires and poles, traffic lights and anything else in `iso_city_view.gd`. Its
rows merge in here when that branch and this one meet._

| What | Kind | Where in code | Sprite needed | Prompt ref |
|---|---|---|---|---|
| Traffic lights at avenue junctions | Vector | `scripts/ui/iso_city_view.gd` `_signal_list` / `_signal` (code-painted sprites) | Iron traffic-signal post, red/amber/green lamps, 2 facings + lit masks | to write |

## UI

| What | Kind | Where in code | Sprite needed | Prompt ref |
|---|---|---|---|---|
| Person portraits on every card (lens pane, Personnel screen, order cards) | Stand-in | `scripts/ui/portraits.gd` crops the front idle frame of the person's walk sheet; a painted file at `assets/art/portraits/<person_id>.png` wins | Sepia studio head-and-shoulders portraits: a set per kind (gangster, businessman, workman, woman, older woman, newsboy) x skin tone, so brothers stop looking identical | `assets/art/ui/PROMPTS.md` (to add: portraits) |
| Portrait fallback silhouette (fedora / cloche) | Vector | `scripts/ui/person_card.gd` `Portrait._draw_silhouette` (only when no walk sheet loads) | None once portraits exist; delete the code | n/a |
| Fortify icon | Stand-in (`muscle`) | `HudBrass.STANDIN` in `scripts/ui/hud_brass.gd`; action menu + business cards | Sandbagged doorway or barred shop door, brass icon style like `icons/*.png` | `assets/art/ui/PROMPTS.md` icon sheet (to add) |
| Upgrade icon | Stand-in (`stats`) | `HudBrass.STANDIN` | Hammer and saw, or a new shop awning | as above |
| Zoom-to / show-on-map icon | Stand-in (`territory`) | `HudBrass.STANDIN`; every card's first action | Magnifying glass over a street map | as above |
| Racket icon (Gambling, Vice) | Stand-in (`safe`) | `HudBrass.STANDIN` `racket`; `LensPane.racket_spec` | One icon per racket category: dice (Gambling), lipstick/garter (Vice); Liquor uses `crate`, Money uses `cash` for now | as above |
| Garrison icon | Stand-in (`muscle`) | `HudBrass.STANDIN` | Rifle over crossed arms, or a guard at a door | as above |
| Resistance icon | Stand-in (`rivals` crosshair) | `HudBrass.STANDIN`; business and person cards | Clenched fist or bolted door | as above |
| Wage / income icons | Stand-in (`cash`) | `HudBrass.STANDIN` | Pay envelope (wage), till / cash register (income) | as above |
| Captain badge | Stand-in (`outfit` crown) | `HudBrass.STANDIN` `captain`; portraits | A captain's lapel pin or star badge | as above |
| Crew icon | Stand-in (`people`) | `HudBrass.STANDIN` `crew`; order card stats, Move button | Three fedoras in a row | as above |
| Police heat icon (badge star) | Vector | `HudBrass.Icon._shape` "heat"; top bar, racket and order cards | Police badge, brass icon style (the ChatGPT sheet had none without text) | `assets/art/ui/PROMPTS.md` |
| Night / Day switch on order cards, cancel cross | Text only | `LensPane.order_spec` actions | Moon and sun icons; a red "VOID" stamp or cross for cancel | as above |
| Status tags on cards (YOUR FRONT, PAYS YOU, HOLDING OUT, LIQUOR...) | Vector (flat coloured label) | `LensCard._tag` | Small paper or enamel tag, 9-slice, tinted per status | as above |
| Card picture backdrop (studio grey behind portraits, sky behind buildings) | Vector | `LensCard.Picture._draw` | Photo-studio backdrop and a sepia sky print, or a photo-corner frame like `photo-frame.png` | as above |
| Attribute bars | Vector | `PersonCard.AttrBars.Bar` | Optional: ink bars on ledger paper | as above |
| Crew action meter | Vector | `PersonCard.ActionMeter` (bottom bar, Personnel lens header) | Brass ticket stubs or a row of bullets, lit / spent | as above |
| Trend arrows (heat, muscle) | Vector | `HudBrass.Trend` | Small up/down brass arrows, green and red | as above |
| Extort brush and pick rings | Vector | `scripts/ui/extort_area.gd` `_draw` | Optional: chalk ring / ink circle sprites | as above |

Everything else in the HUD (frames, folder pages, tabs, compass, clock, props,
most icons, building pictures on cards) is already sprite art.
