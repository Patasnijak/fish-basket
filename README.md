![Fish Basket](docs/cover.png)

# Fish Basket

**Keep, grill, eat and sell the fish you catch – a Luau script mod for VISE (GTA VI 1.0.2.1).**

In the base game you can only throw your catch back. Fish Basket lets you keep it, cook it over a grill, eat it to heal, or sell it for cash.

**Download:** [latest release](https://github.com/Patasnijak/fish-basket/releases/latest) · also on [LibertyCity](https://libertycity.net/file/250397)

---

## Features

- **Keep your catch:** When your character holds a fresh catch, press **L1 + D-pad down** (or the interact button at "KEEP FISH"). The fish goes into your basket, which holds up to 20 fish.
  ⚠️ Don't press ◯ / B on the catch screen, that throws the fish back.
- **Sell it:** Fish buyers show a "SELL FISH" prompt at the door. You can:
  - pick single fish,
  - sell everything,
  - or sell only the common ones.

  Small fish pay little, big and rare fish pay a lot, and trophies get a bonus. The money goes straight into your wallet, and the hint shows your new balance.
- **Grill it:** Grill spots show "GRILL FISH". Your character grills the fish you pick: one at a time, the smallest, the biggest, or all of them. Grilled fish can't be sold, it's for eating.
- **Eat it:** Press **L1 + D-pad left** to eat a fish and get health back. Bigger fish heal more.
- **…or eat it raw:** Press twice to confirm. Raw fish heals less and usually makes you sick: the camera sways, your character throws up, and you lose a little health.
- **Saved with your game:** The basket is stored in your story save.
- **Clean map:** Fish buyers and grill spots only show on the map when they're nearby (600 m) and you're carrying raw fish.
- **49 species:** From bluegill to bluefin tuna, in four rarities.
- **Your own spots:** Add your own fish buyer or grill spot anywhere, for example at your favorite pier.
- **Follows your game settings:** Text appears in English or German depending on your game language, and weights show in pounds/ounces or kilograms depending on your unit setting. Both can be fixed in the settings.

### Locations

| Fish buyers | Grill spots |
|---|---|
| Palmer Fisheries | Jason's House (Keys) |
| Paul Fisher & Sons | Paradise RV Park |
| Kingfishers Dock | Flea Market BBQ Stand |
| Chuck's Tackle & Shot (Key Lento) | Bareback Bronc BBQ |
| Shrimp & Save (Key Lento) | |

Hold **L1 + D-pad up for 2 seconds** (keyboard: **Shift + F9**) to add your own fish buyer or grill spot where you stand.

### Controls

| Action | Controller | Keyboard |
|---|---|---|
| Keep fish | L1 + D-pad down, or interact | B, or interact |
| Show / close basket | L1 + D-pad down (no fish in hand) | F9 |
| Eat a fish (raw: press twice) | L1 + D-pad left | F8 |
| Add your own spot | Hold L1 + D-pad up for 2 s | Shift + F9 |
| Remove your own spots | – | Ctrl + Shift + F9 |
| Sell / grill | Interact at the spot, then D-pad and ✕ / A | Interact, arrow keys, Enter |

L1 + D-pad left is free unless you set exactly that combo to open the VISE menu.

---

## Requirements

- **GTA VI 1.0.2.1** on a PC runner such as VODKA, LarpCity or Vesper. AmericasLauncher works too.
- **VISE 0.7.1 or newer** with the Luau script loader (`vise-luau.asi`) and the `scripts\lib` folder. Both come with the regular VISE runner bundle: <https://github.com/letilav0/VISE/releases>

Older VISE versions lack features this mod needs, such as paying money into the wallet.

## Installation

1. **Install VISE** if you haven't yet: download `VISE-Runner-Bundle-…-windows-x64.zip`, extract it completely and run `Install-VISE.cmd`. If you have more than one runner, point it at the right one:
   `Install-VISE.cmd /install "<folder that contains your runner .exe>"`
2. **Copy `fish_basket.luau`** into the **`scripts`** folder next to your runner's .exe. Put it directly in `scripts`, not in `scripts\lib`.
3. **Start the game** and load your save. Press L1 + D-pad down (or F9). You should see the hint "Fish Basket – Empty (0/20)".

**Where is the `scripts` folder?**

| Runner | Folder |
|---|---|
| AmericasLauncher (e.g. VODKA) | `%LOCALAPPDATA%\AmericasLauncher\sources\<runner>\target\release\scripts` |
| VODKA (standalone) | `scripts` next to `vodka.exe` |
| LarpCity / CNF-Larp | `Larp\bin\scripts` (next to `larp.exe`) |
| Vesper | `vesper\scripts` |
| ReVIctory / VIctory | `scripts` next to `revictory.exe` / `victory.exe` |
| Linux (xmem, PengVIn) | `scripts` in your runner folder |

Tip: In Windows Explorer, turn on *View → File name extensions*. The file must be named `fish_basket.luau`, not `fish_basket.luau.txt`.

## Updating

Replace `fish_basket.luau` in your `scripts` folder with the new version. You can even do this while the game is running, since VISE reloads the file automatically. Your basket is kept because it lives in your save.

## Uninstalling

- **Remove the mod:** Delete `fish_basket.luau` from your `scripts` folder.
- **Or turn it off for a while:** Use **VISE Menu → Luau Scripts**. The file moves to `scripts\.disabled`.
- **Clean up (optional):** Delete `scripts\.data\fish_basket.json`, which holds your own spots. The basket entry in your save is tiny and does nothing without the mod.

VISE itself is not touched.

## Settings

Open `fish_basket.luau` in any text editor. The `SETTINGS` section at the top lets you change:

- **Language:** `LANGUAGE = "auto"` (follows the game), `"en"` or `"de"`
- **Keys:** `KEY_…` for the keyboard, `PAD_…` for the controller
- **Basket size:** `BASKET_SIZE` (default 20)
- **Weight unit:** `WEIGHT_UNIT = "auto"` (follows the game), `"lb"` or `"kg"`
- **Map markers:** `BLIP_MODE = "near"`, `"always"` or `"off"`, plus `BLIP_RANGE` in meters
- **Info box with menus:** `MENU_INFO_BOX = false` (default). Set it to `true` to show a details box above the sell and grill menus. Note that the game may then ignore menu input for a few seconds.
- **Prices:** `RARITY` base prices and `TROPHY_BONUS`
- **Eating:** `HEAL_…`, `RAW_SICK_CHANCE` and `SICK_SECONDS`
- **Locations:** `SHOPS` and `COOK_SPOTS`

Save the file and VISE reloads it.

## Known limitations

- **Weight:** The weight in your basket is rolled by the mod (small fish are more common). It doesn't match the weight shown on the catch screen.
- **Animations:** Grilling, eating and throwing up use the game's own pedestrian scenarios, so a grill or food prop may not appear.
- **D-pad:** The game also sees your D-pad presses.

## Troubleshooting

All lines from this mod in `vise.log` (next to your runner's .exe) start with `fish_basket:`. When you report a bug, please include those lines.

- **No `fish_basket: Fish Basket 1.0.0 ready` line:** The file is in the wrong folder or has the wrong name, or VISE's Luau loader isn't installed.
- **"KEEP FISH" never shows:** Use L1 + D-pad down while the catch screen is open.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## Credits

- **Mod:** Patasnijak
- **[VISE](https://github.com/letilav0/VISE)** by letilav0 and contributors. This mod wouldn't exist without it.

## License

[MIT](LICENSE) © 2026 Patasnijak. You may use, change and share this mod, as long as the copyright notice stays in.
