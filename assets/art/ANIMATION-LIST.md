# Animation list for the watch phase

Every animation the orders need when a week plays out, and who makes it. Started 2026-12-24.
Tick a row off here when it is in the game. Prompts are in `PROMPTS.md`, by number.

**The watch phase is not being built yet:** Cathal is still deciding how each action should look.
Rows marked **Cathal** are what he asked for. Everything else is Claude's proposal and can change.

- **Sprites** = drawn in Gemini, then cut into frames.
- **Code** = drawn by the game: movement, light, smoke, sparks, shaking. No art to generate.
- **Have** = already in the repository.

## Rules that keep the art small

1. **Two drawn directions, not eight.** People walk only along the streets, so each pose is drawn facing
   bottom-left (front) and top-left (back). The game mirrors those for the other two.
2. **Same cells as the walk sheets:** 112 x 128 px, 6 or 8 frames a row, flat magenta background.
   `slice_walk_sheet.py` expects two walk rows and one idle row, so it needs a small change for action sheets.
3. **Two gangster looks:** gangster-b (pinstripe suit, empty hands) for throwing, punching and talking;
   gangster-a (overcoat, tommy gun) for shooting. More looks later, by running the same prompt again.
4. **Bold poses.** At the closest zoom today (2x) an adult is only about 50 px tall on screen. A raised arm
   reads at that size; a facial expression doesn't, so feelings go to the portrait and its line.
5. **Several people on one action** reuse the same sheets, each starting on a different frame. One man does
   the deed; the others stand lookout with the idle poses we have.

## 1. Torch (first)

### In public

| # | What you see | Made by | Status |
|---|---|---|---|
| T1 | The gangster walks up on the pavement **across the street** (**Cathal**) and faces the building | Walk sheet + code | Have the art |
| T2 | He lights the rag, winds up and throws: 6 frames, front and back | **Sprites**, PROMPTS #26 | To make |
| T3 | The bottle flies over the street in an arc, spinning, with a small flame trailing | Code | To build |
| T4 | It smashes: glass, a flash, burning fuel spreading at the foot of the wall | Code, with the ground flames from T5 | To build |
| T5 | Flames: a window flame, a roof flame and a ground flame, 8 looping frames each (**Cathal: must look good**) | **Sprites**, PROMPTS #28 | To make |
| T6 | Fire spreads window by window, then takes the roof. Orange light flickers on the street and the buildings beside it, sparks rise, the air shimmers | Code, placing T5 | To build |
| T7 | Thick dark smoke climbs and leans with the wind | Code: soft puffs that grow, drift and fade | To build |
| T8 | The building becomes a burnt-out shell. The change is hidden behind the thickest smoke | Rubble 1 (brick) and 4 (timber) + code | Have the art |
| T9 | **Lingering smoke** (**Cathal**): a thinner column for the rest of the week, then wisps and embers over the shell while you plan the next one | Code, same puffs as T7 | To build |
| T10 | The gangster runs for it: 6 frames, front and back | **Sprites**, PROMPTS #27 | To make |
| T11 | People nearby stop, run or stare; cars brake | Code now; the running sheet in section 2 later | To build |

### When it fails

The rules say the fire is put out in time and the building is damaged but still standing.

| # | What you see | Made by | Status |
|---|---|---|---|
| T12 | The fire catches in one window, then dies in a burst of white steam | Code + T5 | To build |
| T13 | Soot above the windows and thin smoke for the rest of the week | Code: dark smudges over the building's own picture | To build |
| T14 | Optional: a 1920s fire engine pulls up | **Sprites**: one vehicle in 8 directions | Later |

### Quiet, at night (proposal)

He slips to the door, a glow starts inside, and he walks away before the flames show. Uses the walk sheet,
T5 to T9, and no new art.

### Sounds for Torch

None exist yet: rag lighting, throw, bottle smash, the whoosh as it catches, a fire crackle loop, timber
collapsing, a steam hiss for the failure, and shouting.

**To start torch we need three sheets: #26, #27 and #28.**

## 2. Shared pieces (used by many actions)

