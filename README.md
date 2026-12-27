# Bootleg City

Turn-based 1920s organised crime sim, built in Godot 4.7 (GDScript). Open `project.godot` in Godot and press F5.

- `autoload/`, `scripts/` — game rules: city grid, blocks, businesses, turns, heat, AI
- `scripts/systems/population.gd`, `scripts/data/person.gd`, `scripts/data/population_defs.gd` — the citizens: about 10,000 named people with ages, families, traits, ethnic neighbourhoods, homes and jobs, rebuilt identically from `GameState.world_seed`
- `scripts/data/event_defs.gd`, `scripts/systems/event_system.gd`, `scripts/ui/choice_card.gd` — events with choices: people at the door, rival bosses' offers, police payoffs. To add one, add an entry to `event_defs.gd`
- `tests/` — headless checks, e.g. `godot --headless --path . res://tests/test_population.tscn`
- `scenes/main/` — main scene and UI
- `scripts/ui/` — isometric city view and the game screen (`deco.gd` is its look; `top_bar`, `action_menu`, `crew_row`, `order_bar`, `detail_pane` its parts)
- `assets/art/` — isometric art pipeline: Gemini reference sheets, cut sprites, `catalog.json`, the sheet cutter tool and a browser-based grid builder. See `assets/art/README.md`.
