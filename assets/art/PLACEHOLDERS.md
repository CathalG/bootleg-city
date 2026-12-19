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
| Missing building art (plain brown diamond) | `iso_city_view.gd` `_draw_building()` | None: only shows if a building's PNG is missing | none |
| Block selection outlines, territory paint, extort drag ring, light glow | `_draw_block_highlights()`, `territory_paint.gd`, `extort_area.gd`, `_build_glow()` | None: overlays that are meant to be code | none |

## UI