Making these next unlocks most of section 3.

| Piece | Used by | Made by | Status |
|---|---|---|---|
| Gangster running, front and back, 6 frames | Every escape and failure | **Sprites**, #27 (same as T10) | To make |
| Bystander running: a workman and a woman, front and back, 6 frames | Every loud action | **Sprites** | To make |
| Bystander cowering or hands up, 1 pose each way | Every loud action | **Sprites** | To make |
| Falling (3 frames) and lying on the ground (2 poses): a gangster and an owner | Assault, Kill, Attack | **Sprites** | To make |
| Limping or wounded, 4 frames | Failed Raid, Attack | **Sprites** | To make |
| Muzzle flash, bullet sparks, dust, broken glass, screen shake | Kill, Raid, Attack, Trash | Code | To build |
| Cars braking and swerving; getting in and out by fading at the car door | All | Code | To build |
| Success and failure mark over the spot | All | Code | To build; Cathal to decide how success looks |

## 3. The other actions

Frames are per direction, front and back, unless noted.

| Action | Outcomes in the rules | New sprites | Code, or art we have |
|---|---|---|---|
| **Extort** | pays, hostile, resists, guarded | Talking with a pointing hand (2). Owner poses: hands up, arms crossed, handing over cash (1 each) for 3 owner looks | Walk and idle sheets; coins flying to your total |
| **Intimidate** | always works | Same talking pose; leaning in close (1) | Owner's hands-up pose from Extort |
| **Assault** | always works | Punch (3); owner reeling (2), then the shared fall | Impact flash, small shake |
| **Trash** | always works | Bat swing (3). Building: broken windows and debris laid over the front | Glass and dust; goods scattered on the pavement |
| **Kill, loud** | dies, or survives | Aim and fire a pistol (3), then the shared fall and body | Muzzle flash; crowd scatters; car pulls away |
| **Kill, quiet** | dies, or survives | None | He goes in at the door, one flash in the window, he leaves |
| **Raid** | cash, owner has a shotgun, own shop stays loyal or stops paying | Running with a sack (6); owner firing a shotgun (2) | Pistol pose from Kill; coins |
| **Attack** | take over, destroy, beaten back | Tommy gun firing, standing (2) and crouched (2). Building: bullet holes laid over the front | Muzzle flashes both ways; rubble if destroyed; your flag goes up if taken |
| **Scout** | always works | Leaning on a wall with a newspaper (2) | An eye mark over the door |
| **Fortify** | always works | Rifleman on lookout: idle and aiming (1 each); a proper sandbag wall | Stand-in sandbags and standing guards |
| **Patrol** | always works | None at first; a smoking idle (4) later | Walk sheets |
| **Donate, Bribe, Buy, Open racket, Upgrade** | done, or can't afford it | None | Portrait and line, coins, a new sign or lit window |

## 4. Police

| Piece | Made by | Status |
|---|---|---|
| Policeman walking and standing | **Sprites**: one walk sheet, PROMPTS #12 with a new character line | To make |
| Policeman and a handcuffed gangster walking together, front and back, 6 frames | **Sprites** | To make |
| Paddy wagon in 8 directions | **Sprites** | To make; the police car can stand in |
| Raid on a racket: kicking in the door (3) | **Sprites** | Later |

## 5. Gangsters who stay where their last order was

Each one needs to look at home on a street corner, because he may stand there for weeks.

| Piece | Made by | Status |
|---|---|---|
| Standing, 4 facings | **Sprites** | Have |
| Idles: smoking, checking a watch, leaning on a wall (4 frames each) | **Sprites** | Later |
| A ring in the gang's colour under his feet, so he can be found and clicked | Code | To build |
| Being attacked where he stands | The Kill and Attack poses | See section 3 |

## Order of work

1. Torch: sheets #26, #27 and #28, then the full scene in the game, success and failure.
2. Shared pieces.
3. Extort and Assault, since they are the most common early orders.
4. Kill, Raid, Attack, then Trash.
5. Police, then Fortify, Scout and the idles.
