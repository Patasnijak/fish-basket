# Changelog

## 1.3.0 – 2026-12-20

- **Cooler box:** every catch goes into a cooler with ice behind you. Throw it back with ◯ / B within 3 seconds, or put it in at once with L1 + D-pad down. "TAKE COOLER" at the box moves all its fish into the basket. The cooler stays put, leaves the world when you're far away and comes back, and is saved with your story save. `COOLER = false` brings back the old way
- No more throw-back animation after the catch: your character simply puts the rod away
- **Glowing lure:** the dot now hides behind your character, people, cars and walls
- **New file names:** `Patasnijak_FishBasket.luau`, `Patasnijak_FishBasket_glow.png`, `Patasnijak_FishScale.asi`. The installer removes the old files and moves your own spots over
- Installer 1.1.0 with a new banner and a link to GitHub
- Tip for frame generation (VODKA): `frame_gen_compat = off` in `vise.ini` if the glowing dot never shows
- Tested with VISE 0.9.1

## 1.2.1 – 2026-12-20

- **Installer:** `Install-Patasnijak.cmd` finds your runner folders with VISE, installs or updates Fish Basket, removes it again, and shows what is installed. Replaced and removed files go into a backup folder
- No changes in the mod itself

## 1.2.0 – 2026-12-20

- **Glowing lure:** while your lure is in the water, a small red dot pulses on it (fades in, out, short dark pause), with a faint red light at night. `LURE_GLOW = true/false`. Needs `fish_scale.asi` 1.3.0 and the new `fish_basket_glow.png`
- `fish_scale.asi` 1.3.0 also reports the lure

## 1.1.0 – 2026-12-19

- **New plugin `fish_scale.asi` (optional):** the basket uses the real weight from the catch screen instead of a rolled one
- **The line can snap:** keep reeling while the fish fights and the line gets tight, then snaps. Wait until it calms down, then reel in again. `LINE_SNAP`: easy / normal / hard / off (needs the plugin)
- **Remove your own spots:** hold L1 + D-pad up (Shift + F9) at one of your own fish buyers or grill spots to remove it
- `vise.log` now says whether raw fish made you sick
- Tested with VISE 0.9.0

## 1.0.0 – 2026-12-17

First release.

- Keep caught fish in a basket (up to 20), saved with your story save
- Sell at 5 fish buyers (including two in Key Lento): single fish, all, or only common ones
- Grill at 4 grill spots, eat to restore health; raw fish heals less and can make you sick
- Add your own fish buyer or grill spot anywhere
- 49 species in four rarities; price by size and rarity, trophy bonus
- Keyboard and controller support
- English and German text, pounds/ounces or kilograms, following the game settings
