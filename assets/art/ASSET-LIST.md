# Planned assets (for review before generating)

Status of the art the game uses, and what is still to make. Prompts live in PROMPTS.md.
Nothing here is generated until Cathal has reviewed the list. Goal: get it right first time
with a paid model, cohesive prompts, and every variant listed, so the finished game feels
like a real city rather than a prototype.

## Requirements from Cathal (2026-12-17), to discuss in detail
- **Buildings, every one:** all facings and backs needed by the iso view (front-left, front-right,
  rear views for the far side of a block), plus damage states: **torched** (burnt out),
  **blown up** (rubble), **trashed** (broken glass and debris strewn out front).
- **Ground:** a comprehensive, final set of road, junction, kerb and cobblestone tiles.
- **People:** eventually a sprite for every person in the game (gangsters, citizens, police...):
  walking in all directions, a **profile portrait** for the UI, and **states** such as shot,
  intimidated, assaulted.
- **Districts:** each district (e.g. Little Italy, Chinatown) has a few signature assets that
  set it apart.
- **Central district:** held by police and government, taken over in later stages (violence,
  influence, politics, bribery). Present from day one with its own distinct buildings, higher
  land value and higher-end businesses: department stores, upscale residences, banks,
  municipal buildings.

## Have (in the game)
- Buildings for every business type (sheets 01, 03-06), six extra tenements (sheet 08)
- Vehicles in 8 directions: black and green sedans, pickup, canvas truck, police car, taxi; tram (2 views)
- Trees, parks (statue, fountain, bandstand), lawns, hedges, benches, planters, lamps (sheets 02, 07)
- Ground: straight roads, crossings, T-junctions, corners, tram track, setts streets and junctions,
  pavement flags, brick squares, backyards, lawn (roads.jpg + junctions.png)
- One gangster walk cycle (2 directions)

## Made, not yet used
- Raised kerb pieces round a block (reference/new/kerbs.png): needs a tile-by-tile kerb pass

## UI (HUD)

Target look: `assets/art/ui/reference/hud-mockup-chatgpt.png` (Cathal's
ChatGPT mockup, 2026-12-17; keep the ashtray, lamp shading and materials).
The in-game HUD is a code-drawn stand-in until the bulk asset pass.
Prompts and file names: `assets/art/ui/PROMPTS.md`.

## To make
### Workplaces for people who work off the map (from the population system, PR #2)
About 1,500 of ~3,850 working citizens have a real job but no building to go to. The biggest
groups: factory hand, laborer, garment worker, domestic servant, dockworker/longshoreman,
teamster, policeman, fireman, Pullman porter, meatpacker, steel mill hand, laundryman,
tailor, baker, printer. Buildings that give them a place on the map:
- **Police precinct station**: policemen; also the base for patrols and heat
- **Firehouse**: firemen
- **Factory / garment loft**: factory hands, garment workers, tailors
- **Docks: pier, warehouse, wharf**: dockworkers, longshoremen; needs a waterfront edge to the map
- **Rail yard / depot**: Pullman porters, railroad men
- **Meatpacking plant / stockyard**: meatpackers
- **Steel mill / foundry**: steel mill hands
- **Stable / teamster's yard**: teamsters, laborers
- **Chinese laundry**: laundrymen
- **Bakery**: bakers
- **Print shop / newspaper office**: printers; the newspaper is also a place of interest (influence)
- **Grand houses / mansion row**: domestic servants (maids, cooks, chauffeurs)
- Possibly later: hospital, school, church, post office, city hall / courthouse, radio station
- Big industry (docks, rail yard, stockyard, steel mill, factories) suits the city's edge, along a
  waterfront or rail corridor, on 2x2 lots or whole blocks. In code the jobs are listed in
  OUTSIDE_JOBS_MALE / OUTSIDE_JOBS_FEMALE (scripts/data/population_defs.gd); once these
  buildings exist as business or landmark types, the jobs can point at them.

### City fabric
- Terraced rows that wrap a whole block (PROMPTS.md #10): corner, middle, back and end pieces
- Tram rails through junctions with two tracks each way; tram junction curves
- Waterfront: river or lake edge, quay wall, bridge pieces (needed for the docks)
- Elevated railway (the "L") pieces, if wanted for the Chicago feel

### Street trees (period-true, PROMPTS.md #11)
Cathal (2026-12-17): the current trees read as park trees, too green and pleasant. A 1920s
northeastern city (Chicago, New York, Boston) planted few street trees, mostly London plane and
American elm, and the poorer streets had scraggly volunteer "trees of heaven" (ailanthus) in
cracks and back lots. Conifers weren't street trees there, so the grit should come from soot,
thin crowns and bare winter branches rather than evergreens.
- London plane: boulevard tree, mottled bark, in a cast-iron grate and guard. Summer, autumn, bare winter
- American elm: tall vase shape, for squares and better streets. Summer, autumn, bare winter
- Ailanthus (tree of heaven): spindly, leaning, from a crack by a wall or in a back lot. Summer, bare
- Dead or stunted sapling in a broken guard, for the worst streets
- Each in 2 sizes, soot-dulled olive greens, no bright greens or blossom
- Optional: a few Norway maples and lindens for the central district's better avenues

### People
- Walk cycles in all directions for gangsters, then citizens, police and the rival crews (PROMPTS.md #1, #7)
- Portraits for citizen profiles (later)
