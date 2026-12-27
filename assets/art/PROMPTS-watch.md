# Gemini prompts for the watch phase

Written 2026-12-27, not generated yet. The bottle throw, the running man and the looping flames are
#26 to #28 in `PROMPTS.md` (PR 27); these are the pieces those three don't cover. Until they are made
the game draws its own stand-ins (see `PLACEHOLDERS.md`).

## W1. Explosion (attach assets/art/reference/sheet-01-reference.png for the style)

Black background on purpose: transparency is taken from the brightness, so no coloured fringe is left.
Cut to `sprites/fx/explosion.png`: 8 square frames in one row. The game picks it up by itself.
```
Pixel-art sprite sheet of ONE EXPLOSION for a 1920s isometric city game, in the same hand-painted pixel-art look as the attached image. A single row of 8 square frames, playing once from left to right.

Frames: 1 a small, blinding white-yellow flash. 2 the flash bursts into a jagged star of fire, twice as wide. 3 a full round fireball, pale yellow core, orange body, a few dark splinters flying out. 4 the fireball at its biggest, filling most of the frame, edges curling. 5 it breaks into separate rolling tongues of orange and deep red flame. 6 the flames shrink and rise, gaps opening between them. 7 a few last licks of red flame, high in the frame. 8 only a handful of glowing embers.

Crisp painted shapes with clear edges, no blur, no smoke, no glow around the fire. The centre of the blast stays in exactly the same place in every frame. Draw ONLY the explosion: no building, ground, bottle or people.

All 8 frames the same size, evenly spaced with clear empty space between them, nothing cropped. Flat pure black (#000000) background, no text, labels or frame numbers.
```

## W2. Burnt-out business (attach the building's own sprite, for example assets/art/sprites/sheet-03/bar.png)

One run for each building worth doing by hand. Cut to `sprites/<sheet>/burnt/<name>.png` at the same size
as the original, and add the name to KEEP in `tools/make_wrecks.py`.
```
Pixel-art building sprite for a 1920s isometric city game (2:1 isometric camera, light from the upper left). Redraw EXACTLY the building in the attached image as a burnt-out shell, a week after a fire: same angle, same size, same outline of the walls, same position in the frame, same pixel-art style.

The roof has fallen in: a ragged top edge to the walls, black inside, a few charred beams lying across. Every window is an empty black hole with tongues of soot up the wall above it. Brick and stone blackened, with some of the original colour still showing low down. The awning is burnt to its bare frame, the sign is scorched and hangs from one end but can still be read. Broken glass, fallen bricks and wet ash on the pavement in front. No flames, no smoke, no people.

Flat solid magenta (#FF00FF) background, no shadow outside the building's own pavement, no text or labels.
```

## W3. Smashed-up business (attach the same building's sprite)

Cut to a whole building or only the changed parts; either way it is laid over the original as
`sprites/<sheet>/broken/<name>.png`.
```
Pixel-art building sprite for a 1920s isometric city game (2:1 isometric camera, light from the upper left). Redraw EXACTLY the building in the attached image, same angle, same size, same position in the frame, same pixel-art style, on the morning after a gang smashed it up.

EVERY window is broken: dark inside, a few jagged splinters of glass left in the frames, some frames hanging loose. The door is off one hinge. The awning is torn. Broken glass, splintered wood and spilled goods lie on the pavement in front. The walls, roof and colours are otherwise unchanged. No fire, no soot, no people.

Flat solid magenta (#FF00FF) background, no text or labels.
```
