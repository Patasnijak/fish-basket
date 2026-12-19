# Fish Scale 1.2.0

**Companion plugin for Fish Basket: real fish weights and a line that can snap.**

Without this plugin, Fish Basket rolls a random weight for every fish you keep, and the line never snaps. With it, the basket gets the weight the game itself records for your catch, plus the line tension while you reel.

## How it works

The plugin puts a small VISE function hook in front of five natives that the game's own fishing scripts call:

| Native | What the basket gets |
|---|---|
| `STATS::_STAT_FISH_CAUGHT`, `STATS::_STAT_FISH_WEIGHED` | the weight of the fish you landed |
| `OBJECT::_SET_ACTIVE_FISHING_LINE_TARGET` | a fish took the bait |
| `OBJECT::_SET_FISHING_ROD_STATE_FLAGS` (flag 8) | the fish starts or stops fighting |
| `OBJECT::_SET_FISHING_ROD_LINE_TENSION` | the line tension (about 5 times a second) |

Each hook copies the call's arguments and lets the game carry on unchanged. No other game code is touched, and the plugin calls no natives itself. Every reading goes to `fish_basket.luau` as a host event (`fish_scale:weight`, `fish_line:hooked`, `fish_line:fight`, `fish_line:tension`); weights are also written to `vise.log`.

## Requirements

- **VISE 0.7.1 or newer:** It provides function hooks. Tested with 0.7.1 and 0.9.0.
- **GTA VI 1.0.2.1:** On any other build the plugin does nothing.
- **Fish Basket 1.1.0 or newer** for the snapping line (1.0.0 uses only the weights).

## Install

Close the game, copy `fish_scale.asi` into the **`plugins`** folder next to your runner's .exe, then start the game. If it loaded, `vise.log` shows:

```
fish_scale: 1.2.0 ready: weight on, line on
```

When a fish bites, it logs `fish_scale: a fish took the bait`; when you land one, `fish_scale: caught: fish 0x… value 1.4375`, and Fish Basket logs `kept: … (weighed)`.

**Uninstall:** close the game and delete `fish_scale.asi`. Fish Basket falls back to random weights and the line no longer snaps.

## Build it yourself (Visual Studio)

1. Install Visual Studio with the workload **"Desktop development with C++"**. It includes CMake.
2. Double-click **`build.cmd`**.
3. The plugin is written to `out\fish_scale.asi`.

To build manually instead:

```
cmake -S . -B build -A x64
cmake --build build --config Release
```

The two VISE SDK headers it needs are included in `third_party/vise` (MIT license, see `LICENSE-VISE.txt`).

## Notes

- **Other plugins hooking the same natives:** VISE allows one hook per function. If another plugin got there first, `vise.log` shows `fish_scale: no hook on …` and that part stays off.
- **1.0.0 slowed the game down:** Version 1.0.0 used VISE's native call tracer, which made loading so slow it looked like an endless loading loop. Use 1.2.0.
- **Weight unit:** Fish Basket converts the game's value (pounds) with its `SCALE_UNIT` setting.

## Credits

- **Plugin:** Patasnijak
- **[VISE](https://github.com/letilav0/VISE):** by letilav0 and contributors
