![Fish Basket](docs/cover.png)

# Fish Basket

**Keep, grill, eat and sell the fish you catch – a Luau script mod for VISE (GTA VI 1.0.2.1).**

In the base game you can only throw your catch back. Fish Basket lets you keep it, cook it over a grill, eat it to heal, or sell it for cash.

**Download:** [latest release](https://github.com/Patasnijak/fish-basket/releases/latest) · also on [LibertyCity](https://libertycity.net/file/250397)

---

## Features

- **Your basket (new in 1.4.0: 6 fish):** Every fish you land goes into your basket, which Jason always has on him. The catch screen says "Circle to throw it back": press **◯ / B within 3 seconds** if you want to let it go. Press **L1 + D-pad down** (or interact) to keep it at once.
- **Cooler box for a big catch (new in 1.4.0):** Once the basket is full, a cooler appears on the ground behind you and further catches go into it (20 fish). It stays where it is while you walk around and is saved with your story save.
- **Carry the cooler (new in 1.4.0):** At the cooler, press **Triangle / interact** and choose **Carry the cooler**: Jason picks it up with both hands, the game's own way. Put it down with **□ / X** (the game's "Put down") or **L1 + D-pad down**. Or choose **Fish into the basket** to move as many as fit.
- **Load it into any car (new in 1.4.0):** Open the trunk or tailgate, walk up with the cooler and press **D-pad right** (keyboard **F7**) to load it. At the open trunk, D-pad right takes it out again. After loading a save the cooler is in your car again; if the car is gone, it stands behind you with all its fish.
- **Basket = eating and grilling, cooler = for selling:** You eat and grill only from the basket, and not while carrying the cooler. The cooler's fish are your stock to sell.
- **Sell it:** Fish buyers show a "SELL FISH" prompt at the door. First choose where the fish come from: **the basket**, **the cooler** (carried, or standing within 15 m) or **both**. Then you can:
  - pick single fish,
  - sell everything,
  - or sell only the common ones.

  Small fish pay little, big and rare fish pay a lot, and trophies get a bonus. The money goes straight into your wallet. An empty cooler is put away.
- **Grill it (new in 1.4.0: a real grill):** Grill spots have a covered gas grill with a bag of charcoal. Press **"START GRILL"**: the cover comes off, Jason stands at the grill and your fish lie on the grate while they cook. Grill one fish, the smallest, the biggest or all of them. Grilled fish can't be sold, it's for eating.
- **Grill anywhere (new in 1.4.0):** Hold **L1 + D-pad up for 2 seconds** and choose **Grill here (just now)**: a grill appears in front of you and goes away when you leave. Or choose **Grill spot here** to keep one; your own grill spots must be at least 1 km apart.
- **Eat it:** Press **L1 + D-pad left** to eat a fish and get health back. Bigger fish heal more. Or open the basket menu (**L1 + D-pad down** / **F9**) to eat a fish of your choice, even at full health, or throw one away.
- **…or eat it raw:** Press twice to confirm. Raw fish heals less and usually makes you sick: the camera sways, your character throws up, and you lose a little health.
- **Easy menus (new in 1.4.0):** **◯ / B** goes one menu back. Messages are short and close with **✕ / A**.
- **Saved with your game:** The basket and the cooler are stored in your story save.
- **Clean map:** Fish buyers and grill spots only show on the map when they're nearby (600 m) and you're carrying raw fish.
- **49 species:** From bluegill to bluefin tuna, in four rarities.
- **Your own spots:** Add your own fish buyer or grill spot anywhere, for example at your favorite pier, and remove it again the same way.
- **Real weight (with Fish Scale):** With the included plugin `Patasnijak_FishScale.asi`, every fish goes into the basket with the exact weight from the catch screen.
- **Glowing lure (with Fish Scale):** While your lure is in the water, a small red dot pulses on it, and at night it casts a faint red light on the water. Spot the fish school in focus mode (L3 + R3), then steer your lure right into it. The dot hides behind your character, people, cars and walls.
- **The line can snap (with Fish Scale):** Keep reeling while the fish fights and the line gets tight ("Line is tight!") and then snaps – the fish is gone. Stop reeling while the fish thrashes, reel in while it rests, and you land it. Difficulty: easy, normal, hard or off.
- **Follows your game settings:** Text appears in English or German depending on your game language, and weights show in pounds/ounces or kilograms depending on your unit setting. Both can be fixed in the settings.

