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

## The shooting: three sheets

Written 2026-12-27, not generated yet. For the night killing and the shoot-out. The muzzle flash, the light
it throws, the smoke and the falling light from the door are drawn by the game, so **none of the sheets
may have a flash or smoke in them**. Attach `assets/art/reference/walk-sheets-2026-12-19/gangster-b.png`
to W4 and W5, and a businessman's walk sheet to W6. W4 is the one to make first.

## W4. Gangster firing a pistol (attach gangster-b.png)

Cut to `sprites/gangsters/gangster-b-shoot.png`, 112 x 128 cells.
```
Pixel-art sprite sheet of ONE character for a 1920s isometric city game (2:1 isometric camera, light from the upper left). Use the SAME man as in the attached sheet: grey fedora, pinstripe double-breasted suit, same proportions, outline weight and palette.

He draws a black automatic pistol and fires it one-handed. 2 rows of 6 frames:
Row 1: facing the BOTTOM-LEFT of the screen (three-quarter front view).
Row 2: the same 6 frames facing the TOP-LEFT of the screen (three-quarter back view, we see the back of his hat and jacket).

Frames in both rows: 1 standing still, right hand reaching inside his jacket. 2 the pistol is out, held low against his leg. 3 arm raised and stretched straight towards the target, sighting along the barrel, feet apart. 4 the kick of a shot: forearm and pistol thrown up a little, shoulder pushed back. 5 arm level again, exactly as in frame 3 but leaning in slightly. 6 arm lowered, pistol at his side, looking down in front of him.

The pistol is a clear dark shape that reads at a very small size, in the same hand in every frame. NO muzzle flash, NO smoke, NO bullets or shell cases. Same man, same size, same clothes in every frame; feet on one baseline per row and in the same place in frames 3 to 5; frames evenly spaced in a grid with lots of empty space between them; nothing cropped. Flat solid magenta (#FF00FF) background, no ground, no shadows, no text, labels or frame numbers.
```

## W5. Gangster firing a submachine gun (attach gangster-b.png)

Cut to `sprites/gangsters/gangster-b-tommy.png`, 112 x 128 cells.
```
Pixel-art sprite sheet of ONE character for a 1920s isometric city game (2:1 isometric camera, light from the upper left). Use the SAME man as in the attached sheet: grey fedora, pinstripe double-breasted suit, same proportions, outline weight and palette.

He fires a 1920s submachine gun with a round drum magazine from the hip. 2 rows of 6 frames:
Row 1: facing the BOTTOM-LEFT of the screen (three-quarter front view).
Row 2: the same 6 frames facing the TOP-LEFT of the screen (three-quarter back view).

Frames in both rows: 1 standing, the gun held upright against his coat. 2 swinging it down level, feet moving apart. 3 firing stance: gun level at the hip, both hands on it, leaning forward, knees bent. 4 the same stance, gun and shoulders jolted back a little. 5 the same stance, jolted the other way, barrel slightly higher. 6 gun lowered, half turned to leave. Frames 3, 4 and 5 will be looped, so the feet and hips must not move between them.

The gun and its drum are a clear dark shape that reads at a very small size. NO muzzle flash, NO smoke, NO bullets or shell cases. Same man, same size, same clothes in every frame; feet on one baseline per row; frames evenly spaced in a grid with lots of empty space between them; nothing cropped. Flat solid magenta (#FF00FF) background, no ground, no shadows, no text, labels or frame numbers.
```

## W6. The man who is shot (attach the businessman walk sheet)

Cut to `sprites/citizens/businessman-1-shot.png`, 128 x 128 cells.
```
Pixel-art sprite sheet of ONE character for a 1920s isometric city game (2:1 isometric camera, light from the upper left). Use the SAME man as in the attached sheet, same clothes, proportions, outline weight and palette.

He is shot and falls. 2 rows of 6 frames:
Row 1: facing the BOTTOM-LEFT of the screen (three-quarter front view).
Row 2: the same 6 frames facing the TOP-LEFT of the screen (three-quarter back view).

Frames in both rows: 1 standing, hands coming up in alarm. 2 jerks backwards, arms flung out, hat lifting off his head. 3 knees give way, one hand on his chest. 4 falling backwards, hat in the air. 5 hits the ground, one arm out. 6 lies still on his back on the ground, seen from the same isometric camera, his hat beside him.

No blood, no wounds, no gun, no bullets. Clear silhouettes that read at a very small size. Same man, same size, same clothes in every frame; the ground under him at the same height in every frame of a row; frames evenly spaced in a grid with lots of empty space between them; nothing cropped. Flat solid magenta (#FF00FF) background, no ground, no shadows, no text, labels or frame numbers.
```
