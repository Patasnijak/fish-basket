--!strict
-- Fish Basket (Fischkorb) 1.3.0 by Patasnijak - a Luau mod for VISE 0.7.1+, GTA VI 1.0.2.1
-- Keep the fish you catch, grill and eat them, or sell them at fish buyers.
--
-- How it works in game:
--   * Fish as usual. Every catch goes into a cooler box that appears behind
--     you, unless you throw it back (Circle) within a few seconds. Interact (or
--     B / L1 + D-pad down) puts it in at once. The box stays where it is, also
--     when you walk away; at the box, interact takes it with you: its fish go
--     into your basket. (COOLER = false: fish go straight into the basket.)
--   * Size and weight are rolled when you keep a fish: small fish are common,
--     trophies are rare. The price depends on rarity and weight.
--   * Fish buyers (map marker "Fish buyer") show "SELL FISH" at the door. Pick
--     single fish, sell everything or only the common ones. The money goes into
--     your wallet; the hint shows your balance.
--   * Grill spots (map marker "Grill spot", e.g. at Jason's house in the Keys)
--     show "GRILL FISH". Grill one fish, the smallest, the biggest or all of
--     them. Grilled fish stays in the basket but can't be sold: it's for eating.
--   * Eating restores health; big fish more than small ones. Grilled fish is
--     eaten first. Raw fish works too (press twice), heals less and usually
--     makes you sick.
--   * Fish buyers and grill spots show on the map only nearby (600 m) and only
--     while you carry raw fish (see BLIP_MODE below).
--   * The basket is saved with your story save (Windows). Without that it is
--     kept in vise.storage.
--
-- Controls (change them under SETTINGS below):
--   Controller (PlayStation / Xbox):
--     Interact                 keep fish / sell or grill at a spot
--     L1 + D-pad down          keep fish (while holding one), otherwise
--                              show / close the basket
--     L1 + D-pad left          eat a fish (raw: press twice)
--     L1 + D-pad up (2 s)      add your own fish buyer or grill spot here
--   Keyboard:
--     B          keep fish (in addition to interact)
--     F9         show / close the basket
--     F8         eat a fish (raw: press twice)
--     Shift+F9   add your own fish buyer or grill spot here;
--                Ctrl+Shift+F9 removes all of your own spots
--   L1 + D-pad left is free unless you picked exactly that combo to open the
--   VISE menu in its controller settings.
--
-- Needs scripts/lib/ from the VISE bundle (game_ui.luau, prompt_helpers.luau,
-- list_menu_helpers.luau) next to this script.

local GameUI = require("game_ui")

-- ============================================================================
-- SETTINGS
-- ============================================================================

local LANGUAGE = "auto"         -- "auto" = like the game, "en" = English, "de" = Deutsch
local KEY_KEEP = "B" -- K is already the camera in vise-mnk
local KEY_BASKET = "F9"
-- Controller: hold L1/LB + D-pad. (L1 + right and R1 + left open the VISE
-- menu, so this mod uses down, left and up.)
local PAD_HOLD = "L1"
local PAD_BASKET = "DPAD_DOWN"  -- with a fish in hand: keep it
local PAD_SPOT = "DPAD_UP"      -- hold 2 seconds: add your own spot
local PAD_SPOT_SECONDS = 2.0
local PAD_EAT = "DPAD_LEFT"     -- eat a fish
local KEY_EAT = "F8"
local BASKET_SIZE = 20          -- how many fish fit in the basket
local DELETE_KEPT_FISH = true   -- remove the kept fish from your hand (COOLER = false)
-- Cooler box: every catch goes into a cooler that appears behind you, unless
-- you throw it back (Circle) within RELEASE_SECONDS. At the box, interact takes
-- it along: its fish go into the basket. false = the old way (keep with L1 + down).
local COOLER = true
local RELEASE_SECONDS = 3.0     -- time to throw a catch back before it goes into the box
local COOLER_SIZE = 10          -- fish per cooler
local COOLER_SHOW = 6           -- how many of them lie visibly on the ice
-- Kinds of fish shown lying on the ice. All others go under the ice: kept, just not shown.
-- Empty on purpose: a dead fish takes a different pose every time (even the same kind),
-- so none of them lies flat reliably. Add a key here (e.g. mackerel = true) to show that kind.
local COOLER_LIES_WELL: { [string]: boolean } = {}
local COOLER_BEHIND = 2.3       -- metres behind you where the box appears
local COOLER_NEW_RANGE = 30.0   -- catching further away: the old box goes into the basket, a new one comes
local COOLER_KEEP_RANGE = 150.0 -- further away the box leaves the world (it comes back when you return)
-- After the catch screen ends, the game plays its "throw back" animation.
-- "cut" stops it at once (your character puts the rod away), "play" lets it run.
local THROW_ANIM = "cut"
-- How a fish lies on the ice: height above the box's base and turn (x, y, z)
local FISH_HEIGHT = 0.50
local FISH_TURN = { -90, 0, 0 }
-- Show an info box (title and details) together with the menus. The game can
-- hold back menu input for a few seconds while that box fades in, so it is off.
local MENU_INFO_BOX = false
local SHOP_PROMPT_RANGE = 25.0  -- distance (m) at which "SELL FISH" / "GRILL FISH" appears
-- Map markers for fish buyers and grill spots:
--   "near"   = only within BLIP_RANGE and only while you carry raw fish
--   "always" = always show all of them
--   "off"    = never show them
local BLIP_MODE = "near"
local BLIP_RANGE = 600.0        -- meters
local WEIGHT_UNIT = "auto"      -- "auto" = like the game, "lb" = pounds/ounces, "kg" = kilograms

-- Grilling and eating
local COOK_SECONDS = 8          -- grill time for the first fish
local COOK_SECONDS_EXTRA = 3    -- each extra fish with "Grill all"
local EAT_SECONDS = 6
-- Health in % of max: 15 % + 12 % per sqrt(kg), at most 75 %
local HEAL_BASE, HEAL_PER_SQRT_KG, HEAL_MAX = 15, 12, 75
local RAW_HEAL_FACTOR = 0.4     -- raw fish gives only 40 % of that
local RAW_SICK_CHANCE = 0.75    -- chance that raw fish makes you sick
local SICK_SECONDS = 40         -- how long the nausea lasts
local SICK_HEALTH_LOSS = 10     -- health lost in % (never below 15 % of max)
local RAW_CONFIRM_SECONDS = 4   -- time window for the second press with raw fish

-- Price = rarity base price x (0.5 .. 1.5 by size), trophies +20 %
local RARITY = {
    { name = "Gewöhnlich", en = "Common", base = 20 },
    { name = "Ungewöhnlich", en = "Uncommon", base = 50 },
    { name = "Selten", en = "Rare", base = 120 },
    { name = "Legendär", en = "Legendary", base = 350 },
}
local TROPHY_BONUS = 1.2
local SIZE_SKEW = 1.7 -- > 1: small fish more common than big ones

-- Real weights from the optional Patasnijak_FishScale.asi plugin. Without the plugin the
-- weight is rolled (see SIZE_SKEW).
local SCALE_UNIT = "lb"         -- unit of the game's weight value: "lb", "kg", "oz" or "g"
local SCALE_MAX_AGE = 60        -- seconds a weight reading stays valid for keeping

-- The line can snap if you keep reeling while the fish fights (needs
-- Patasnijak_FishScale.asi 1.2.0 or newer; without it nothing changes).
local LINE_SNAP = "normal"      -- "off", "easy", "normal" or "hard"
local SNAP_LIMITS = { easy = 0.22, normal = 0.15, hard = 0.10 } -- the game's line tension
local SNAP_RARITY = { 1.0, 0.95, 0.9, 0.85 } -- rarer fish snap the line a bit sooner
local SNAP_WARN = 0.4           -- warn at 40 % of the limit
-- TEST: how the fish gets away: "delete_fish", "line_off", "delete_and_line_off"
-- or "stop_fishing"
local SNAP_METHOD = "stop_fishing"

-- Glowing lure (needs Patasnijak_FishScale.asi 1.3.0 or newer): while the lure is in the
-- water, a small red dot pulses on it, with a faint red light at night.
-- The dot never shows? With frame generation (e.g. VODKA) VISE may turn drawing off at start.
-- Add "frame_gen_compat = off" under [vise] in vise.ini next to your runner's .exe.
local LURE_GLOW = true
local GLOW_IMAGE = "Patasnijak_FishBasket_glow.png" -- in the scripts folder
local GLOW_SIZE = 14            -- dot size in pixels at 20 m (closer = a bit bigger)
local GLOW_MIN, GLOW_MAX = 8, 22 -- smallest and biggest dot in pixels
local GLOW_PULSE = 2.0          -- seconds for one pulse, dark pause included
local GLOW_DARK = 0.25          -- share of each pulse that is fully dark (0.25 = 0.5 s)
local GLOW_LIGHT_RANGE = 2.0    -- metres the red light reaches at night
local GLOW_LIGHT = 6.0          -- brightness of that light (0 = no light)
local GLOW_MIN_DISTANCE = 4.0   -- no glow while the lure is this close to you
local GLOW_HIDE_BEHIND = true   -- hide the dot while Jason, a car or a wall is in front of it
-- what hides it: 1 = world, 2 = cars and boats, 4 = rough body outline of people, 8 = the real body
local GLOW_HIDE_FLAGS = 1 + 2 + 8

-- Fish buyers (coordinates from the vise-menu POI catalog).
local SHOPS = {
    { name = "Palmer Fisheries", x = -5401.9, y = -3121.7, z = 4.2 },
    { name = "Paul Fisher & Sons", x = -5157.0, y = -3166.4, z = 5.0 },
    { name = "Kingfishers Dock", x = -3474.0, y = -4553.0, z = 3.0 },
    -- Key Lento
    { name = "Chuck's Tackle & Shot", x = -2143.3, y = -5533.0, z = 5.9 },
    { name = "Shrimp & Save", x = -2812.4, y = -6320.6, z = 4.7 },
}

-- Grill spots (coordinates from the vise-menu POI catalog). Add your own with
-- L1 + D-pad up.
local COOK_SPOTS = {
    { name = "Jason's House (Keys)", x = -2350.0, y = -5536.6, z = 7.1 },
    { name = "Paradise RV Park", x = -4091.5, y = -3088.1, z = 6.2 },
    { name = "Flea Market BBQ Stand", x = -2826.9, y = 741.3, z = 3.7 },
    { name = "Bareback Bronc BBQ", x = -3244.5, y = 4361.0, z = 28.4 },
}

-- Game scenarios, from vise-menu scenario_catalog.hpp
local SCENARIO_COOK = 0xAC030B3E  -- prop_bbqgas_cook_burgers
local SCENARIO_EAT = 0xA399EA23   -- stand_eat_handheldfood
local SCENARIO_VOMIT = 0x658FA5E4 -- kneel_vomit_drunk
local SHAKE_DRUNK = 0x38208C89    -- DRUNK_SHAKE (camera sway)

-- Species: model hash (from vise-menu ped_catalog_data.hpp), name (German / English),
-- weight min/max in kg, rarity 1..4.
type Species = { key: string, model: string, name: string, en: string, min: number, max: number, rarity: number }

local SPECIES: { Species } = {
    { key = "barracuda", model = "0x7F9C9A53448B095E", name = "Grosser Barrakuda", en = "Great Barracuda", min = 2, max = 25, rarity = 2 }, -- vise-validate: model-hash
    { key = "bass_lm", model = "0x763AEC56FEF02612", name = "Forellenbarsch", en = "Largemouth Bass", min = 0.5, max = 5, rarity = 1 }, -- vise-validate: model-hash
    { key = "bass_sr", model = "0x394D5729078711DB", name = "Felsenbarsch", en = "Rock Sea Bass", min = 0.3, max = 2, rarity = 1 }, -- vise-validate: model-hash
    { key = "bass_st", model = "0x31A72D634EE06CFC", name = "Streifenbarsch", en = "Striped Bass", min = 1, max = 15, rarity = 2 }, -- vise-validate: model-hash
    { key = "bluegill", model = "0x7EFE132328B8A025", name = "Blauer Sonnenbarsch", en = "Bluegill", min = 0.1, max = 0.6, rarity = 1 }, -- vise-validate: model-hash
    { key = "koi", model = "0x7EB1764F767D6DB6", name = "Koi", en = "Koi", min = 1, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "catfish", model = "0x7DB8AF74BA896E37", name = "Getüpfelter Gabelwels", en = "Channel Catfish", min = 1, max = 12, rarity = 1 }, -- vise-validate: model-hash
    { key = "chubsucker", model = "0xF2ECFE4F3DADC788", name = "Seesauger", en = "Lake Chubsucker", min = 0.2, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "cobia", model = "0x14DD6EE78894DBED", name = "Offiziersbarsch", en = "Cobia", min = 5, max = 40, rarity = 2 }, -- vise-validate: model-hash
    { key = "damsel", model = "0xF91F69A1FA7E3482", name = "Gelbschwanz-Riffbarsch", en = "Yellowtail Damselfish", min = 0.05, max = 0.2, rarity = 1 }, -- vise-validate: model-hash
    { key = "mahi", model = "0x7443A70527844EB4", name = "Goldmakrele", en = "Mahi-Mahi", min = 3, max = 25, rarity = 2 }, -- vise-validate: model-hash
    { key = "drum", model = "0x590C4FEC573771A1", name = "Schwarzer Trommler", en = "Black Drum", min = 2, max = 30, rarity = 2 }, -- vise-validate: model-hash
    { key = "eel", model = "0xA6DA38950FE0CD06", name = "Amerikanischer Aal", en = "American Eel", min = 0.5, max = 4, rarity = 1 }, -- vise-validate: model-hash
    { key = "moray_g", model = "0x3483B991545EB8C3", name = "Grüne Muräne", en = "Green Moray", min = 3, max = 25, rarity = 3 }, -- vise-validate: model-hash
    { key = "moray_s", model = "0xE07715A62483A78F", name = "Gefleckte Muräne", en = "Spotted Moray", min = 1, max = 6, rarity = 2 }, -- vise-validate: model-hash
    { key = "salt", model = "0x9C2151090FF80B2A", name = "Meeresfisch", en = "Saltwater Fish", min = 0.2, max = 1.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "sweet", model = "0x0B135E2D42816BCB", name = "Süsswasserfisch", en = "Freshwater Fish", min = 0.2, max = 1.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "franken", model = "0x0D8BB09A64DBF5F9", name = "Schlangenkopffisch", en = "Northern Snakehead", min = 1, max = 8, rarity = 3 }, -- vise-validate: model-hash
    { key = "gar", model = "0xB6E532E2CA5A44DB", name = "Florida-Knochenhecht", en = "Florida Gar", min = 1, max = 6, rarity = 2 }, -- vise-validate: model-hash
    { key = "grouper_b", model = "0x6BF3296CA050F086", name = "Schwarzer Zackenbarsch", en = "Black Grouper", min = 5, max = 50, rarity = 3 }, -- vise-validate: model-hash
    { key = "goliath", model = "0x5BA85D8A8C5DF8FF", name = "Goliath-Zackenbarsch", en = "Atlantic Goliath Grouper", min = 30, max = 300, rarity = 4 }, -- vise-validate: model-hash
    { key = "grouper_t", model = "0xB6A3DAC55A48CBAF", name = "Tiger-Zackenbarsch", en = "Tiger Grouper", min = 2, max = 10, rarity = 2 }, -- vise-validate: model-hash
    { key = "grunt", model = "0x20A01E0A3DFB74DF", name = "Blaustreifen-Grunzer", en = "Bluestriped Grunt", min = 0.2, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "herring", model = "0xD2EB9FFBE65A59E4", name = "Fadenhering", en = "Atlantic Thread Herring", min = 0.05, max = 0.3, rarity = 1 }, -- vise-validate: model-hash
    { key = "hogfish", model = "0xF9E6D0D00315F95F", name = "Schweinslippfisch", en = "Hogfish", min = 0.5, max = 8, rarity = 2 }, -- vise-validate: model-hash
    { key = "amberjack", model = "0x5768F373FBEB1D09", name = "Grosse Bernsteinmakrele", en = "Greater Amberjack", min = 5, max = 60, rarity = 3 }, -- vise-validate: model-hash
    { key = "lionfish", model = "0x43593B465A4CAEE5", name = "Rotfeuerfisch", en = "Red Lionfish", min = 0.2, max = 1.2, rarity = 2 }, -- vise-validate: model-hash
    { key = "mackerel", model = "0xC70D3751ADB2F360", name = "Spanische Makrele", en = "Spanish Mackerel", min = 0.5, max = 5, rarity = 1 }, -- vise-validate: model-hash
    { key = "parrot", model = "0x55583DCC6F7F4F4D", name = "Signal-Papageifisch", en = "Stoplight Parrotfish", min = 0.5, max = 2.5, rarity = 2 }, -- vise-validate: model-hash
    { key = "permit", model = "0x8D8BB9C60CC63D76", name = "Pompano", en = "Permit", min = 2, max = 20, rarity = 3 }, -- vise-validate: model-hash
    { key = "pickerel", model = "0x04739EA95782A9C9", name = "Rotflossen-Hecht", en = "Redfin Pickerel", min = 0.1, max = 0.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "porgy", model = "0x4B600D7CC43F914B", name = "Kleinkopf-Meerbrasse", en = "Littlehead Porgy", min = 0.2, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "eagleray", model = "0x69013EA33CA9D767", name = "Gefleckter Adlerrochen", en = "Spotted Eagle Ray", min = 10, max = 150, rarity = 3 }, -- vise-validate: model-hash
    { key = "sailfish", model = "0x04018E13211264C8", name = "Atlantischer Fächerfisch", en = "Atlantic Sailfish", min = 20, max = 60, rarity = 4 }, -- vise-validate: model-hash
    { key = "blacktip", model = "0x3C01CDE11F3550CE", name = "Schwarzspitzenhai", en = "Blacktip Shark", min = 10, max = 60, rarity = 3 }, -- vise-validate: model-hash
    { key = "bullshark", model = "0x849096680F879F41", name = "Bullenhai", en = "Bull Shark", min = 50, max = 230, rarity = 4 }, -- vise-validate: model-hash
    { key = "hammer", model = "0x617DEE7EADF9B4E4", name = "Grosser Hammerhai", en = "Great Hammerhead", min = 100, max = 450, rarity = 4 }, -- vise-validate: model-hash
    { key = "nurse", model = "0x4014084A72F4F532", name = "Ammenhai", en = "Nurse Shark", min = 30, max = 110, rarity = 3 }, -- vise-validate: model-hash
    { key = "tiger", model = "0xCBA36F16F60127AB", name = "Tigerhai", en = "Tiger Shark", min = 100, max = 600, rarity = 4 }, -- vise-validate: model-hash
    { key = "snapper_r", model = "0x150551C453EA7AF1", name = "Roter Schnapper", en = "Northern Red Snapper", min = 1, max = 12, rarity = 2 }, -- vise-validate: model-hash
    { key = "snapper_y", model = "0x16F688DD327AB1AF", name = "Gelbschwanz-Schnapper", en = "Yellowtail Snapper", min = 0.3, max = 2.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "snook", model = "0x8B19306E7F81E808", name = "Snook", en = "Common Snook", min = 1, max = 20, rarity = 2 }, -- vise-validate: model-hash
    { key = "spade", model = "0xC141C11066A12B8F", name = "Atlantischer Spatenfisch", en = "Atlantic Spadefish", min = 0.5, max = 6, rarity = 1 }, -- vise-validate: model-hash
    { key = "stingray", model = "0x16D9C21E0562FBFB", name = "Atlantischer Stechrochen", en = "Atlantic Stingray", min = 0.5, max = 5, rarity = 2 }, -- vise-validate: model-hash
    { key = "sunfish", model = "0xA7CF530F0F0C474F", name = "Rotbrust-Sonnenbarsch", en = "Redbreast Sunfish", min = 0.1, max = 0.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "sword", model = "0xA81503572F836490", name = "Schwertfisch", en = "Swordfish", min = 40, max = 300, rarity = 4 }, -- vise-validate: model-hash
    { key = "tarpon", model = "0x00A7CA802D95CF65", name = "Atlantischer Tarpon", en = "Atlantic Tarpon", min = 10, max = 100, rarity = 3 }, -- vise-validate: model-hash
    { key = "bluefin", model = "0x60484B4C8192A3B9", name = "Blauflossen-Thun", en = "Bluefin Tuna", min = 50, max = 500, rarity = 4 }, -- vise-validate: model-hash
    { key = "yellowfin", model = "0xE3B9AC6FEE19E020", name = "Gelbflossen-Thun", en = "Yellowfin Tuna", min = 10, max = 100, rarity = 3 }, -- vise-validate: model-hash
}

-- ============================================================================
-- Nothing to change below this line
-- ============================================================================

-- In-game texts. The hint box takes no line breaks; keep menu rows short.
local STRINGS: { [string]: { en: string, de: string } } = {
    mod_name = { en = "Fish Basket", de = "Fischkorb" },
    oz = { en = "%d oz", de = "%d Unze(n)" },
    lb_oz = { en = "%d lb %d oz", de = "%d Pfund %d Unze(n)" },
    grilled_name = { en = "%s (grilled)", de = "%s (gebraten)" },
    trophy_tag = { en = " (trophy!)", de = " (Trophäe!)" },
    trophy_short = { en = " (trophy)", de = " (Trophäe)" },
    full_title = { en = "Basket full", de = "Fischkorb voll" },
    full_body = { en = "Only %d fish fit in. Sell some first.", de = "Es passen nur %d Fische hinein. Verkauf zuerst welche." },
    kept_title = { en = "Fish kept", de = "Fisch behalten" },
    in_basket = { en = " · In basket: %d/%d", de = " · Im Korb: %d/%d" },
    prompt_keep = { en = "KEEP FISH", de = "FISCH BEHALTEN" },
    how_keep_pad = { en = "Interact or L1 + D-pad down", de = "Interagieren oder L1 + Steuerkreuz unten" },
    how_keep_key = { en = "Interact or %s", de = "Interagieren oder %s" },
    catch_body = { en = "%s: %s to keep it.", de = "%s: %s, um ihn zu behalten." },
    wallet = { en = "Wallet: $%d", de = "Portemonnaie: $%d" },
    wallet_unknown = { en = "Wallet: ?", de = "Portemonnaie: ?" },
    own_sell = { en = "Your fish buyer", de = "Eigene Verkaufsstelle" },
    own_cook = { en = "Your grill spot", de = "Eigener Grillplatz" },
    shop_title = { en = "Fish buyer", de = "Fischhändler" },
    nothing_to_sell = { en = "Nothing to sell.", de = "Nichts zu verkaufen." },
    pay_failed = { en = "Payment failed right now. Try again in a moment.", de = "Bezahlung ging gerade nicht. Versuch es gleich nochmal." },
    sold_body = { en = "%s: sold %d fish for $%d. Wallet: $%d · In basket: %d", de = "%s: %d Fisch(e) für $%d verkauft. Portemonnaie: $%d · Im Korb: %d" },
    more_after = { en = " (%d more after that)", de = " (%d weitere danach)" },
    which_sell = { en = "Which fish do you want to sell?", de = "Welchen Fisch verkaufen?" },
    done = { en = "Done", de = "Fertig" },
    what_single = { en = "Single", de = "Einzeln" },
    what_all = { en = "All", de = "Alles" },
    what_common = { en = "Common", de = "Gewöhnliche" },
    sold_one = { en = "Sold %s for $%d", de = "%s für $%d verkauft" },
    shop_empty = { en = "You have no fish on you. Come back with a full basket!", de = "Du hast keine Fische dabei. Komm mit einem vollen Korb wieder!" },
    shop_only_grilled = { en = "We don't buy grilled fish. That's for eating!", de = "Gebratenen Fisch kaufen wir nicht an. Der ist zum Essen da!" },
    shop_body = { en = "Raw fish: %d for $%d. Common ones: %d for $%d. %s", de = "Rohe Fische: %d für $%d. Davon gewöhnlich: %d für $%d. %s" },
    row_pick = { en = "Choose single fish", de = "Einzeln auswählen" },
    row_sell_all = { en = "Sell all", de = "Alles verkaufen" },
    row_sell_common = { en = "Sell common only", de = "Nur gewöhnliche verkaufen" },
    row_cancel = { en = "Cancel", de = "Abbrechen" },
    no_fish = { en = "You have no fish on you.", de = "Du hast keine Fische dabei." },
    all_grilled = { en = "Every fish in your basket is already grilled.", de = "Alle Fische im Korb sind schon gebraten." },
    grill_body = { en = "Raw fish in basket: %d. Smallest: %s. Biggest: %s.", de = "Rohe Fische im Korb: %d. Kleinster: %s. Grösster: %s." },
    row_grill_small = { en = "Grill the smallest", de = "Kleinsten Fisch grillen" },
    row_grill_big = { en = "Grill the biggest", de = "Grössten Fisch grillen" },
    row_grill_all = { en = "Grill all", de = "Alle grillen" },
    grill_title = { en = "Grilling", de = "Grillen" },
    grill_started = { en = "%d fish on the grill, about %d seconds. Don't walk away!", de = "%d Fisch(e) auf dem Grill, etwa %d Sekunden. Nicht weglaufen!" },
    which_grill = { en = "Which fish do you want to grill?", de = "Welchen Fisch grillen?" },
    grill_done = { en = "Done: %d fish grilled. L1 + D-pad left (or %s) to eat one.", de = "Fertig: %d Fisch(e) gebraten. Mit L1 + Steuerkreuz links (oder %s) isst du einen." },
    eat_title = { en = "Eating", de = "Essen" },
    on_foot_only = { en = "You can only eat on foot.", de = "Das geht nur zu Fuss." },
    full_health = { en = "Your health is full. Save the fish for later.", de = "Du bist bei voller Lebensenergie. Heb dir den Fisch auf." },
    raw_title = { en = "Only raw fish", de = "Nur roher Fisch" },
    raw_confirm = { en = "Press again to eat %s raw. You'll probably feel sick.", de = "Nochmal drücken, um %s roh zu essen. Dir wird wahrscheinlich übel." },
    yum_title = { en = "Delicious!", de = "Lecker!" },
    ate_grilled = { en = "Ate %s: +%d %% health.", de = "%s gegessen: +%d %% Lebensenergie." },
    ate_raw_title = { en = "Eaten raw", de = "Roh gegessen" },
    ate_raw = { en = "%s: +%d %% health. Hm, that tasted odd …", de = "%s: +%d %% Lebensenergie. Hm, schmeckt komisch …" },
    grill_cancelled = { en = "Grilling cancelled", de = "Grillen abgebrochen" },
    eat_cancelled = { en = "Eating cancelled", de = "Essen abgebrochen" },
    not_on_foot = { en = "You're no longer on foot.", de = "Du bist nicht mehr zu Fuss." },
    walked_from_grill = { en = "You walked away from the grill.", de = "Du bist vom Grill weggelaufen." },
    walked_away = { en = "You walked away.", de = "Du bist weggelaufen." },
    sick_title = { en = "You feel sick …", de = "Dir ist übel …" },
    sick_body = { en = "That raw fish was not a good idea.", de = "Der rohe Fisch war keine gute Idee." },
    better_title = { en = "Feeling better", de = "Geht wieder" },
    better_body = { en = "The nausea is gone. Grill it next time!", de = "Die Übelkeit ist vorbei. Nächstes Mal lieber grillen!" },
    prompt_grill = { en = "GRILL FISH", de = "FISCH GRILLEN" },
    prompt_sell = { en = "SELL FISH", de = "FISCH VERKAUFEN" },
    blip_grill = { en = "Grill spot", de = "Grillplatz" },
    blip_shop = { en = "Fish buyer", de = "Fischhändler" },
    own_title = { en = "Your own spot", de = "Eigener Ort" },
    own_body = { en = "What should be here?", de = "Was soll hier sein?" },
    row_own_sell = { en = "Fish buyer here", de = "Verkaufsstelle hier" },
    row_own_grill = { en = "Grill spot here", de = "Grillplatz hier" },
    own_grill_added = { en = "You can grill fish here now.", de = "Hier kannst du jetzt Fische grillen." },
    own_sell_added = { en = "You can sell fish here now.", de = "Hier kannst du jetzt Fische verkaufen." },
    own_here_sell = { en = "Your own fish buyer is here.", de = "Hier ist deine eigene Verkaufsstelle." },
    own_here_grill = { en = "Your own grill spot is here.", de = "Hier ist dein eigener Grillplatz." },
    row_own_remove = { en = "Remove this spot", de = "Diesen Ort entfernen" },
    own_sell_removed = { en = "Your fish buyer here was removed.", de = "Deine Verkaufsstelle hier wurde entfernt." },
    own_grill_removed = { en = "Your grill spot here was removed.", de = "Dein Grillplatz hier wurde entfernt." },
    own_removed = { en = "Your own fish buyers and grill spots were removed.", de = "Eigene Verkaufsstellen und Grillplätze gelöscht." },
    basket_empty = { en = "Empty (0/%d). Earned so far: $%d", de = "Leer (0/%d). Insgesamt verdient: $%d" },
    basket_title = { en = "Fish Basket %d/%d · Value $%d", de = "Fischkorb %d/%d · Wert $%d" },
    cooler_prompt = { en = "TAKE COOLER", de = "KÜHLBOX MITNEHMEN" },
    cooler_put_prompt = { en = "INTO THE COOLER", de = "IN DIE KÜHLBOX" },
    cooler_catch = { en = "%s: Circle to throw it back.", de = "%s: Kreis zum Zurückwerfen." },
    cooler_title = { en = "Cooler", de = "Kühlbox" },
    cooler_in = { en = "%s · In the cooler: %d/%d", de = "%s · In der Kühlbox: %d/%d" },
    cooler_full = { en = "The cooler is full (%d fish). Take it at the box, or throw this one back.", de = "Die Kühlbox ist voll (%d Fische). Nimm sie an der Box mit oder wirf diesen zurück." },
    cooler_taken = { en = "%d fish from the cooler are now in your basket (%d/%d).", de = "%d Fische aus der Kühlbox sind jetzt im Korb (%d/%d)." },
    cooler_left = { en = "%d fish from the cooler are in your basket; %d did not fit and stay in the box.", de = "%d Fische aus der Kühlbox sind im Korb; %d passten nicht hinein und bleiben in der Box." },
    cooler_moved = { en = "Your cooler from before: %d fish went into the basket.", de = "Deine Kühlbox von vorhin: %d Fische sind in den Korb gekommen." },
    cooler_count = { en = " · Cooler: %d", de = " · Kühlbox: %d" },
    line_tight = { en = "Line is tight! Stop reeling until the fish calms down.", de = "Schnur spannt! Hör auf einzuholen, bis sich der Fisch beruhigt." },
    line_snapped = { en = "Line snapped! The fish got away. Reel in and try again.", de = "Schnur gerissen! Der Fisch ist weg. Schnur einholen und nochmal versuchen." },
}

-- What the mod uses right now. With "auto" these follow the game's settings
-- (read every few seconds, see refresh_game_settings); until then English / lb.
local current_lang = if LANGUAGE == "de" then "de" else "en"
local current_unit = if WEIGHT_UNIT == "kg" then "kg" else "lb"

local function tr(key: string, ...: any): string
    local entry = STRINGS[key]
    if entry == nil then
        return key
    end
    local text = if current_lang == "de" then entry.de else entry.en
    if select("#", ...) == 0 then
        return text
    end
    return string.format(text, ...)
end

local function species_name(s: Species): string
    return if current_lang == "de" then s.name else s.en
end

local function rarity_name(r: number): string
    local entry = RARITY[r]
    return if current_lang == "de" then entry.name else entry.en
end

local VERSION = "1.3.0"
local SAVE_NAME = "Fischkorb"
local STORAGE_KEY = "fischkorb"
local STORAGE_SHOPS = "fischkorb_spots"
local WALLET = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY
local FISHING_ROD = 0xCCCA787D
local NO_HANDLE = string.rep("\0", 16)

local by_model: { [string]: Species } = {}
local by_key: { [string]: Species } = {}
for _, s in SPECIES do
    by_model["0x" .. string.upper(string.sub(s.model, 3))] = s
    by_key[s.key] = s
end

type Fish = { key: string, grams: number, cooked: boolean? }
local basket: { Fish } = {}
local earned = 0

local function log(msg: string)
    vise.log("fish_basket: " .. msg)
end

-- The game's hint box takes no line breaks and at most 255 bytes.
local HINT_MAX = 255

local function fit(text: string): string
    text = string.gsub(text, "%c+", " · ")
    if #text <= HINT_MAX then
        return text
    end
    local cut = HINT_MAX - 3
    -- don't cut in the middle of a UTF-8 character
    while cut > 0 and bit32.band(string.byte(text, cut + 1) or 0, 0xC0) == 0x80 do
        cut -= 1
    end
    return string.sub(text, 1, cut) .. "…"
end

local function notify(title: string, body: string, seconds: number?): number?
    local id, err = GameUI.hint(fit(title), fit(body), seconds)
    if type(id) ~= "number" then
        log("hint not shown: " .. tostring(err))
        return nil
    end
    return id
end

-- Closes a hint box early (type 7 = hint box).
local function close_hint(id: number)
    pcall(vise.native.call, "HUD::_CLEAR_MESSAGE_REQUEST", "i32,i32->", 7, id)
end

-- Opens a game list menu; with MENU_INFO_BOX also the info box above it.
type AskOpts = { title: string?, body: string?, options: { any }, on_select: (number, any) -> (), on_cancel: (() -> ())? }
local function ask(opts: AskOpts): (boolean, string?)
    if MENU_INFO_BOX then
        return GameUI.ask(opts :: any)
    end
    return GameUI.menu(opts.options, { on_select = opts.on_select, on_cancel = opts.on_cancel })
end

if not vise.native.available() then
    log("no natives on this host (offline test); nothing to do")
    return
end

-- ---------------------------------------------------------------------------
-- Prices and text
-- ---------------------------------------------------------------------------

local function size_of(s: Species, grams: number): number
    if s.max <= s.min then
        return 0.5
    end
    return math.clamp((grams / 1000 - s.min) / (s.max - s.min), 0, 1)
end

local function price_of(f: Fish): number
    local s = by_key[f.key]
    if s == nil then
        return 0
    end
    local size = size_of(s, f.grams)
    local price = RARITY[s.rarity].base * (0.5 + size)
    if size >= 0.9 then
        price *= TROPHY_BONUS
    end
    return math.floor(price + 0.5)
end

local function kg(grams: number): string
    if current_unit == "lb" then
        -- The game cuts off instead of rounding. grams is already cut to whole grams,
        -- so up to 1 g (0.035 oz) may be missing: allow for that.
        local ounces = math.floor(grams / 28.349523125 + 0.036)
        local pounds, rest = ounces // 16, ounces % 16
        if pounds == 0 then
            return tr("oz", math.max(rest, 1))
        end
        return tr("lb_oz", pounds, rest)
    end
    local text = if grams >= 10000
        then string.format("%.0f", grams / 1000)
        elseif grams >= 1000 then string.format("%.1f", grams / 1000)
        else string.format("%.2f", grams / 1000)
    if current_lang == "de" then
        text = (string.gsub(text, "%.", ","))
    end
    return text .. " kg"
end

local function is_raw(f: Fish): boolean
    return f.cooked ~= true
end

local function name_of(f: Fish): string
    local s = by_key[f.key]
    local name = if s then species_name(s) else f.key
    return if f.cooked then tr("grilled_name", name) else name
end

local function describe(f: Fish): string
    if f.cooked then
        return string.format("%s, %s", name_of(f), kg(f.grams))
    end
    local s = by_key[f.key]
    local name = name_of(f)
    local tag = ""
    if s then
        tag = if size_of(s, f.grams) >= 0.9 then tr("trophy_tag") else ""
        tag = " · " .. rarity_name(s.rarity) .. tag
    end
    return string.format("%s, %s%s · $%d", name, kg(f.grams), tag, price_of(f))
end

local function basket_value(filter: ((Fish) -> boolean)?): (number, number)
    local total, count = 0, 0
    for _, f in basket do
        if filter == nil or filter(f) then
            total += price_of(f)
            count += 1
        end
    end
    return total, count
end

-- ---------------------------------------------------------------------------
-- Saving: in the story save, otherwise in vise.storage
-- ---------------------------------------------------------------------------

-- The cooler box: where it stands and what is in it (saved with the basket).
type Shown = { e: string, slot: number, lay_at: number?, born: number, dead: boolean, fails: number, hide: boolean }
type CoolerBox = {
    x: number, y: number, z: number, h: number, fish: { Fish },
    box: string?, asked: boolean, wait: number, prompt: any, shown: { Shown }, next_slot: number,
    release: boolean, -- end the catch screen as soon as the box is there
    grounded: number, -- tries left to set the box on the ground
}
local cooler: CoolerBox? = nil
-- set further down: takes the box and its fish out of the world (the data stays)
local cooler_leave_world: () -> () = function() end

local save_gen: number? = nil -- nil = story save storage not available
local save_checked = false

local function encode(): string
    local parts = { "1", tostring(earned) }
    for _, f in basket do
        table.insert(parts, f.key .. ":" .. tostring(f.grams) .. (if f.cooked then ":c" else ""))
    end
    local c = cooler
    if c then
        -- older versions skip these fields
        table.insert(parts, string.format("@%.2f,%.2f,%.2f,%.3f", c.x, c.y, c.z, c.h))
        for _, f in c.fish do
            table.insert(parts, "~" .. f.key .. ":" .. tostring(f.grams))
        end
    end
    return table.concat(parts, ";")
end

local function decode(text: string?)
    cooler_leave_world()
    cooler = nil
    basket = {}
    earned = 0
    if type(text) ~= "string" or text == "" then
        return
    end
    local fields = string.split(text, ";")
    if fields[1] ~= "1" then
        return
    end
    earned = tonumber(fields[2]) or 0
    for i = 3, #fields do
        local cx, cy, cz, ch = string.match(fields[i], "^@([%-%d%.]+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)$")
        if cx then
            cooler = {
                x = tonumber(cx) :: number, y = tonumber(cy) :: number, z = tonumber(cz) :: number,
                h = tonumber(ch) :: number, fish = {}, box = nil, asked = false, wait = 0, prompt = nil,
                shown = {}, next_slot = 0, release = false, grounded = 0,
            }
            continue
        end
        local ckey, cgrams = string.match(fields[i], "^~([%w_]+):(%d+)$")
        if ckey then
            local c = cooler
            if c and by_key[ckey] and #c.fish < COOLER_SIZE then
                table.insert(c.fish, { key = ckey, grams = tonumber(cgrams) :: number })
            end
            continue
        end
        local key, grams, flag = string.match(fields[i], "^([%w_]+):(%d+):?(%a*)$")
        if key and by_key[key] and #basket < BASKET_SIZE then
            table.insert(basket, { key = key, grams = tonumber(grams) :: number, cooked = flag == "c" or nil })
        end
    end
end

local function save()
    local data = encode()
    if save_gen ~= nil then
        local ok, why = vise.gameui.save_set(SAVE_NAME, save_gen, data)
        if not ok then
            log("save data not written: " .. tostring(why))
        end
    else
        vise.storage.set(STORAGE_KEY, data)
    end
end

-- Reads the basket on the first tick and after every save load.
local function sync_save()
    local ok, gen, payload = pcall(vise.gameui.save_get, SAVE_NAME)
    if ok and type(gen) == "number" then
        if gen ~= save_gen then
            save_gen = gen
            if payload ~= nil then
                decode(payload)
            elseif not save_checked then
                -- First start with story save storage: take over the old basket.
                decode(vise.storage.get(STORAGE_KEY))
            else
                decode(nil) -- loaded save without a basket
            end
            save_checked = true
            log(string.format("basket loaded: %d fish%s", #basket,
                if cooler then string.format(", cooler with %d fish", #(cooler :: CoolerBox).fish) else ""))
        end
    elseif not save_checked then
        save_checked = true
        decode(vise.storage.get(STORAGE_KEY))
        log(string.format("basket from vise.storage: %d fish%s", #basket,
            if cooler then string.format(", cooler with %d fish", #(cooler :: CoolerBox).fish) else ""))
    end
end

-- ---------------------------------------------------------------------------
-- Natives
-- ---------------------------------------------------------------------------

local function call(name: string, sig: string, ...: any): (boolean, ...any)
    return pcall(vise.native.call, name, sig, ...)
end

local function is_entity(h: any): boolean
    return type(h) == "string" and #h == 16 and h ~= NO_HANDLE and vise.native.handle_valid(h)
end

local function exists(h: string): boolean
    local ok, yes = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and yes == true
end

local function player(): string?
    local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    return if ok and is_entity(ped) then ped else nil
end

local function coords(h: string): (number?, number, number)
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if not ok or type(x) ~= "number" then
        return nil, 0, 0
    end
    return x, y, z
end

local function model_of(h: string): string?
    local ok, m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    if not ok then
        return nil
    end
    if type(m) == "string" and string.match(m, "^0[xX]%x+$") then
        local hex = string.upper(string.sub(m, 3))
        if #hex < 16 then
            hex = string.rep("0", 16 - #hex) .. hex
        end
        return "0x" .. hex
    elseif type(m) == "number" then
        return string.format("0x%016X", m)
    end
    return nil
end

local function holds_rod(ped: string): boolean
    local ok, w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
    return ok and w == FISHING_ROD
end

-- A fish in the player's hand, else a fish right next to them while they hold the rod.
local function fish_near(ped: string): (string?, Species?)
    for _, native in { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" } do
        local ok, h = call(native, "h->h", ped)
        if ok and is_entity(h) then
            local m = model_of(h)
            if m and by_model[m] then
                return h, by_model[m]
            end
        end
    end
    if not holds_rod(ped) then
        return nil, nil
    end
    local px, py, pz = coords(ped)
    if px == nil then
        return nil, nil
    end
    local out = buffer.create(16)
    local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
        px, py, pz, 2.0, true, true, out, false, false, false, false)
    if ok and found == true then
        local h = buffer.readstring(out, 0, 16)
        if is_entity(h) and h ~= ped then
            local m = model_of(h)
            if m and by_model[m] then
                return h, by_model[m]
            end
        end
    end
    return nil, nil
end

local function delete_entity(h: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h, 16)
    call("ENTITY::DELETE_ENTITY", "buf->", b)
end

local function add_cash(delta: number): number
    local ok, balance = call("VISE::_ADD_CASH", "u32,i64->i64", WALLET, delta)
    return if ok and type(balance) == "number" then balance else -1
end

-- Wallet balance as text (adding 0 only reads it).
local function wallet_text(): string
    local balance = add_cash(0)
    return if balance >= 0 then tr("wallet", balance) else tr("wallet_unknown")
end

-- Short menu row text for a fish (stays the same for the same fish).
local function row_text(f: Fish): string
    if f.cooked then
        return string.format("%s %s", name_of(f), kg(f.grams))
    end
    return string.format("%s %s $%d", name_of(f), kg(f.grams), price_of(f))
end

-- ---------------------------------------------------------------------------
-- Keeping
-- ---------------------------------------------------------------------------

type Catch = { entity: string, species: Species, prompt: any, age: number, gone: number }
local catch: Catch? = nil
local handled: { [string]: number } = {} -- fish already handled -> time
local clock = 0
local scan = 0

local function pad_combo(button: string): boolean
    return vise.input.pad_is_down(PAD_HOLD) and vise.input.pad_just_pressed(button)
end

local function end_catch()
    local c = catch
    if c and c.prompt then
        pcall(c.prompt.remove, c.prompt)
    end
    catch = nil
end

-- ---------------------------------------------------------------------------
-- Real weight from Patasnijak_FishScale.asi (host event "fish_scale:weight")
-- ---------------------------------------------------------------------------

local GRAMS_PER = { lb = 453.59237, kg = 1000, oz = 28.349523125, g = 1 }

type Reading = { grams: number, at: number, used: boolean }
local reading: Reading? = nil
-- The last kept fish whose weight was rolled, in case its reading comes late.
local last_rolled: Fish? = nil
local last_rolled_at = -math.huge
local scale_seen = false
-- After a snapped line no landed fish and no weight reading counts.
local snap_block_until = -math.huge

local function on_scale(payload: any)
    if type(payload) ~= "table" then
        return
    end
    local value = payload.value
    if type(value) ~= "number" or value ~= value or value <= 0 or value > 100000 then
        return
    end
    if clock < snap_block_until then
        log("scale: ignored, the line snapped")
        return
    end
    -- "caught" and "weighed" usually report the same catch; the first one counts.
    local r = reading
    if r ~= nil and clock - r.at < 2 then
        return
    end
    local grams = math.floor(value * (GRAMS_PER[SCALE_UNIT] or GRAMS_PER.lb) + 1e-6) -- like the catch screen: 778.7 g shows as 778 g
    if not scale_seen then
        scale_seen = true
        log("Patasnijak_FishScale.asi is talking to the basket")
    end
    log(string.format("scale: %s %.4f -> %d g", tostring(payload.native), value, grams))
    -- A fish kept moments before its reading arrived gets the real weight now,
    -- unless a new fish is already in hand (then the reading is that one's).
    local late = last_rolled
    if late ~= nil and catch == nil and clock - last_rolled_at < 10 then
        late.grams = math.max(grams, 1)
        last_rolled = nil
        save()
        log("weight corrected: " .. describe(late))
        reading = { grams = grams, at = clock, used = true }
        return
    end
    reading = { grams = grams, at = clock, used = false }
end

vise.events.on("fish_scale:weight", on_scale)

-- ---------------------------------------------------------------------------
-- Line snaps (host events "fish_line:*" from Patasnijak_FishScale.asi 1.2.0+)
-- ---------------------------------------------------------------------------

-- "<lo cell><hi cell>" as 32 hex digits -> 16-byte entity handle
local function handle_from_hex(hex: any): string?
    if type(hex) ~= "string" or #hex ~= 32 then
        return nil
    end
    local b = buffer.create(16)
    for cell = 0, 1 do
        local part = string.sub(hex, cell * 16 + 1, cell * 16 + 16)
        local high = tonumber(string.sub(part, 1, 8), 16)
        local low = tonumber(string.sub(part, 9, 16), 16)
        if high == nil or low == nil then
            return nil
        end
        buffer.writeu32(b, cell * 8, low)
        buffer.writeu32(b, cell * 8 + 4, high)
    end
    local h = buffer.tostring(b)
    return if h ~= NO_HANDLE then h else nil
end

type Line = {
    fish: string?, rod: string?, species: Species?, limit: number?,
    tension: number, top: number, fighting: boolean, warned: boolean, snapped: boolean, at: number,
}
local line: Line? = nil
local line_off_until: number? = nil
local line_off_rod: string? = nil
local line_seen = false

-- Line messages go to the subtitle line: the hint box would block the reel
-- input while it is shown.
local line_sub: number? = nil

local function line_message(text: string, ms: number)
    local ok, h = pcall(vise.subtitle.show, text, ms)
    if ok and type(h) == "number" and h ~= 0 then
        line_sub = h
    else
        log("subtitle not shown: " .. tostring(h))
    end
end

local function clear_line_message()
    if line_sub ~= nil then
        pcall(vise.subtitle.clear, line_sub)
        line_sub = nil
    end
end

local function snap_limit(species: Species?): number?
    local base = SNAP_LIMITS[LINE_SNAP]
    if base == nil then
        return nil
    end
    local factor = if species then SNAP_RARITY[species.rarity] or 1 else 1
    return base * factor
end

local function snap_line(l: Line)
    l.snapped = true
    snap_block_until = clock + 120
    log(string.format("line snapped: tension %.3f, limit %.3f, %s, method %s", l.tension, l.limit or 0,
        if l.species then l.species.en else "unknown fish", SNAP_METHOD))
    clear_line_message()
    line_message(tr("line_snapped"), 5000)
    if SNAP_METHOD == "delete_fish" or SNAP_METHOD == "delete_and_line_off" then
        if l.fish and exists(l.fish) then
            delete_entity(l.fish)
        end
    end
    if SNAP_METHOD == "line_off" or SNAP_METHOD == "delete_and_line_off" then
        if l.rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", l.rod, true)
            line_off_rod, line_off_until = l.rod, clock + 2
        end
    elseif SNAP_METHOD == "stop_fishing" then
        local ped = player()
        if ped then
            call("TASK::CLEAR_PED_TASKS", "h->", ped)
        end
    end
end

vise.events.on("fish_line:hooked", function(p: any)
    if type(p) ~= "table" then
        return
    end
    if not line_seen then
        line_seen = true
        log("Patasnijak_FishScale.asi reports the line (snapping: " .. LINE_SNAP .. ")")
    end
    local fish = handle_from_hex(p.fish)
    local species: Species? = nil
    if fish then
        local m = model_of(fish)
        species = if m then by_model[m] else nil
    end
    snap_block_until = -math.huge
    line = {
        fish = fish, rod = nil, species = species, limit = snap_limit(species),
        tension = 0, top = 0, fighting = true, warned = false, snapped = false, at = clock,
    }
end)

vise.events.on("fish_line:fight", function(p: any)
    local l = line
    if l == nil or type(p) ~= "table" then
        return
    end
    l.fighting = p.on == true
    l.rod = handle_from_hex(p.rod) or l.rod
    l.at = clock
end)

vise.events.on("fish_line:tension", function(p: any)
    local l = line
    if l == nil or l.snapped or type(p) ~= "table" or type(p.value) ~= "number" then
        return
    end
    local v = p.value
    l.tension = v
    l.top = math.max(l.top, v)
    l.rod = handle_from_hex(p.rod) or l.rod
    l.at = clock
    local limit = l.limit
    if limit == nil then
        return
    end
    if v >= limit then
        snap_line(l)
    elseif v >= limit * SNAP_WARN and not l.warned then
        l.warned = true
        line_message(tr("line_tight"), 3000)
    elseif v < limit * 0.4 and l.warned then
        l.warned = false
        clear_line_message()
    end
end)

-- ---------------------------------------------------------------------------
-- Glowing lure (host event "fish_line:tackle" from Patasnijak_FishScale.asi 1.3.0+)
-- ---------------------------------------------------------------------------

local lure: string? = nil
local lure_seen = false
local glow_t = 0.0
-- what the HUD draws this frame: 0..1 screen position, pixel size, alpha
local glow_x: number? = nil
local glow_y = 0.0
local glow_px = 0.0
local glow_a = 0.0
local glow_bx, glow_by = buffer.create(4), buffer.create(4)
local glow_hidden = false
local glow_check_at = 0.0
local los_hit, los_pos, los_normal, los_entity = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)

vise.events.on("fish_line:tackle", function(p: any)
    if type(p) ~= "table" then
        return
    end
    lure = handle_from_hex(p.tackle)
    if lure and not lure_seen then
        lure_seen = true
        log("Patasnijak_FishScale.asi reports the lure (glow: " .. tostring(LURE_GLOW) .. ")")
    end
end)

local function lure_in_water(h: string): boolean
    local ok, yes = call("ENTITY::IS_ENTITY_IN_WATER", "h->b", h)
    return ok and yes == true
end

local function to_screen(x: number, y: number, z: number): (number?, number?)
    local ok, on = call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, glow_bx, glow_by)
    if not ok or on ~= true then
        return nil, nil
    end
    local sx, sy = buffer.readf32(glow_bx, 0), buffer.readf32(glow_by, 0)
    if sx ~= sx or sy ~= sy then
        return nil, nil
    end
    return sx, sy
end

-- Is something solid (a person, a car, a building) between the camera and the lure?
-- The dot is drawn on top of the picture, so without this it shows through Jason.
local function lure_hidden(h: string, x: number, y: number, z: number): boolean
    local ok, cx, cy, cz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if not ok or type(cx) ~= "number" then
        return false
    end
    local dx, dy, dz = x - cx, y - cy, z - cz
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 1 then
        return false
    end
    -- stop just before the lure, so the water and the lure itself don't count
    local k = (len - 0.4) / len
    local ok2, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        cx, cy, cz, cx + dx * k, cy + dy * k, cz + dz * k, GLOW_HIDE_FLAGS, h, 7)
    if not ok2 or type(probe) ~= "number" or probe == 0 then
        return false
    end
    buffer.writei32(los_hit, 0, 0)
    local ok3, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
        probe, los_hit, los_pos, los_normal, los_entity, false)
    return ok3 and state == 2 and buffer.readi32(los_hit, 0) ~= 0
end

local function update_glow(ped: string, dt: number)
    glow_x = nil
    local h = lure
    if not LURE_GLOW or h == nil then
        return
    end
    if not exists(h) then
        lure = nil
        return
    end
    local px, py = coords(ped)
    local lx, ly, lz = coords(h)
    if px == nil or lx == nil then
        return
    end
    local dist = math.sqrt((lx - px) ^ 2 + (ly - py) ^ 2)
    if dist < GLOW_MIN_DISTANCE or not lure_in_water(h) then
        glow_t = 0
        return
    end
    -- fade in and out, then fully dark for a moment
    glow_t = (glow_t + dt) % GLOW_PULSE
    local phase = glow_t / GLOW_PULSE
    local lit = 1 - GLOW_DARK
    local glow = if phase < lit then math.sin(phase / lit * math.pi) else 0
    if glow <= 0.02 then
        return
    end
    if GLOW_LIGHT > 0 then
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->",
            lx, ly, lz + 0.25, 255, 30, 20, GLOW_LIGHT_RANGE, GLOW_LIGHT * glow)
    end
    local sx, sy = to_screen(lx, ly, lz + 0.05)
    if GLOW_HIDE_BEHIND and sx ~= nil and clock >= glow_check_at then
        glow_check_at = clock + 0.1
        glow_hidden = lure_hidden(h, lx, ly, lz + 0.05)
    end
    if sx ~= nil and sy ~= nil and not (GLOW_HIDE_BEHIND and glow_hidden) then
        glow_x, glow_y = sx, sy
        glow_px = math.clamp(GLOW_SIZE * 20 / math.max(dist, 1), GLOW_MIN, GLOW_MAX)
        glow_a = glow
    end
end

pcall(vise.ui.on_hud, function()
    local x = glow_x
    if x == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then
        return
    end
    local size = glow_px * 2 -- core plus halo
    vise.ui.draw_image(GLOW_IMAGE, x * w - size / 2, glow_y * h - size / 2, size, size, 1, 1, 1, glow_a)
end)

local function update_line()
    if line_off_until ~= nil and clock >= line_off_until then
        if line_off_rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", line_off_rod, false)
        end
        line_off_until, line_off_rod = nil, nil
    end
    local l = line
    if l ~= nil and clock - l.at > 30 then
        if not l.snapped and l.top > 0 then
            log(string.format("line: highest tension %.3f (limit %.3f)", l.top, l.limit or 0))
        end
        line = nil
    end
end

-- A kept fish: the real weight from Patasnijak_FishScale.asi when there is a fresh
-- reading, else a rolled one.
local function make_fish(s: Species): (Fish, boolean)
    local grams: number
    local r = reading
    local weighed = r ~= nil and not r.used and clock - r.at <= SCALE_MAX_AGE
    if weighed and r then
        r.used = true
        grams = r.grams
        if grams < s.min * 1000 / 5 or grams > s.max * 1000 * 5 then
            log(string.format("weight %d g looks odd for %s; is SCALE_UNIT right?", grams, s.en))
        end
    else
        local roll = math.random() ^ SIZE_SKEW
        grams = math.floor((s.min + roll * (s.max - s.min)) * 1000 + 0.5)
    end
    local fish: Fish = { key = s.key, grams = math.max(grams, 1) }
    if weighed then
        last_rolled = nil
    else
        last_rolled, last_rolled_at = fish, clock
    end
    return fish, weighed
end

local function keep_fish()
    local c = catch
    if c == nil then
        return
    end
    handled[c.entity] = clock
    if #basket >= BASKET_SIZE then
        notify(tr("full_title"), tr("full_body", BASKET_SIZE))
        end_catch()
        return
    end
    local fish, weighed = make_fish(c.species)
    table.insert(basket, fish)
    save()
    end_catch()
    if DELETE_KEPT_FISH then
        delete_entity(c.entity)
    end
    notify(tr("kept_title"), describe(fish) .. tr("in_basket", #basket, BASKET_SIZE))
    log("kept: " .. describe(fish) .. (if weighed then " (weighed)" else " (estimated)"))
end

-- ---------------------------------------------------------------------------
-- Cooler box
-- ---------------------------------------------------------------------------

local COOLER_HASH = "0x1298A64D57D6D425" -- prop_am_coolbox_04c (open, with ice) -- vise-validate: model-hash
local ATTACH_SIG = "h,h,i32,v3,v3,b,b,b,b,i32->"
local in_cooler: { [string]: boolean } = {} -- fish entities lying in the box (no catches)

local function dist2(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return dx * dx + dy * dy + dz * dz
end

local function delete_object(h: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
end

-- Lays a fish on the ice at its slot (3 per row, two rows).
local function lay_fish(c: CoolerBox, sh: Shown)
    local box = c.box
    if box == nil or not exists(sh.e) then
        return
    end
    local col, row = sh.slot % 3, math.floor(sh.slot / 3) % 2
    call("ENTITY::DETACH_ENTITY", "h,b,b->", sh.e, false, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", sh.e, false, false)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", sh.e, not sh.hide)
    local t = FISH_TURN
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, sh.e, box, -1,
        (col - 1) * 0.12, (row - 0.5) * 0.10, FISH_HEIGHT, t[1], t[2], t[3], false, false, false, false, 2)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", sh.e, true)
end

-- Takes the box and the fish lying in it out of the world. The data stays.
cooler_leave_world = function()
    local c = cooler
    if c == nil then
        return
    end
    if c.prompt then
        pcall(c.prompt.remove, c.prompt)
        c.prompt = nil
    end
    for _, sh in c.shown do
        in_cooler[sh.e] = nil
        if exists(sh.e) then
            delete_entity(sh.e)
        end
    end
    c.shown = {}
    if c.box and exists(c.box) then
        delete_object(c.box)
    end
    c.box, c.asked, c.wait = nil, false, 0
end

local cut_throw_at: number? = nil

-- Ends the catch screen the way "throw back" does: rod flag 32. The game then
-- lets go of the fish, and update_cooler lays it into the box.
local function release_catch(ped: string)
    local ok, rod = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
    if ok and is_entity(rod) then
        call("OBJECT::_SET_FISHING_ROD_STATE_FLAGS", "h,i32,b->", rod, 32, true)
        if THROW_ANIM == "cut" then
            cut_throw_at = clock + 0.15
        end
    else
        log("cooler: no rod found to end the catch screen")
    end
end

local function ask_for_box(c: CoolerBox)
    if c.asked then
        return
    end
    -- a box still standing there (the script was reloaded) is taken over
    for _, mission in { true, false } do
        local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            c.x, c.y, c.z, 0.8, COOLER_HASH, 0, mission)
        if ok and is_entity(h) and exists(h) then
            c.asked, c.wait = true, 0
            return
        end
    end
    local ok, queued = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", COOLER_HASH, c.x, c.y, c.z, false)
    c.asked, c.wait = true, 0
    if not ok or queued == 0 then
        log("cooler: the box could not be placed (" .. tostring(queued) .. ")")
    end
end

local function find_box(c: CoolerBox, dt: number)
    if c.box ~= nil or not c.asked then
        return
    end
    c.wait += dt
    for _, mission in { true, false } do
        local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            c.x, c.y, c.z, 0.8, COOLER_HASH, 0, mission)
        if ok and is_entity(h) and model_of(h) == "0x" .. string.upper(string.sub(COOLER_HASH, 3)) then
            c.box = h
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, c.h)
            c.grounded = 20 -- the ground may not be loaded yet: try for a few seconds
            for _, sh in c.shown do
                lay_fish(c, sh)
            end
            if c.release then
                c.release = false
                local ped = player()
                if ped then
                    release_catch(ped)
                end
            end
            return
        end
    end
    if c.wait > 8 then
        log("cooler: the box did not appear; trying again")
        c.asked = false
    end
end

local function new_cooler(ped: string): CoolerBox?
    local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0.3, -COOLER_BEHIND, -0.9)
    if not ok or type(x) ~= "number" then
        return nil
    end
    local okh, heading = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    local h = if okh and type(heading) == "number" then heading else 0
    -- sideways to you (the heading may come in degrees or radians)
    h = if math.abs(h) > 6.3 then h + 90 else h + math.pi / 2
    local c: CoolerBox = { x = x, y = y, z = z, h = h, fish = {}, box = nil, asked = false, wait = 0, prompt = nil, shown = {}, next_slot = 0, release = false, grounded = 0 }
    return c
end

-- Moves the cooler's fish into the basket, as many as fit. Returns how many.
local function empty_cooler(c: CoolerBox): number
    local moved = 0
    while #c.fish > 0 and #basket < BASKET_SIZE do
        table.insert(basket, table.remove(c.fish, 1) :: Fish)
        moved += 1
    end
    return moved
end

local function take_cooler()
    local c = cooler
    if c == nil then
        return
    end
    local moved = empty_cooler(c)
    if #c.fish == 0 then
        cooler_leave_world()
        cooler = nil
        notify(tr("cooler_title"), tr("cooler_taken", moved, #basket, BASKET_SIZE))
    else
        notify(tr("cooler_title"), tr("cooler_left", moved, #c.fish))
    end
    log(string.format("cooler taken: %d fish into the basket, %d left in the box", moved, if cooler then #c.fish else 0))
    save()
end

local function into_cooler(ped: string)
    local c = catch
    if c == nil then
        return
    end
    local px, py, pz = coords(ped)
    local box = cooler
    if box and px and dist2(box.x, box.y, box.z, px, py, pz) > COOLER_NEW_RANGE * COOLER_NEW_RANGE then
        -- caught somewhere else: the old box goes into the basket
        local moved = empty_cooler(box)
        log(string.format("cooler from before: %d fish into the basket, %d dropped", moved, #box.fish))
        cooler_leave_world()
        cooler = nil
        box = nil
        if moved > 0 then
            notify(tr("cooler_title"), tr("cooler_moved", moved))
        end
    end
    if box == nil then
        box = new_cooler(ped)
        if box == nil then
            log("cooler: no place for the box; keeping the fish in the basket")
            keep_fish()
            return
        end
        cooler = box
    end
    local cb = box :: CoolerBox
    handled[c.entity] = clock
    if #cb.fish >= COOLER_SIZE then
        notify(tr("cooler_title"), tr("cooler_full", COOLER_SIZE))
        end_catch()
        return
    end
    local fish, weighed = make_fish(c.species)
    table.insert(cb.fish, fish)
    save()
    end_catch()
    -- the fish itself goes onto the ice; the oldest one leaves when too many lie there
    in_cooler[c.entity] = true
    local hide = not COOLER_LIES_WELL[c.species.key]
    local sh: Shown = { e = c.entity, slot = if hide then 1 else cb.next_slot % COOLER_SHOW, lay_at = nil,
        born = clock, dead = false, fails = 0, hide = hide }
    if not hide then
        cb.next_slot += 1
    end
    for i = #cb.shown, 1, -1 do
        if not hide and cb.shown[i].slot == sh.slot then
            local old = table.remove(cb.shown, i) :: Shown
            in_cooler[old.e] = nil
            if exists(old.e) then
                delete_entity(old.e)
            end
        end
    end
    table.insert(cb.shown, sh)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", sh.e, true, true)
    ask_for_box(cb)
    lay_fish(cb, sh)
    if cb.box then
        release_catch(ped)
    else
        cb.release = true
    end
    log("into the cooler: " .. describe(fish) .. (if weighed then " (weighed)" else " (estimated)"))
end

local cooler_check = 0.0
local function update_cooler(ped: string, dt: number)
    if cut_throw_at ~= nil and clock >= cut_throw_at then
        cut_throw_at = nil
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
        log("cooler: throw-back animation cut")
    end
    local c = cooler
    if c == nil then
        return
    end
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    local d2 = dist2(c.x, c.y, c.z, px, py, pz)
    -- in the world only while you are around
    if d2 > COOLER_KEEP_RANGE * COOLER_KEEP_RANGE then
        if c.box or c.asked then
            cooler_leave_world()
        end
        return
    end
    if c.box == nil and not c.asked and d2 < (COOLER_KEEP_RANGE * 0.8) ^ 2 then
        ask_for_box(c)
    end
    find_box(c, dt)
    local box = c.box
    if box == nil then
        return
    end
    -- "take the cooler" next to the box
    local near = d2 < 2.5 * 2.5
    local live = c.prompt ~= nil and c.prompt:exists()
    if near and not live then
        c.prompt = GameUI.prompt_at(c.x, c.y, c.z + 0.6, tr("cooler_prompt"), take_cooler)
    elseif not near and c.prompt ~= nil then
        pcall(c.prompt.remove, c.prompt)
        c.prompt = nil
    end
    -- the game takes a released fish out of the box: it comes back, dead and still
    cooler_check -= dt
    if cooler_check > 0 then
        return
    end
    cooler_check = 0.25
    if not exists(box) then
        log("cooler: the box was gone; placing it again")
        c.box, c.asked, c.wait = nil, false, 0
        return
    end
    if c.grounded > 0 then
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, false)
        local okg, on_ground = call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", box, false, false)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, true)
        c.grounded = if okg and on_ground == true then 0 else c.grounded - 1
        if c.grounded == 0 then
            local okc, bx, by, bz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", box, true)
            if okc and type(bx) == "number" then
                c.x, c.y, c.z = bx, by, bz
            end
            for _, sh in c.shown do
                lay_fish(c, sh)
            end
        end
    end
    for _, sh in c.shown do
        if sh.lay_at ~= nil then
            if clock >= sh.lay_at and sh.hide and sh.dead then
                -- this kind goes under the ice: the fish is kept as data only
                sh.lay_at = nil
                in_cooler[sh.e] = nil
                handled[sh.e] = clock
                if exists(sh.e) then
                    delete_entity(sh.e)
                end
                sh.e = NO_HANDLE
                log("cooler: fish put under the ice")
            elseif clock >= sh.lay_at then
                sh.lay_at = nil
                lay_fish(c, sh)
                if sh.fails == 0 then
                    log("cooler: fish laid on the ice")
                end
            end
        elseif exists(sh.e) then
            local ok, held = call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", sh.e, box)
            local loose = ok and held ~= true
            if not sh.dead and (loose or clock - sh.born > 2.5) then
                -- a dead fish lies still; it is laid in again once it stops moving
                call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", sh.e, 0,
                    "0x0000000000000000", "0x0000000000000000", false, false)
                sh.dead = true
                sh.lay_at = clock + 1.2
                log("cooler: fish laid to rest" .. (if loose then " (the game took it out)" else ""))
            elseif loose then
                sh.fails += 1
                if sh.fails == 3 then
                    log("cooler: the fish does not stay in the box; it is only kept as data")
                end
                if sh.fails <= 12 then
                    sh.lay_at = clock + 0.3
                end
            else
                sh.fails = 0
            end
        end
    end
end

local function start_catch(entity: string, species: Species)
    local prompt, err = GameUI.prompt_on(entity, if COOLER then tr("cooler_put_prompt") else tr("prompt_keep"), { x = 0, y = 0, z = 0.4 }, function()
        if COOLER then
            local ped = player()
            if ped then
                into_cooler(ped)
            end
        else
            keep_fish()
        end
    end)
    if prompt == nil then
        log("no prompt: " .. tostring(err) .. " (key " .. KEY_KEEP .. " still works)")
    end
    catch = { entity = entity, species = species, prompt = prompt, age = 0, gone = 0 }
    local how = if vise.input.pad_connected()
        then tr("how_keep_pad")
        else tr("how_keep_key", KEY_KEEP)
    if COOLER then
        notify(species_name(species), tr("cooler_catch", rarity_name(species.rarity)), RELEASE_SECONDS + 1)
    else
        notify(species_name(species), tr("catch_body", rarity_name(species.rarity), how), 4)
    end
end

local function update_catch(ped: string, dt: number)
    local c = catch
    if c == nil then
        return
    end
    c.age += dt
    if vise.input.just_pressed(KEY_KEEP) or pad_combo(PAD_BASKET) then
        if COOLER then
            into_cooler(ped)
        else
            keep_fish()
        end
        return
    end
    -- Gone (released, thrown back) or too far from the player?
    local still_here = exists(c.entity)
    if still_here then
        local px, py, pz = coords(ped)
        local fx, fy, fz = coords(c.entity)
        if px == nil or fx == nil then
            still_here = false
        else
            local dx, dy, dz = fx - px, fy - py, fz - pz
            still_here = dx * dx + dy * dy + dz * dz < 4.0 * 4.0
        end
    end
    c.gone = if still_here then 0 else c.gone + dt
    -- not thrown back in time: into the cooler
    if COOLER and still_here and c.age >= RELEASE_SECONDS then
        into_cooler(ped)
        return
    end
    -- Wait as long as the fish is in hand; stop only once it is really gone.
    if c.gone > 1.0 then
        handled[c.entity] = clock
        end_catch()
    end
end

-- ---------------------------------------------------------------------------
-- Selling
-- ---------------------------------------------------------------------------

-- Spots: "sell" = fish buyer, "cook" = grill spot
type Shop = {
    name: string, kind: string, x: number, y: number, z: number,
    prompt: any, blip: number?, blip_failed: boolean?, own: boolean?,
}
local shops: { Shop } = {}

local function own_name(kind: string): string
    return if kind == "cook" then tr("own_cook") else tr("own_sell")
end

local function load_own_spots()
    local text = vise.storage.get(STORAGE_SHOPS)
    if type(text) ~= "string" then
        return
    end
    for _, entry in string.split(text, ";") do
        -- "c,x,y,z" = grill spot; "s,x,y,z" or "x,y,z" (older version) = fish buyer
        local k, x, y, z = string.match(entry, "^(%a?),?(%-?[%d.]+),(%-?[%d.]+),(%-?[%d.]+)$")
        if x then
            local kind = if k == "c" then "cook" else "sell"
            table.insert(shops, { name = own_name(kind), kind = kind, x = tonumber(x) :: number,
                y = tonumber(y) :: number, z = tonumber(z) :: number, prompt = nil, own = true })
        end
    end
end

local function save_own_spots()
    local parts = {}
    for _, s in shops do
        if s.own then
            table.insert(parts, string.format("%s,%.2f,%.2f,%.2f", if s.kind == "cook" then "c" else "s", s.x, s.y, s.z))
        end
    end
    vise.storage.set(STORAGE_SHOPS, table.concat(parts, ";"))
end

for _, s in SHOPS do
    table.insert(shops, { name = s.name, kind = "sell", x = s.x, y = s.y, z = s.z, prompt = nil })
end
for _, s in COOK_SPOTS do
    table.insert(shops, { name = s.name, kind = "cook", x = s.x, y = s.y, z = s.z, prompt = nil })
end
load_own_spots()

-- Sells exactly these fish; returns true when paid.
local function sell_fish(list: { Fish }, what: string, quiet: boolean?): boolean
    local total = 0
    for _, f in list do
        total += price_of(f)
    end
    if #list == 0 then
        notify(tr("shop_title"), tr("nothing_to_sell"))
        return false
    end
    local balance = add_cash(total)
    if balance < 0 then
        notify(tr("shop_title"), tr("pay_failed"))
        log("_ADD_CASH failed")
        return false
    end
    local sold: { [Fish]: boolean } = {}
    for _, f in list do
        sold[f] = true
    end
    local keep: { Fish } = {}
    for _, f in basket do
        if not sold[f] then
            table.insert(keep, f)
        end
    end
    basket = keep
    earned += total
    save()
    if not quiet then
        notify(tr("shop_title"), tr("sold_body", what, #list, total, balance, #basket))
    end
    log(string.format("sold: %d fish, $%d (wallet: $%d)", #list, total, balance))
    return true
end

local function fish_where(filter: (Fish) -> boolean): { Fish }
    local list = {}
    for _, f in basket do
        if filter(f) then
            table.insert(list, f)
        end
    end
    return list
end

local function sell(filter: (Fish) -> boolean, what: string)
    sell_fish(fish_where(filter), what)
end

-- A menu of single fish (at most 11, most valuable first) and a last row to
-- leave. on_pick gets the chosen fish.
local MAX_FISH_ROWS = 11

local function pick_fish(title: string, body: string, list: { Fish }, last_row: string, on_pick: (Fish) -> (), on_leave: (() -> ())?)
    table.sort(list, function(a, b)
        local pa, pb = price_of(a), price_of(b)
        if pa ~= pb then
            return pa > pb
        end
        return a.grams > b.grams
    end)
    local rows: { string } = {}
    local shown: { Fish } = {}
    for i = 1, math.min(#list, MAX_FISH_ROWS) do
        table.insert(rows, row_text(list[i]))
        table.insert(shown, list[i])
    end
    if #list > MAX_FISH_ROWS then
        body ..= tr("more_after", #list - MAX_FISH_ROWS)
    end
    table.insert(rows, last_row)
    local ok, err = ask({
        title = title,
        body = fit(body),
        options = rows,
        on_cancel = on_leave,
        on_select = function(index)
            local f = shown[index]
            if f ~= nil then
                on_pick(f)
            elseif on_leave then
                on_leave()
            end
        end,
    })
    if not ok then
        log("pick menu did not open: " .. tostring(err))
    end
end

local function is_common(f: Fish): boolean
    local s = by_key[f.key]
    return s ~= nil and s.rarity == 1 and is_raw(f)
end

-- Sell single fish: the list opens again after each sale until you pick
-- "Done" or no raw fish are left.
-- Sales in the current single-sell round, summed up in one hint at the end
-- (a hint between two lists would hold back the next list's input).
local single_count, single_total = 0, 0

local function finish_sell_single()
    if single_count > 0 then
        notify(tr("shop_title"), tr("sold_body", tr("what_single"), single_count, single_total,
            add_cash(0), #basket))
    end
    single_count, single_total = 0, 0
end

local function open_sell_single(shop: Shop, last: string?)
    local raw = fish_where(is_raw)
    if #raw == 0 then
        finish_sell_single()
        return
    end
    local body = (if last then last .. " · " else "") .. tr("which_sell") .. " " .. wallet_text()
    pick_fish(shop.name, body, raw, tr("done"), function(f)
        local price = price_of(f)
        if sell_fish({ f }, tr("what_single"), true) then
            single_count += 1
            single_total += price
            open_sell_single(shop, tr("sold_one", name_of(f), price))
        else
            finish_sell_single()
        end
    end, finish_sell_single)
end

local function open_shop(shop: Shop)
    if GameUI.is_menu_open() then
        return
    end
    local all_total, raw_count = basket_value(is_raw)
    if raw_count == 0 then
        notify(shop.name, if #basket == 0
            then tr("shop_empty")
            else tr("shop_only_grilled"))
        return
    end
    local common_total, common_count = basket_value(is_common)
    -- Menu rows stay fixed (VISE keeps every row text); prices go in the hint.
    local ok, err = ask({
        title = shop.name,
        body = fit(tr("shop_body", raw_count, all_total, common_count, common_total, wallet_text())),
        options = {
            tr("row_pick"),
            tr("row_sell_all"),
            { text = tr("row_sell_common"), enabled = common_count > 0 },
            tr("row_cancel"),
        },
        on_select = function(index)
            if index == 1 then
                open_sell_single(shop)
            elseif index == 2 then
                sell(is_raw, tr("what_all"))
            elseif index == 3 then
                sell(is_common, tr("what_common"))
            end
        end,
    })
    if not ok then
        log("sell menu did not open: " .. tostring(err))
    end
end

-- ---------------------------------------------------------------------------
-- Grilling, eating, nausea
-- ---------------------------------------------------------------------------

-- What the character is doing: grilling, eating or vomiting (a game scenario).
type Action = { kind: string, ends: number, x: number, y: number, z: number, fish: { Fish } }
local action: Action? = nil
local sick_at: number? = nil     -- when the nausea starts
local sick_until: number? = nil  -- when it ends
local vomited = false
local raw_confirm_until = 0

local function in_vehicle(ped: string): boolean
    local ok, yes = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    return ok and yes == true
end

local function swimming(ped: string): boolean
    local ok, yes = call("PED::IS_PED_SWIMMING", "h->b", ped)
    return ok and yes == true
end

local function on_foot(ped: string): boolean
    return not in_vehicle(ped) and not swimming(ped)
end

local function play_scenario(ped: string, scenario: number)
    local ok, heading = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->",
        ped, scenario, -1, true, 0, if ok and type(heading) == "number" then heading else 0.0, false)
end

local function stop_scenario(ped: string)
    call("TASK::CLEAR_PED_TASKS", "h,b->", ped, true)
end

local function health(ped: string): (number?, number)
    local ok1, hp = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
    local ok2, max = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
    if not ok1 or not ok2 or type(hp) ~= "number" or type(max) ~= "number" or max <= 0 then
        return nil, 0
    end
    return hp, max
end

local function set_health(ped: string, hp: number)
    call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, math.floor(hp),
        "0x0000000000000000", "0x0000000000000000", false, false)
end

-- Health in % of max that this fish restores.
local function heal_percent(f: Fish): number
    local pct = math.clamp(HEAL_BASE + HEAL_PER_SQRT_KG * math.sqrt(f.grams / 1000), HEAL_BASE, HEAL_MAX)
    return if f.cooked then pct else pct * RAW_HEAL_FACTOR
end

local function remove_fish(f: Fish)
    for i, other in basket do
        if other == f then
            table.remove(basket, i)
            return
        end
    end
end

local function busy(): boolean
    return action ~= nil
end

local function start_action(ped: string, kind: string, seconds: number, fish: { Fish }, scenario: number)
    local x, y, z = coords(ped)
    if x == nil then
        return
    end
    action = { kind = kind, ends = clock + seconds, x = x, y = y, z = z, fish = fish }
    play_scenario(ped, scenario)
end

local function raw_fish_sorted(): { Fish }
    local list = {}
    for _, f in basket do
        if is_raw(f) then
            table.insert(list, f)
        end
    end
    table.sort(list, function(a, b)
        return a.grams < b.grams
    end)
    return list
end

local function open_grill(spot: Shop)
    if GameUI.is_menu_open() or busy() then
        return
    end
    local raw = raw_fish_sorted()
    if #raw == 0 then
        notify(spot.name, if #basket == 0
            then tr("no_fish")
            else tr("all_grilled"))
        return
    end
    local ped = player()
    if ped == nil or not on_foot(ped) then
        return
    end
    local ok, err = ask({
        title = spot.name,
        body = fit(tr("grill_body",
            #raw, describe(raw[1]), describe(raw[#raw]))),
        options = { tr("row_pick"), tr("row_grill_small"), tr("row_grill_big"), tr("row_grill_all"), tr("row_cancel") },
        on_select = function(index)
            local function grill(fish: { Fish })
                local p = player()
                if p == nil then
                    return
                end
                local seconds = COOK_SECONDS + COOK_SECONDS_EXTRA * (#fish - 1)
                start_action(p, "cook", seconds, fish, SCENARIO_COOK)
                notify(tr("grill_title"), tr("grill_started", #fish, seconds))
            end
            if index == 1 then
                pick_fish(spot.name, tr("which_grill"), table.clone(raw), tr("row_cancel"), function(f)
                    grill({ f })
                end)
            elseif index == 2 then
                grill({ raw[1] })
            elseif index == 3 then
                grill({ raw[#raw] })
            elseif index == 4 then
                grill(raw)
            end
        end,
    })
    if not ok then
        log("grill menu did not open: " .. tostring(err))
    end
end

-- Which fish gets eaten: grilled first, namely the smallest one that fills
-- the missing health (else the biggest). Raw: the smallest.
local function pick_food(missing_pct: number): (Fish?, boolean)
    local cooked = {}
    for _, f in basket do
        if f.cooked then
            table.insert(cooked, f)
        end
    end
    if #cooked > 0 then
        table.sort(cooked, function(a, b)
            return a.grams < b.grams
        end)
        for _, f in cooked do
            if heal_percent(f) >= missing_pct then
                return f, true
            end
        end
        return cooked[#cooked], true
    end
    local raw = raw_fish_sorted()
    return raw[1], false
end

local function try_eat(ped: string)
    if busy() or GameUI.is_menu_open() then
        return
    end
    if not on_foot(ped) then
        notify(tr("eat_title"), tr("on_foot_only"))
        return
    end
    local hp, max = health(ped)
    if hp == nil then
        log("health not readable")
        return
    end
    if hp >= max then
        notify(tr("eat_title"), tr("full_health"))
        return
    end
    local missing_pct = (max - hp) / max * 100
    local fish, cooked = pick_food(missing_pct)
    if fish == nil then
        notify(tr("eat_title"), tr("no_fish"))
        return
    end
    if not cooked and clock > raw_confirm_until then
        raw_confirm_until = clock + RAW_CONFIRM_SECONDS
        notify(tr("raw_title"), tr("raw_confirm", name_of(fish)), RAW_CONFIRM_SECONDS)
        return
    end
    raw_confirm_until = 0
    start_action(ped, "eat", EAT_SECONDS, { fish }, SCENARIO_EAT)
end

local function finish_action(ped: string)
    local a = action
    if a == nil then
        return
    end
    action = nil
    stop_scenario(ped)
    if a.kind == "vomit" then
        return
    end
    if a.kind == "cook" then
        for _, f in a.fish do
            f.cooked = true
        end
        save()
        notify(tr("grill_title"), tr("grill_done", #a.fish, KEY_EAT))
        log(string.format("grilled: %d fish", #a.fish))
        return
    end
    -- Eating
    local f = a.fish[1]
    remove_fish(f)
    save()
    local hp, max = health(ped)
    local gained = 0
    if hp ~= nil then
        local new = math.min(max, hp + max * heal_percent(f) / 100)
        gained = math.floor((new - hp) / max * 100 + 0.5)
        set_health(ped, new)
    end
    if f.cooked then
        notify(tr("yum_title"), tr("ate_grilled", name_of(f), gained))
    else
        notify(tr("ate_raw_title"), tr("ate_raw", name_of(f), gained))
        if sick_until ~= nil or sick_at ~= nil then
            log("raw fish: already feeling sick")
        elseif math.random() < RAW_SICK_CHANCE then
            sick_at = clock + 4 + math.random() * 4
            log(string.format("raw fish: nausea in %.0f s", sick_at - clock))
        else
            log("raw fish: lucky, no nausea this time")
        end
    end
    log(string.format("eaten: %s, +%d %%", name_of(f), gained))
end

local function cancel_action(ped: string, why: string)
    local a = action
    if a == nil then
        return
    end
    action = nil
    stop_scenario(ped)
    if a.kind ~= "vomit" then
        notify(if a.kind == "cook" then tr("grill_cancelled") else tr("eat_cancelled"), why)
    end
end

local function update_action(ped: string)
    local a = action
    if a == nil then
        return
    end
    local x, y, z = coords(ped)
    if x == nil or not on_foot(ped) then
        cancel_action(ped, tr("not_on_foot"))
        return
    end
    local dx, dy, dz = x - a.x, y - a.y, z - a.z
    if dx * dx + dy * dy + dz * dz > 3.0 * 3.0 then
        cancel_action(ped, if a.kind == "cook" then tr("walked_from_grill") else tr("walked_away"))
        return
    end
    if clock >= a.ends then
        finish_action(ped)
    end
end

local function stop_sickness()
    if sick_until ~= nil then
        call("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", true)
    end
    sick_at, sick_until, vomited = nil, nil, false
end

local function update_sickness(ped: string)
    if sick_at ~= nil and clock >= sick_at then
        sick_at = nil
        sick_until = clock + SICK_SECONDS
        vomited = false
        call("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", SHAKE_DRUNK, 1.0)
        notify(tr("sick_title"), tr("sick_body"))
        log("nausea starts")
        return
    end
    local until_time = sick_until
    if until_time == nil then
        return
    end
    -- Vomit as soon as the character is on foot and not busy.
    if not vomited and not busy() and on_foot(ped) and clock >= until_time - SICK_SECONDS + 2 then
        vomited = true
        start_action(ped, "vomit", 7, {}, SCENARIO_VOMIT)
        local hp, max = health(ped)
        if hp ~= nil then
            local floor_hp = math.floor(max * 0.15)
            if hp > floor_hp then
                set_health(ped, math.max(floor_hp, hp - max * SICK_HEALTH_LOSS / 100))
            end
        end
    end
    if clock >= until_time then
        stop_sickness()
        notify(tr("better_title"), tr("better_body"))
        log("nausea over")
    end
end

local function update_shops(ped: string)
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    local has_raw = false
    for _, f in basket do
        if is_raw(f) then
            has_raw = true
            break
        end
    end
    for _, shop in shops do
        local dx, dy, dz = shop.x - px, shop.y - py, shop.z - pz
        local near = dx * dx + dy * dy + dz * dz < SHOP_PROMPT_RANGE * SHOP_PROMPT_RANGE
        local live = shop.prompt ~= nil and shop.prompt:exists()
        if near and not live then
            local text = if shop.kind == "cook" then tr("prompt_grill") else tr("prompt_sell")
            shop.prompt = GameUI.prompt_at(shop.x, shop.y, shop.z, text, function()
                if shop.kind == "cook" then
                    open_grill(shop)
                else
                    open_shop(shop)
                end
            end)
        elseif not near and shop.prompt ~= nil then
            shop.prompt:remove()
            shop.prompt = nil
        end
        -- Marker only when it helps right now (see BLIP_MODE)
        local want = BLIP_MODE == "always"
            or (BLIP_MODE == "near" and has_raw and dx * dx + dy * dy < BLIP_RANGE * BLIP_RANGE)
        local blip = shop.blip
        if want and blip == nil and not shop.blip_failed then
            local label = if shop.kind == "cook" then tr("blip_grill") else tr("blip_shop")
            local id, err = GameUI.blip({ coords = { x = shop.x, y = shop.y, z = shop.z }, text = label })
            if id == nil then
                shop.blip_failed = true -- don't try again
                log("no map marker for " .. shop.name .. ": " .. tostring(err))
            else
                shop.blip = id
            end
        elseif not want and blip ~= nil then
            GameUI.remove_blip(blip)
            shop.blip = nil
        end
    end
end

local OWN_SPOT_RANGE = 10.0 -- at your own spot, L1 + up offers to remove it

local function remove_spot(spot: Shop)
    if spot.prompt then
        pcall(spot.prompt.remove, spot.prompt)
    end
    if spot.blip then
        GameUI.remove_blip(spot.blip)
    end
    local keep: { Shop } = {}
    for _, s in shops do
        if s ~= spot then
            table.insert(keep, s)
        end
    end
    shops = keep
    save_own_spots()
    notify(tr("mod_name"), if spot.kind == "cook" then tr("own_grill_removed") else tr("own_sell_removed"))
end

local function add_own_spot(ped: string)
    local x, y, z = coords(ped)
    if x == nil or GameUI.is_menu_open() then
        return
    end
    -- Standing at one of your own spots: offer to remove it.
    local near: Shop? = nil
    local best = OWN_SPOT_RANGE * OWN_SPOT_RANGE
    for _, s in shops do
        if s.own then
            local d = (s.x - x) ^ 2 + (s.y - y) ^ 2 + (s.z - z) ^ 2
            if d <= best then
                near, best = s, d
            end
        end
    end
    if near ~= nil then
        local spot = near
        local ok, err = ask({
            title = tr("own_title"),
            body = if spot.kind == "cook" then tr("own_here_grill") else tr("own_here_sell"),
            options = { tr("row_own_remove"), tr("row_cancel") },
            on_select = function(index)
                if index == 1 then
                    remove_spot(spot)
                end
            end,
        })
        if not ok then
            log("own spot menu did not open: " .. tostring(err))
        end
        return
    end
    local ok, err = ask({
        title = tr("own_title"),
        body = tr("own_body"),
        options = { tr("row_own_sell"), tr("row_own_grill"), tr("row_cancel") },
        on_select = function(index)
            if index ~= 1 and index ~= 2 then
                return
            end
            local kind = if index == 2 then "cook" else "sell"
            table.insert(shops, { name = own_name(kind), kind = kind, x = x, y = y, z = z, prompt = nil, own = true })
            save_own_spots()
            notify(tr("mod_name"), if kind == "cook" then tr("own_grill_added") else tr("own_sell_added"))
        end,
    })
    if not ok then
        log("own spot menu did not open: " .. tostring(err))
    end
end

local function remove_own_spots()
    local keep: { Shop } = {}
    for _, s in shops do
        if s.own then
            if s.prompt then
                s.prompt:remove()
            end
            if s.blip then
                GameUI.remove_blip(s.blip)
            end
        else
            table.insert(keep, s)
        end
    end
    shops = keep
    save_own_spots()
    notify(tr("mod_name"), tr("own_removed"))
end

local BASKET_SECONDS = 8
local basket_hint: number? = nil -- open basket hint
local basket_hint_until = 0

local function show_basket()
    local in_box = if cooler then tr("cooler_count", #(cooler :: CoolerBox).fish) else ""
    if #basket == 0 then
        basket_hint = notify(tr("mod_name"), tr("basket_empty", BASKET_SIZE, earned) .. in_box, BASKET_SECONDS)
        return
    end
    -- Group by species, most valuable first: "Koi ×1 $120 · Spanish Mackerel ×2 $30"
    type Group = { name: string, count: number, value: number, trophy: boolean }
    local groups: { [string]: Group } = {}
    local order: { Group } = {}
    for _, f in basket do
        local s = by_key[f.key]
        local id = f.key .. (if f.cooked then ":c" else "")
        local g = groups[id]
        if g == nil then
            g = { name = name_of(f), count = 0, value = 0, trophy = false }
            groups[id] = g
            table.insert(order, g)
        end
        g.count += 1
        g.value += if f.cooked then 0 else price_of(f)
        if s and not f.cooked and size_of(s, f.grams) >= 0.9 then
            g.trophy = true
        end
    end
    table.sort(order, function(a, b)
        return a.value > b.value
    end)
    local parts = {}
    for _, g in order do
        local value = if g.value > 0 then string.format(" $%d", g.value) else ""
        table.insert(parts, string.format("%s ×%d%s%s", g.name, g.count, value, if g.trophy then tr("trophy_short") else ""))
    end
    local total = basket_value(is_raw)
    basket_hint = notify(tr("basket_title", #basket, BASKET_SIZE, total) .. in_box,
        table.concat(parts, " · "), BASKET_SECONDS)
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- Following the game's settings (language, weight unit)
-- ---------------------------------------------------------------------------

-- GTA VI reports the language as the joaat hash of its code (German:
-- joaat("de") = 1691048154, seen in game). GTA V used small numbers (German = 2),
-- so both are accepted. Only German is translated; every other language uses English.
local GAME_LANG_GERMAN = { [vise.joaat("de")] = true, [2] = true }
local last_lang_id: number? = nil
local last_metric: boolean? = nil

-- Re-labels everything that shows text after a language change.
local function relabel_spots()
    for _, shop in shops do
        if shop.own then
            shop.name = own_name(shop.kind)
        end
        if shop.prompt ~= nil then
            pcall(shop.prompt.remove, shop.prompt)
            shop.prompt = nil
        end
        if shop.blip ~= nil then
            GameUI.remove_blip(shop.blip)
            shop.blip = nil
        end
    end
end

local function refresh_game_settings()
    if LANGUAGE == "auto" then
        local ok, id = call("LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
        if ok and type(id) == "number" then
            if id ~= last_lang_id then
                last_lang_id = id
                log(string.format("game language id %d", id))
            end
            local lang = if GAME_LANG_GERMAN[id] then "de" else "en"
            if lang ~= current_lang then
                current_lang = lang
                relabel_spots()
            end
        end
    end
    if WEIGHT_UNIT == "auto" then
        local ok, metric = call("MISC::_SHOULD_USE_METRIC_WEIGHT", "->b")
        if not ok or type(metric) ~= "boolean" then
            ok, metric = call("MISC::SHOULD_USE_METRIC_MEASUREMENTS", "->b")
        end
        if ok and type(metric) == "boolean" then
            if metric ~= last_metric then
                last_metric = metric
                log("game weight unit: " .. (if metric then "kg" else "lb"))
            end
            current_unit = if metric then "kg" else "lb"
        end
    end
end

local shop_check = 0
local settings_check = 2 -- check right away on the first tick
local spot_hold = 0

-- Basket hint on/off: a second press closes it again.
local function toggle_basket()
    local open = basket_hint
    if open ~= nil and clock < basket_hint_until then
        close_hint(open)
        basket_hint = nil
        return
    end
    show_basket()
    basket_hint_until = clock + BASKET_SECONDS
end

vise.on_tick(function(dt: number)
    clock += dt
    GameUI.update()
    sync_save()

    local ped = player()
    if ped == nil then
        return
    end

    if vise.input.just_pressed(KEY_BASKET) then
        if vise.input.is_down("SHIFT") and vise.input.is_down("CTRL") then
            remove_own_spots()
        elseif vise.input.is_down("SHIFT") then
            add_own_spot(ped)
        else
            toggle_basket()
        end
    end

    -- Eating
    if vise.input.just_pressed(KEY_EAT) or pad_combo(PAD_EAT) then
        try_eat(ped)
    end
    update_action(ped)
    update_sickness(ped)
    update_line()
    update_glow(ped, dt)
    update_cooler(ped, dt)

    -- Controller: show the basket (unless a fish is waiting to be kept)
    if catch == nil and pad_combo(PAD_BASKET) then
        toggle_basket()
    end
    if vise.input.pad_is_down(PAD_HOLD) and vise.input.pad_is_down(PAD_SPOT) then
        spot_hold += dt
        if spot_hold >= PAD_SPOT_SECONDS then
            spot_hold = -math.huge -- only again after letting go
            add_own_spot(ped)
        end
    else
        spot_hold = 0
    end

    if catch then
        update_catch(ped, dt)
    else
        scan += dt
        if scan >= 0.15 then
            scan = 0
            local fish, species = fish_near(ped)
            if fish and species and handled[fish] == nil and not in_cooler[fish] then
                if clock < snap_block_until then
                    -- the line snapped: this fish got away
                    handled[fish] = clock
                    delete_entity(fish)
                    log("snapped fish removed: " .. species.en)
                else
                    start_catch(fish, species)
                end
            end
        end
    end

    -- Forget old entries so handles can be reused.
    for h, t in handled do
        if clock - t > 60 then
            handled[h] = nil
        end
    end

    settings_check += dt
    if settings_check >= 2 then
        settings_check = 0
        refresh_game_settings()
    end

    shop_check += dt
    if shop_check >= 0.5 then
        shop_check = 0
        update_shops(ped)
    end
end)

vise.on_unload(function()
    cooler_leave_world()
    GameUI.close_all()
    stop_sickness()
    if action ~= nil then
        local ped = player()
        if ped then
            stop_scenario(ped)
        end
        action = nil
    end
end)

log(string.format("Fish Basket " .. VERSION .. " ready: %d species, %d fish buyers, %d grill spots", #SPECIES, #SHOPS, #COOK_SPOTS))
