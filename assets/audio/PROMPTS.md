# Bootleg City: ElevenLabs sound prompts

Setting for every prompt: a 1920s Prohibition-era American city. No modern sounds (no sirens with electronic wail, no modern engines, no phones ringing digitally).

Racket backgrounds and action effects (gunfire, torching, police): [PROMPTS-ACTIONS.md](PROMPTS-ACTIONS.md). Anything that ships must be generated on a paid ElevenLabs plan; free-plan sounds can't be used commercially.

**How to generate**
- Loops: use ElevenLabs **Sound Effects**, turn **Loop** on, set duration to the maximum it allows (aim for 20 to 30 s). Generate 3 or 4 and keep the one with no obvious stand-out moment, since that repeats audibly.
- One-shots: Loop off, short duration as listed.
- Music: use ElevenLabs **Music** (instrumental).
- Export as `.ogg` if offered, otherwise `.mp3` or `.wav` is fine. Save under `assets/audio/` with exactly these names. The game picks them up automatically; anything missing just stays silent.

---

## Ambience beds (loops) → `assets/audio/ambience/`

| File | Plays when | Prompt |
|---|---|---|
| `city_distant_hum.ogg` | Zoomed out | Distant 1920s city hum heard from high above, a soft low rumble of far-off traffic and life, very faint occasional distant car horn, no close sounds, seamless loop |
| `wind_high.ogg` | Zoomed out | Gentle cold wind blowing high above a city at night, soft gusts rising and falling, airy and lonely, no whistling, seamless loop |
| `traffic_mid.ogg` | Mid zoom | 1920s city street traffic heard from a short distance, vintage Model T style engines puttering past, rubber tyres on cobblestones, occasional far horn, steady and unobtrusive, seamless loop |
| `street_ambience.ogg` | Zoomed in | Busy 1920s city sidewalk close up, footsteps on pavement, indistinct crowd murmur, a newsboy calling in the distance, a vintage car idling nearby, seamless loop |
| `rain_loop.ogg` | Rain moods, every zoom | Steady rain falling on a 1920s city street, drops pattering on cobblestones, awnings and tin roofs, water trickling from gutters and drainpipes, no thunder, no voices, seamless loop |

## Shop loops (positional, zoomed in) → `assets/audio/shops/`

Keep these quiet and "heard from the doorway", since several play at once.

| File | Prompt |
|---|---|
| `shop_bar.ogg` | Inside a small 1920s neighbourhood bar heard from the open doorway, glasses clinking, low male conversation and laughter, bottle set down on a wooden counter, seamless loop |
| `shop_speakeasy.ogg` | Muffled 1920s speakeasy heard through a closed door, faint hot jazz band with trumpet and piano, crowd chatter and laughter, glasses clinking, seamless loop |
| `shop_cafe.ogg` | 1920s city café heard from the doorway, china cups on saucers, spoons stirring, quiet conversation, coffee pot pouring, seamless loop |
| `shop_deli.ogg` | 1920s New York style delicatessen heard from the doorway, meat slicer whirring, paper wrapping, butcher calling an order, cash register bell, seamless loop |
| `shop_barbershop.ogg` | 1920s barbershop heard from the doorway, scissors snipping, straight razor stropping on leather, men chatting, faint gramophone, seamless loop |
| `shop_pool_hall.ogg` | 1920s pool hall heard from the doorway, billiard balls clacking, cue strikes, balls dropping into pockets, low murmurs and smoke-room chatter, seamless loop |
| `shop_nightclub.ogg` | 1920s nightclub heard from the street, lively big band jazz muffled through walls, crowd cheering and dancing feet, seamless loop |
| `shop_garage.ogg` | 1920s auto repair garage heard from the street, wrench clanks on metal, hammer tapping, an old engine sputtering to life and idling, seamless loop |
| `shop_boxing_gym.ogg` | 1920s boxing gym heard from the doorway, punches thudding a heavy bag, speed bag rattling, skipping rope slaps, trainer shouting, seamless loop |
| `shop_grocery.ogg` | 1920s corner grocery heard from the doorway, paper bags rustling, crates set down, shopkeeper chatting with customers, cash register bell, seamless loop |

## One-shots → `assets/audio/sfx/`

| File | Length | Prompt |
|---|---|---|
| `tram_pass.ogg` | 6 to 8 s | 1920s electric streetcar passing by, rattling steel wheels on rails, overhead wire hiss and spark, bell clanging twice, fading away |
| `car_horn.ogg` | 1 to 2 s | Single 1920s vintage car horn, "ah-oo-gah" klaxon, heard on a city street |
| `thunder.ogg` | 6 to 10 s | Distant rolling thunder over a city at night, a deep low rumble that builds and slowly fades, no rain |

## Music (zoomed out) → `assets/audio/music/`

| File | Tool | Prompt |
|---|---|---|
| `music_zoomed_out.ogg` | ElevenLabs Music, instrumental, 2 to 3 min | Slow melancholic 1920s jazz, solo muted trumpet over soft brushed drums, upright bass and gentle piano, late night over a sleeping city, sparse and atmospheric, recorded with a warm vintage gramophone feel, no vocals, loopable ending |

---

**Optional extras later** (names reserved, the game will use them if present): `shop_bank.ogg`, `shop_restaurant.ogg`, `shop_tattoo_parlour.ogg`, `dog_bark.ogg`, `newsboy_call.ogg`.
