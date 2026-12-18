# City sound

Played by `scripts/ui/city_audio.gd` (a child of IsoCityView). Drop files in with exactly these names; `.ogg` preferred, `.mp3` and `.wav` also work. Any file that is missing is silent. In game, F9 lists what loaded and how loud each layer is playing. Prompts for every file: [PROMPTS.md](PROMPTS.md).

**Variants:** save extra takes as `<name>_1`, `<name>_2`, ... (up to `_9`; the plain `<name>` counts too). All are used: each ambience bed picks one take per 2x2-block part of town and crossfades when you pan to another area; shop loops, horns, trams and thunder pick a random take each time. F9 shows which take each bed is on.

| Folder | File | When it plays |
|---|---|---|
| ambience | `city_distant_hum` | loud zoomed out, a quiet floor when zoomed in (real ElevenLabs loop, `.mp3`) |
| ambience | `wind_high` | zoomed out |
| ambience | `traffic_mid` | mid zoom, lower when zoomed in |
| ambience | `street_ambience` | zoomed in (quieter at night and in the rain) |
| ambience | `rain_loop` | rain moods (Rainy night), at every zoom, softer zoomed out |
| music | `music_zoomed_out` | zoomed out, quietly |
| shops | `shop_bar`, `shop_cafe`, `shop_deli`, `shop_barbershop`, `shop_pool_hall`, `shop_nightclub`, `shop_garage`, `shop_boxing_gym`, `shop_grocery` | zoomed in, positioned on the shops in view (up to 6 at once, 2 of a kind, nearest the screen centre) |
| shops | `shop_speakeasy` | a bar, club, restaurant or café that is a gang front |
| shops | optional: `shop_restaurant` (else café), `shop_tattoo_parlour`, `shop_bank` | as above |
| sfx | `tram_pass` | now and then on a tram in view, follows it (mid zoom and closer) |
| sfx | `thunder` | storms: a roll a second or few after each lightning flash (optional) |
| sfx | `car_horn` | now and then on a car in view (mid zoom and closer) |

Which business uses which shop sound: `SHOP_SOUNDS` in city_audio.gd (salons share the barbershop, car washes the garage). Bars, clubs and pool halls get louder after dark; day trades quieten. Levels per bed: `BEDS`; zoom thresholds: `ZOOM_OUT`, `ZOOM_IN` and the smoothsteps in `_process`. Sounds go to two buses, Ambience and Music, ready for volume sliders.

Loops: in ElevenLabs Sound Effects turn Loop on. Godot loops `.ogg`/`.mp3`/`.wav` itself; no import settings needed. New files are picked up without the editor (read from disk if not imported), but running the "Run game (no editor).bat" imports them properly.
