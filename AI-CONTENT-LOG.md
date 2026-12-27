# AI content log

Every piece of AI-generated content in Bootleg City, kept for Steam's AI disclosure
(the "AI Generated Content" section of the Content Survey). Started 2026-12-17 and
backfilled from git history, the project files and the asset prompts.

**Rule:** anyone (person or Claude thread) who adds AI-generated content of any kind
(art, UI, sound, music, voice, text, code, data) appends a row to the matching table
in the same commit. Derived files (cuts, light masks, outlines, re-grades) inherit
their source's entry; list the folder, not every file.

Columns: **What** (file or folder, repo paths unless noted), **Tool / model**,
**Date** (first added), **Prompt ref** (where the prompt is kept), **Branch / status**.

Tool names used below:
- **Gemini (Nano Banana)**: Google Gemini image generation, run by Cathal in the Gemini app.
- **ChatGPT image gen**: OpenAI image generation in ChatGPT, run by Cathal.
- **ElevenLabs**: ElevenLabs Sound Effects / Music.
- **Claude**: Anthropic Claude (Claude Code / claude.ai, Claude Opus 5.5 and earlier models).

---

## 1. Art: city, vehicles, people (player-facing)

| What | Tool / model | Date | Prompt ref | Branch / status |
|---|---|---|---|---|
| `assets/art/reference/sheet-01.jpg` (city style master: buildings, streets, cars, props) | Gemini (Nano Banana) | 2026-12-15 | Prompt not saved (first sheet); README "Prompt template" describes the style | main |
| `assets/art/sprites/sheet-01/` (+ `lights/`, `outline/`) cut from sheet-01 | Gemini source, cut by Claude-written `assets/art/tools/slice_sheet.py`, `make_lights.py` | 2026-12-16 | as sheet-01 | main |
| `assets/art/reference/gangster-01.png` (gangster, 8 standing facings) | Gemini (Nano Banana) | 2026-12-16 | Prompt not saved | main |
| `assets/art/sprites/people/gangster-a_*.png` (standing) | Gemini source, cut by slice_sheet.py | 2026-12-16 | as gangster-01 | main |
| `assets/art/reference/gangster-01-8dir-standing.png`, `gangster-02-walk-cycle-strip.png`, `gangster-03-walk-cycle-2x4.png` | Gemini (Nano Banana) | 2026-12-17 | `assets/art/PROMPTS.md` #1 (walk cycle) | iso-city-view, perf-smooth |
| `assets/art/sprites/people/gangster-a_walk_*` (walk frames, re-cut in a7ae8de) | Gemini source, cut/aligned by Claude scripts | 2026-12-17 | PROMPTS.md #1 | iso-city-view, perf-smooth |
| `assets/art/reference/sheet-02-trees-parks-greenery.png` → `sprites/sheet-02/` | Gemini (Nano Banana) | 2026-12-17 | PROMPTS.md #2 | iso-city-view, perf-smooth |
| `assets/art/reference/sheet-03-hospitality-businesses.png` → `sprites/sheet-03/` | Gemini (Nano Banana) | 2026-12-17 | PROMPTS.md #3 | iso-city-view, perf-smooth |
| `assets/art/reference/sheet-04-service-businesses.png` → `sprites/sheet-04/` | Gemini (Nano Banana) | 2026-12-17 | PROMPTS.md #4 | iso-city-view, perf-smooth |
| `assets/art/reference/sheet-05-construction-trade-finance.png` → `sprites/sheet-05/` | Gemini (Nano Banana) | 2026-12-17 | PROMPTS.md #5 | iso-city-view, perf-smooth |
| `assets/art/reference/sheet-06-residences-gang-office.png` → `sprites/sheet-06/` | Gemini (Nano Banana) | 2026-12-17 | PROMPTS.md #6 | iso-city-view, perf-smooth |
| `assets/art/reference/new/greenery.jpg` → `sprites/sheet-07/` (trees, lawns, park pieces) | Gemini (Nano Banana) | 2026-12-17 | Prompt pasted in chat, not saved; style as PROMPTS.md #2 | iso-city-view, perf-smooth |
| `assets/art/reference/new/tenements.jpg` → `sprites/sheet-08/` | Gemini (Nano Banana) | 2026-12-17 | Prompt pasted in chat, not saved; style as PROMPTS.md #6 | iso-city-view, perf-smooth |
| `assets/art/reference/new/veh-*.jpg` (sedan-black, sedan-green, pickup, truck, police, taxi, tram) → `sprites/vehicles/*/` (8 headings each; tram `along-u/v`) | Gemini (Nano Banana) | 2026-12-17 | project files `city-assets/PROMPTS-vehicles.md`; PROMPTS.md #8, #9 | iso-city-view, perf-smooth |
| `assets/art/reference/new/roads.jpg`, `junctions.png`, `kerbs.png` → `assets/art/ground/` (road, setts, tram, junctions, footpaths, plaza, slabs, grass, cinder, flags) | Gemini (Nano Banana) source, unskewed and re-graded by Claude-written `assets/art/tools/make_ground.py` | 2026-12-17 | Prompts pasted in chat, not saved | iso-city-view, perf-smooth |
| `assets/art/ground/yard.png` | Painted procedurally by Claude-written code | 2026-12-17 | n/a (code) | iso-city-view, perf-smooth |
| `assets/art/fx/cloud-noise.png` (weather shader noise) | Generated procedurally by Claude-written code | 2026-12-17 | n/a (code) | iso-city-view, perf-smooth |
| Street trees tinted for soot, traffic-light sprites | Code-drawn / tinted in Claude-written `iso_city_view.gd` | 2026-12-17 | n/a (code) | perf-smooth |
| `assets/art/reference/walk-sheets-2026-12-19/` (8 walk-cycle sheets: gangster-a, gangster-b, businessman, workman, woman-day, woman-evening, older-woman, newsboy; from `1920s-chicago-characters-sprite-sheets.zip`) | Gemini (Nano Banana) | 2026-12-19 | `assets/art/PROMPTS.md` #12 | claude/project-thread-09t8sk |
| `assets/art/sprites/citizens/*`, `assets/art/sprites/gangsters/*` (sliced 6x3 walk/idle grids) | Source above, keyed and cut by Claude-written `assets/art/tools/slice_walk_sheet.py` | 2026-12-19 | PROMPTS.md #12 | claude/project-thread-09t8sk |
| Citizen street life code (`scripts/ui/city_citizens.gd`: schedules, footpath routing, crossings, trams/taxis, night crowds, hover label) | Claude | 2026-12-19 | n/a (code) | claude/project-thread-09t8sk |
| Overhead tram wires and poles (`iso_city_view.gd` `_build_wire_sprites()`, `_overhead()`): wires painted in code; poles reuse the Gemini telephone pole (sheet-01) until a real pole sprite lands | Claude (code-drawn, no generated images) | 2026-12-19 | n/a (code); pole prompt PROMPTS.md #14 | claude/project-thread-e9sjk0 |
| City layout stand-ins painted in code: church, factory, pier warehouse, park railings, elevated motorway deck and piers, harbour water, quay, piers and boats (`scripts/ui/city_placeholders.gd`, `city_motorway.gd`, `city_harbour.gd`, `iso_city_view.gd`); Gemini prompts for the real sprites in `assets/art/PROMPTS.md` #18-25 | Claude (code-drawn, no generated images) | 2026-12-19 | n/a (code); prompts PROMPTS.md #18-25 | claude/project-thread-bkp6cy |
| `assets/art/reference/gemini-2026-12-19/` (16 sheets, filenames start with the prompt numbers they answer: `01-02-08-signals-poles-railings`, `03-07-rubble-dock-warehouses`, `04-church`, `05-factory`, `06-pier-warehouse`, `09-11-motorway-harbour-pieces`, `10-16-water-yard-textures`, `12-boat-tug`, `13-boat-barge`, `14-boat-lighter`, `15-boat-steamer`; raw downloads kept on the Desktop in `gangsters-successor/gemini-sheets/2026-12-19/`) | Gemini (Nano Banana), run by Cathal | 2026-12-19 | `assets/art/GEMINI-PLACEHOLDER-PROMPTS.md` #1-16 | claude/project-thread-a4isyc |
| Cut from those: `sprites/landmarks/` (church, factory, pier-warehouse, dock-warehouse-1..3, + `lights/`, `outline/`), `sprites/rubble/`, `sprites/signals/`, `sprites/tram/`, `sprites/park/`, `sprites/motorway/` (deck-1..7, pier), `sprites/harbour/`, `sprites/boats/<kind>/<dir>.png`, `ground/water.png`, `ground/yard.png` (replaces the code-painted yard) | Gemini source, keyed, warped onto footprints and sliced by Claude-written `assets/art/tools/cut_placeholder_sheets.py` (+ `make_lights.py`) | 2026-12-19 | as above | claude/project-thread-a4isyc |
| City beyond the map edge: non-selectable outskirts blocks on every land side and a far shore across the harbour, fading to black, with traffic, trams, motorway and boats running off into the dark (`scripts/ui/city_outskirts.gd`, `iso_city_view.gd`); buildings reuse the existing Gemini sprites | Claude (code; pictures are existing Gemini sprites) | 2026-12-19 | Thread "Extend the city beyond the map edge" | claude/project-thread-zuamqj |
| `assets/art/reference/gemini-2026-12-19/23-terraces-corners-a`, `24-terraces-corners-b` (terraced, semi-detached and corner houses, front and back), `25-vegetation` (trees, shrubs, hedges, planters); raw downloads on the Desktop in `gangsters-successor/gemini-sheets/2026-12-19/` | Gemini (Nano Banana), run by Cathal | 2026-12-19 | `assets/art/reference/gemini-2026-12-19/PROMPTS-23-25.md` (23-24 and 25: Cathal's chat messages, quoted there) | claude/project-thread-uhrvdp |
| Cut from those: `sprites/terraces/` (8 houses + 7 backs, `plots.json`, `lights/`, `outline/`), `sprites/vegetation/` (12 plants) | Gemini source, keyed and sliced by Claude-written `assets/art/tools/cut_terraces.py` (+ `make_lights.py`) | 2026-12-19 | as above | claude/project-thread-uhrvdp |
| `assets/art/sprites/citizens/police-1-*.png`, `assets/art/sprites/police/` (stand-ins: the businessman walk sheet and the sheet-01 bank recoloured, buttons, badge and sign added) | Gemini source, recoloured by Claude-written `assets/art/tools/make_police_placeholders.py` | 2026-12-27 | sources: PROMPTS.md #12 and sheet-01; replacements: #29, #30 | claude/project-thread-wyopxw |

## 2. Art: UI / HUD (player-facing)

| What | Tool / model | Date | Prompt ref | Branch / status |
|---|---|---|---|---|
| `assets/art/ui/reference/hud-mockup-chatgpt.png` (approved HUD style target) | ChatGPT image gen | 2026-12-17 | Cathal's ChatGPT chat, prompt not saved | claude/project-thread-jok61j, ydr5pp |
| `assets/art/ui/reference/chatgpt-2026-12-17/` (UI sprite atlases + JSON, desk props atlas, strategy UI sheets) | ChatGPT image gen | 2026-12-17 | Drafts from `assets/art/ui/PROMPTS.md` wording; exact prompts in Cathal's ChatGPT chats | claude/project-thread-ydr5pp (HUD) |
| `assets/art/ui/icons/`, `frame-*.png`, `compass.png`, `clock.png` | ChatGPT source, cut by Claude-written `tools/make_ui_sprites.py` | 2026-12-17 | `assets/art/ui/PROMPTS.md` #1-4 | claude/project-thread-ydr5pp |
| `assets/art/ui/props/` (ashtray, pen, pocket watch, wax seal), folder/tab/photo-frame art | ChatGPT source, cut by make_ui_sprites.py | 2026-12-17 | as above | claude/project-thread-ydr5pp |
| Project files `ui/hud-v1..v4-*.png`, `ui/hud-folder-ledger.png` (HUD screenshots/mockups) | Mixed: game renders of Claude-written HUD code, plus ChatGPT art in v4+ | 2026-12-17 | n/a | Not shipped (reference only) |
| HUD panels drawn in code (`scripts/ui/hud_style.gd`, `hud_brass.gd`) | Claude | 2026-12-17 | n/a (code) | HUD branch |
| Placeholder person portraits (code-drawn sepia silhouettes), person cards, crew action meters, Personnel screen, extort pick rings and tick/X bar (`scripts/ui/person_card.gd`, `personnel_screen.gd`, `extort_area.gd`) | Claude | 2026-12-18 | n/a (code); real portraits planned for the asset pass | claude/project-thread-5pcn4q |
| Painted territory overlay: per-gang fill, curved borders, contested stripes, holdout pulse (`scripts/ui/territory_paint.gd`, `territory_paint.gdshader`) | Claude (code-drawn, no generated images) | 2026-12-18 | n/a (code) | claude/project-thread-kaesvg |

| Lens pane and cards: one card shape for businesses, people, gangsters, rackets and orders; Personnel / Businesses / Orders lenses; portraits cut from the Gemini walk sheets (`scripts/ui/lens_card.gd`, `lens_pane.gd`, `portraits.gd`); placeholder list `assets/art/PLACEHOLDERS.md`; prompts `assets/art/ui/PROMPTS.md` #8-9 | Claude (code; pictures are existing Gemini / ChatGPT sprites) | 2026-12-19 | Thread "Redesign the UI around lens cards", Cathal's UI brief | claude/project-thread-68c185 |
| `assets/art/reference/gemini-2026-12-19/17-18-map-and-card-icons`, `19-card-bits`, `20-card-backdrops`, `21-portrait-gangster`, `22-portrait-businessman` | Gemini (Nano Banana), run by Cathal | 2026-12-19 | `assets/art/GEMINI-PLACEHOLDER-PROMPTS.md` #17-22 | claude/project-thread-a4isyc |
| Cut from those: `assets/art/ui/icons/` (pin-*, flag, sound-on/off, day, night, add, heat, fortify, upgrade, zoom, racket-gambling, racket-vice, garrison, resistance, wage, income, captain, crew, cancel, history), `ui/tag*.png`, `bar-*.png`, `meter-*.png`, `arrow-*.png`, `label-box.png`, `toast-box.png`, `backdrop-*.png`, `photo-corners.png`, `assets/art/portraits/kinds/*.png` | Gemini source, cut by `cut_placeholder_sheets.py` | 2026-12-19 | as above | claude/project-thread-a4isyc |

Finals for the UI are planned with Gemini (Nano Banana) in the paid asset pass; log them here when they land.

## 3. Sound and music (player-facing)

| What | Tool / model | Date | Prompt ref | Branch / status |
|---|---|---|---|---|
| `assets/audio/ambience/city_distant_hum.mp3` (zoomed-out city bed, 30 s loop; original download `Distant_1920s_city_h_#4-1797552700915.mp3`, kept on Desktop in `gangsters-successor/elevenlabs/2026-12-18/`) | ElevenLabs Sound Effects (free plan, run by Cathal) | 2026-12-18 | `assets/audio/PROMPTS.md`, `city_distant_hum` row | claude/project-thread-b71jt0 |
| `assets/audio/ambience/traffic_mid_1..4.mp3` (mid-zoom traffic bed, 4 takes of 30 s; original downloads `1920s_city_street_tr_#1-4-*.mp3`, kept on Desktop in `gangsters-successor/elevenlabs/2026-12-18/`) | ElevenLabs Sound Effects (run by Cathal) | 2026-12-18 | `assets/audio/PROMPTS.md`, `traffic_mid` row | claude/project-thread-godlw7 |
| `assets/audio/ambience/street_ambience_1..4.mp3` (zoomed-in street bed, 4 takes of 30 s; original downloads `Busy_1920s_city_side_#1-4-*.mp3`, kept on Desktop in `gangsters-successor/elevenlabs/2026-12-18/`) | ElevenLabs Sound Effects (run by Cathal) | 2026-12-18 | `assets/audio/PROMPTS.md`, `street_ambience` row | claude/project-thread-godlw7 |
| `assets/audio/ambience/rain_loop_1..4.mp3` (rain bed for rain moods, 4 takes of 30 s; original downloads `Steady_rain_falling__#1-4-*.mp3`, kept on Desktop in `gangsters-successor/elevenlabs/2026-12-18/`) | ElevenLabs Sound Effects (run by Cathal) | 2026-12-18 | `assets/audio/PROMPTS.md`, `rain_loop` row | claude/project-thread-godlw7 |
| `assets/audio/sfx/thunder_1..4.mp3` (storm thunder one-shots, 4 takes of 7 s; original downloads `(Loop_off,_6_to_8_se_#1-4-*.mp3`, kept on Desktop in `gangsters-successor/elevenlabs/2026-12-18/`) | ElevenLabs Sound Effects (run by Cathal) | 2026-12-18 | `assets/audio/PROMPTS.md`, `thunder` row | claude/project-thread-godlw7 |
| `assets/audio/{ambience,shops,sfx,music}/*.ogg` (city beds, shop loops, horns, tram, zoomed-out music) | ElevenLabs Sound Effects / Music | Not generated yet (except rows above) | `assets/audio/PROMPTS.md` (= project files `audio/ELEVENLABS-PROMPTS.md`) | Planned. Add a row per file as each lands |
| Placeholder noise beds (`scripts/ui/city_audio_placeholder.gd`, removed 2026-12-18) | Synthesised at runtime by Claude-written code (not generative AI) | 2026-12-17 | n/a | claude/project-thread-godlw7 (PR #3) |

## 4. Text and data seen by players

| What | Tool / model | Date | Prompt ref | Branch / status |
|---|---|---|---|---|
| Citizen name lists, ethnic groups, neighbourhoods, jobs, traits, attribute rules (`scripts/data/population_defs.gd`) | Claude | 2026-12-16 | Thread "population" (PR #2), Cathal's brief in project memory | main |
| Generated roster: ~10,000 named citizens, families, homes, jobs, attributes (built at game start from a seed) | Procedural code written by Claude, no AI at runtime | 2026-12-16 | PR #2 | main |
| Business names and descriptions, action names and texts, gang data (`scripts/data/business_defs.gd`, `action_defs.gd`, `gang_data.gd`) | Claude (with Cathal's direction) | 2026-09 to 2026-12 | Original "Gangsters successor" claude.ai chat | main |
| UI strings: building cards, week review, toasts, HUD labels (`scenes/main/main.gd`, `scripts/ui/*`) | Claude | 2026-12-16 onward | Project threads | main + branches |
| `README.md`, `assets/art/README.md`, `ASSET-LIST.md`, `PROMPTS*.md` | Claude | 2026-12-15 onward | n/a | main + branches (internal, not shipped) |
| Game vision doc and mechanics spec (claude.ai artifacts, see project memory `game-vision.md`) | Claude | 2026-12-16 onward | Project chat and threads | Internal design docs, not shipped |
| Action menu text: categories, action names and tooltips, donation/bribe tiers, scouting reports, result lines (`scripts/data/action_catalog.gd`, `scripts/systems/action_system.gd`); racket blurbs and rules (`scripts/data/racket_defs.gd`; racket NAMES are placeholders taken from Gangsters: Organized Crime at Cathal's request, to be replaced before launch) | Claude | 2026-12-18 | Thread "Overhaul the action menu", Cathal's action brief; design in `docs/ACTIONS.md` | claude/project-thread-c37a06 |
| Crew and personnel text: crew names, weapon and vehicle names and tooltips, recruit and thug wording, extort result lines (`scripts/data/crew_defs.gd`, `scripts/systems/crew_system.gd`, `scripts/ui/personnel_screen.gd`, `autoload/TurnManager.gd`) | Claude | 2026-12-18 | Thread "Build crews, captains and recruitment", Cathal's brief | claude/project-thread-5pcn4q |
| Neighbourhood mix and new building names (church names, "Pier warehouse", "Factory", staff titles such as Wharfinger and Parish priest) (`scripts/systems/city_grid.gd`, `scripts/data/business_defs.gd`, `population_defs.gd`) | Claude | 2026-12-19 | Thread "Reshape the city into real neighbourhoods" | claude/project-thread-bkp6cy |
| In-game text: station names, duty lines ("Walking the beat") and shift hours in `scripts/systems/police_force.gd`, `city_grid.gd`, `city_citizens.gd`, `detail_pane.gd` | Claude (text) | 2026-12-27 | Thread "Put police on the streets" | claude/project-thread-wyopxw |

## 5. Code (internal; see Steam notes)

| What | Tool / model | Date | Prompt ref | Branch / status |
|---|---|---|---|---|
| Original prototype imported from the Desktop (`autoload/`, `scripts/`, `scenes/`, `project.godot`) | Claude (AI-assisted coding in the original claude.ai project) | 2026-09-02 to 2026-12-16 | Original "Gangsters successor" claude.ai chat | main (commit 7ce47bf) |
| All later commits authored "Claude" (iso view, traffic, moods/shaders, population, HUD, audio, perf) | Claude Code (Claude Opus 5.5) | 2026-12-16 onward | Commit messages carry `Claude-Session` links | main + all `claude/*`, `perf-smooth`, `iso-city-view` |
| Asset tools: `assets/art/tools/slice_sheet.py`, `make_lights.py`, `make_ground.py`, `tools/make_ui_sprites.py`, builder page `assets/art/builder/index.html` | Claude | 2026-12-15 onward | n/a | main + branches |
| Tests (`tests/`) | Claude | 2026-12-16 onward | n/a | main |
| `docs/ui-wireframe/` (clickable wireframe of the main screen, not shipped; layout, code, placeholder names and dialogue; pictures packed from `assets/art`) | Claude (Opus 5.6) | 2026-12-24 | Cathal's sketch and brief in project chat | claude/project-thread-lbm2ht |
| The police: `scripts/systems/police_force.gd`, patrols in `scripts/ui/city_citizens.gd`, `assets/art/tools/make_police_placeholders.py` | Claude (code) | 2026-12-27 | Thread "Put police on the streets" | claude/project-thread-wyopxw |

---

## Steam disclosure mapping

Steam's Content Survey asks about AI content in two buckets. Since Valve's January
2026 revision, the form covers content players consume (in-game art, sound, text,
store page and marketing) and does not cover efficiency tools used behind the
scenes, such as code assistants. ([PC Gamer](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/), [GamingOnLinux](https://gamingonlinux.com/2026/01/valve-tweak-steam-ai-disclosure-form-for-developers-to-clarify-its-for-content-consumed-by-players)). Re-check Steamworks before submitting, since the form changes.

**Pre-generated (made during development, shipped in the build): YES**
- Art: all city buildings, ground, greenery, vehicles and people (Gemini), section 1.
- UI art: HUD frames, icons, desk props (ChatGPT now, Gemini finals planned), section 2.
- Sound and music: ElevenLabs, once the files land, section 3.
- Text: citizen name lists and other in-game text written with Claude, section 4.
- Store page and marketing: none yet. Log capsule art, trailers and store text here when made.

**Live-generated (AI generating content while the game runs): NO, currently.**
- The citizen roster is procedural (seeded random code), not AI at runtime.
- Watch item: the original plan mentions AI-generated events/storytelling as a later
  feature. If any model is called at runtime, this becomes YES and Steam also requires
  describing the guardrails that stop it producing illegal or infringing content.

**Not disclosable under the current form, logged for completeness:** code, tools,
tests, internal docs, prompts and reference mockups (section 5, and internal rows above).

Draft wording for the Steam field (edit before use):
> Bootleg City uses AI-generated art (city buildings, vehicles, characters, UI) made
> with Google Gemini and OpenAI ChatGPT image generation, then cut, cleaned and
> curated by the developer; sound effects and music made with ElevenLabs; and some
> in-game text (citizen names, business and action descriptions) drafted with
> Anthropic's Claude. No content is generated by AI while the game is running.
| `assets/art/reference/gemini-2026-12-19/26-portraits-cast.webp`, `27-portraits-by-group.webp` (portrait sheets: workmen, older men and women, women, newsboys, police, priest, gangsters by ethnic group) | Gemini (Nano Banana), run by Cathal | 2026-12-19 | `assets/art/reference/gemini-2026-12-19/PROMPTS-26-27.md` (Cathal's requests to Gemini) | claude/project-thread-ijlb7y |
| Cut from those: `assets/art/portraits/kinds/*.png` (40 portraits, by `assets/art/tools/cut_portrait_sheets.py`) | Gemini source, cut by Claude's script | 2026-12-19 | as above | claude/project-thread-ijlb7y |
| `assets/art/sprites/fortify/sandbags.png` (cut from the fortify icon on `17-18-map-and-card-icons.webp`, by `assets/art/tools/cut_placeholder_sheets.py`) | Gemini source, cut by Claude's script | 2026-12-24 | `assets/art/GEMINI-PLACEHOLDER-PROMPTS.md` #18 | claude/project-thread-ey3ijj |
| In-game text: business names and trade adverts (`scripts/data/business_names.gd`), influence tiers (`scripts/data/influence_defs.gd`), goals (`scripts/systems/goals.gd`), pane pages and Francie's short biography (`scripts/ui/detail_pane.gd`) | Claude (text) | 2026-12-24 | Thread "Build the new game screen", wireframe `docs/ui-wireframe/` | claude/project-thread-foaq25 |
| The game screen: `scenes/main/main.gd`, `scripts/ui/deco.gd`, `top_bar.gd`, `action_menu.gd`, `crew_row.gd`, `order_bar.gd`, `detail_pane.gd`. The fonts in `assets/fonts/` are not AI-made: Limelight, Alegreya Sans and Old Standard, under the SIL Open Font License | Claude (code) | 2026-12-24 | Thread "Build the new game screen", wireframe `docs/ui-wireframe/` | claude/project-thread-foaq25 |
| In-game text: 329 character lines (greetings, taking orders, outcomes, police) in `scripts/data/line_defs.gd`, listed in `docs/GLOSSARY.md`. Written for this game; five are Cathal's own from his brief ("I'm not fucking paying!", "Get out of here, son", "Okay, okay, Jesus Christ...", "The boss sent this", "Let's get out of here") plus his gangster replies ("Ready, boss", "What do you need, chief", "I'll get it done", "On it") | Claude (text) | 2026-12-24 | Cathal's brief of 2026-12-21; thread "Give characters lines to say" | claude/project-thread-ees05x |
| Speaker pane, line lookup and glossary writer: `scripts/ui/speaker_pane.gd`, `scripts/systems/dialogue.gd`, `tools/make_glossary.gd` | Claude (code) | 2026-12-24 | Thread "Give characters lines to say" | claude/project-thread-ees05x |
| The plan on the map: `scripts/ui/order_map.gd`, hatching in `scripts/ui/territory_paint.gdshader`, patrol drawing in `scenes/main/main.gd` | Claude (code) | 2026-12-24 | Thread "Show planned orders on the map" | claude/project-thread-ey3ijj |
| In-game text: the newspaper, The Harbor Beacon, in `scripts/data/news_defs.gd` (47 stories for what the player and rivals do, 3 dated public events, 10 quiet-week leads, 24 made-up stories, 26 squibs, 10 adverts, weather). People and incidents invented; written for this game | Claude (text) | 2026-12-24 | Cathal's message of 2026-12-24 on the end-of-week screen; thread "Build the end-of-week newspaper" | claude/project-thread-jvfn8k |
| The end-of-week screen: `scripts/systems/newspaper.gd`, `scripts/ui/newspaper_screen.gd`, `newspaper_sheet.gd`, `week_note.gd`, `halftone.gdshader`. Photographs are taken from the game's own map and portraits (logged above). Fonts added to `assets/fonts/` are not AI-made: UnifrakturCook, League Gothic, Old Standard Bold and Italic, Nothing You Could Do, under the SIL Open Font License | Claude (code) | 2026-12-24 | Thread "Build the end-of-week newspaper" | claude/project-thread-jvfn8k |
| Take over order: rules in `scripts/systems/action_system.gd`, in-game text (action description, 18 character lines in `scripts/data/line_defs.gd`, 4 newspaper stories in `scripts/data/news_defs.gd`). Written for this game | Claude (code, text) | 2026-12-26 | Cathal's message of 2026-12-26; thread "Add a takeover order" | claude/project-thread-qjt3eq |
| The order dialogue: `scripts/ui/order_dialog.gd`, and the odds and extra-people rules in `scripts/systems/action_system.gd`, `crew_system.gd` and `territory_system.gd` | Claude (code and its labels) | 2026-12-26 | Thread "Move extort confirmation into view" | claude/project-thread-7vqwqg |
| How a failed raid goes wrong: `raid_trouble` and `_botched_raid` in `scripts/systems/action_system.gd`; in-game text: 16 character lines in `scripts/data/line_defs.gd`, 4 newspaper stories in `scripts/data/news_defs.gd`, result lines and notepaper notes | Claude (code, text) | 2026-12-26 | Thread "Vary how failed raids play out" | claude/project-thread-t06eon |
| Back room pictures: `assets/art/rackets/*.png` (18 stand-ins, one per racket, drawn as vector scenes by `assets/art/tools/make_racket_standins.js`), and the Gemini prompts to replace them, `assets/art/rackets/PROMPTS.md` | Claude (code-drawn art, text) | 2026-12-26 | Cathal's message of 2026-12-26; thread "Add back room racket pictures" | claude/project-thread-uh82kv |
| Racket levels and upgrade goals: `scripts/systems/racket_goals.gd` and the goals on the building page in `scripts/ui/detail_pane.gd` | Claude (code and text) | 2026-12-26 | Thread "Add goals for upgrading rackets" | claude/project-thread-wqrk8c |
| Light beams, bolder pins and spreading territory for rackets, roof trim on extorted businesses: `scripts/ui/racket_beams.gd`, `racket_beam.gdshader`, pins in `scripts/ui/iso_city_view.gd`; neglect rule `scripts/systems/racket_care.gd` | Claude (code) | 2026-12-26 | Thread "Make rackets stand out on map" | claude/project-thread-xszun2 |
| In-game text: 54 lines from neglected rackets, three for each type (four types are still to come from the bootlegging work), in `scripts/data/line_defs.gd` (`NEGLECT`). The first card games line is Cathal's own from his brief, with the rival gang's name filled in by the game | Claude (text) | 2026-12-26 | Thread "Make rackets stand out on map" | claude/project-thread-xszun2 |
| The booze supply chain: `scripts/systems/booze.gd`, four new rackets with their descriptions (brewery, distillery, rum running, import ring) in `scripts/data/racket_defs.gd`, and the booze text in `scripts/ui/detail_pane.gd` and `scripts/systems/goals.gd` | Claude (code and text) | 2026-12-26 | Cathal's voice notes of 2026-12-26 on bootlegging; thread "Put bootlegging at game's centre" | claude/project-thread-rtkvke |
| One-click Hire buttons on the People tab: `scripts/ui/detail_pane.gd`, `deco.gd` | Claude (code) | 2026-12-26 | Thread "Add hire button to people screen" | claude/project-thread-bqjd9i |
| The faces over the player's people on the map, and the gangsters' day in the city: `scripts/ui/gang_map.gd`, `scripts/ui/city_citizens.gd` (the player's gangsters) | Claude (code) | 2026-12-26 | Thread "Show gangsters over their buildings" | claude/project-thread-4uaa59 |
| `assets/art/sprites/*/broken/`, `*/burnt/` (smashed and burnt-out versions of the 57 building sprites) and `sprites/windows.json`, by `assets/art/tools/make_wrecks.py` | Gemini source sprites (logged above), altered by Claude's script | 2026-12-27 | none: made from the sprites; prompts for painted versions in `assets/art/PROMPTS-watch.md` | claude/project-thread-3n2gab |
| The watch phase: `scripts/ui/watch_stage.gd` (men, fire, smoke, glass, gunfire, all drawn in code), `scripts/ui/event_card.gd`, camera in `iso_city_view.gd` | Claude (code) | 2026-12-27 | Cathal's messages of 2026-12-26; thread "Refine the watch phase" | claude/project-thread-3n2gab |
| In-game text: 7 lines for rivals' moves (`LineDefs.RIVALS`) and the scene titles in `event_card.gd` | Claude (text) | 2026-12-27 | as above | claude/project-thread-3n2gab |
| Resistance spreading: rules in `scripts/systems/territory_system.gd`, two in-game lines in the block facts (`scripts/ui/detail_pane.gd`) | Claude (code, text) | 2026-12-27 | Thread "Make resistance spread between businesses" | claude/project-thread-e5ghor |
| In-game text: how the game ends (`scripts/ui/ending_screen.gd`) and the heat warning (`_page_danger` in `scripts/ui/detail_pane.gd`). Written for this game | Claude (text) | 2026-12-27 | Cathal's messages of 2026-12-27; thread "Fix sudden arrests and missing ending" | claude/project-thread-oqm8yc |
| The ending, police payoff rules and heat forecast: `scripts/ui/ending_screen.gd`, `scripts/systems/heat_system.gd` | Claude (code) | 2026-12-27 | Thread "Fix sudden arrests and missing ending" | claude/project-thread-oqm8yc |
| In-game text: the events with choices in `scripts/data/event_defs.gd` (23 events, what people say, the choices and what comes of them, and the rival bosses' names Aldo Moretti, Walter Quill and Casimir Kowalski), listed in `docs/GLOSSARY.md`. Written for this game | Claude (text) | 2026-12-27 | Cathal's messages of 2026-12-27; thread "Add events with choices" | claude/project-thread-i72pkd |
| Events with choices: `scripts/systems/event_system.gd`, `scripts/ui/choice_card.gd`, hooks in `scenes/main/main.gd` and `autoload/TurnManager.gd`. Portraits are the existing Gemini ones | Claude (code) | 2026-12-27 | as above | claude/project-thread-i72pkd |
| The week as one timeline: `scripts/systems/week_clock.gd`, `scripts/ui/week_dial.gd` (clock face drawn in code), light round the clock in `city_mood.gd`, camera moves; the night shooting's flashes, gun light and smoke in `watch_stage.gd` (all drawn in code) | Claude (code) | 2026-12-27 | Cathal's messages of 2026-12-27; thread "Refine the watch phase" | claude/project-thread-3n2gab |
| Gemini prompts W4-W6 (shooting) in `assets/art/PROMPTS-watch.md`, not run yet | Claude (text) | 2026-12-27 | as above | claude/project-thread-3n2gab |