### Locations

| Fish buyers | Grill spots |
|---|---|
| Palmer Fisheries | Paradise RV Park |
| Paul Fisher & Sons | Flea Market BBQ Stand |
| Kingfishers Dock | Bareback Bronc BBQ |
| Chuck's Tackle & Shot (Key Lento) | |
| Shrimp & Save (Key Lento) | |

Hold **L1 + D-pad up for 2 seconds** (keyboard: **Shift + F9**) to add your own fish buyer or grill spot where you stand, or to grill right here. Do the same at one of your own spots to remove it. (Jason's House is no longer a grill spot: its spot lay inside the house. Put one on your dock instead.)

### Controls

| Action | Controller | Keyboard |
|---|---|---|
| Throw a catch back | ◯ / B within 3 s | – |
| Keep the catch at once | L1 + D-pad down, or interact | B, or interact |
| Cooler menu (carry / fish into the basket) | Triangle / interact at the cooler | Interact at the cooler |
| Put the carried cooler down | □ / X, or L1 + D-pad down | F9 |
| Load the cooler into / take it out of an open trunk | D-pad right | F7 |
| Basket menu (eat / throw away) | L1 + D-pad down (no fish in hand) | F9 |
| Eat a fish (raw: press twice) | L1 + D-pad left | F8 |
| One menu back | ◯ / B | The game's back key |
| Add your own spot, or grill here | Hold L1 + D-pad up for 2 s | Shift + F9 |
| Remove one of your own spots | Same, while standing at it | Same, while standing at it |
| Remove all your own spots | – | Ctrl + Shift + F9 |
| Sell / grill | Interact at the spot, then D-pad and ✕ / A | Interact, arrow keys, Enter |

L1 + D-pad left is free unless you set exactly that combo to open the VISE menu.

---

## Requirements

- **GTA VI 1.0.2.1** on a PC runner such as VODKA, LarpCity or Vesper. AmericasLauncher works too.
- **VISE 0.7.1 or newer** with the Luau script loader (`vise-luau.asi`) and the `scripts\lib` folder. Both come with the regular VISE runner bundle: <https://github.com/letilav0/VISE/releases>

Older VISE versions lack features this mod needs, such as paying money into the wallet. Tested with VISE 0.9.5.

## Fish Scale plugin (optional)

`Patasnijak_FishScale.asi` is a small native plugin that reads what the game's own fishing scripts do and passes it to the basket:

- **Real weight:** the exact weight from the catch screen instead of a rolled one.
- **Line tension:** what lets the line snap.
- **The lure:** what lets it glow.

Without it, Fish Basket works as before: weights are rolled, the line never snaps and the lure doesn't glow. The plugin touches only six fishing and fish-stat functions of the game and changes nothing about them. Source code: [`plugins/fish_scale`](plugins/fish_scale).

## Installation

### With the installer (easiest)

1. **Install VISE** if you haven't yet (step 1 below).
2. **Unpack the whole download** (`FishBasket-….zip`) into a folder of your choice.
3. **Double-click `Install-Patasnijak.cmd`** and choose **1 – Install or update**. It finds your runner folders with VISE by itself (AmericasLauncher, the VODKA launcher, or a runner next to the download), copies the files into `scripts` and `plugins`, and moves every file it replaces into a backup folder (`patasnijak-backup` in your runner folder).
4. If it finds no runner, paste the folder that holds your runner's .exe when it asks.

The installer is a plain text PowerShell script (`Install-Patasnijak.ps1`) you can read. Windows may warn about a downloaded script: click *More info → Run anyway*. Close the game before installing so it can also update `Patasnijak_FishScale.asi`; with the game running it updates the scripts only and tells you. Everything it does is written to `Patasnijak-Install.log` next to it.

### By hand

1. **Install VISE** if you haven't yet: download `VISE-Runner-Bundle-…-windows-x64.zip`, extract it completely and run `Install-VISE.cmd`. If you have more than one runner, point it at the right one:
   `Install-VISE.cmd /install "<folder that contains your runner .exe>"`
2. **Copy `Patasnijak_FishBasket.luau` and `Patasnijak_FishBasket_glow.png`** into the **`scripts`** folder next to your runner's .exe. Put them directly in `scripts`, not in `scripts\lib`.
3. **Optional: copy `Patasnijak_FishScale.asi`** into the **`plugins`** folder next to your runner's .exe (the game must be closed for this).
4. **Start the game** and load your save. Press L1 + D-pad down (or F9). You should see the hint "Fish Basket – Empty (0/6)". With the plugin, `vise.log` also shows `fish_scale: 1.3.0 ready: weight on, line on, lure on`.

**Where is the `scripts` folder?**

| Runner | Folder |
|---|---|
| VODKA from AmericasLauncher (since its December 22 update) | `%LOCALAPPDATA%\vodka\scripts` |
| Other runners built by AmericasLauncher | `%LOCALAPPDATA%\AmericasLauncher\sources\<runner>\target\release\scripts` |
| VODKA (standalone) | `scripts` next to `vodka.exe` |
| LarpCity / CNF-Larp | `Larp\bin\scripts` (next to `larp.exe`) |
| Vesper | `vesper\scripts` |
| ReVIctory / VIctory | `scripts` next to `revictory.exe` / `victory.exe` |
| Linux (xmem, PengVIn) | `scripts` in your runner folder |

Tip: In Windows Explorer, turn on *View → File name extensions*. The file must be named `Patasnijak_FishBasket.luau`, not `Patasnijak_FishBasket.luau.txt`.

## Updating

**From 1.3:** nothing to do besides replacing the file. Fish already in a 1.3 cooler stay in it. The basket now holds 6 fish and the cooler 20; if your basket holds more than 6, nothing is lost, it just takes no new fish until there is room.

**From 1.2 or older:** the files have new names (`fish_basket.luau` → `Patasnijak_FishBasket.luau`, `fish_scale.asi` → `Patasnijak_FishScale.asi`). The installer removes the old files and moves your own spots over by itself. By hand: delete the old files and copy the new ones; to keep your own spots, rename `scripts\.data\fish_basket.json` to `Patasnijak_FishBasket.json`. Your basket is in your save and stays either way.

Run `Install-Patasnijak.cmd` from the new download and choose **1**. It replaces only what changed and keeps your basket and your own spots. Or by hand: replace `Patasnijak_FishBasket.luau` in your `scripts` folder with the new version. You can even do this while the game is running, since VISE reloads the file automatically. Your basket is kept because it lives in your save. To update `Patasnijak_FishScale.asi`, close the game first and replace it in `plugins`.

## Uninstalling

- **With the installer:** run `Install-Patasnijak.cmd` and choose **2 – Uninstall**. It asks whether to keep your own spots, and moves everything it removes into `patasnijak-backup`.
- **Remove the mod by hand:** Delete `Patasnijak_FishBasket.luau` and `Patasnijak_FishBasket_glow.png` from your `scripts` folder and, if you installed it, `Patasnijak_FishScale.asi` from `plugins`.
- **Or turn it off for a while:** Use **VISE Menu → Luau Scripts**. The file moves to `scripts\.disabled`.
- **Clean up (optional):** Delete `scripts\.data\Patasnijak_FishBasket.json`, which holds your own spots. The basket entry in your save is tiny and does nothing without the mod.

VISE itself is not touched.

## Settings

Open `Patasnijak_FishBasket.luau` in any text editor. The `SETTINGS` section at the top lets you change:

- **Language:** `LANGUAGE = "auto"` (follows the game), `"en"` or `"de"`
- **Keys:** `KEY_…` for the keyboard, `PAD_…` for the controller
- **Basket size:** `BASKET_SIZE` (default 6)
- **Cooler:** `COOLER = true/false`, `COOLER_CARRY = true/false` (false: the cooler's fish go into the basket like in 1.3), `RELEASE_SECONDS` (time to throw back, default 3), `COOLER_SIZE` (default 20), `COOLER_BEHIND` (how far behind you it appears)
- **Trunk keys:** `TRUNK_KEYS` (default D-pad right / F7)
- **Grilling:** `COOK_SECONDS` and `COOK_SECONDS_EXTRA`, `GRILL_SPACING` (distance between your own grill spots, default 1000 m)
- **Weight unit:** `WEIGHT_UNIT = "auto"` (follows the game), `"lb"` or `"kg"`
- **Map markers:** `BLIP_MODE = "near"`, `"always"` or `"off"`, plus `BLIP_RANGE` in meters
- **Info box with menus:** `MENU_INFO_BOX = false` (default). Set it to `true` to show a details box above the sell and grill menus. Note that the game may then ignore menu input for a few seconds.
- **Prices:** `RARITY` base prices and `TROPHY_BONUS`
- **Eating:** `HEAL_…`, `RAW_SICK_CHANCE` and `SICK_SECONDS`
- **Snapping line:** `LINE_SNAP = "normal"`, `"easy"`, `"hard"` or `"off"`
- **Glowing lure:** `LURE_GLOW = true` or `false`, plus `GLOW_SIZE`, `GLOW_PULSE`, `GLOW_DARK` and `GLOW_LIGHT`
- **Locations:** `SHOPS` and `COOK_SPOTS`

Save the file and VISE reloads it.

## Known limitations

- **Weight without the plugin:** Without `Patasnijak_FishScale.asi`, the weight in your basket is rolled by the mod (small fish are more common) and doesn't match the catch screen.
- **After the line snaps:** Your character stops fishing; just cast again. The game has no animation for reeling in an empty line.
- **Animations:** Eating and throwing up use the game's own pedestrian scenarios, so a food prop may not appear. On the grill the same fish (a yellowtail snapper) always lies on the grate, whatever you caught, so it fits.
- **Picking up the cooler:** Jason doesn't bend down; the cooler comes straight into his hands. Putting it down uses the game's own animation.
- **D-pad:** The game also sees your D-pad presses.
- **Fish in the cooler:** The cooler is closed, so you don't see them.
- **Your car after loading a save:** The mod looks for the car you put the cooler in (by its model). If it can't find it within 15 seconds, the cooler stands behind you with all its fish.
- **Frame generation:** With VODKA's frame generation, VISE may switch off drawing at game start, and then the glowing dot never shows. Add `frame_gen_compat = off` under `[vise]` in `vise.ini` next to your runner's .exe (this turns frame generation off).

## Troubleshooting

All lines from this mod in `vise.log` (next to your runner's .exe) start with `fish_basket:`. When you report a bug, please include those lines.

- **No `fish_basket: Fish Basket 1.4.0 ready` line:** The file is in the wrong folder or has the wrong name, or VISE's Luau loader isn't installed.
- **No cooler appears:** It only comes once the basket is full (6 fish). `vise.log` says why (`fish_basket: cooler: …`).
- **"D-pad right" does nothing at the trunk:** The trunk or tailgate must be open and you must stand at its rear edge. A line at the bottom of the screen shows when you're close enough.
- **The lure doesn't glow:** `Patasnijak_FishBasket_glow.png` must be in `scripts` next to `Patasnijak_FishBasket.luau`, and `Patasnijak_FishScale.asi` must be 1.3.0 or newer. With frame generation see *Known limitations*. The dot only shows while the lure is in the water and at least 4 m away.
- **Weights still say "(estimated)" in the log:** `Patasnijak_FishScale.asi` isn't in `plugins`, or `vise.log` shows `fish_scale: no hook on …` (another plugin hooks the same functions).

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## Credits

- **Mod, plugin and installer:** Patasnijak
- **[VISE](https://github.com/letilav0/VISE)** by letilav0 and contributors. This mod wouldn't exist without it.

## License

[MIT](LICENSE) © 2026 Patasnijak. You may use, change and share this mod, as long as the copyright notice stays in.
