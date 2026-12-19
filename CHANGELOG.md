# Changelog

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
