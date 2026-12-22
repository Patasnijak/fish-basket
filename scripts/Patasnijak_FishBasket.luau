--!strict
-- Fish Basket (Fischkorb) 1.5.0 by Patasnijak - a Luau mod for VISE 0.7.1+, GTA VI 1.0.2.1
-- Keep the fish you catch, grill and eat them, or sell them at fish buyers.
--
-- How it works in game:
--   * Fish as usual. Every catch goes into your basket (6 fish, always with
--     you), unless you throw it back (Circle) within a few seconds. Interact
--     (or L1 + D-pad down) keeps it at once.
--   * Once the basket is full, a cooler box (20 fish) appears behind you and
--     further catches go into it. The box stays where it is, also when you
--     walk away, and is saved with your story save.
--   * At the box, interact opens its menu: "Carry cooler" (Jason carries it
--     with both hands, the game's own way) or "Fish into the basket". Square
--     (the game's "Put down") or L1 + D-pad down puts it down.
--   * Open a car's trunk or tailgate and press D-pad right (Delete) to load the
--     carried cooler; at the open trunk again D-pad right takes it out. After
--     loading a save the cooler is found in your car again (or stands behind
--     you if the car is gone). Empty coolers are put away.
--   * Size and weight are rolled when you keep a fish: small fish are common,
--     trophies are rare. The price depends on rarity and weight.
--   * Fish buyers (map marker "Fish buyer") show "SELL FISH" at the door. First
--     choose: from the basket, from the cooler (carried or standing close by)
--     or both. Then pick single fish, sell everything or only the common ones.
--     The money goes into your wallet.
--   * Grill spots (map marker "Grill spot") have a covered gas grill with a bag
--     of charcoal. At the grill, "START GRILL": grill one fish, the smallest,
--     the biggest or all of them from your basket. The cover comes off, Jason
--     cooks and the fish lie on the grate. Grilled fish stays in the basket but
--     can't be sold: it's for eating. Grill anywhere: L1 + D-pad up (2 s) ->
--     "Grill here". Your own grill spots must be 1 km apart (GRILL_SPACING).
--     The grill burns and smokes. A bit before half time a button shows over it:
--     Cross turns the fish over (you don't have to).
--   * Eating restores health; big fish more than small ones. Grilled fish is
--     eaten first. Raw fish works too (press twice), heals less and usually
--     makes you sick. You eat and grill from the basket only, and not while
--     carrying the cooler: its fish are for selling.
--   * The basket menu (L1 + D-pad down / Page Down): eat a fish of your choice or
--     throw one away. In every menu, Circle / B goes one step back; messages
--     close with Cross / A.
--   * Fish buyers and grill spots show on the map only nearby (600 m) and only
--     while you have raw fish in the basket or the cooler (see BLIP_MODE below).
--   * The basket is saved with your story save (Windows). Without that it is
--     kept in vise.storage.
--
-- Controls (change them under SETTINGS below):
--   Controller (PlayStation / Xbox):
--     Interact                 keep fish / sell or grill at a spot
--     L1 + D-pad down          keep fish (while holding one), put the
--                              carried cooler down, otherwise the basket
--                              menu (eat / throw away)
--     D-pad right              at an open trunk: load / take out the cooler
--     Cross / A                turn the fish on the grill, when the button shows
--     L1 + D-pad left          eat a fish (raw: press twice)
--     L1 + D-pad up (2 s)      add your own fish buyer or grill spot here,
--                              or put a grill here for now
--   Keyboard:
--     B          keep fish (in addition to interact)
--     Page Down  basket menu (eat / throw away)
--     Delete     at an open trunk: load / take out the cooler
--     Page Up    eat a fish (raw: press twice)
--     E          turn the fish on the grill
--     Shift+Page Down  add your own fish buyer or grill spot here;
--                Ctrl+Shift+Page Down removes all of your own spots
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
-- (VODKA uses F5 to F11 itself, so this mod stays away from the F keys)
local KEY_BASKET = "PAGEDOWN"
-- Controller: hold L1/LB + D-pad. (L1 + right and R1 + left open the VISE
-- menu, so this mod uses down, left and up.)
local PAD_HOLD = "L1"
local PAD_BASKET = "DPAD_DOWN"  -- with a fish in hand: keep it
local PAD_SPOT = "DPAD_UP"      -- hold 2 seconds: add your own spot
local PAD_SPOT_SECONDS = 2.0
local PAD_EAT = "DPAD_LEFT"     -- eat a fish
local KEY_EAT = "PAGEUP"
-- At an open trunk: load the carried cooler in / take it out (D-pad right alone, since
-- L1 opens the game's own trunk menu there)
local TRUNK_KEYS = { pad = "DPAD_RIGHT", key = "DELETE" }
-- How the grill looks while you cook (0 = off)
local GRILL_LOOK = {
    smoke = 1.0, -- 0.5 = thin, 2 = thick
    marks = 0.8, -- how dark the grill marks are after turning, 1 = black
    brown = 1.0, -- how brown the fish gets, 0.5 = a hint, 1.5 = well done
}
-- While the fish are on the grill: turn them over (Cross alone)
local TURN_KEYS = { pad = "CROSS", key = "E" }
-- The button shown for it: "auto" = by your controller, "X" = PlayStation, "A" = Xbox.
-- VODKA reports every controller as an Xbox one: with PlayStation button prompts set there,
-- the installer adds Patasnijak_FishBasket_ps.png to the scripts folder, and X is shown.
local TURN_BUTTON = "auto"
local BASKET_SIZE = 6           -- how many fish fit in the basket (Jason has it on him; first stop for every catch)
local DELETE_KEPT_FISH = true   -- remove the kept fish from your hand (COOLER = false)
-- Cooler box: once the basket is full, catches go into a cooler that appears behind
-- you, unless you throw them back (Circle) within RELEASE_SECONDS.
-- false = no cooler (keep with L1 + down, like before 1.3).
local COOLER = true
local RELEASE_SECONDS = 3.0     -- time to throw a catch back before it is kept
local COOLER_NEAR_GRILL = 15.0  -- a cooler standing this close counts at a fish buyer
local COOLER_SIZE = 20          -- fish per cooler (it appears once the basket is full)
local COOLER_SHOW = 6           -- (the cooler is closed since 1.4: the fish lie in it out of sight)
local COOLER_BEHIND = 2.3       -- metres behind you where the box appears
local COOLER_NEW_RANGE = 30.0   -- catching further away: the box (with its fish) comes along
local COOLER_KEEP_RANGE = 150.0 -- further away the box leaves the world (it comes back when you return)
-- Carry the cooler: at the box, interact -> "Carry cooler" (the game's own carrying,
-- both hands). Put it into any car's trunk and take it out again, carry it to a fish
-- buyer. false = at the box, interact moves its fish into the basket (like 1.3).
local COOLER_CARRY = true
-- After the catch screen ends, the game plays its "throw back" animation.
-- "cut" stops it at once (your character puts the rod away), "play" lets it run.
local THROW_ANIM = "cut"
-- How a fish lies on the ice: height above the box's base and turn (x, y, z)
local FISH_HEIGHT = 0.50
local FISH_TURN = { -90, 0, 0 }
-- Show an info box (title and details) together with the menus. The game can
-- hold back menu input for a few seconds while that box fades in, so it is off.
local MENU_INFO_BOX = false
local SHOP_PROMPT_RANGE = 25.0  -- distance (m) at which "SELL FISH" / "START GRILL" appears
local GRILL_SPACING = 1000.0    -- a new grill spot of your own only this far (m) from any other grill spot
                                -- (0 = anywhere; "Grill here" is not limited)
-- Map markers for fish buyers and grill spots:
--   "near"   = only within BLIP_RANGE and only while you have raw fish (basket or cooler)
--   "always" = always show all of them
--   "off"    = never show them
local BLIP_MODE = "near"
local COOLER_BLIP = true         -- show on the map where your cooler stands (or the car it is in)
local BLIP_RANGE = 600.0        -- meters
local WEIGHT_UNIT = "auto"      -- "auto" = like the game, "lb" = pounds/ounces, "kg" = kilograms

-- Grilling and eating
local COOK_SECONDS = 15         -- grill time for the first fish
local COOK_SECONDS_EXTRA = 5    -- each extra fish with "Grill all"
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
-- How the fish gets away when the line snaps: "delete_fish", "line_off", "delete_and_line_off"
-- or "stop_fishing"
local SNAP_METHOD = "stop_fishing"

-- Glowing lure (needs Patasnijak_FishScale.asi 1.3.0 or newer): while the lure is in the
-- water, a small red dot pulses on it, with a faint red light at night.
-- The dot never shows? With frame generation (e.g. VODKA) VISE may turn drawing off at start.
-- The installer sets this for you; by hand: add "frame_gen_compat = off" under [vise] in
-- vise.ini next to your runner's .exe. The mod tells you in the game when drawing is off.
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

-- The guarded buyer (Palmer Fisheries), where they shoot at you
local GUARDED = {
    bonus = 1.25,       -- pays this much more: 1.25 = 25 % extra, 1 = off
    unseen = 1.5,       -- ... if you get there unseen and without violence: no shots, no
                        -- melee, nobody fighting you, no wanted level near the place
    range = 200.0,      -- metres around the buyer in which violence counts
    reset = 300,        -- seconds without violence until it counts as unseen again
}

-- Fish buyers (coordinates from the vise-menu POI catalog).
local SHOPS = {
    -- guarded: they shoot at you there, so it pays GUARDED.bonus. Peterson, across the
    -- water, is the peaceful one (1.5)
    { name = "Palmer Fisheries", x = -5401.9, y = -3121.7, z = 4.2 },
    { name = "Peterson Fisheries", x = -5293.9, y = -3069.4, z = 3.65 },
    -- at the crates with nets and ropes on the quay (1.5, a player's wish)
    { name = "Fish Bits Seafood Processing", x = -5332.8, y = -2939.6, z = 3.0 },
    { name = "Paul Fisher & Sons", x = -5157.0, y = -3166.4, z = 5.0 },
    { name = "Kingfishers Dock", x = -3474.0, y = -4553.0, z = 3.0 },
    -- Key Lento
    { name = "Chuck's Tackle & Shot", x = -2143.3, y = -5533.0, z = 5.9 },
    { name = "Shrimp & Save", x = -2812.4, y = -6320.6, z = 4.7 },
}

-- Grill spots (coordinates from the vise-menu POI catalog). Add your own with
-- L1 + D-pad up.
local COOK_SPOTS = {
    -- (Jason's House is gone in 1.4: its spot lay inside the house. Grill on your dock
    -- with L1 + D-pad up -> "Grill here" or "Grill spot here".)
    { name = "Paradise RV Park", x = -4091.5, y = -3088.1, z = 6.2 },
    { name = "Flea Market BBQ Stand", x = -2826.9, y = 741.3, z = 3.7 },
    { name = "Bareback Bronc BBQ", x = -3244.5, y = 4361.0, z = 28.4 },
}

-- Game scenarios, from vise-menu scenario_catalog.hpp
local SCENARIO_COOK = 0x53DFBB0E  -- prop_flattopgrill_cook_meat (Grill Test 0.3: the one Jason plays)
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
    sold_body = { en = "%s: sold %d fish for $%d. Wallet: $%d · Left: %d", de = "%s: %d Fisch(e) für $%d verkauft. Portemonnaie: $%d · Übrig: %d" },
    more_after = { en = " (%d more after that)", de = " (%d weitere danach)" },
    which_sell = { en = "Which fish do you want to sell?", de = "Welchen Fisch verkaufen?" },
    done = { en = "Done", de = "Fertig" },
    what_single = { en = "Single", de = "Einzeln" },
    what_all = { en = "All", de = "Alles" },
    what_common = { en = "Common", de = "Gewöhnliche" },
    sold_one = { en = "Sold %s for $%d", de = "%s für $%d verkauft" },
    shop_empty = { en = "You have no fish on you. Come back when you have some.", de = "Du hast keine Fische dabei. Komm wieder, wenn du welche hast." },
    shop_cooler_away = { en = "Your cooler is not here (%d fish). Bring it here.", de = "Deine Kühlbox steht nicht hier (%d Fische). Bring sie her." },
    shop_cooler_in_car = { en = "Your cooler is in the car (%d fish). Take it out and bring it here.", de = "Deine Kühlbox ist im Auto (%d Fische). Hol sie aus dem Kofferraum und bring sie her." },
    shop_no_cooler = { en = "You have no cooler with fish on you.", de = "Du hast keine Kühlbox mit Fischen dabei." },
    shop_basket_empty = { en = "There are no raw fish in your basket.", de = "Im Korb sind keine rohen Fische." },
    shop_stealth = { en = "Nobody saw you: pays %d%% more! ", de = "Niemand hat dich gesehen: zahlt %d %% mehr! " },
    stealth_lost = { en = "You've been noticed: Palmer now pays only +%d%%", de = "Du bist aufgeflogen: Palmer zahlt nur noch +%d %%" },
    shop_bonus = { en = "Pays %d%% more here. ", de = "Zahlt hier %d %% mehr. " },
    shop_from_body = { en = "Basket: %d raw fish ($%d). Cooler: %d fish ($%d). %s", de = "Korb: %d rohe Fische ($%d). Kühlbox: %d Fische ($%d). %s" },
    row_from_basket = { en = "Sell from the basket", de = "Aus dem Korb verkaufen" },
    row_from_cooler = { en = "Sell from the cooler", de = "Aus der Kühlbox verkaufen" },
    row_from_both = { en = "Sell all (basket and cooler)", de = "Alles verkaufen (Korb und Kühlbox)" },
    what_both = { en = "Basket and cooler", de = "Korb und Kühlbox" },
    shop_only_grilled = { en = "We don't buy grilled fish. That's for eating!", de = "Gebratenen Fisch kaufen wir nicht an. Der ist zum Essen da!" },
    shop_body = { en = "Raw fish: %d for $%d. Common ones: %d for $%d. %s", de = "Rohe Fische: %d für $%d. Davon gewöhnlich: %d für $%d. %s" },
    row_pick = { en = "Choose single fish", de = "Einzeln auswählen" },
    row_sell_all = { en = "Sell all", de = "Alles verkaufen" },
    row_sell_common = { en = "Sell common only", de = "Nur gewöhnliche verkaufen" },
    row_cancel = { en = "Cancel", de = "Abbrechen" },
    x_closes = { en = " (X closes)", de = " (X schliesst)" },
    no_fish = { en = "You have no fish on you.", de = "Du hast keine Fische dabei." },
    all_grilled = { en = "Every fish in your basket is already grilled.", de = "Alle Fische im Korb sind schon gebraten." },
    grill_body = { en = "Raw fish in basket: %d. Smallest: %s. Biggest: %s.", de = "Rohe Fische im Korb: %d. Kleinster: %s. Grösster: %s." },
    row_grill_small = { en = "Grill the smallest", de = "Kleinsten Fisch grillen" },
    row_grill_big = { en = "Grill the biggest", de = "Grössten Fisch grillen" },
    row_grill_all = { en = "Grill all", de = "Alle grillen" },
    grill_title = { en = "Grilling", de = "Grillen" },
    cooler_put_down_first = { en = "Put the cooler down first.", de = "Stell zuerst die Kühlbox ab." },
    cooler_rod_line = { en = "Put the fishing rod away to open the cooler.", de = "Steck die Angelrute weg, um die Kühlbox zu öffnen." },
    cooler_hands_line = { en = "You need free hands to open the cooler.", de = "Du brauchst freie Hände, um die Kühlbox zu öffnen." },
    grill_rod_away = { en = "Put the fishing rod away first.", de = "Steck zuerst die Angelrute weg." },
    grill_started = { en = "%d fish on the grill (%d s).", de = "%d Fisch(e) auf dem Grill (%d s)." },
    which_grill = { en = "Which fish do you want to grill?", de = "Welchen Fisch grillen?" },
    grill_done = { en = "Done: %d fish grilled. L1 + D-pad left (or %s) to eat one.", de = "Fertig: %d Fisch(e) gebraten. Mit L1 + Steuerkreuz links (oder %s) isst du einen." },
    eat_title = { en = "Eating", de = "Essen" },
    row_basket_eat = { en = "Eat a fish", de = "Fisch essen" },
    row_basket_drop = { en = "Throw a fish away", de = "Fisch wegwerfen" },
    row_close = { en = "Close", de = "Schliessen" },
    which_eat = { en = "Which fish do you want to eat?", de = "Welchen Fisch essen?" },
    which_drop = { en = "Which fish do you want to throw away?", de = "Welchen Fisch wegwerfen?" },
    dropped = { en = "%s thrown away.", de = "%s weggeworfen." },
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
    prompt_grill = { en = "START GRILL", de = "GRILL STARTEN" },
    prompt_sell = { en = "SELL FISH", de = "FISCH VERKAUFEN" },
    blip_grill = { en = "Grill spot", de = "Grillplatz" },
    blip_cooler = { en = "Your cooler", de = "Deine Kühlbox" },
    blip_shop = { en = "Fish buyer", de = "Fischhändler" },
    blip_guarded = { en = "Fish buyer (guarded, pays +%d%%, unseen +%d%%)", de = "Fischhändler (bewacht, zahlt +%d %%, ungesehen +%d %%)" },
    own_title = { en = "Your own spot", de = "Eigener Ort" },
    own_body = { en = "What should be here?", de = "Was soll hier sein?" },
    row_own_sell = { en = "Fish buyer here", de = "Verkaufsstelle hier" },
    row_own_grill = { en = "Grill spot here", de = "Grillplatz hier" },
    row_grill_here = { en = "Grill here (just now)", de = "Hier grillen (nur jetzt)" },
    temp_grill = { en = "Grill", de = "Grill" },
    own_grill_added = { en = "You can grill fish here now.", de = "Hier kannst du jetzt Fische grillen." },
    grill_too_close = { en = "The next grill (%s) is only %d m away. A new grill spot needs %d m.", de = "Der nächste Grill (%s) ist nur %d m entfernt. Ein neuer Grillplatz braucht %d m Abstand." },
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
    basket_put_prompt = { en = "INTO THE BASKET", de = "IN DEN KORB" },
    draw_title = { en = "Fish Basket: drawing is off", de = "Fish Basket: Zeichnen ist aus" },
    draw_off = { en = "Glowing lure, grill fire and smoke can't be shown. Close the game, run the Fish Basket installer, or add to vise.ini under [vise]: frame_gen_compat = off", de = "Leuchtköder, Grillfeuer und Rauch werden nicht angezeigt. Spiel beenden und den Fish-Basket-Installer starten, oder in vise.ini unter [vise]: frame_gen_compat = off" },
    draw_no_file = { en = "A picture is missing in the scripts folder: %s. Copy it there or run the installer again.", de = "Im scripts-Ordner fehlt ein Bild: %s. Kopiere es dorthin oder starte den Installer nochmals." },
    first_catch = { en = "%s is in your basket (%d of %d). Once it's full, a cooler appears behind you.", de = "%s ist im Korb (%d von %d). Ist er voll, erscheint hinter dir eine Kühlbox." },
    cooler_started = { en = "Basket full (%d). Further catches go into the cooler.", de = "Korb voll (%d). Weitere Fänge kommen in die Kühlbox." },
    cooler_catch = { en = "%s: Circle to throw it back.", de = "%s: Kreis zum Zurückwerfen." },
    cooler_title = { en = "Cooler", de = "Kühlbox" },
    cooler_in = { en = "%s · In the cooler: %d/%d", de = "%s · In der Kühlbox: %d/%d" },
    cooler_full = { en = "The cooler is full (%d fish). This one won't end up on the grill today, throw it back.", de = "Die Kühlbox ist voll (%d Fische). Dieser landet heute nicht auf dem Grill, wirf ihn zurück." },
    cooler_taken = { en = "%d fish from the cooler are now in your basket (%d/%d).", de = "%d Fische aus der Kühlbox sind jetzt im Korb (%d/%d)." },
    cooler_left = { en = "%d fish from the cooler are in your basket; %d did not fit and stay in the box.", de = "%d Fische aus der Kühlbox sind im Korb; %d passten nicht hinein und bleiben in der Box." },
    cooler_moved = { en = "Your cooler from before: %d fish went into the basket.", de = "Deine Kühlbox von vorhin: %d Fische sind in den Korb gekommen." },
    cooler_count = { en = " · Cooler: %d", de = " · Kühlbox: %d" },
    cooler_carry_prompt = { en = "CARRY COOLER", de = "KÜHLBOX TRAGEN" },
    cooler_prompt_menu = { en = "COOLER", de = "KÜHLBOX" },
    cooler_menu_body = { en = "In the cooler: %d fish. Basket: %d of %d.", de = "In der Kühlbox: %d Fische. Im Korb: %d von %d." },
    row_cooler_carry = { en = "Carry the cooler", de = "Kühlbox tragen" },
    row_cooler_take_fish = { en = "Fish into the basket", de = "Fische in den Korb" },
    cooler_load_prompt = { en = "LOAD COOLER", de = "KÜHLBOX EINLADEN" },
    cooler_unload_prompt = { en = "TAKE OUT COOLER", de = "KÜHLBOX HERAUSNEHMEN" },
    turn_label = { en = "Turn over", de = "Wenden" }, -- beside the button over the grill
    turn_line = { en = "Cross (or E): turn the fish over", de = "X (oder E): Fisch wenden" },
    turn_lines = { en = "Cross (or E): turn the fish over", de = "X (oder E): Fische wenden" },
    trunk_load_line = { en = "D-pad right (or Delete): load the cooler", de = "Steuerkreuz rechts (oder Entf): Kühlbox einladen" },
    trunk_unload_line = { en = "D-pad right (or Delete): take out the cooler", de = "Steuerkreuz rechts (oder Entf): Kühlbox herausnehmen" },
    cooler_no_trunk = { en = "This car has no trunk for the cooler.", de = "Dieses Auto hat keinen Kofferraum für die Kühlbox." },
    cooler_car_gone = { en = "The car with your cooler is gone. The cooler (%d fish) is now behind you.", de = "Das Auto mit deiner Kühlbox ist weg. Die Kühlbox (%d Fische) steht jetzt hinter dir." },
    cooler_to_basket = { en = "%d fish from the cooler went into the basket.", de = "%d Fische aus der Kühlbox sind in den Korb gekommen." },
    cooler_car_catch = { en = "Your cooler is in the car: %s went into the basket.", de = "Deine Kühlbox ist im Auto: %s ist in den Korb gekommen." },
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

local VERSION = "1.5.0"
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

local function fit(text: string, max: number?): string
    local limit = max or HINT_MAX
    text = string.gsub(text, "%c+", " · ")
    if #text <= limit then
        return text
    end
    local cut = limit - 3
    -- don't cut in the middle of a UTF-8 character
    while cut > 0 and bit32.band(string.byte(text, cut + 1) or 0, 0xC0) == 0x80 do
        cut -= 1
    end
    return string.sub(text, 1, cut) .. "…"
end

-- Messages are short (1.4: they stayed too long and held Jason up) and X closes them.
local NOTIFY_SECONDS = 3
local last_hint: number? = nil

local function notify(title: string, body: string, seconds: number?): number?
    local secs = math.min(seconds or NOTIFY_SECONDS, 4)
    -- "(X closes)" at the end, so you know how to get rid of it
    local suffix = tr("x_closes")
    local id, err = GameUI.hint(fit(title), fit(body, HINT_MAX - #suffix) .. suffix, secs)
    if type(id) ~= "number" then
        log("hint not shown: " .. tostring(err))
        return nil
    end
    last_hint = id
    return id
end

-- Closes a hint box early (type 7 = hint box).
local function close_hint(id: number)
    pcall(vise.native.call, "HUD::_CLEAR_MESSAGE_REQUEST", "i32,i32->", 7, id)
end

-- X (Cross / A) closes the message that is showing
local function close_hint_on_cross()
    local id = last_hint
    if id == nil then
        return
    end
    if vise.input.pad_just_pressed("CROSS") then
        close_hint(id)
        last_hint = nil
    end
end

-- Opens a game list menu; with MENU_INFO_BOX also the info box above it.
type AskOpts = { title: string?, body: string?, options: { any }, on_select: (number, any) -> (), on_cancel: (() -> ())? }
-- A menu that opens right after a pick (X) in another one waits until X is let go:
-- opened at once, O did nothing there until the D-pad was pressed (Test 50).
local ask: (AskOpts) -> (boolean, string?)
local update_pending_menu: (number) -> ()
local menu_waiting: () -> boolean
do
local menu_t = 0.0
local menu_event_t = -10.0
local pending_menu: AskOpts? = nil
local pending_since = 0.0

local function open_menu_now(opts: AskOpts): (boolean, string?)
    local on_select, on_cancel = opts.on_select, opts.on_cancel
    local wrapped: AskOpts = {
        title = opts.title, body = opts.body, options = opts.options,
        on_select = function(index, label)
            menu_event_t = menu_t
            on_select(index, label)
        end,
        on_cancel = function()
            menu_event_t = menu_t
            if on_cancel then
                on_cancel()
            end
        end,
    }
    if MENU_INFO_BOX then
        return GameUI.ask(wrapped :: any)
    end
    return GameUI.menu(wrapped.options, { on_select = wrapped.on_select, on_cancel = wrapped.on_cancel })
end

ask = function(opts: AskOpts): (boolean, string?)
    if menu_t - menu_event_t < 0.5 then
        pending_menu, pending_since = opts, menu_t
        return true, nil
    end
    return open_menu_now(opts)
end

-- Every tick: opens a waiting menu once the buttons of the last one are let go.
menu_waiting = function(): boolean
    return pending_menu ~= nil
end

update_pending_menu = function(dt: number)
    menu_t += dt
    local p = pending_menu
    if p == nil then
        return
    end
    local held = vise.input.pad_is_down("CROSS") or vise.input.pad_is_down("CIRCLE")
    if menu_t - menu_event_t < 0.2 or (held and menu_t - pending_since < 2) then
        return
    end
    pending_menu = nil
    if GameUI.is_menu_open() then
        return
    end
    local ok, err = open_menu_now(p)
    if not ok then
        log("menu did not open: " .. tostring(err))
    end
end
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
    mode: string, -- "ground", "taking", "carried" or "car"
    held: string?, -- the game's box in his hands that the cooler rides on
    take_from: string?, -- "ground" or "car": where it is being taken from
    take_t: number?, -- when the taking began
    car: string?, -- the car it is in
    spot: { x: number, y: number, z: number, lid: boolean, rear: number }?, -- where in that car (car space)
    car_wait: number, -- after loading a save: seconds spent looking for the car
    car_model: string?, -- the car's model, to find it again after loading a save
    shut_at: number?, -- close the trunk then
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
        if c.mode == "car" then
            -- in the car standing there (older versions skip it); 1.4: with the car's model
            table.insert(parts, if c.car_model then "&car," .. c.car_model else "&car")
        end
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
                mode = "ground", car = nil, spot = nil, car_wait = 0, shut_at = nil,
            }
            continue
        end
        if fields[i] == "&car" or string.sub(fields[i], 1, 5) == "&car," then
            local c = cooler
            if c then
                c.mode = "car" -- the car is looked for (see update_carry)
                local m = string.sub(fields[i], 6)
                c.car_model = if m ~= "" then m else nil
            end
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
        -- (a basket from 1.3 held up to 20: nothing is lost, it just takes no new fish until there is room)
        if key and by_key[key] and #basket < math.max(BASKET_SIZE, 40) then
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
local function row_text(f: Fish, price: number?): string
    if f.cooked then
        return string.format("%s %s", name_of(f), kg(f.grams))
    end
    return string.format("%s %s $%d", name_of(f), kg(f.grams), price or price_of(f))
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
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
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

local update_glow: (string, number) -> ()
local lure_state: () -> string? -- "water" = the line is out, "rod" = the rod is in his hand, nil = not known
local update_flames: (string, number, { string }, number, boolean, { [string]: number }) -> () -- small flames on the grate of this grill
local fire_cost: (number?) -> string?
local show_button: () -> boolean -- the button over the grill, this tick; false = VISE can't draw it
local fish_len: { [string]: number } = {} -- how long each fish on the grate lies there, by its bones
local check_drawing: () -> () -- tells the player when the dot and the fire can't be drawn
do -- (a block: Luau allows 200 locals at the top level)
-- Nobody should wonder why the dot or the fire is missing. VISE never calls the HUD function
-- while drawing is off (frame generation, or enable_overlay = false).
local DRAW_WAIT = 5.0 -- seconds something had to be drawn before we say so
local hud_alive = false
local draw_wanted = 0.0 -- seconds
local draw_wanted_at = -1.0
local draw_told = false
local hint_cleared = false
local pic_drawn: { [string]: boolean } = {}
local pic_failed: { [string]: number } = {}

local function want_drawing()
    if not hud_alive and draw_wanted_at ~= clock then
        draw_wanted += math.min(clock - draw_wanted_at, 0.1)
    end
    draw_wanted_at = clock
end

local function draw_pic(pic: string, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    if vise.ui.draw_image(pic, x, y, w, h, r, g, b, a) then
        pic_drawn[pic] = true
    elseif not pic_drawn[pic] then
        pic_failed[pic] = (pic_failed[pic] or 0) + 1
    end
end

check_drawing = function()
    -- wait until nothing glows or burns, so other messages don't replace this one
    if draw_told or draw_wanted_at < 0 or clock - draw_wanted_at < 3 then
        return
    end
    if hud_alive then
        if not hint_cleared then -- drawing works (again): tell it again if it ever stops
            hint_cleared = true
            if vise.storage.get("draw_hint") ~= nil then
                vise.storage.set("draw_hint", nil)
            end
        end
        for pic, n in pic_failed do
            if n > 300 and not pic_drawn[pic] then
                draw_told = true
                log("WARNING: picture can't be drawn: " .. pic .. " (missing in the scripts folder?)")
                notify(tr("draw_title"), tr("draw_no_file", pic), 4)
                return
            end
        end
    elseif draw_wanted >= DRAW_WAIT then
        draw_told = true
        log("WARNING: VISE draws nothing, so no glowing lure and no grill fire. In vise.ini under [vise]: "
            .. "frame_gen_compat = off and enable_overlay = true (the installer can do it)")
        -- on screen only once: some play with frame generation on purpose
        if vise.storage.get("draw_hint") == nil then
            vise.storage.set("draw_hint", "1")
            notify(tr("draw_title"), tr("draw_off"), 4)
        end
    end
end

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

lure_state = function(): string?
    local h = lure
    if h == nil or not exists(h) then
        return nil
    end
    return if lure_in_water(h) then "water" else "rod"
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
local function lure_hidden(h: string, x: number, y: number, z: number, gap: number?): boolean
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
    local k = (len - (gap or 0.4)) / len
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

update_glow = function(ped: string, dt: number)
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
        want_drawing()
        glow_x, glow_y = sx, sy
        glow_px = math.clamp(GLOW_SIZE * 20 / math.max(dist, 1), GLOW_MIN, GLOW_MAX)
        glow_a = glow
    end
end

pcall(vise.ui.on_hud, function()
    hud_alive = true
    local x = glow_x
    if x == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then
        return
    end
    local size = glow_px * 2 -- core plus halo
    draw_pic(GLOW_IMAGE, x * w - size / 2, glow_y * h - size / 2, size, size, 1, 1, 1, glow_a)
end)

-- Fire on the grate, drawn like the lure's dot (no prop of the game brings its own flames,
-- and light alone is invisible outside: Fire Test, Test 9). Each spot glows and sends up a
-- few small soft puffs that rise, shrink and turn from yellow to red (Test 10: one fixed
-- flame picture looked pasted on).
-- The soft dot and the smoke are kept on the graphics card (a "canvas"), not drawn from
-- files: VISE looks a file up on the disk each time it is drawn, and with hundreds of dots
-- the game fell to 8 frames a second (Test 23).
type Pic = { id: number?, pixels: buffer, size: number, failed: number }
local function new_pic(size: number, alpha: (number, number) -> number): Pic
    local px = buffer.create(size * size * 4)
    for y = 0, size - 1 do
        for x = 0, size - 1 do
            buffer.writeu32(px, (y * size + x) * 4, bit32.bor(0xFFFFFF, bit32.lshift(alpha(x, y), 24)))
        end
    end
    return { pixels = px, size = size, failed = 0 }
end

-- on a tick: gives the picture to VISE once it can take it, again if it was lost
local function ready_pic(p: Pic)
    if p.id and p.failed > 60 then
        vise.ui.canvas_destroy(p.id)
        p.id, p.failed = nil, 0
    end
    if p.id == nil then
        local id = vise.ui.canvas_create(p.size, p.size)
        if id and vise.ui.canvas_update(id, p.pixels) then
            p.id = id
        elseif id then
            vise.ui.canvas_destroy(id)
        end
    end
end

local function paint(p: Pic, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    if p.id then
        p.failed = if vise.ui.canvas_draw(p.id, x, y, w, h, r, g, b, a) then 0 else p.failed + 1
    end
end

local DOT_EDGE = { 245, 233, 221, 208, 196, 184, 173, 161, 150, 139, 129, 119, 109, 100, 91, 82, 74, 66, 58, 51, 44, 38, 32, 26, 21, 16, 12, 9, 5, 3, 1, 0, 0 } -- strength from the middle outwards
local dot = new_pic(64, function(x, y)
    local r = math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2)
    local i = math.floor(r)
    if i >= 32 then
        return 0
    end
    return math.floor(DOT_EDGE[i + 1] + (DOT_EDGE[i + 2] - DOT_EDGE[i + 1]) * (r - i) + 0.5)
end)
local FIRE_HEIGHT = 0.04 -- metres a flame rises at most
local FIRE_SPOTS = 24 -- how many places burn at once
local FIRE_LIFE_MIN, FIRE_LIFE_MAX = 1.2, 3.5 -- seconds a flame stays before it moves on
type Spot = {
    x: number, y: number, seed: number,
    from: number, till: number, -- when it burns
    blocked: boolean, -- something solid in front of it
    room: number, -- metres free around it, seen from the camera: smaller than the glow = shrink
    sx: number?, sy: number, f: number, life: number,
}
local spots: { Spot } = {}
for n = 1, FIRE_SPOTS do
    spots[n] = { x = 9, y = 9, seed = n * 13.7, from = 0, till = 0, blocked = false, room = 0, sy = 0, f = 0, life = 0 }
end
local fire_grill = ""
local fire_since = 0.0 -- the grill is open
local fire_lit = 0.0 -- the flames start
local fire_at = -1.0
local fire_next = 0
local turning_until = 0.0
local burning = false
local fish_follow = 0
local follow_wait = 0
local fire_d = 3.0 -- metres from the camera
local up_x, up_y = 0.0, 0.0 -- where 1 m up points on the screen (share of the screen)

-- Everything is worked out as seen from the grill: x along it, y to its back, z up.
type V3 = { number }
local frame: { V3 }? = nil -- the grill's origin and its three axes in the world
local frame_at = -9.0

local function read_frame(g: string): { V3 }?
    local f: { V3 } = {}
    for i, at in { { 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } } do
        local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, at[1], at[2], at[3])
        if not ok or type(x) ~= "number" then
            return nil
        end
        f[i] = if i == 1 then { x, y, z } else { x - f[1][1], y - f[1][2], z - f[1][3] }
        if i > 1 and math.abs(f[i][1] ^ 2 + f[i][2] ^ 2 + f[i][3] ^ 2 - 1) > 0.05 then
            return nil
        end
    end
    return f
end

local function to_grill(f: { V3 }, x: number, y: number, z: number): V3
    local dx, dy, dz = x - f[1][1], y - f[1][2], z - f[1][3]
    return {
        dx * f[2][1] + dy * f[2][2] + dz * f[2][3],
        dx * f[3][1] + dy * f[3][2] + dz * f[3][3],
        dx * f[4][1] + dy * f[4][2] + dz * f[4][3],
    }
end

local function to_world(f: { V3 }, x: number, y: number, z: number): (number, number, number)
    return f[1][1] + x * f[2][1] + y * f[3][1] + z * f[4][1],
        f[1][2] + x * f[2][2] + y * f[3][2] + z * f[4][2],
        f[1][3] + x * f[2][3] + y * f[3][3] + z * f[4][3]
end

-- What can hide a flame: thick lines (from a to b, r thick). The fish on the grate have no
-- collision and Jason's arm moves fast, so both are built from their bones.
type Rod = { a: V3, b: V3, r: number }
local fish_rods: { Rod } = {}
local fish_seen: { [string]: number } = {} -- when it was put on the grate
local fish_looks: { [string]: number } = {} -- its bones are read twice, in case it still settles
local rods_of: { [string]: { Rod } } = {}
local body_rods: { Rod } = {}
local FISH_FLAT = 1.6
local body_bones: { [string]: number }? = nil

-- Free room in metres around the point (x, y, z) before a rod covers it, seen from the camera c.
-- flat: the rods are this much flatter than round (a fish on its side)
local function room_at(c: V3, x: number, y: number, z: number, rods: { Rod }, flat: number): number
    local best = 1.0
    local ux, uy, uz = x - c[1], y - c[2], (z - c[3]) * flat
    local uu = ux * ux + uy * uy + uz * uz
    for _, rod in rods do
        -- closest points of two lines: camera to flame, and along the rod
        local a, b = rod.a, rod.b
        local vx, vy, vz = b[1] - a[1], b[2] - a[2], (b[3] - a[3]) * flat
        local wx, wy, wz = c[1] - a[1], c[2] - a[2], (c[3] - a[3]) * flat
        local uv = ux * vx + uy * vy + uz * vz
        local vv = vx * vx + vy * vy + vz * vz
        local uw = ux * wx + uy * wy + uz * wz
        local vw = vx * wx + vy * wy + vz * wz
        local den = uu * vv - uv * uv
        local s = if den > 1e-9 then math.clamp((uv * vw - vv * uw) / den, 0, 1) else 1
        local t = if vv > 1e-9 then math.clamp((uv * s + vw) / vv, 0, 1) else 0
        s = if uu > 0 then math.clamp((uv * t - uw) / uu, 0, 1) else 0
        local dx, dy, dz = wx + ux * s - vx * t, wy + uy * s - vy * t, wz + uz * s - vz * t
        local free = (math.sqrt(dx * dx + dy * dy + dz * dz) - rod.r) / math.max(s, 0.2)
        if free < best then
            best = free
        end
    end
    return best
end

-- A fish lying still: cut into slices along its length, each as wide as its bones reach there
local function gather_rods(fish: { string })
    table.clear(fish_rods)
    for _, e in fish do
        local list = rods_of[e]
        if list then
            table.move(list, 1, #list, #fish_rods + 1, fish_rods)
        end
    end
end

local function read_fish(f: { V3 }, e: string, quiet: boolean?): { Rod }?
    local n, miss = 0, 0
    local lo, hi = { 9, 9, 9 }, { -9, -9, -9 }
    local bones: { V3 } = {}
    for i = 0, 79 do
        local ok, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", e, i)
        if not ok or type(x) ~= "number" or (x == 0 and y == 0 and z == 0) then
            miss += 1
            if miss >= 8 then
                break
            end
        else
            miss = 0
            local l = to_grill(f, x, y, z)
            if math.abs(l[1]) < 0.7 and math.abs(l[2]) < 0.5 and math.abs(l[3] - 1) < 0.4 then
                n += 1
                bones[n] = l
                for k = 1, 3 do
                    lo[k], hi[k] = math.min(lo[k], l[k]), math.max(hi[k], l[k])
                end
            end
        end
    end
    local len = hi[1] - lo[1]
    -- a fish that slumped stands upright: short along the grate, or tall
    fish_len[e] = if n >= 3 and hi[3] - lo[3] < 0.19 then len else 0
    if n < 3 or len < 0.06 then
        return nil
    end
    local z = (lo[3] + hi[3]) / 2
    local mid = 0
    for _, l in bones do
        mid += l[2] / n
    end
    if not quiet then
        log(string.format("grill: fish with %d bones, %.2f m long, %.2f wide, at %.2f %.2f %.2f",
            n, len, hi[2] - lo[2], (lo[1] + hi[1]) / 2, mid, z))
    end
    local rods: { Rod } = {}
    local slices = 8
    local r = len / slices * 0.55
    for k = 1, slices do
        local x = lo[1] + (k - 0.5) * len / slices
        -- the flesh reaches past the backbone: most in the middle, little at the ends
        local out = math.abs(x - (lo[1] + hi[1]) / 2) / (len / 2)
        local flesh = len * (0.125 - 0.09 * math.clamp((out - 0.35) / 0.4, 0, 1))
        local y0, y1 = mid - flesh, mid + flesh
        for _, l in bones do
            if math.abs(l[1] - x) <= len / slices / 2 then
                y0, y1 = math.min(y0, l[2] - 0.006), math.max(y1, l[2] + 0.006)
            end
        end
        -- a rod is round at its ends: pull them in, or it would be too long
        y0, y1 = y0 + r * 0.8, y1 - r * 0.8
        if y0 > y1 then
            y0, y1 = (y0 + y1) / 2, (y0 + y1) / 2
        end
        table.insert(rods, { a = { x, y0, z }, b = { x, y1, z }, r = r })
    end
    return rods
end

-- the hands as they really are: fingers from their bones (names that don't exist are left out)
local FINGERS = { "0", "1", "2", "3", "4" }
local function signed_hash(name: string): number
    local h = vise.joaat(name)
    return if h >= 2 ^ 31 then h - 2 ^ 32 else h
end

local BODY_BONES = { "skel_head", "skel_pelvis", "skel_l_upperarm", "skel_l_forearm", "skel_l_hand",
    "skel_r_upperarm", "skel_r_forearm", "skel_r_hand" }
for _, side in { "skel_l_", "skel_r_" } do
    for _, n in FINGERS do
        table.insert(BODY_BONES, side .. "finger" .. n .. "0")
        table.insert(BODY_BONES, side .. "finger" .. n .. "1")
        table.insert(BODY_BONES, side .. "finger" .. n .. "2")
    end
end

-- Jason's arms, chest and head where they are right now
local function read_body(f: { V3 }, ped: string)
    table.clear(body_rods)
    local bones = body_bones
    if bones == nil then
        bones = {}
        local names = {}
        for _, name in BODY_BONES do
            local ok, i = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, signed_hash(name))
            if ok and type(i) == "number" and i >= 0 then
                bones[name] = i
                table.insert(names, name)
            end
        end
        body_bones = bones
        log(string.format("grill: %d of %d body bones found (%s)", #names, #BODY_BONES, fit(table.concat(names, " "), 150)))
    end
    local at: { [string]: V3 } = {}
    for name, i in bones do
        local ok, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
        if ok and type(x) == "number" and not (x == 0 and y == 0 and z == 0) then
            at[name] = to_grill(f, x, y, z)
        end
    end
    local function rod(a: V3?, b: V3?, r: number)
        if a and b then
            table.insert(body_rods, { a = a, b = b, r = r })
        end
    end
    for _, side in { "skel_l_", "skel_r_" } do
        local upper, fore, hand = at[side .. "upperarm"], at[side .. "forearm"], at[side .. "hand"]
        rod(upper, fore, 0.07)
        rod(fore, hand, 0.045)
        local fingers = 0
        for _, n in FINGERS do
            local a, b, c = at[side .. "finger" .. n .. "0"], at[side .. "finger" .. n .. "1"], at[side .. "finger" .. n .. "2"]
            if hand and (a or b) and (b or c) then
                fingers += 1
                rod(hand, a or b, 0.022) -- the palm
                rod(a, b, 0.013)
                rod(b, c, 0.012)
                local tip, last = c or b, if c then b else a
                if tip and last then -- and the last joint, which has no bone at its end
                    rod(tip, { tip[1] * 1.8 - last[1] * 0.8, tip[2] * 1.8 - last[2] * 0.8, tip[3] * 1.8 - last[3] * 0.8 }, 0.011)
                end
            end
        end
        if fingers < 3 and fore and hand then
            -- the hand goes on past the wrist
            local dx, dy, dz = hand[1] - fore[1], hand[2] - fore[2], hand[3] - fore[3]
            local k = 0.13 / math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.05)
            rod(hand, { hand[1] + dx * k, hand[2] + dy * k, hand[3] + dz * k }, 0.055)
        end
    end
    local l, r, head = at.skel_l_upperarm, at.skel_r_upperarm, at.skel_head
    if l and r then
        rod(l, r, 0.11)
        local neck = { (l[1] + r[1]) / 2, (l[2] + r[2]) / 2, (l[3] + r[3]) / 2 }
        rod(neck, at.skel_pelvis, 0.18)
        rod(neck, head, 0.08)
    end
    if head then
        rod(head, { head[1], head[2], head[3] + 0.10 }, 0.12)
    end
end

-- Room around a flame, from its foot to near its tip
local function flame_room(c: V3, x: number, y: number, z0: number): number
    local top = z0 + FIRE_HEIGHT * 0.75
    return math.min(room_at(c, x, y, z0, fish_rods, FISH_FLAT), room_at(c, x, y, top, fish_rods, FISH_FLAT),
        room_at(c, x, y, z0, body_rods, 1), room_at(c, x, y, top, body_rods, 1))
end

-- The grate as a grid of places. A few are looked at per tick: is this one free, seen from
-- the camera? A flame that burnt out starts again at a free place, best one far from the other
-- flames that has been dark for long. So they wander and also reach small gaps between the fish.
type Cell = { x: number, y: number, open: boolean, lit: number }
local cells: { Cell } = {}
local CELL = 0.034
for row = 0, 11 do
    for col = 0, 20 do
        table.insert(cells, { x = -0.34 + col * CELL, y = -0.17 + row * CELL, open = false, lit = 0 })
    end
end
local cell_next = 0

local function look_at_cells(c: V3, z0: number, count: number)
    for _ = 1, count do
        cell_next = cell_next % #cells + 1
        local cell = cells[cell_next]
        cell.open = flame_room(c, cell.x, cell.y, z0) > 0.008
    end
end

local function move_spot(p: Spot, c: V3, z0: number)
    local best, cell = -1, nil :: Cell?
    for i = math.random(1, 3), #cells, 3 do
        local q = cells[i]
        if q.open then
            local near = 0.04
            for _, o in spots do
                if o ~= p and o.till > clock then
                    near = math.min(near, (o.x - q.x) ^ 2 + (o.y - q.y) ^ 2)
                end
            end
            local score = math.sqrt(near) + 0.03 * math.min(clock - q.lit, 6) + 0.03 * math.random()
            if near > 0.0012 and score > best then
                best, cell = score, q
            end
        end
    end
    if cell == nil then
        return
    end
    -- not exactly on the grid, unless only that fits
    local x, y = cell.x + CELL * (math.random() - 0.5), cell.y + CELL * (math.random() - 0.5)
    if flame_room(c, x, y, z0) < 0.012 then
        x, y = cell.x, cell.y
    end
    cell.lit = clock
    p.x, p.y, p.blocked = x, y, false
    p.from = clock
    local life = FIRE_LIFE_MIN + (FIRE_LIFE_MAX - FIRE_LIFE_MIN) * math.random()
    -- longer in a small gap: only one fits there, and it would be dark too often
    p.till = clock + life * (if flame_room(c, x, y, z0) < 0.025 then 2 else 1)
end

-- Smoke: soft wisps that rise from the grate, spread and fade. Pictures are not lit by the
-- game, so the grey follows the time of day (else it would glow at night).
local SMOKE = GRILL_LOOK.smoke
local function smoke_pic(rows: { string }): Pic -- 64 x 64, one letter per pixel (base 64 digits)
    local code = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local value: { [number]: number } = {}
    for i = 1, 64 do
        value[string.byte(code, i)] = math.floor((i - 1) * 255 / 63 + 0.5)
    end
    local all = table.concat(rows)
    return new_pic(64, function(x, y)
        return value[string.byte(all, y * 64 + x + 1)]
    end)
end
local SMOKE_PICS = {
    smoke_pic({
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBCCCCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBBBCCDEEEDCBBAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAABCCCCCDDEFGGGGEDCBBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCDDDEEFGHIJJJIHGFDCCBBAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAABBBCCDEEFGHIKLMNNMLKJIGFDCCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACDDEEEEFFGHJLMOPPPPONMLJHGEDCBAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAACEFGGGGGGHIJLNPQRRQQQQPOMKIGEDCBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACEFHIIIIIJKLMOPRSTTSRQQQPOMKIGFDCCBAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAABDFHIJKLLLMNOPRSTUUUTSRRQQPOMKIGFEDCBAAAAAAAAAAAAAAAAAAAAAAAAAAACEGIKLMNOPPQSTUVWWWWVUTSRQQPONKIGFECBAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAADFIKMNPQRSTUVWXYZZZZYXVVTSRQQOMJHGFDCBAAAAAAAAAAAAAAAAAAAAAAAAACEGJLNPRTUWXYZaabccccbaZXVUTSRPNKIGFEDCAAAAAAAA",
        "AAAAAAAAAAAAAAABBDEHKMPRTVXZbcdeeffggfedcaYWVUTQNKIHGFEDBAAAAAAAAAAAAAAAAAAAABBCCEFIKNQSVXaceghiijjjjihfecaYWVUSOLJHGGFDCBAAAAAA",
        "AAAAAAAAAAAABBCDEFGILOQTWYbehjlmnnonmkigfdbaYXVTQNKJHGFECBAAAAAAAAAAAAAAAABBCCDEFGHJLORUWZdgjmoqrssrpmjhfedbaYWUROMKIGFEDCBAAAAA",
        "AAAAAAAAABCDDDEFGHIKMORUXaehlpruvwvtrnkhgfedcaYWTQOLJHFEDCBAAAAAAAAAAAAABCEEEEEFHIJKMPRVYbfjnrvyzzywspmjhgfedcbYVTQNKIGFEDCBAAAA",
        "AAAAAAAABDEFFFGGHIJKMPSVYchlqvz2320xtqoljhgffedbYVSPMKIGFEDBAAAAAAAAAAAACEFGGGHHIIJLMPSVZeinsx26751yuspnljhgggfdaWTQNLJHGFDCBAAA",
        "AAAAAAABCEFGHHHHIIJLNPSWaejouz48+72yvtrpmkihggfdaXUROMLJHFECBAAAAAAAAAABDFGHHHHHHIJLORTXafkpuz49/73zwusqnljhggecZWTQONLJHFECBAAA",
        "AAAAAAACEGHHHHHHHIJMPSVXbfkpuy37973zwusqomjigfdaXVSQOMLKHFECBBAAAAAAAABDFHHHHHGGGIKNQTVYbfkotx14652zxvtrpmkhfdbYWTRPNMLKHFDCBBAA",
        "AAAAABCEGHHHHHGGGIKNQTWYbfjnrvy1331zxvtrpmkhecZXVTRPNMLKHFDCBBAAAAABCCDEGHHHHHHHHIKNQTVYbeimqtwy000yxvtrpmjgdaYWUTRQONLKIGEDBBAA",
        "AABCCDEFGGGGHHHIIJLNQSVXadhkortwxyyxwvtqokhebZYWVUSRPNMKJGFDCBAAABCCDEFGGGGGHHIJJKMNPRUWZcfjmprtuvvvutrpmjfcaZXWVVTSQOMLJHFDCBAA",
        "ABCDEFGHHHHHHIJJKLMNOQSVYbeiloqrsssssrpnlhebZYXWVVUTRPNLKIFDCAAAABCDEFHIIIIIIJJKLLMMOPRUXaeilnopppppponljgdaZYXWVUTSRPNMKIFDBAAA",
        "AABDEGHIJKJJJJKKLLLMNOQTWZdhkmnnnmmmllkigecaZYXWVUTSRPOMKHFDBAAAAABCEFHJKLLLLKKLLLLMMOQSVZcgjkllkkjjiihgedbZYXXWVTSRRQPNKHFDBAAA",
        "AABCDFHJKLMMMMMMLLLMMOPSVYbegiiiihhgfffedbaYXXWVUTSRRQPNKHECBAAAAAABCEGIKMNNONNNMMMMMOQSVXZbdfggggeddddcbaZXWVVUTSRRRRQNKGECBAAA",
        "AAABCDFHJLNOPPOONNNMNOQSVWXYZbdeeedbbbbbaZXWVUTTSRRRRRQNJGDCBAAAAAAABDEGJLNOPPPOONNNNOQSUVVVWYacccbZZZZZYXWVUTSSRRRRRRQMJFDCBAAA",
        "AAAABCEGILNOPPPONNNNNOPQSTTUVWYZZZYXXXXXXWVUTSSRRRRRRQPLIFDCBAAAAAAABCEGIKMNOOONNMMMNNOPPQRSTUVWWWWVVVVVVVUTSSRRRQQQPPNKHFDCAAAA",
        "AAAAACDFHJLMNNMMMMMMMNNNNOPRSTTTTTTTTTTTTTTSRRRQQPPOONLJGEDBAAAAAAAAABCEGIKLLLLLLLMMMMMMMNOPQRRRRRRRRQRRSSSRQQQPPONMMKJHFECBAAAA",
        "AAAAAACDFGIJKKKKLLLMMMMMMMNOOPPPPPPPPPPPQQQQPOONNMLKKIHFEDBAAAAAAAAAAABCDEGHJJJKKKLLMMMMMMMMMNNOOOONNNNNOPPPONMLKKJIHGFECBAAAAAA",
        "AAAAAAAABDEFHIIJJKKLLMMMMLLKKLMNNNNMMLLMNNONMLKJIHHGFEDCBAAAAAAAAAAAAAAAABCEFGHHIJJKLLMMLLKJJKLMMMMLLKKKLMMMLJIHGFFEDCBAAAAAAAAA",
        "AAAAAAAAAABCDEFGGHIJKLLLKKJJJJKKLLLKKJJJJKLKJIGFEDCCBAAAAAAAAAAAAAAAAAAAAAAABCCEFGHIJKKKJJJJJJJJJJKKJIIHIJJJIHFEDCBAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAABDEGHIJJIIIIIJJIIIIJJIHGGHHIHHFEDCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABDFGHIIIHHIIIIIIHHIIHGFFFGGGFEDCBAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAABDEGGHHHHHIIIHHHHHGGFEEEFFFEDCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCEFGGHHHHHHHHGGGFEEDDDEEDDCBAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAABCDEFGGGGGGGGGFFEDDDDDDDCCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCDDEFFFFFFFFEEDDDCCCCCBBAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAABCCDDDEEEEEEDDDDCCCCCBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBCCCDDDDCCCCCCCCBBBAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAABBBCCCCCCCCCBBBBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBBBBBBBBBBBAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBBBBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    }),
    smoke_pic({
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCCCCBBAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCDEFFFEDCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBCCCCDEGHIIHGFECBAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAABDEFFFFEFGIJKLLKJHFECBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCEGHIIIHHHIJLNOOONLJHFECBAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAACEGIJKLLKKKLMOPQRRRQOLJHFECAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACEGJKLMNNOOPPQRSTVVUTRQOLJHFDBAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAABCDFILNOOPQSUUUUVVXYYYWVUTRPMJGECAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCDEHKNPQRSUXZaaaaacdddbaZYXVSOKHFDBAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAABCDEGIMPSTVWZbefggghijjjhgfedbYUPLIGDBAAAAAAAAAAAAAAAAAAAAAAAAABCDEFHKNRUWYadgikmnopqqqponmlkhdZVQMIGDBAAAAAAAA",
        "AAAAAAAAAAAAAAABCDEFGILPTWZcfhjloqtvwwxwvutsrpmidZUPLIFDBAAAAAAAAAAAAAAAAAAAABCCDEFGIKNQUYcfiklnqux012210zxwuspkgbXTPLIFDBAAAAAA",
        "AAAAAAAAAABCCCDEFGHIKMPSVZdhklmorvz3555431zxvsplhdZWSOLIFCAAAAAAAAAAAAAAABDEEEFGHIJLNPRUXaeiklmnqv04677642zxuspmiebYWSOKGDBAAAAA",
        "AAAAAAAABDFGHHIIJKMNQSTVYbfikllmpuz4788752zwurpmifcaYVQMHEBAAAAAAAAAAAABDGIJKLLLMNORTVVWYbeikkjknsz479+9630xusqnjgdaYWRMIEBAAAAA",
        "AAAAAAACFILMOPPOOPRUWYXXYbfikjiilry48++9741ywurolhdaYVRMIEBAAAAAAAAAAACEHKNQSTTSSSVYabaZZbfijihhkqx379+9741zxvtqmhdaXURMIEBAAAAA",
        "AAAAABDFILPSVXXWVWYbeecaacfijihhkpv15788641zywuqmhdZWTQMHEBAAAAAAAAABCEGJMQUYbbbaadfhhfdcdfhiiijmquy1455420yxwtqmhcZVTQMHEBAAAAA",
        "AAAABDFHKNRVZdeffghjlkigfffghikmoqsvy12210ywvusplgcYVSQMIEBAAAAAAAAABDFILOSWaehjklmnonmljiiiilnqrrrsvxzzyxvutrqnjfaWUSPMIEAAAAAA",
        "AAAACEGJMPSXbfjlnpqrsrqqpommnprtusqpruwxwvtrqonkhdZVSQOLHDAAAAAAAAAACEHKNQUYcgknqsuvwwwvuuuuuvwwuronoruvusqonljhebXTQOMJFBAAAAAA",
        "AAAACFHLPSVZdhlortwz11100123320xuqnlmpsttqoljhgdbYVSPMJHDAAAAAAAAAAADFIMQTXaeiloruy145444689973zvqnlmorsrpmjgedaYWTQNKHEBAAAAAAA",
        "AAABDGKNRUYcgjmoruy1466778+/+740xtpnnprsqokhfdbZWVSPMJFCAAAAAAAAAAABEHLOSUYcgkmoqtw0357888886531zxtqqrssrokhecaXVURPLIEBAAAAAAAA",
        "AAABEILPSUYcgjlnprux1468875321110zwutuutrokhebZXVTROLHEBAAAAAAAAAAACFIMPSUXbfikmnqsvy1467630yyz010ywvvvtrnkgdbZWUSQOKGDAAAAAAAAA",
        "AAACEILOSUXadgikmortwz24541zxxz00zyxwvuspmiecaYWUSPNJFBAAAAAAAAAAABCEHKNSUWZbegjlnprtwz1220zyyyzzyxwvusqnjfbZYXWTROLIEAAAAAAAAAA",
        "AABCDFIMQUWXZcehkmoqrtvxzzzzyyyyxxwutsqnkgcZYXXVTQNKHDAAAAAAAAAAAABCDEHKOSVWXadgilmnpqsuwxyyyyxwwvutrpnlhdaXXXWVTQNJGCAAAAAAAAAA",
        "AAABCDFIMQSUWYbehiklmoqrtuwwwwvvutsrpnkiebZXXXXVTQMJFCAAAAAAAAAAAAAABCEGJNQSUWZceghijlnpqstuuuttssrpnkifdaZYYYYWTQMJFCAAAAAAAAAA",
        "AAAAABCEHKNQSVXaceffhikmoqqrrrrrqqpnlifdbaZZZZYWTQMJFCAAAAAAAAAAAAAAAABCEHKOQTWYabcdfgiklnooppppoomlifdbaZZZZZYWTQMJGDAAAAAAAAAA",
        "AAAAAAABDFIMPSUWYabcdeghjklmmmmmmlkigdbZYYYYZYXVSPMJGDBAAAAAAAAAAAAAAAAABDGKNQSVWYZabcdfghijjjjjjihgdbZXXXXXXWVUROMJGEBAAAAAAAAA",
        "AAAAAAAAACEILOQTUWXYZabcdefggggggffdbZXWVVVVVVUSQOLIGEBAAAAAAAAAAAAAAAAAAADFJMORSUVWXYYZabcdddddddcbZXVUUUUTTTSQPNKHFDBAAAAAAAAA",
        "AAAAAAAAAABDGJMPQSTUUVWXXYZZaaaaaaZYXVUTSSSSRRQONLJGECBAAAAAAAAAAAAAAAAAAAACEGJMPQRRSTUUVVVWWXXYYXXWVTSRRRRQQPNMLJHFDBAAAAAAAAAA",
        "AAAAAAAAAAAACEHJMOPPQRRSSTTTTUVVVVUUTSQQPPPPONLKIGFDBAAAAAAAAAAAAAAAAAAAAAAABDFHJLNOOPQQQQQQRRSTTTSSRQPOONNNMLJHGEDBAAAAAAAAAAAA",
        "AAAAAAAAAAAAACDFGIKMNNOOOOPPPPQQQQQQPPONNMLKJIHFEDBAAAAAAAAAAAAAAAAAAAAAAAAAABCDEFHJLMMMNNNNOOOOOOOOONNMLKJIHGFEDCBAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAABBCDFGIJKKLLMMMMMMMMMMMLLKJIHGFEEDCBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABCDEFGHIIJKKKKKKKKKKKJIIHGFEEDDCBBAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAABCDEFFGHHHIIIIIIIHHGGFFEEDDCCBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBCDDEFFFFGGFFFFFFEDDDDCCCBBBAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAABBCCDDDDEEEEEDDDCCBBBBBBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBBCCCCCCCCBBBBBBBBAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAABBBBBBBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    }),
}
local SMOKE_PUFFS = 26
local SMOKE_TIME = 4.5 -- seconds a wisp lasts
local SMOKE_RISE = 0.95 -- metres it rises
type Puff = {
    x: number, y: number, seed: number, from: number, life: number, pic: Pic,
    seen: number, blocked: boolean, -- seen: 0 = behind Jason or a wall, 1 = in full view
    sx: number?, sy: number, size: number, a: number,
}
local puffs: { Puff } = {}
for n = 1, SMOKE_PUFFS do
    puffs[n] = { x = 0, y = 0, seed = n * 7.3, from = 0, life = 0, pic = SMOKE_PICS[n % 2 + 1],
        seen = 0, blocked = false, sy = 0, size = 0, a = 0 }
end
local smoke_next = 0
local smoke_grey, smoke_grey_at = 0.7, -99.0

local function day_light(): number -- 0 = night, 1 = day
    local okh, hour = call("CLOCK::GET_CLOCK_HOURS", "->i32")
    local okm, minute = call("CLOCK::GET_CLOCK_MINUTES", "->i32")
    if not okh or type(hour) ~= "number" then
        return 0.5
    end
    local t = hour + (if okm and type(minute) == "number" then minute / 60 else 0)
    return math.clamp(math.min(t - 5.5, 20.5 - t) / 1.5, 0, 1)
end

local function update_smoke(g: string, f: { V3 }, c: V3, z0: number)
    smoke_next = smoke_next % #puffs + 1
    for n, p in puffs do
        if clock >= p.from + p.life then
            -- the first ones start one after the other
            local first = p.life == 0
            p.from = if first then clock + n / SMOKE_PUFFS * SMOKE_TIME else clock
            p.life = SMOKE_TIME * (0.8 + 0.4 * math.random())
            p.x, p.y = -0.24 + 0.48 * math.random(), -0.08 + 0.2 * math.random()
            p.seen, p.blocked = 1, false
        end
        local age = (clock - p.from) / p.life
        if age > 0 then
            local rise = SMOKE_RISE * age ^ 0.85
            -- drifts more the higher it gets
            local x = p.x + (math.noise(p.seed, clock * 0.25, rise) * 0.35 + 0.10) * age
            local y = p.y + math.noise(clock * 0.25, p.seed, rise) * 0.30 * age
            local z = z0 + 0.03 + rise
            local size = 0.10 + 0.36 * age
            local wx, wy, wz = to_world(f, x, y, z)
            if n == smoke_next then
                p.blocked = lure_hidden(g, wx, wy, wz, 0.05)
            end
            local free = if p.blocked then 0 else math.clamp(room_at(c, x, y, z, body_rods, 1) / (size * 0.3), 0, 1)
            p.seen += (free - p.seen) * 0.25 -- slides, no popping
            local d = math.sqrt((c[1] - x) ^ 2 + (c[2] - y) ^ 2 + (c[3] - z) ^ 2)
            local sx, sy = to_screen(wx, wy, wz)
            -- fades in, out, and right in front of the camera
            p.a = 0.45 * SMOKE * math.min(1, age / 0.15) * (1 - age) ^ 1.1 * p.seen * math.clamp((d - 0.5) / 0.6, 0, 1)
            p.size = size / math.max(d, 0.5)
            p.sx, p.sy = sx, sy or 0
        end
    end
end

-- Grill marks: the side that lay on the bars gets dark stripes, seen once the fish is turned
-- over. They are worked out on the fish itself (its x points out of its side, y to its head,
-- z to its back fin), so they turn with it.
local MARKS = GRILL_LOOK.marks
local MARK_AT = { 0.062, 0.028, -0.006, -0.040, -0.074 } -- metres along the fish, + = towards the head
local MARK_UP = 0.012 -- the body lies a bit more towards the back fin than its middle point
local MARK_REACH = { 0.036, 0.044, 0.045, 0.039, 0.028 } -- how far up and down the side
local BROWN = GRILL_LOOK.brown
type Toast = { x: number, y: number, size: number, a: number }
local lies_since: { [string]: number } = {} -- the fish lies on its other side since then
local toast: { Toast } = {} -- soft brown patches, several on each fish
type Mark = { x: { number }, y: { number }, free: { number }, a: number, w: number, seed: number }
local marks: { Mark } = {}

local fish_frames: { [string]: { { V3 } } } = {}
local fish_frames_at: { [string]: number } = {}
local function fish_frame(e: string): { V3 }?
    local at = fish_frames_at[e]
    if at == nil or clock - at > 0.5 then -- it lies still: twice a second is enough
        fish_frames[e] = read_frame(e) :: any
        fish_frames_at[e] = clock
    end
    return fish_frames[e] :: any
end

local function update_marks(f: { V3 }, c: V3, grilled_side: { [string]: number })
    table.clear(marks)
    table.clear(toast)
    for e, side in grilled_side do
        -- not while it is in the air: the game shows it a bit later than it says where it is,
        -- so the brown was ahead of the fish (Test 22)
        lies_since[e] = lies_since[e] or clock
        local fade = math.clamp((clock - lies_since[e] - 0.08) / 0.5, 0, 1)
        local o = if fade > 0 and (MARKS > 0 or BROWN > 0) then fish_frame(e) else nil
        if o and BROWN > 0 then
            -- brown: patches on a flat grid over the body, from three points on the screen
            local x0, y0, z0 = to_world(o, 0.018 * side, 0, MARK_UP)
            local l = to_grill(f, x0, y0, z0)
            local n = to_grill(f, f[1][1] + o[2][1] * side, f[1][2] + o[2][2] * side, f[1][3] + o[2][3] * side)
            local dx, dy, dz = c[1] - l[1], c[2] - l[2], c[3] - l[3]
            local d = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.3)
            local facing = math.clamp(((dx * n[1] + dy * n[2] + dz * n[3]) / d - 0.25) / 0.45, 0, 1)
            local sx, sy = to_screen(x0, y0, z0)
            local ax, ay = to_screen(to_world(o, 0.018 * side, 0.1, MARK_UP))
            local bx, by = to_screen(to_world(o, 0.018 * side, 0, MARK_UP + 0.05))
            if facing > 0 and sx and sy and ax and ay and bx and by then
                for i = 0, 7 do
                    local along = 0.098 - i * 0.0245 - 0.008
                    local u = (along - 0.02) / 0.15
                    local round = math.sqrt(math.max(0, 1 - u * u)) -- the body is widest in the middle
                    for j = -2, 2 do
                        local v = j / 2 * (0.05 * round - 0.016)
                        local at = to_grill(f, to_world(o, 0.018 * side, along, MARK_UP + v))
                        -- next to a hand or arm the patch gets smaller, so it ends at its edge
                        local room = room_at(c, at[1], at[2], at[3], body_rods, 1)
                        local free = math.clamp(room / 0.006, 0, 1)
                        local small = math.clamp((room + 0.006) / 0.03, 0.3, 1)
                        -- under the warming rack weaker: its bars are in front
                        local ez = c[3] - at[3]
                        if ez > 0 and at[2] + (c[2] - at[2]) * (1.07 - at[3]) / ez > 0.05 then
                            free *= 0.55
                        end
                        local rough = math.noise(i * 0.7, j * 0.9, side * 2.5)
                        table.insert(toast, {
                            x = sx + (ax - sx) * along / 0.1 + (bx - sx) * v / 0.05,
                            y = sy + (ay - sy) * along / 0.1 + (by - sy) * v / 0.05,
                            size = 0.062 * (0.75 + 0.25 * round) / d * small,
                            a = math.clamp(1.45 * BROWN * (0.42 + 0.18 * rough) * (0.35 + 0.65 * round)
                                * (1 - 0.125 * math.abs(j)), 0, 0.9) * facing * free * fade,
                        })
                    end
                end
            end
        end
        if o and MARKS > 0 then
            for i, along in MARK_AT do
                -- the stripe's middle bulges out with the body
                local mx, my, mz = to_world(o, 0.022 * side, along, MARK_UP)
                local l = to_grill(f, mx, my, mz)
                -- only on the side that looks at the camera
                local n = to_grill(f, f[1][1] + o[2][1] * side, f[1][2] + o[2][2] * side, f[1][3] + o[2][3] * side)
                local dx, dy, dz = c[1] - l[1], c[2] - l[2], c[3] - l[3]
                local d = math.sqrt(dx * dx + dy * dy + dz * dz)
                local facing = (dx * n[1] + dy * n[2] + dz * n[3]) / math.max(d, 0.1)
                local seen = fade * math.clamp((facing - 0.15) / 0.3, 0, 1)
                -- the warming rack above the back: its bars are in front of the marks
                local rack = 1.07
                if dz > 0 and l[2] + dy * (rack - l[3]) / dz > 0.05 then
                    seen *= 0.5
                end
                if seen > 0.02 then
                    local m: Mark = { x = {}, y = {}, free = {}, a = seen, w = 1 / math.max(d, 0.3), seed = i * 3.1 }
                    for k = -1, 1 do
                        -- a little slanted, like bars that don't run quite square to the fish
                        local wx, wy, wz = to_world(o, (if k == 0 then 0.022 else 0.013) * side, along + 0.006 * k, MARK_UP + MARK_REACH[i] * k)
                        local sx, sy = to_screen(wx, wy, wz)
                        if sx and sy then
                            table.insert(m.x, sx)
                            table.insert(m.y, sy)
                        end
                    end
                    -- what a hand hides of it, at 7 points
                    for q = -3, 3 do
                        local t = q / 3
                        local at = to_grill(f, to_world(o, (0.022 - 0.009 * t * t) * side, along + 0.006 * t, MARK_UP + MARK_REACH[i] * t))
                        table.insert(m.free, math.clamp((room_at(c, at[1], at[2], at[3], body_rods, 1) - 0.001) / 0.008, 0, 1))
                    end
                    if #m.x == 3 then
                        table.insert(marks, m)
                    end
                end
            end
        end
    end
end

-- The button to press, floating over the fish: Cross / A, or the key without a controller
local BUTTON_CROSS = "Patasnijak_FishBasket_cross.png"
local BUTTON_EMPTY = "Patasnijak_FishBasket_button.png" -- for a letter
local BUTTON_AT = { 0, 0, 1.17 } -- seen from the grill
local PS_MARK = "Patasnijak_FishBasket_ps.png" -- there = PlayStation prompts are set
local ps_mark = false
local ps_looks = 0
local button_at = -9.0 -- when it was last asked for
local button_since = 0.0
local button_x: number? = nil
local button_y = 0.0

show_button = function(): boolean
    local f = frame
    if not hud_alive or f == nil then
        return false
    end
    if clock - button_at > 0.3 then
        button_since = clock
        log("grill: time to turn, controller: " .. tostring(vise.input.pad_type()))
    end
    button_at = clock
    local x, y, z = to_world(f, BUTTON_AT[1], BUTTON_AT[2], BUTTON_AT[3])
    local sx, sy = to_screen(x, y, z)
    button_x, button_y = sx, sy or 0
    return true
end

local function text_px(x: number, y: number, text: string, px: number, r: number, g: number, b: number, a: number, weight: number, align: number)
    if vise.ui.draw_text_px then
        vise.ui.draw_text_px(x, y, text, px, r, g, b, a, weight, align)
    else -- before VISE 0.9.5: one size only
        vise.ui.draw_text(if align == 1 then x - px * 0.3 else x, y, text, r, g, b, a)
    end
end

local function draw_button(w: number, h: number)
    -- a few looks for the mark while the grill burns (nothing to see: almost clear, 1 pixel)
    if not ps_mark and ps_looks < 5 then
        ps_looks += 1
        ps_mark = vise.ui.draw_image(PS_MARK, 0, 0, 1, 1, 0, 0, 0, 0.01)
    end
    local bx = button_x
    if bx == nil or button_at ~= clock then
        return
    end
    local t = clock - button_since
    local a = math.min(1, t / 0.25)
    -- pops in, then breathes a little
    local size = h * 0.046 * (0.7 + 0.3 * a) * (1 + 0.05 * math.sin(t * 5))
    local x, y = bx * w, button_y * h
    local pad = vise.input.pad_connected()
    local letter = if not pad then TURN_KEYS.key
        elseif TURN_BUTTON == "A" or (TURN_BUTTON ~= "X" and not ps_mark and vise.input.pad_type() == "xbox") then "A"
        else nil
    draw_pic(if letter then BUTTON_EMPTY else BUTTON_CROSS, x - size / 2, y - size / 2, size, size, 1, 1, 1, a)
    local px = h * 0.024
    if letter then
        text_px(x, y - px * 0.6, letter, px, 0.04, 0.04, 0.04, a, 2, 1)
    end
    local label = tr("turn_label")
    local tx, ty = x + size * 0.68, y - px * 0.6
    text_px(tx + 1.5, ty + 1.5, label, px, 0, 0, 0, a * 0.8, 1, 0)
    text_px(tx, ty, label, px, 1, 1, 1, a, 1, 0)
end

-- how long the fire takes per tick and per picture, for the log
local cost_n, cost_ms, cost_hud_n, cost_hud_ms = 0, 0.0, 0, 0.0
fire_cost = function(ms: number?): string?
    if ms then
        cost_n, cost_ms = cost_n + 1, cost_ms + ms
        return nil
    end
    local text = string.format("%.1f ms per tick, drawing %.1f ms per picture", cost_ms / math.max(cost_n, 1), cost_hud_ms / math.max(cost_hud_n, 1))
    cost_n, cost_ms, cost_hud_n, cost_hud_ms = 0, 0, 0, 0
    return text
end

update_flames = function(g: string, grate_z: number, fish: { string }, fish_total: number, turning: boolean, grilled_side: { [string]: number })
    if g ~= fire_grill then
        fire_grill, fire_since, frame, body_bones = g, clock, nil, nil
        table.clear(fish_rods)
        table.clear(fish_seen)
        table.clear(fish_looks)
        table.clear(rods_of)
        table.clear(fish_len)
        table.clear(lies_since)
        table.clear(fish_frames_at)
        burning = false
        fire_lit = clock
        for _, p in spots do
            p.till = 0
        end
        for _, p in puffs do
            p.life = 0
        end
    end
    fire_at = clock
    want_drawing()
    for _, p in spots do
        p.sx = nil
    end
    for _, p in puffs do
        p.sx = nil
    end
    table.clear(marks)
    table.clear(toast)
    ready_pic(dot)
    ready_pic(SMOKE_PICS[1])
    ready_pic(SMOKE_PICS[2])
    if frame == nil or clock - frame_at > 1 then
        frame, frame_at = read_frame(g), clock
    end
    local f = frame
    local okc, wx, wy, wz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if f == nil or not okc or type(wx) ~= "number" then
        return
    end
    -- the fire catches once the fish lie still and we know where they are
    if #fish < fish_total and clock - fire_since < 12 then
        return
    end
    if turning then
        turning_until = clock + 0.5
    end
    local moving = clock < turning_until
    -- (afterwards now and then: does one slump?)
    follow_wait = if moving then 0 else follow_wait + 1
    if #fish > 0 and (moving or (next(grilled_side) ~= nil and follow_wait >= 5)) then
        follow_wait = 0
        -- they are being turned over: follow them, one fish per tick
        fish_follow = fish_follow % #fish + 1
        local e = fish[fish_follow]
        rods_of[e] = read_fish(f, e, true) or rods_of[e]
        gather_rods(fish)
    end
    local waiting = false
    for n, e in fish do
        fish_seen[e] = fish_seen[e] or clock
        local looks = fish_looks[e] or 0
        waiting = waiting or looks == 0
        if clock - fish_seen[e] > (if looks == 0 then 0.6 elseif looks == 1 then 3 else math.huge) then
            fish_looks[e] = looks + 1
            local rods = read_fish(f, e)
            if rods == nil and rods_of[e] == nil then
                log("grill: the bones of fish " .. n .. " can't be read, using a usual size")
                local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
                if ok and type(x) == "number" then
                    local l = to_grill(f, x, y, z)
                    rods = { { a = { l[1] - 0.09, l[2], l[3] }, b = { l[1] + 0.09, l[2], l[3] }, r = 0.055 } }
                end
            end
            rods_of[e] = rods or rods_of[e]
            gather_rods(fish)
            break -- one per tick
        end
    end
    if waiting and not burning then
        fire_lit = clock
        return
    end
    burning = true
    local ped = player()
    if ped then
        read_body(f, ped)
    end
    local z0 = grate_z - 0.01
    local c = to_grill(f, wx, wy, wz)
    -- only what comes near the line from the camera to the grate can hide something
    for i = #body_rods, 1, -1 do
        if room_at(c, 0, 0, grate_z, { body_rods[i] }, 1) > 0.7 then
            table.remove(body_rods, i)
        end
    end
    fire_d = math.max(math.sqrt(c[1] ^ 2 + c[2] ^ 2 + (c[3] - z0) ^ 2), 0.3)
    if clock - smoke_grey_at > 2 then
        smoke_grey, smoke_grey_at = 0.26 + 0.5 * day_light(), clock
    end
    update_marks(f, c, grilled_side)
    if SMOKE > 0 then
        update_smoke(g, f, c, z0)
    end
    look_at_cells(c, z0, 14)
    -- up to two burnt out flames per tick start again elsewhere
    local moved = 0
    for _, p in spots do
        if clock >= p.till and moved < 2 then
            moved += 1
            move_spot(p, c, z0)
        end
    end
    -- in turn: is anything else solid in front of one (the lid, a wall, another person)
    fire_next = fire_next % #spots + 1
    local q = spots[fire_next]
    if q.till > clock then
        local x, y, z = to_world(f, q.x, q.y, z0)
        q.blocked = lure_hidden(g, x, y, z, 0.03)
    end
    local grow = math.clamp((clock - fire_lit) / 2, 0, 1) -- the fire catches slowly
    local up_done = false
    for _, p in spots do
        if p.till > clock and not p.blocked then
            p.room = flame_room(c, p.x, p.y, z0)
            if p.room > 0 then
                -- slow: swells and sinks; fast: flickers; life: catches and burns out
                local slow = math.noise(clock * 0.8 + p.seed, p.seed, 0.5)
                local fast = math.noise(clock * 8 + p.seed, p.seed * 0.3, 0.7)
                p.life = math.min(1, (clock - p.from) / 0.3, (p.till - clock) / 0.6)
                p.f = math.clamp(0.55 + slow * 1.1 + fast * 0.5, 0, 1) * grow * p.life
                local x, y, z = to_world(f, p.x, p.y, z0)
                local sx, sy = to_screen(x, y, z)
                p.sx, p.sy = sx, sy or 0
                if sx and sy and not up_done then
                    local tx, ty = to_screen(x, y, z + 0.1)
                    if tx and ty then
                        up_x, up_y, up_done = (tx - sx) * 10, (ty - sy) * 10, true
                    end
                end
            end
        end
    end
end

pcall(vise.ui.on_hud, function()
    if fire_at ~= clock then
        return -- no grill burns
    end
    local t0 = vise.perf.now_ms()
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then
        return
    end
    local m = h * 1.07 / fire_d -- pixels per metre at that distance (about 50 degrees of view)
    local ux, uy = up_x * w, up_y * h
    local function puff(x: number, y: number, pw: number, ph: number, green: number, blue: number, a: number)
        paint(dot, x - pw / 2, y - ph / 2, pw, ph, 1, green, blue, a)
    end
    -- browned skin; darker in the evening and at night, or it would glow
    local lit = smoke_grey / 0.76
    for _, b in toast do
        local size = b.size * h * 1.07
        paint(dot, b.x * w - size / 2, b.y * h - size / 2, size, size, 0.44 * lit, 0.20 * lit, 0.05 * lit, b.a)
    end
    -- grill marks: a row of small soft dark dots each, uneven like the real thing
    for _, k in marks do
        for q = -7, 7 do
            local t = q / 7
            local a, b, d = t * (t - 1) / 2, 1 - t * t, t * (t + 1) / 2
            local x = (k.x[1] * a + k.x[2] * b + k.x[3] * d) * w
            local y = (k.y[1] * a + k.y[2] * b + k.y[3] * d) * h
            local pos = 1 + (t + 1) * 3
            local n = math.min(math.floor(pos), 6)
            local free = k.free[n] + (k.free[n + 1] - k.free[n]) * (pos - n)
            local rough = math.noise(q * 0.45, k.seed, 0.5)
            local size = 0.019 * k.w * h * 1.07 * (1 - 0.35 * t * t + 0.4 * rough)
            paint(dot, x - size / 2, y - size / 2, size, size, 0.10, 0.045, 0.015,
                math.clamp(MARKS * k.a * (0.75 - 0.35 * t * t + 0.5 * rough), 0, 1) * free)
        end
    end
    for i, p in spots do
        local sx = p.sx
        if sx then
            local x, y, f = sx * w, p.sy * h, p.f
            -- embers under the bars; smaller near a fish or an arm, so they don't shine over it
            local fit_in = math.clamp(p.room / 0.045, 0.35, 1) * math.clamp(p.room / 0.008, 0, 1)
            puff(x, y, m * 0.1 * fit_in, m * 0.07 * fit_in, 0.22, 0.02, 0.14 * p.life + 0.24 * f)
            local slim = math.clamp(p.room / 0.015, 0, 1)
            if f > 0.15 and slim > 0.3 then
                for k = 0, 4 do
                    local age = (clock * (1.7 + 0.25 * (i % 3)) + p.seed + k * 0.2) % 1
                    local rise = FIRE_HEIGHT * f * age
                    local sway = 0.007 * slim * math.sin(clock * 9 + i * 3 + k * 2.2 + age * 4) * age
                    local size = m * 0.026 * (1 - 0.65 * age) * (0.7 + 0.4 * f) * slim
                    puff(x + m * sway + ux * rise, y + uy * rise, size, size * 1.25,
                        0.72 - 0.55 * age, 0.25 * (1 - age) ^ 2,
                        0.6 * f * (1 - age) ^ 0.7 * math.min(1, age / 0.12))
                end
            end
        end
    end
    -- now and then a spark flies up
    for k = 1, 2 do
        local t = clock / 1.1 + k * 0.5
        local n = math.floor(t)
        local p = spots[(n * 31 + k * 11) % #spots + 1]
        local sx = p.sx
        if sx and (n * 17 + k * 5) % 7 < 3 then
            local age = t - n
            local side = math.sin(n * 2.3 + k) * 0.04 * age
            local size = math.max(m * 0.006 * (1 - age * 0.5), 1.5)
            puff(sx * w + m * side + ux * 0.14 * age, p.sy * h + uy * 0.14 * age, size, size, 0.6, 0.15, 0.9 * (1 - age))
        end
    end
    for n, p in puffs do
        local sx = p.sx
        if sx and p.a > 0.004 then
            -- sizes as shares of the distance: see m above
            local pw = p.size * h * 1.07 * (0.9 + 0.2 * math.sin(p.seed))
            local ph = p.size * h * 1.07 * (1.1 + 0.2 * math.cos(p.seed))
            paint(p.pic, sx * w - pw / 2, p.sy * h - ph / 2, pw, ph, smoke_grey, smoke_grey, smoke_grey * 1.03, p.a)
        end
    end
    draw_button(w, h)
    cost_hud_n, cost_hud_ms = cost_hud_n + 1, cost_hud_ms + vise.perf.now_ms() - t0
end)
end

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
        log("basket full: " .. c.species.en .. " not kept")
        return
    end
    local fish, weighed = make_fish(c.species)
    table.insert(basket, fish)
    save()
    end_catch()
    if DELETE_KEPT_FISH then
        delete_entity(c.entity)
    end
    if COOLER and #basket < BASKET_SIZE and vise.storage.get("first_catch_hint") == nil then
        -- once ever: where the cooler is (players of 1.4 looked for it)
        vise.storage.set("first_catch_hint", "1")
        log("first catch: cooler explained")
        notify(tr("kept_title"), tr("first_catch", name_of(fish), #basket, BASKET_SIZE), 4)
    else
        notify(tr("kept_title"), describe(fish) .. tr("in_basket", #basket, BASKET_SIZE))
    end
    log("kept: " .. describe(fish) .. (if weighed then " (weighed)" else " (estimated)"))
end

-- ---------------------------------------------------------------------------
-- Cooler box
-- ---------------------------------------------------------------------------

local COOLER_HASH = "0x8D6C48D6F5825D37" -- prop_am_coolbox_03a (closed; as wide as the game's carry box) -- vise-validate: model-hash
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
    local held = c.held
    if held and exists(held) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", held, false, false)
        delete_object(held)
    end
    c.held = nil
    if c.mode == "taking" or c.mode == "carried" then
        c.mode = "ground"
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

-- set in the carrying part: puts a (re)made box back into the hands or the car
local on_box_found: (CoolerBox) -> () = function(_c) end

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
            -- the lid is a loose piece: keep it on (VISE 0.9.5: the lid swung open while carried)
            call("VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", h, false)
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, c.h)
            c.grounded = 20 -- the ground may not be loaded yet: try for a few seconds
            if c.mode ~= "ground" then
                on_box_found(c)
                return
            end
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
    local c: CoolerBox = { x = x, y = y, z = z, h = h, fish = {}, box = nil, asked = false, wait = 0, prompt = nil, shown = {}, next_slot = 0, release = false, grounded = 0,
        mode = "ground", car = nil, spot = nil, car_wait = 0, shut_at = nil }
    return c
end

-- Moves the cooler's fish into the basket, as many as fit. Returns how many.
local function empty_cooler(c: CoolerBox, no_limit: boolean?): number
    local moved = 0
    while #c.fish > 0 and (no_limit or #basket < BASKET_SIZE) do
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
    -- 1.4: the basket comes first (Jason has it on him); the cooler is for when it is full
    if #basket < BASKET_SIZE then
        keep_fish()
        return
    end
    if cooler and (cooler.mode == "car" or cooler.mode == "taking") then
        -- the cooler is in the car (or just being taken): no room for this one
        keep_fish()
        return
    end
    local px, py, pz = coords(ped)
    local box = cooler
    local first = box == nil
    if box and box.mode == "ground" and px and dist2(box.x, box.y, box.z, px, py, pz) > COOLER_NEW_RANGE * COOLER_NEW_RANGE then
        -- caught somewhere else: the cooler (with its fish) comes along and stands behind you
        cooler_leave_world()
        local moved = new_cooler(ped)
        if moved then
            box.x, box.y, box.z, box.h = moved.x, moved.y, moved.z, moved.h
        end
        log(string.format("cooler from before moved here (%d fish)", #box.fish))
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
    local hide = true -- the cooler is closed: every fish goes in out of sight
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
    if first then
        notify(tr("cooler_title"), tr("cooler_started", BASKET_SIZE), 3)
    end
    log("into the cooler: " .. describe(fish) .. (if weighed then " (weighed)" else " (estimated)"))
end

local cooler_check = 0.0

local pick_up_cooler: () -> ()
local put_down_cooler: (string) -> ()
local update_carry: (CoolerBox, string, number) -> ()
local put_away_empty: () -> ()
local allow_gestures: (string, boolean) -> ()
local hands_full: (string) -> boolean
local cooler_marker: (string?, number) -> () -- on the map; nil = remove it
local carry_quiet = { until_t = 0.0 } -- after each cooler action no new prompt for a moment

-- ---------------------------------------------------------------------------
-- Carrying the cooler and the car's trunk
-- ---------------------------------------------------------------------------
-- Found in game (Carry Test 0.22): the box hangs in front of the belly, turned
-- across, and the game's own arm IK reaches both hands to its handles. Any arm
-- animation of our own stops Jason from walking, the IK does not.
do
-- Found in game (Carry Test 0.29-0.41): the game's own carry system holds a box
-- with both hands and lets Jason walk with it. Its "put down box" scenario puts its
-- box straight into his hands; stopped at once, he keeps carrying it. The cooler
-- rides on that box (which is a bit smaller, so it is hidden inside). The game's own
-- square button puts it down again; the box then goes away and the cooler stands.
local IN_CAR_Z = -0.15                       -- the smaller cooler (1.4) sat 15 cm too high in a truck bed (Test 46)
local TRUNK_REACH = 2.8                       -- metres from the trunk for the prompt
local TRUNK_DOOR = 5
local SCEN_BOX_IN_HANDS = 0x3B0545B0           -- carry_putdown_box_1: starts with the box in the hands
local TAKE_WAIT = 4.0                         -- seconds the box may take to come
local ON_BOX_Z, ON_BOX_TURN = -0.05, math.pi  -- the cooler on the carried box (Carry Test 0.39)

local function signed32(n: number): number
    return if n >= 2147483648 then n - 4294967296 else n
end

hands_full = function(ped: string): boolean
    local ok, w = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
    return ok and is_entity(w) and exists(w)
end

local function cannot_carry(ped: string): boolean
    local ok1, veh = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    local ok2, swim = call("PED::IS_PED_SWIMMING", "h->b", ped)
    local ok3, rag = call("PED::IS_PED_RAGDOLL", "h->b", ped)
    local ok4, dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    return (ok1 and veh == true) or (ok2 and swim == true) or (ok3 and rag == true) or (ok4 and dead == true)
end

allow_gestures = function(_ped: string, _on: boolean)
    -- the game's own carrying needs nothing of ours any more (kept for older callers)
end

-- The car straight ahead, else the nearest one (some parked cars are only found the first way).
local probe_hit, probe_pos, probe_normal, probe_entity = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local PROBES = { { 0, 3.5, 0.0 }, { 0, 3.5, -0.4 }, { -2.2, 2.8, -0.2 }, { 2.2, 2.8, -0.2 }, { -3.5, 0.5, -0.2 }, { 3.5, 0.5, -0.2 } }
local function car_near(ped: string): string?
    for _, pr in PROBES do
        local ok1, fx, fy, fz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, 0, pr[3])
        local ok2, tx, ty, tz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, pr[1], pr[2], pr[3])
        if ok1 and ok2 and type(fx) == "number" and type(tx) == "number" then
            local okp, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
                fx, fy, fz, tx, ty, tz, 2, ped, 7)
            if okp and type(probe) == "number" and probe ~= 0 then
                buffer.writei32(probe_hit, 0, 0)
                local okr, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
                    probe, probe_hit, probe_pos, probe_normal, probe_entity, false)
                if okr and state == 2 and buffer.readi32(probe_hit, 0) ~= 0 then
                    local e = buffer.tostring(probe_entity)
                    if is_entity(e) and exists(e) then
                        return e
                    end
                end
            end
        end
    end
    local x, y, z = coords(ped)
    if x == nil then
        return nil
    end
    for _, flags in { 70, 127 } do
        local ok, v = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", x, y, z, 6.0, "0x0000000000000000", flags)
        if ok and is_entity(v) and exists(v) then
            return v
        end
    end
    return nil
end

-- Where the cooler goes in a car (car space), from the trunk hinge and the car's size.
-- nil = no trunk (no "boot" bone).
local dims_min, dims_max = buffer.create(16), buffer.create(16)
local function trunk_spot(v: string): { x: number, y: number, z: number, lid: boolean, rear: number }?
    local okb, bi = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", v, signed32(vise.joaat("boot")))
    if not okb or type(bi) ~= "number" or bi < 0 then
        return nil
    end
    local okp, wx, wy, wz = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", v, bi)
    if not okp or type(wx) ~= "number" then
        return nil
    end
    local okl, bx, by, bz = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", v, wx, wy, wz)
    if not okl or type(by) ~= "number" then
        return nil
    end
    local ymin: number? = nil
    local okm, model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", v)
    if okm and type(model) == "string" and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, dims_min, dims_max) then
        local y0 = buffer.readf32(dims_min, 4)
        if y0 < -0.5 then -- a real car is longer than that
            ymin = y0
        end
    end
    if ymin ~= nil and by - ymin < 0.6 then
        -- hinge low at the back (pickup tailgate): the bed is in front of it
        return { x = 0, y = by + 0.85, z = bz + 0.20 + IN_CAR_Z, lid = false, rear = ymin + 0.30 }
    end
    -- hinge high in front (a lid): the trunk is behind it and lower
    local back = if ymin ~= nil then ymin + 0.45 else by - 0.5
    local rear = if ymin ~= nil then ymin + 0.30 else by - 0.6
    return { x = 0, y = (by + back) / 2, z = bz - 0.40 + IN_CAR_Z, lid = true, rear = rear }
end

-- How far the trunk is open (0 = shut, 1 = open). The player opens it with the game's own "Open".
local function trunk_open(v: string): boolean
    local ok, r = call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", v, TRUNK_DOOR)
    return ok and type(r) == "number" and r > 0.5
end

local function spot_world(v: string, sp: { x: number, y: number, z: number, lid: boolean, rear: number }): (number?, number, number)
    -- at the back edge of the trunk, where you stand: easy to find (Test 7: inside it was hard)
    local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", v, sp.x, sp.rear, sp.z + 0.25)
    if ok and type(x) == "number" then
        return x, y, z
    end
    return nil, 0, 0
end

-- after each cooler action no new prompt for a moment (one press = one action)

local function drop_prompt(c: CoolerBox)
    if c.prompt then
        pcall(c.prompt.remove, c.prompt)
        c.prompt = nil
    end
end

-- The fish lying in the box are only shown on the ground; carried or in a car they are data.
local function clear_shown(c: CoolerBox)
    for _, sh in c.shown do
        in_cooler[sh.e] = nil
        if exists(sh.e) then
            delete_entity(sh.e)
        end
    end
    c.shown = {}
end

local function attach_in_car(c: CoolerBox, hide: boolean)
    local box, v, sp = c.box, c.car, c.spot
    if box == nil or v == nil or sp == nil then
        return
    end
    call("ENTITY::DETACH_ENTITY", "h,b,b->", box, false, false)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, false, false)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, box, v, -1,
        sp.x, sp.y, sp.z, 0, 0, math.pi / 2, false, false, false, false, 2)
    -- under a closed lid it would show through: only a pickup bed shows it
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, not (hide and sp.lid))
end

-- the box the game holds in his hands right now (nil = none)
local function box_in_hands(ped: string): string?
    local ok, e = call("PED::_GET_FIRST_ENTITY_PED_IS_CARRYING", "h->h", ped)
    if ok and is_entity(e) and exists(e) then
        return e
    end
    return nil
end

local function in_right_hand(ped: string): string?
    local ok, e = call("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "h->h", ped)
    if ok and is_entity(e) and exists(e) then
        return e
    end
    return nil
end

local function seat_on_box(c: CoolerBox)
    local box, held = c.box, c.held
    if box == nil or held == nil then
        return
    end
    call("ENTITY::DETACH_ENTITY", "h,b,b->", box, false, false)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, false)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, true)
    call("VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", box, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, false, false)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, box, held, -1,
        0, 0, ON_BOX_Z, 0, 0, ON_BOX_TURN, false, false, false, false, 2)
end

local function forget_held(c: CoolerBox)
    local held = c.held
    c.held = nil
    if held and exists(held) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", held, false, false)
        delete_object(held)
    end
end

-- the cooler stands on the ground at x, y, z
local function stand_cooler(c: CoolerBox, x: number, y: number, z: number, h: number)
    c.mode = "ground"
    c.x, c.y, c.z, c.h = x, y, z, h
    local box = c.box
    if box and exists(box) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", box, false, false)
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", box, x, y, z, false, false, false, 0.0)
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", box, h)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, true, true)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, true)
        c.grounded = 20
    end
end

local function heading_deg(h: string): number
    local ok, v = call("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
    return if ok and type(v) == "number" then v else 0
end

-- Our "carry cooler": the game's scenario puts its box into his hands (see update_carry).
local function start_taking(c: CoolerBox, ped: string, from: string)
    drop_prompt(c)
    clear_shown(c)
    c.take_from, c.take_t = from, clock
    c.mode = "taking"
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->",
        ped, SCEN_BOX_IN_HANDS, -1, true, 0, heading_deg(ped), false)
end

pick_up_cooler = function()
    carry_quiet.until_t = clock + 1.0
    local c, ped = cooler, player()
    if c == nil or ped == nil or c.box == nil or c.mode ~= "ground" or hands_full(ped) or cannot_carry(ped) then
        return
    end
    start_taking(c, ped, "ground")
    log(string.format("cooler: taking it (%d fish)", #c.fish))
end

-- Our own put-down (key or controller): the game lets go of its box, update_carry does the rest.
put_down_cooler = function(ped: string)
    carry_quiet.until_t = clock + 1.0
    local c = cooler
    if c == nil or c.mode ~= "carried" then
        return
    end
    local held = c.held
    if held and exists(held) then
        call("PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", held, false, false)
    end
    log("cooler: put down (own button)")
end

-- the box is no longer in his hands: the cooler stands where the box went down
local function let_go(c: CoolerBox, ped: string)
    local held = c.held
    local x, y, z = nil, 0, 0
    if held and exists(held) then
        local ok, bx, by, bz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", held, true)
        if ok and type(bx) == "number" then
            x, y, z = bx, by, bz
        end
    end
    local px, py, pz = coords(ped)
    if x == nil or (px and dist2(x :: number, y, z, px, py, pz) > 4 * 4) then
        -- no sensible place from the box: in front of his feet
        local ok, fx, fy, fz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, 0.75, -0.9)
        if ok and type(fx) == "number" then
            x, y, z = fx, fy, fz
        end
    end
    forget_held(c)
    if x == nil then
        x, y, z = c.x, c.y, c.z
    end
    stand_cooler(c, x :: number, y, z, heading_deg(ped) + 90)
    save()
    log("cooler: put down")
end

local function load_into_car(ped: string, v: string)
    carry_quiet.until_t = clock + 1.0
    local c = cooler
    if c == nil or c.mode ~= "carried" then
        return
    end
    local sp = trunk_spot(v)
    if sp == nil then
        notify(tr("cooler_title"), tr("cooler_no_trunk"))
        return
    end
    drop_prompt(c)
    c.mode, c.car, c.spot, c.car_wait = "car", v, sp, 0
    c.car_model = model_of(v)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true) -- the car stays while the cooler is in it
    attach_in_car(c, false)
    local held = c.held
    if held and exists(held) then
        call("PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", held, false, false)
    end
    forget_held(c)
    local cx, cy, cz = coords(v)
    if cx then
        c.x, c.y, c.z = cx, cy, cz
    end
    save()
    log(string.format("cooler: into the car (%s, %d fish)", if sp.lid then "trunk lid" else "tailgate", #c.fish))
end

local function take_out_of_car()
    carry_quiet.until_t = clock + 1.0
    local c, ped = cooler, player()
    if c == nil or ped == nil or c.mode ~= "car" or c.box == nil or hands_full(ped) then
        return
    end
    start_taking(c, ped, "car")
    log("cooler: taking it out of the car")
end

on_box_found = function(c: CoolerBox)
    if c.mode == "car" then
        attach_in_car(c, true)
    elseif c.mode == "carried" and c.held and exists(c.held :: string) then
        seat_on_box(c)
    end
end

-- An empty carried cooler: Jason puts it away (Test 8: he still held it after selling everything).
put_away_empty = function()
    local c = cooler
    if c == nil or c.mode ~= "carried" or #c.fish > 0 then
        return
    end
    local held = c.held
    if held and exists(held) then
        call("PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", held, false, false)
    end
    forget_held(c)
    cooler_leave_world()
    cooler = nil
    save()
    log("cooler: empty, put away")
end

local carry_check = 0.0
local car_seek = 0.0
local car_saved_at: { x: number, y: number }? = nil

-- The car with the cooler is gone (or not found after loading): the cooler and
-- all its fish stand behind Jason instead.
local function cooler_out_of_lost_car(c: CoolerBox, ped: string)
    cooler_leave_world()
    local m = new_cooler(ped)
    if m then
        c.x, c.y, c.z, c.h = m.x, m.y, m.z, m.h
    end
    c.mode, c.car, c.spot, c.car_wait = "ground", nil, nil, 0
    save()
    notify(tr("cooler_title"), tr("cooler_car_gone", #c.fish))
end
local near_car: string? = nil
local unload_reach = false

local function trunk_key(): boolean
    return vise.input.pad_just_pressed(TRUNK_KEYS.pad) or vise.input.just_pressed(TRUNK_KEYS.key)
end

-- Runs instead of the ground part of update_cooler while the box is taken, carried or in a car.
update_carry = function(c: CoolerBox, ped: string, dt: number)
    if c.shut_at ~= nil and clock >= c.shut_at then
        c.shut_at = nil
        local v = c.car
        if v and exists(v) then
            call("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", v, TRUNK_DOOR, false)
            if c.mode == "car" then
                attach_in_car(c, true)
            end
        end
    end
    if c.mode == "taking" then
        local e = box_in_hands(ped)
        if e then
            -- stop the scenario before it puts the box down: he keeps carrying it
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
            c.held = e
            c.mode = "carried"
            if c.take_from == "car" then
                c.car, c.spot = nil, nil
                save()
            end
            seat_on_box(c)
            log(string.format("cooler: carried (box in the hands after %.2f s)", clock - (c.take_t or clock)))
        elseif clock - (c.take_t or clock) > TAKE_WAIT then
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
            c.mode = if c.take_from == "car" then "car" else "ground"
            log("cooler: the game gave no box to carry")
        end
        return
    end
    if c.mode == "carried" then
        local box, held = c.box, c.held
        if box == nil or not exists(box) then
            -- the cooler went missing: a new one is put down where we stand
            forget_held(c)
            c.mode, c.box, c.asked, c.wait = "ground", nil, false, 0
            local x, y, z = coords(ped)
            if x then
                c.x, c.y, c.z = x, y, z - 0.9
            end
            return
        end
        local carrying = held ~= nil and box_in_hands(ped) == held
        local putting_down = held ~= nil and not carrying and in_right_hand(ped) == held
        if not carrying and not putting_down then
            let_go(c, ped)
            return
        end
        -- the game sometimes lets go of what hangs on its box: put the cooler back on it
        local oka, att = call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", box, held)
        if oka and att ~= true then
            seat_on_box(c)
        end
        if putting_down then
            return
        end
        if cannot_carry(ped) or hands_full(ped) then
            put_down_cooler(ped)
            return
        end
        local x, y, z = coords(ped)
        if x then
            c.x, c.y, c.z = x, y, z
        end
        local at_car = near_car
        if at_car and trunk_key() and clock >= carry_quiet.until_t and not GameUI.is_menu_open() then
            load_into_car(ped, at_car)
            return
        end
        -- a car's trunk in front of you: "load cooler"
        carry_check -= dt
        if carry_check <= 0 then
            carry_check = 0.3
            local v = car_near(ped)
            local sp = if v then trunk_spot(v) else nil
            local reach = false
            if v and sp then
                local tx, ty, tz = spot_world(v, sp)
                reach = tx ~= nil and dist2(tx, ty, tz, x or 0, y, z) < TRUNK_REACH * TRUNK_REACH
                reach = reach and clock >= carry_quiet.until_t and trunk_open(v :: string)
                if reach and (v ~= near_car or c.prompt == nil or not c.prompt:exists()) then
                    drop_prompt(c)
                    local car = v
                    c.prompt = GameUI.prompt_at(tx :: number, ty, tz + 0.3, tr("cooler_load_prompt"), function()
                        local p = player()
                        if p then
                            load_into_car(p, car)
                        end
                    end)
                end
            end
            if not reach then
                drop_prompt(c)
            end
            if reach and near_car == nil then
                line_message(tr("trunk_load_line"), 3000)
            end
            near_car = if reach then v else nil
        end
        return
    end
    -- in a car
    local v = c.car
    if v == nil then
        -- after loading a save: find the car again (Test 49: the cooler stayed invisible)
        car_seek -= dt
        if car_seek > 0 then
            return
        end
        car_seek = 0.5
        local px, py, pz = coords(ped)
        local near = px ~= nil and dist2(c.x, c.y, c.z, px, py, pz) <= 60 * 60
        local found: string? = nil
        local how = ""
        -- the car Jason drove last, if it is the same model (it may stand elsewhere now)
        for _, name in { "PLAYER::GET_PLAYERS_LAST_VEHICLE", "VEHICLE::GET_LAST_DRIVEN_VEHICLE" } do
            local ok, h = call(name, "->h")
            if ok and is_entity(h) and exists(h) then
                local same = if c.car_model then model_of(h) == c.car_model else true -- (a save from before: no model)
                local hx, hy, hz = coords(h)
                local here = hx ~= nil and dist2(c.x, c.y, c.z, hx, hy, hz) <= 10 * 10
                if same or here then
                    found, how = h, "last driven"
                    break
                end
            end
        end
        if found == nil and px and c.car_model then
            -- the same model close to Jason (after loading, his car often stands next to him)
            for _, flags in { 70, 127 } do
                local ok, h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", px, py, pz, 25.0, "0x0000000000000000", flags)
                if ok and is_entity(h) and exists(h) and model_of(h) == c.car_model then
                    found, how = h, "same model nearby"
                    break
                end
            end
        end
        if found == nil and near then
            for _, flags in { 70, 127 } do
                local ok, h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", c.x, c.y, c.z, 4.0, "0x0000000000000000", flags)
                if ok and is_entity(h) and exists(h) and (c.car_model == nil or model_of(h) == c.car_model) then
                    found, how = h, "where it stood"
                    break
                end
            end
        end
        local sp = if found then trunk_spot(found) else nil
        if found and sp then
            c.car, c.spot, c.car_wait = found, sp, 0
            c.car_model = model_of(found)
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", found, true, true)
            log("cooler: car from the save found (" .. how .. ")")
        else
            -- not found within 15 s (near or far): it stands behind Jason, so it never stays
            -- invisible with its fish (Test 56)
            c.car_wait += 0.5
            if c.car_wait > 15 then
                -- no car there: the cooler with all its fish stands behind Jason (none get lost)
                cooler_out_of_lost_car(c, ped)
                log(string.format("cooler: car from the save not found, the cooler (%d fish) is behind you", #c.fish))
            end
        end
        return
    end
    if not exists(v) then
        -- gone for a moment while a save loads: wait 2 s before believing it
        c.car_wait += dt
        if c.car_wait < 2 then
            return
        end
        cooler_out_of_lost_car(c, ped)
        log(string.format("cooler: the car is gone, the cooler (%d fish) is behind you", #c.fish))
        return
    end
    c.car_wait = 0
    local cx, cy, cz = coords(v)
    if cx then
        c.x, c.y, c.z = cx, cy, cz
        local last = car_saved_at
        if last == nil or (cx - last.x) ^ 2 + (cy - last.y) ^ 2 > 50 * 50 then
            car_saved_at = { x = cx, y = cy }
            save()
        end
    end
    local box = c.box
    if box == nil then
        -- (again) in the world: the box is made next to the car and put in
        if not c.asked then
            local sp = c.spot
            if sp then
                local tx, ty, tz = spot_world(v, sp)
                if tx then
                    c.x, c.y, c.z = tx, ty, tz
                end
            end
            ask_for_box(c)
        end
        find_box(c, dt)
        return
    end
    -- "take out cooler" at the trunk, on foot and with free hands
    if unload_reach and trunk_key() and clock >= carry_quiet.until_t and not GameUI.is_menu_open() then
        unload_reach = false
        take_out_of_car()
        return
    end
    carry_check -= dt
    if carry_check > 0 then
        return
    end
    carry_check = 0.3
    local sp = c.spot
    if sp and sp.lid then
        -- under a closed lid it would show through
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, trunk_open(v))
    end
    local px, py, pz = coords(ped)
    local reach = false
    if sp and px then
        local tx, ty, tz = spot_world(v, sp)
        reach = tx ~= nil and dist2(tx, ty, tz, px, py, pz) < TRUNK_REACH * TRUNK_REACH and not cannot_carry(ped)
            and not hands_full(ped)
            and clock >= carry_quiet.until_t and trunk_open(v)
        if reach and (c.prompt == nil or not c.prompt:exists()) then
            c.prompt = GameUI.prompt_at(tx :: number, ty, tz + 0.3, tr("cooler_unload_prompt"), take_out_of_car)
        end
    end
    if not reach then
        drop_prompt(c)
    end
    if reach and not unload_reach then
        line_message(tr("trunk_unload_line"), 3000)
    end
    unload_reach = reach
end
end

-- At the cooler, interact opens a little menu: carry it, or take fish out into the basket.
local function open_cooler_menu()
    local ped = player()
    if COOLER_CARRY and ped and hands_full(ped) and not GameUI.is_menu_open() then
        notify(tr("cooler_title"), tr(if lure_state() then "cooler_rod_line" else "cooler_hands_line"))
        log("cooler: hands full, no menu")
        carry_quiet.until_t = clock + 1.0
        return
    end
    local c = cooler
    if c == nil or c.mode ~= "ground" or GameUI.is_menu_open() then
        return
    end
    carry_quiet.until_t = clock + 1.0
    local ok, err = ask({
        title = tr("cooler_title"),
        body = fit(tr("cooler_menu_body", #c.fish, #basket, BASKET_SIZE)),
        options = { tr("row_cooler_carry"), tr("row_cooler_take_fish"), tr("row_cancel") },
        on_select = function(index)
            local cb = cooler
            if cb == nil then
                return
            end
            if index == 1 then
                pick_up_cooler()
            elseif index == 2 then
                local moved = empty_cooler(cb)
                if moved == 0 then
                    notify(tr("cooler_title"), tr("full_body", BASKET_SIZE))
                    return
                end
                notify(tr("cooler_title"), tr("cooler_to_basket", moved))
                log(string.format("cooler: %d fish taken out into the basket", moved))
                if #cb.fish == 0 then
                    cooler_leave_world()
                    cooler = nil
                    log("cooler: empty, put away")
                end
                save()
            end
        end,
    })
    if not ok then
        log("cooler menu did not open: " .. tostring(err))
    end
end

-- Where did I leave it? After loading a save the cooler stands where it stood when you saved.
type Marker = { id: number, x: number, y: number, z: number, car: string? }
local marker: Marker? = nil
local marker_check = 0.0
local marker_failed = false
cooler_marker = function(ped: string?, dt: number)
    marker_check -= dt
    if ped ~= nil and marker_check > 0 then
        return
    end
    marker_check = 0.5
    local c = cooler
    local m = marker
    local want = false
    local car: string? = nil
    if COOLER_BLIP and ped ~= nil and c ~= nil and (c.mode == "ground" or c.mode == "car") then
        car = if c.mode == "car" and c.car and exists(c.car) then c.car else nil
        local x, y, z = c.x, c.y, c.z
        if car then
            local vx, vy, vz = coords(car)
            if vx then
                x, y, z = vx, vy, vz
            end
        end
        local px, py, pz = coords(ped)
        -- not while you stand next to it
        local far = if m then 6 else 10
        want = px ~= nil and dist2(x, y, z, px, py, pz) > far * far
    end
    if m and (not want or c == nil or m.car ~= car or (car == nil and dist2(m.x, m.y, m.z, c.x, c.y, c.z) > 1)) then
        GameUI.remove_blip(m.id)
        marker, m = nil, nil
    end
    if want and c and m == nil and not marker_failed then
        local id, err = GameUI.blip(if car
            then { entity = car, text = tr("blip_cooler") }
            else { coords = { x = c.x, y = c.y, z = c.z }, text = tr("blip_cooler") })
        if id == nil then
            marker_failed = true -- don't try again
            log("no map marker for the cooler: " .. tostring(err))
        else
            marker = { id = id, x = c.x, y = c.y, z = c.z, car = car }
        end
    end
end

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
    if c.mode ~= "ground" then
        update_carry(c, ped, dt)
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
    -- (also with the rod in his hand: pressing it then says to put it away; not while the line
    -- is out or he holds a catch)
    local near = d2 < 2.5 * 2.5 and catch == nil and lure_state() ~= "water"
    local live = c.prompt ~= nil and c.prompt:exists()
    if near and not live and clock >= carry_quiet.until_t then
        if COOLER_CARRY then
            c.prompt = GameUI.prompt_at(c.x, c.y, c.z + 0.6, tr("cooler_prompt_menu"), open_cooler_menu)
        else
            c.prompt = GameUI.prompt_at(c.x, c.y, c.z + 0.6, tr("cooler_prompt"), take_cooler)
        end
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
    local prompt, err = GameUI.prompt_on(entity, if not COOLER then tr("prompt_keep") elseif #basket < BASKET_SIZE then tr("basket_put_prompt") else tr("cooler_put_prompt"), { x = 0, y = 0, z = 0.4 }, function()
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
    temp: boolean?, -- "Grill here": for now only, not saved
    -- a grill spot's covered grill and coal bag (1.4)
    lid: string?, lid_t: number?, lid_failed: boolean?,
    tx: number?, ty: number?, -- the grill's front looks at this point (where you stood)
    lh: number?, -- the heading orient() gave the covered grill
    coal: string?, coal_t: number?, coal_at: { x: number, y: number, z: number }?,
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
        -- "c,x,y,z[,fx,fy]" = grill spot (its front looks at fx,fy); "s,x,y,z" or "x,y,z"
        -- (older version) = fish buyer
        local k, x, y, z, rest = string.match(entry, "^(%a?),?(%-?[%d.]+),(%-?[%d.]+),(%-?[%d.]+)(.*)$")
        if x then
            local kind = if k == "c" then "cook" else "sell"
            local fx, fy = string.match(rest or "", "^,(%-?[%d.]+),(%-?[%d.]+)$")
            table.insert(shops, { name = own_name(kind), kind = kind, x = tonumber(x) :: number,
                y = tonumber(y) :: number, z = tonumber(z) :: number, prompt = nil, own = true,
                tx = tonumber(fx), ty = tonumber(fy) })
        end
    end
end

local function save_own_spots()
    local parts = {}
    for _, s in shops do
        if s.own then
            local h = if s.kind == "cook" and s.tx and s.ty then string.format(",%.2f,%.2f", s.tx, s.ty) else ""
            table.insert(parts, string.format("%s,%.2f,%.2f,%.2f%s", if s.kind == "cook" then "c" else "s", s.x, s.y, s.z, h))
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
-- Where the buyer takes the fish from: the basket or the cooler (chosen in open_shop).
local sell_from = "basket"

local function sell_source(): { Fish }
    local c = cooler
    if sell_from == "cooler" and c then
        return c.fish
    end
    return basket
end

-- What the buyer you are at pays for a fish (the guarded one pays more).
local buyer = {
    bonus = 1,
    guarded_factor = function(): number
        return GUARDED.bonus
    end,
    update_stealth = function(ped: string, dt: number) end,
}

local function buyer_price(f: Fish): number
    return math.floor(price_of(f) * buyer.bonus + 0.5)
end

-- Unseen at the guarded buyer? Watches for violence around it.
do
    local loud_at = -math.huge -- when there was violence last
    local watching = false -- the game answered, so "unseen" can be trusted
    local wait = 0.0
    local gen = save_gen

    local function yes(name: string, ped: string): boolean
        local ok, r = call(name, "h->b", ped)
        return ok and r == true
    end

    buyer.update_stealth = function(ped: string, dt: number)
        if save_gen ~= gen then
            gen = save_gen
            loud_at = -math.huge -- another save was loaded: nobody there knows you
        end
        local place = nil
        for _, s in SHOPS do
            if s.name == "Palmer Fisheries" then
                place = s
            end
        end
        local x, y, z = coords(ped)
        if place == nil or x == nil or (x - place.x) ^ 2 + (y - place.y) ^ 2 > GUARDED.range ^ 2 then
            return
        end
        local why: string? = nil
        if yes("PED::IS_PED_SHOOTING", ped) then
            why = "shot"
        end
        wait -= dt
        if wait <= 0 then
            wait = 0.25
            local ok, n = call("PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS", "h,v3,f32,i32->i32", ped, x, y, z, 150.0, 0)
            watching = ok and type(n) == "number"
            if watching and n > 0 then
                why = why or (n .. " fighting you")
            end
            if yes("PED::IS_PED_IN_MELEE_COMBAT", ped) then
                why = why or "melee"
            end
            local okw, stars = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
            if okw and type(stars) == "number" and stars > 0 then
                why = why or "wanted"
            end
        end
        if why then
            if clock - loud_at > GUARDED.reset then
                log("Palmer: no longer unseen (" .. why .. ")")
                if GUARDED.unseen > GUARDED.bonus and basket_value(is_raw) > 0 then
                    line_message(tr("stealth_lost", (GUARDED.bonus - 1) * 100 + 0.5), 5000)
                end
            end
            loud_at = clock
        end
    end

    buyer.guarded_factor = function(): number
        return if watching and clock - loud_at > GUARDED.reset then math.max(GUARDED.unseen, GUARDED.bonus) else GUARDED.bonus
    end
end

local function source_value(filter: (Fish) -> boolean): (number, number)
    local total, count = 0, 0
    for _, f in sell_source() do
        if filter(f) then
            total += buyer_price(f)
            count += 1
        end
    end
    return total, count
end

local function sell_fish(list: { Fish }, what: string, quiet: boolean?): boolean
    local total = 0
    for _, f in list do
        total += buyer_price(f)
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
    for _, f in sell_source() do
        if not sold[f] then
            table.insert(keep, f)
        end
    end
    local c = cooler
    if sell_from == "cooler" and c then
        c.fish = keep
    else
        basket = keep
    end
    earned += total
    save()
    if not quiet then
        notify(tr("shop_title"), tr("sold_body", what, #list, total, balance, #keep))
    end
    log(string.format("sold: %d fish, $%d (wallet: $%d)", #list, total, balance))
    return true
end

local function fish_where(filter: (Fish) -> boolean): { Fish }
    local list = {}
    for _, f in sell_source() do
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

local function pick_fish(title: string, body: string, list: { Fish }, last_row: string, on_pick: (Fish) -> (), on_leave: (() -> ())?, on_back: (() -> ())?, selling: boolean?)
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
        table.insert(rows, row_text(list[i], if selling then buyer_price(list[i]) else nil))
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
        on_cancel = on_back or on_leave, -- O: one menu back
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
            add_cash(0), #sell_source()))
    end
    single_count, single_total = 0, 0
end

local open_sell_menu: (Shop, string?) -> ()
local open_shop: (Shop) -> ()

local function open_sell_single(shop: Shop, last: string?)
    local raw = fish_where(is_raw)
    if #raw == 0 then
        finish_sell_single()
        return
    end
    local body = (if last then last .. " · " else "") .. tr("which_sell") .. " " .. wallet_text()
    pick_fish(shop.name, body, raw, tr("done"), function(f)
        local price = buyer_price(f)
        if sell_fish({ f }, tr("what_single"), true) then
            single_count += 1
            single_total += price
            open_sell_single(shop, tr("sold_one", name_of(f), price))
        else
            finish_sell_single()
        end
    end, finish_sell_single, function()
        -- O: back to the buyer's menu; what was sold goes into its text
        local sold = if single_count > 0
            then tr("sold_body", tr("what_single"), single_count, single_total, add_cash(0), #sell_source())
            else nil
        single_count, single_total = 0, 0
        open_sell_menu(shop, sold)
    end, true)
end

-- The buyer's own menu for one source (basket or cooler).
open_sell_menu = function(shop: Shop, before: string?)
    local all_total, raw_count = source_value(is_raw)
    if raw_count == 0 then
        if before then
            notify(shop.name, before)
        else
            notify(shop.name, if sell_from == "cooler" then tr("shop_no_cooler") else tr("shop_basket_empty"))
        end
        return
    end
    local common_total, common_count = source_value(is_common)
    -- Menu rows stay fixed (VISE keeps every row text); prices go in the hint.
    local ok, err = ask({
        title = shop.name,
        body = fit((if before then before .. " · " else "")
            .. tr("shop_body", raw_count, all_total, common_count, common_total, wallet_text())),
        options = {
            tr("row_pick"),
            tr("row_sell_all"),
            { text = tr("row_sell_common"), enabled = common_count > 0 },
            tr("row_cancel"),
        },
        on_cancel = function()
            open_shop(shop) -- O: back to "basket or cooler"
        end,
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

-- Is the cooler here to sell from? Carried, or standing within COOLER_NEAR_GRILL.
local function cooler_at_hand(c: CoolerBox): boolean
    if c.mode == "carried" then
        return true
    end
    if c.mode ~= "ground" then
        return false
    end
    local ped = player()
    if ped == nil then
        return false
    end
    local px, py, pz = coords(ped)
    return px ~= nil and (c.x - px) ^ 2 + (c.y - py) ^ 2 + (c.z - pz) ^ 2 <= COOLER_NEAR_GRILL ^ 2
end

-- Says why the cooler can't be sold from, or returns true when it is here.
local function cooler_here_for(shop: Shop): boolean
    local c = cooler
    if c == nil or #c.fish == 0 then
        notify(shop.name, tr("shop_no_cooler"))
    elseif c.mode == "car" then
        notify(shop.name, tr("shop_cooler_in_car", #c.fish))
    elseif not cooler_at_hand(c) then
        notify(shop.name, tr("shop_cooler_away", #c.fish))
    else
        return true
    end
    return false
end

local function sell_from_cooler(shop: Shop)
    if cooler_here_for(shop) then
        sell_from = "cooler"
        open_sell_menu(shop)
    end
end

-- Every raw fish from the basket and the cooler at once.
local function sell_both(shop: Shop)
    if not cooler_here_for(shop) then
        return
    end
    local count, total = 0, 0
    for _, from in { "basket", "cooler" } do
        sell_from = from
        local list = fish_where(is_raw)
        if #list > 0 then
            local value = source_value(is_raw)
            if not sell_fish(list, tr("what_both"), true) then
                break
            end
            count += #list
            total += value
        end
    end
    sell_from = "basket"
    if count > 0 then
        local c = cooler
        local left = #basket + (if c then #c.fish else 0)
        notify(tr("shop_title"), tr("sold_body", tr("what_both"), count, total, add_cash(0), left))
    end
end

open_shop = function(shop: Shop)
    if GameUI.is_menu_open() then
        return
    end
    sell_from = "basket"
    buyer.bonus = if shop.name == "Palmer Fisheries" then buyer.guarded_factor() else 1
    local basket_total, basket_raw = source_value(is_raw)
    local c = cooler
    local in_cooler_count = if c then #c.fish else 0
    if basket_raw == 0 and in_cooler_count == 0 then
        notify(shop.name, if #basket == 0 then tr("shop_empty") else tr("shop_only_grilled"))
        return
    end
    -- always choose where from, so you know what you sell (Test 54)
    local cooler_total = 0
    if c then
        for _, f in c.fish do
            cooler_total += buyer_price(f)
        end
    end
    local ok, err = ask({
        title = shop.name,
        body = fit((if buyer.bonus > 1
            then tr(if buyer.bonus > GUARDED.bonus then "shop_stealth" else "shop_bonus", (buyer.bonus - 1) * 100 + 0.5)
            else "")
            .. tr("shop_from_body", basket_raw, basket_total, in_cooler_count, cooler_total, wallet_text())),
        options = {
            tr("row_from_basket"),
            tr("row_from_cooler"),
            tr("row_from_both"),
            tr("row_cancel"),
        },
        on_select = function(index)
            if index == 1 then
                sell_from = "basket"
                open_sell_menu(shop)
            elseif index == 2 then
                sell_from_cooler(shop)
            elseif index == 3 then
                sell_both(shop)
            end
        end,
    })
    if not ok then
        log("source menu did not open: " .. tostring(err))
    end
end

-- ---------------------------------------------------------------------------
-- Grilling, eating, nausea
-- ---------------------------------------------------------------------------

-- What the character is doing: grilling, eating or vomiting (a game scenario).
type Action = { kind: string, ends: number, x: number, y: number, z: number, fish: { Fish }, start_at: number?, seconds: number, turned: boolean? }
local action: Action? = nil
local basket_menu: () -> ()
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

local function play_scenario(ped: string, scenario: number, heading: number?)
    local ok, h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if heading == nil then
        heading = if ok and type(h) == "number" then h else 0.0
    end
    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->",
        ped, scenario, -1, true, 0, heading, false)
end

local function stop_scenario(ped: string)
    -- (CLEAR_PED_TASKS left the grilling going on after the grill was shut, Test 24/28)
    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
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

-- 1.4: grilling for real (Grill Test 0.11). At every grill spot (and where you say
-- "Grill here") a covered gas grill stands, a bag of charcoal beside it. At the grill,
-- interact ("START GRILL") lets you pick the fish; the cover comes off (the open grill
-- takes its place), Jason steps in front of it and cooks with the game's own "flat-top
-- meat" scenario, and the fish lie on the grate: made as peds (a fish is an animal in
-- the game), put on the grate at once, killed there and rolled onto their side.
local grill_show_start: (string, { Fish }, Shop?) -> ()
local cook_scenario_heading: () -> number?

local grill_show_stop: () -> ()
local grill_show_update: () -> ()
local grill_turn: (boolean) -> boolean -- turns the fish over; true = only ask if they can be turned
local spot_grills_update: (string) -> ()
local spot_grill_remove: (Shop) -> ()
do
local GRILL_OPEN = "0xB60B26AE0328AAEC"  -- prop_am_bbq_08a (lid open) -- vise-validate: model-hash
local GRILL_SHUT = "0xB966D8C6DBBAA916"  -- prop_am_bbq_08b (covered) -- vise-validate: model-hash
local COAL_BAG = "0x7771A82575EA2ED3"    -- prop_am_charcoal_bbq_fireking_01a -- vise-validate: model-hash
local FADE = 0.6                         -- seconds for the cover to come off / go back on
-- Which way is front (the knobs) on both grill models: +1 = their +Y. Headings are not
-- worked out by formula any more (Tests 15-22 turned round and round): orient() tries
-- the possible headings and keeps the one whose front really points at the target.
local FRONT = -1 -- (Test 23: with +1 both grills showed you their back)
local place_jason = false -- step Jason up to the open grill when it appears
local open_heading: number? = nil
-- The cooking scenario ignores the heading it is given (Test 29: A/B/C all alike) and
-- shifts Jason a bit to his right: so he steps in this far to his left of the middle.
local JASON_SIDE = -0.1 -- (Test 31, standing straight: -0.45 was too far left)
-- Jason's heading: the open grill's (whose -Y front looks at him, so he looks along its
-- +Y) + JASON_TURN. Turning him to face the grill's middle skewed him (Test 28-30).
local JASON_TURN = 0
local GRILL_DIST = 0.6                   -- Jason stands this far in front (Grill Test 0.7: 1/4)
local GRATE_Z = 0.95                     -- the grate, above the grill's foot
local FISH_ROLL = { 0, math.pi / 2, math.pi / 2 } -- on its side (Grill Test 0.11: 1/3)
local TURN_SECONDS = 0.42                -- how long one fish takes to turn over
local TURN_GAP = 0.18                    -- the next one starts this much later
local TURN_LIFT = 0.09                   -- metres it is lifted for that
local GRILL_SHOW_MAX = 3                 -- fish on the grate at most
-- shown on the grate: Yellowtail Snapper (Test 43; the mackerel was too long for three)
local GRILL_FISH = "0x16F688DD327AB1AF" -- vise-validate: model-hash
-- where they lie (grill frame; y > 0 = towards the back, z above the grate)
-- A triangle as drawn in Test 38: one at the back in the middle, two in front left and
-- right. (A mackerel was too long for it, Test 39-42: a shorter fish is shown.)
local GRATE_SLOTS = {
    { x = 0, y = 0.1, z = 0, rz = math.pi / 2 },      -- back, middle (lay right in Test 38)
    { x = -0.2, y = -0.03, z = 0, rz = math.pi / 2 },  -- front left (Test 43: 4 cm more to the left)
    { x = 0.12, y = -0.03, z = 0, rz = math.pi / 2 },  -- front right
}
local GRILL_LOAD = 60.0                  -- the covered grill stands while you are this close
local NO_ONE = string.rep("\0", 16)

type Show = {
    grill: string?, lid: string?,
    want: { x: number, y: number, z: number, tx: number, ty: number, t: number }?,
    models: { string }, fish: { string }, fish_t: number, fade_t: number?,
    turned: boolean?,
    gone: { [string]: number }, -- replaced fish, to remove at this time
    twins: { [number]: string }, twin_t: number?, twin_n: number?, swapped: number?,
    down: { [string]: number }, -- the side on the grate before turning
    marks: { [string]: number }, -- which side of each fish has grill marks (1 or -1)
    check_t: number?, tries: number?, -- after turning: do they really lie flat?
    turned_n: number?, -- this many lie on their other side
    swap: number?, swap_t: number?, -- this fish is replaced by a new one
    turn_t: number?, -- since when the fish are being turned over
}
local show: Show? = nil
-- after grilling: the open grill fades out, the cover fades back in
local closing: { grill: string?, lid: string?, t: number }? = nil

local function alpha(h: string?, a: number)
    if h and exists(h) then
        call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, math.clamp(math.floor(a), 0, 255), false)
    end
end

local function find_object(model: string, x: number, y: number, z: number, r: number): string?
    local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, r, model, 0, false)
    if ok and is_entity(h) and exists(h) then
        return h
    end
    return nil
end

local function remove(h: string?)
    if h and exists(h) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
        delete_entity(h)
        if exists(h) then
            delete_object(h) -- objects: the old grill stayed after a reload (Test 28)
        end
    end
end

-- grills and coal bags left over at a spot (e.g. from before a reload)
local function clear_leftovers(x: number, y: number, z: number)
    for _, model in { GRILL_SHUT, GRILL_OPEN, COAL_BAG } do
        for _ = 1, 4 do
            local old = find_object(model, x, y, z, 2.5)
            if old == nil then
                break
            end
            remove(old)
        end
    end
end

-- the grill's front (its +Y) turned towards the point px, py (radians, like the game)
-- Turns e so that its local axis (0, axis, 0) points at tx, ty. Checked on the entity
-- itself, so it does not matter how the game counts headings.
local function orient(e: string, tx: number, ty: number, axis: number): number?
    local ok, ex, ey = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
    if not ok or type(ex) ~= "number" then
        return nil
    end
    local dx, dy = tx - ex, ty - ey
    local dl = math.sqrt(dx * dx + dy * dy)
    if dl < 0.01 then
        return nil
    end
    local base = math.atan2(-dx, dy)
    local best, best_h = -2, base
    for _, h in { base, -base, base + math.pi, math.pi - base } do
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, h)
        local oko, ox, oy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, axis, 0)
        if oko and type(ox) == "number" then
            local vx, vy = ox - ex, oy - ey
            local vl = math.sqrt(vx * vx + vy * vy)
            local dot = if vl > 0 then (vx * dx + vy * dy) / (vl * dl) else -2
            if dot > best then
                best, best_h = dot, h
            end
        end
    end
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, best_h)
    return best_h
end

-- Covered grills at the grill spots near you; gone again when you are far away.
spot_grills_update = function(ped: string)
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    for _, sp in shops do
        if sp.kind == "cook" then
            local d2 = (sp.x - px) ^ 2 + (sp.y - py) ^ 2
            if d2 < GRILL_LOAD * GRILL_LOAD then
                if sp.tx == nil then
                    sp.tx, sp.ty = px, py -- a fixed spot: it looks at where you come from
                end
                if sp.lid == nil and sp.lid_t == nil and not sp.lid_failed then
                    clear_leftovers(sp.x, sp.y, sp.z)
                    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GRILL_SHUT, sp.x, sp.y, sp.z, false)
                    sp.lid_t = clock
                elseif sp.lid == nil and sp.lid_t then
                    local g = find_object(GRILL_SHUT, sp.x, sp.y, sp.z, 3.0)
                    if g then
                        sp.lid, sp.lid_t = g, nil
                        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g, true, true)
                        call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", g, false, false)
                        sp.lh = orient(g, sp.tx :: number, sp.ty :: number, FRONT)
                        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", g, true)
                        -- the coal bag at the grill's side (Jason's right when he cooks)
                        local okc, cx, cy, cz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, -0.8 * FRONT, 0.0, 0)
                        if okc and type(cx) == "number" then
                            call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", COAL_BAG, cx, cy, cz, false)
                            sp.coal_t = clock
                            sp.coal_at = { x = cx, y = cy, z = cz }
                        end
                    elseif clock - sp.lid_t > 6 then
                        sp.lid_t, sp.lid_failed = nil, true
                        log("grill: no covered grill at " .. sp.name)
                    end
                end
                local ca = sp.coal_at
                if ca and sp.coal == nil and sp.coal_t then
                    local c = find_object(COAL_BAG, ca.x, ca.y, ca.z, 2.0)
                    if c then
                        sp.coal, sp.coal_t = c, nil
                        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", c, true, true)
                        call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", c, false, false)
                        orient(c, sp.tx :: number, sp.ty :: number, 1)
                    elseif clock - sp.coal_t > 6 then
                        sp.coal_t = nil
                    end
                end
            elseif d2 > (GRILL_LOAD + 20) ^ 2 and (sp.lid or sp.coal) then
                spot_grill_remove(sp)
            end
        end
    end
end

spot_grill_remove = function(sp: Shop)
    remove(sp.lid)
    remove(sp.coal)
    sp.lid, sp.coal, sp.lid_t, sp.coal_t, sp.coal_at, sp.lh = nil, nil, nil, nil, nil, nil
end

grill_show_start = function(ped: string, fish: { Fish }, spot: Shop?)
    grill_show_stop()
    place_jason = false
    open_heading = nil
    -- always the same fish on the grate, whatever was caught: a big barracuda or a
    -- colourful parrotfish looked silly there (Test 40)
    local models = {}
    for _ = 1, math.min(#fish, GRILL_SHOW_MAX) do
        table.insert(models, GRILL_FISH)
    end
    local lid = if spot then spot.lid else nil
    local x, y, z, tx, ty
    if lid and exists(lid) and spot and spot.tx and spot.ty then
        -- the cover comes off: the open grill takes the covered one's place, same front
        local ok
        ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", lid, true)
        if not ok or type(x) ~= "number" then
            return
        end
        tx, ty = spot.tx, spot.ty
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", lid, false, false)
        -- Jason steps up to the OPEN grill once it stands (grill_show_update): the
        -- covered model is built differently, measuring from it put him at the side (Test 27)
        place_jason = true
    else
        -- no covered grill (it did not come): the open one right in front of Jason
        local ok
        ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, GRILL_DIST, -0.95)
        if not ok or type(x) ~= "number" then
            return
        end
        tx, ty = coords(ped)
        lid = nil
    end
    show = { want = { x = x, y = y, z = z, tx = tx or x, ty = ty or y, t = clock }, lid = lid, models = models, fish = {}, fish_t = 0, marks = {}, down = {}, twins = {}, gone = {} }
    -- (no covered grill: Jason stays as he stands)
    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GRILL_OPEN, x, y, z, false)
end

cook_scenario_heading = function(): number?
    return nil -- (ignored by the scenario anyway)
end

grill_show_stop = function()
    local sh = show
    show = nil
    if sh == nil then
        return
    end
    for _, f in sh.fish do
        remove(f)
    end
    for _, f in sh.twins do
        remove(f)
    end
    for f in sh.gone do
        remove(f)
    end
    local cl = closing
    if cl then
        remove(cl.grill)
    end
    -- the cover goes back on (faded in), the open grill fades out
    closing = { grill = sh.grill, lid = sh.lid, t = clock }
    local lid = sh.lid
    if lid and exists(lid) then
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", lid, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", lid, true, true)
        alpha(lid, 0)
    end
end

-- Puts fish n on the grate. k = 0: as it was laid down, 1: turned over, between: in the air,
-- rolling about its own length.
local function lay_fish(sh: Show, g: string, n: number, k: number, e: string?)
    local f = e or sh.fish[n]
    local slot = if #sh.models == 1 then { x = 0, y = 0, z = 0, rz = FISH_ROLL[3] } else (GRATE_SLOTS[n] or GRATE_SLOTS[1])
    -- 3 degrees short of flat: at exactly 90 the game can't tell head from tail, and some
    -- lay the other way round
    local roll = FISH_ROLL[2] * 0.967 * (1 - 2 * k)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, f, g, -1,
        slot.x, slot.y * -FRONT, GRATE_Z + slot.z + TURN_LIFT * math.sin(k * math.pi),
        FISH_ROLL[1], roll, slot.rz, false, false, false, false, 2)
    if k > 0 then
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", f, true)
    end
end

-- which way the fish's right side points: up (1) or down (-1); only for the log
local function fish_side(f: string): number
    local ok, _, _, z0 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", f, 0, 0, 0)
    local ok2, _, _, z1 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", f, 1, 0, 0)
    return if ok and ok2 and type(z0) == "number" and type(z1) == "number" then z1 - z0 else 0
end

grill_turn = function(only_ask: boolean): boolean
    local sh = show
    if sh == nil or sh.grill == nil or sh.turn_t or sh.turned or #sh.fish == 0 or #sh.fish < #sh.models then
        return false
    end
    if not only_ask then
        sh.turn_t = clock
        local limp = 0
        for _, f in sh.fish do
            sh.down[f] = if fish_side(f) < 0 then 1 else -1 -- the side that looks down
            local ok, yes = call("PED::IS_PED_RAGDOLL", "h->b", f)
            if ok and yes == true then
                limp += 1
            else
                call("PED::SET_PED_CAN_RAGDOLL", "h,b->", f, false)
            end
        end
        log(string.format("grill: turning %d fish, %d of them limp", #sh.fish, limp))
    end
    return true
end

-- Fish that were turned over started to twitch or slumped now and then (Tests 18-24), freshly
-- laid ones never did. So each one has a twin that already lies there on its other side,
-- invisible, and takes its place the moment the turned one touches the grate.
local function swap_in_twin(sh: Show, n: number)
    local twin = sh.twins[n]
    if twin == nil or not exists(twin) then
        return
    end
    sh.twins[n] = nil
    if math.abs(fish_side(twin)) < 0.9 then
        log("grill: twin " .. n .. " does not lie flat, keeping the turned fish")
        remove(twin)
        return
    end
    local old = sh.fish[n]
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", twin, true)
    sh.fish[n] = twin
    sh.marks[old] = nil
    sh.marks[twin] = if fish_side(twin) < 0 then -1 else 1 -- the side that looks up
    sh.swapped = (sh.swapped or 0) + 1
    sh.gone[old] = clock + 0.1 -- a moment later, so there is never a picture without a fish
end

-- Do the heads of both fish point the same way? (true when it can't be told)
local function same_way(a: string, b: string): boolean
    local v = {}
    for _, e in { a, b } do
        for _, along in { 0, 1 } do
            local ok, x, y = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, along, 0)
            if not ok or type(x) ~= "number" then
                return true
            end
            table.insert(v, x)
            table.insert(v, y)
        end
    end
    return (v[3] - v[1]) * (v[7] - v[5]) + (v[4] - v[2]) * (v[8] - v[6]) > -0.5
end

local function turn_update(sh: Show, g: string)
    local t = sh.turn_t
    if t == nil then
        return
    end
    local done = true
    for n, f in sh.fish do
        -- one after the other
        local k = math.clamp((clock - t - (n - 1) * TURN_GAP) / TURN_SECONDS, 0, 1)
        -- starts and ends softly; not touched any more once it lies
        local twin = sh.twins[n]
        if k > 0 and twin and exists(f) and exists(twin) and not same_way(f, twin) then
            -- once in a while the game turns the fish end for end in the air (Test 25)
            log(string.format("grill: fish %d looked the wrong way at %.2f, its twin takes over", n, k))
            sh.turned_n = math.max(sh.turned_n or 0, n)
            swap_in_twin(sh, n)
        elseif k > 0 and (sh.turned_n or 0) < n and exists(f) then
            lay_fish(sh, g, n, k * k * (3 - 2 * k))
            if k >= 1 then
                sh.turned_n = n
                sh.marks[f] = sh.down[f]
                swap_in_twin(sh, n)
            end
        end
        done = done and k >= 1
    end
    if done then
        sh.turn_t, sh.turned = nil, true
        sh.check_t, sh.tries = clock + 0.3, 0
        log(string.format("grill: %d fish turned over, %d by their twin", #sh.fish, sh.swapped or 0))
    end
end

-- the fish nearest to the point where new ones appear that is not one of ours
local function new_fish(sh: Show, gx: number, gy: number, gz: number, up: number?, reach: number?): string?
    local out = buffer.create(16)
    local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
        gx, gy, gz + (up or 1.2), reach or 1.5, true, true, out, false, false, false, false)
    local f = if ok and found == true then buffer.readstring(out, 0, 16) else nil
    if f == nil or f == NO_ONE or f == player() or table.find(sh.fish, f) or not exists(f) then
        return nil
    end
    for _, e in sh.twins do
        if e == f then
            return nil
        end
    end
    if in_cooler[f] then
        return nil
    end
    return f
end

local function settle_fish(f: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", f, true, true)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", f, false, false)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", f, true)
end

local function finish_fish(f: string)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", f, true)
    call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", f, 0, NO_ONE, false, false)
end

-- After turning: one fish stood on its tail (Test 18). Each one is looked at; a crooked one
-- is laid down again, and if that does not help a new fish takes its place.
local function check_turned(sh: Show, g: string)
    local swap = sh.swap
    if swap then
        local _, gx, gy, gz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", g, true)
        if type(gx) ~= "number" then
            return
        end
        if sh.swap_t == nil then
            call("VISE::_CREATE_PED", "u64,v3,f32->i32", GRILL_FISH, gx, gy, gz + 1.2, 0.0)
            sh.swap_t = clock
            return
        end
        local f = new_fish(sh, gx, gy, gz)
        if f then
            local old = sh.fish[swap]
            sh.fish[swap] = f
            settle_fish(f)
            lay_fish(sh, g, swap, 1)
            finish_fish(f)
            sh.marks[old] = nil
            remove(old)
            sh.marks[f] = if fish_side(f) < 0 then -1 else 1 -- the side that looks up now
            sh.swap, sh.swap_t = nil, nil
            sh.check_t = clock + 0.4
            log("grill: a new fish took the place of number " .. swap)
        elseif clock - sh.swap_t > 4 then
            log("grill: no new fish came")
            sh.swap, sh.swap_t, sh.check_t = nil, nil, nil
        end
        return
    end
    local t = sh.check_t
    if t == nil or clock < t then
        return
    end
    -- until the grilling ends: a body can slump a second later
    for n, f in sh.fish do
        local side = fish_side(f)
        local len = fish_len[f]
        local askew = math.abs(side) < 0.9
        if askew or (len ~= nil and len < 0.2) then
            local tries = (sh.tries or 0) + 1
            sh.tries = tries
            local _, limp = call("PED::IS_PED_RAGDOLL", "h->b", f)
            log(string.format("grill: fish %d slumped (side %.2f, %.2f m long, limp %s), try %d",
                n, side, len or 0, tostring(limp), tries))
            if tries > 6 then
                sh.check_t = nil
            elseif askew and tries == 1 then
                lay_fish(sh, g, n, 1)
                sh.check_t = clock + 0.3
            else
                sh.swap = n
                sh.marks[f] = nil
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", f, false)
            end
            return
        end
    end
end

-- the next fish: made as a ped above the grill, then found and put on the grate
local function next_fish(sh: Show, g: string)
    local n = #sh.fish
    local model = sh.models[n + 1]
    if model == nil then
        return
    end
    local _, gx, gy, gz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", g, true)
    if type(gx) ~= "number" then
        return
    end
    if sh.fish_t == 0 then
        call("VISE::_CREATE_PED", "u64,v3,f32->i32", model, gx, gy, gz + 1.2, 0.0)
        sh.fish_t = clock
        return
    end
    local f = new_fish(sh, gx, gy, gz)
    if f then
        sh.fish_t = 0
        table.insert(sh.fish, f)
        settle_fish(f)
        -- two rows on the grate (front and back), the third on the rack above at the
        -- back (Test 36: three in a line hung over the edge)
        lay_fish(sh, g, n + 1, 0)
        finish_fish(f)
    elseif clock - sh.fish_t > 4 then
        log("grill: a fish for the grate did not come")
        table.remove(sh.models, n + 1)
        sh.fish_t = 0
    end
end

-- one twin after the other, made inside the grill's cupboard where nobody sees it appear
local TWIN_UP = 0.35
local function next_twin(sh: Show, g: string)
    local n = sh.twin_n or 1
    if n > #sh.fish or sh.turn_t or sh.turned then
        return
    end
    local _, gx, gy, gz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", g, true)
    if type(gx) ~= "number" then
        return
    end
    if sh.twin_t == nil then
        call("VISE::_CREATE_PED", "u64,v3,f32->i32", GRILL_FISH, gx, gy, gz + TWIN_UP, 0.0)
        sh.twin_t = clock
        return
    end
    local f = new_fish(sh, gx, gy, gz, TWIN_UP, 0.5)
    if f then
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", f, false)
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", f, true, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", f, false, false)
        lay_fish(sh, g, n, 1, f)
        finish_fish(f)
        sh.twins[n] = f
        sh.twin_n, sh.twin_t = n + 1, nil
        if n == #sh.fish then
            log("grill: " .. n .. " twins ready")
        end
    elseif clock - sh.twin_t > 4 then
        log("grill: twin " .. n .. " did not come")
        sh.twin_n, sh.twin_t = n + 1, nil
    end
end

grill_show_update = function()
    local cl = closing
    if cl then
        local k = math.min(1, (clock - cl.t) / FADE)
        alpha(cl.grill, 255 * (1 - k))
        alpha(cl.lid, 255 * k)
        if k >= 1 then
            remove(cl.grill)
            local lid = cl.lid
            if lid and exists(lid) then
                call("ENTITY::RESET_ENTITY_ALPHA", "h->", lid)
            end
            closing = nil
        end
    end
    local sh = show
    if sh == nil then
        return
    end
    -- the cover comes off: open grill fades in, cover fades out
    local ft = sh.fade_t
    if ft then
        local k = math.min(1, (clock - ft) / FADE)
        alpha(sh.grill, 255 * k)
        alpha(sh.lid, 255 * (1 - k))
        if k >= 1 then
            sh.fade_t = nil
            local g = sh.grill
            if g and exists(g) then
                call("ENTITY::RESET_ENTITY_ALPHA", "h->", g)
            end
            local lid = sh.lid
            if lid and exists(lid) then
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", lid, false)
            end
        end
    end
    local w = sh.want
    if w then
        local g = find_object(GRILL_OPEN, w.x, w.y, w.z, 2.0)
        if g then
            sh.grill = g
            sh.want = nil
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g, true, true)
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", g, w.x, w.y, w.z, false, false, false, 0.0)
            call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", g, false, false)
            open_heading = orient(g, w.tx, w.ty, FRONT) -- front to where Jason stands
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", g, true)
            local ped = player()
            if place_jason and ped then
                place_jason = false
                -- in front of the knobs, then the game turns him to face the grill
                local okp, jx, jy, jz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, JASON_SIDE, GRILL_DIST * FRONT, 1.0)
                if okp and type(jx) == "number" then
                    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, jx, jy, jz, false, false, false, 0.0)
                    local oh = open_heading
                    if oh then
                        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, oh + JASON_TURN)
                    else
                        call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", ped, g, 900, 0.0, 0.0, 0.0)
                    end
                    local a = action
                    if a then
                        -- cook once he has turned; "walked away" counts from here
                        a.start_at = clock + 1.0
                        a.x, a.y, a.z = jx, jy, jz
                    end
                    log("grill: Jason steps up to the grill")
                end
            end
            if sh.lid then
                alpha(g, 0)
                sh.fade_t = clock
            end
        elseif clock - w.t > 6 then
            sh.want = nil
            log("grill: the open grill did not come")
        end
    end
    local g = sh.grill
    if g == nil or not exists(g) then
        return
    end
    for f, at in sh.gone do
        if clock >= at then
            sh.gone[f] = nil
            remove(f)
            break
        end
    end
    if #sh.fish < #sh.models then
        next_fish(sh, g)
    elseif #sh.fish > 0 then
        next_twin(sh, g)
    end
    -- Fire under the grate: none of the game's props brings its own flames (Fire Test
    -- 0.1), so three small burners flicker on their own. Deep red and dim on purpose:
    -- a bright light turns white on the picture (Test 8). Brighter = more orange.
    turn_update(sh, g)
    check_turned(sh, g)
    local t0 = vise.perf.now_ms()
    update_flames(g, GRATE_Z, sh.fish, #sh.models, sh.turn_t ~= nil, sh.marks)
    fire_cost(vise.perf.now_ms() - t0)
    for b = 1, 3 do
        -- irregular: a new random strength about every 0.09 s, sliding from one to the next
        local t = clock * (10.5 + b * 1.3) + b * 40
        local k = math.floor(t)
        local a0 = math.noise(k * 0.77, b * 9.1, 0.5)
        local a1 = math.noise((k + 1) * 0.77, b * 9.1, 0.5)
        local f = math.clamp(0.5 + (a0 + (a1 - a0) * (t - k)) * 1.5, 0.06, 1)
        local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, (b - 2) * 0.22, 0, GRATE_Z - 0.08)
        if ok and type(x) == "number" then
            call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->",
                x, y, z, 255, math.floor(22 + 38 * f), 2, 0.6 + 0.25 * f, 4.5 * f)
        end
    end
end
end

local function start_action(ped: string, kind: string, seconds: number, fish: { Fish }, scenario: number, spot: Shop?)
    local x, y, z = coords(ped)
    if x == nil then
        return
    end
    action = { kind = kind, ends = clock + seconds, x = x, y = y, z = z, fish = fish, seconds = seconds }
    if kind == "cook" then
        -- the grill comes first; the scenario needs a moment to load (Grill Test 0.3)
        call("STREAMING::_REQUEST_SCENARIO_TYPE_FOR_PED", "h,u32,i32,i32->i32", ped, scenario, 0, 0)
        grill_show_start(ped, fish, spot)
        local a = action :: Action
        a.start_at = clock + 1.0
        -- Jason may have stepped up to the grill: "walked away" counts from there
        local nx, ny, nz = coords(ped)
        if nx then
            a.x, a.y, a.z = nx, ny, nz
        end
        return
    end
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

local open_grill: (Shop) -> ()
open_grill = function(spot: Shop)
    if GameUI.is_menu_open() or busy() then
        return
    end
    -- only the basket's fish are grilled: the cooler keeps its fish for selling (Test 59)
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
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(spot.name, tr("cooler_put_down_first"))
        return
    end
    if hands_full(ped) then
        -- nobody grills with a rod in hand (Test 19: putting it away for you did not work)
        notify(spot.name, tr("grill_rod_away"))
        return
    end
    local ok, err = ask({
        title = spot.name,
        body = fit(tr("grill_body",
            #raw, describe(raw[1]), describe(raw[#raw]))),
        options = { tr("row_pick"), tr("row_grill_small"), tr("row_grill_big"), tr("row_grill_all"), tr("row_cancel") },
        on_select = function(index)
            local function grill(chosen: { Fish })
                local p = player()
                if p == nil then
                    return
                end
                -- only fish still in the basket (the cooler's may have gone back in the meantime)
                local fish: { Fish } = {}
                for _, f in chosen do
                    if table.find(basket, f) then
                        table.insert(fish, f)
                    end
                end
                if #fish == 0 then
                    log("grill: the chosen fish are no longer in the basket")
                    return
                end
                local seconds = COOK_SECONDS + COOK_SECONDS_EXTRA * (#fish - 1)
                start_action(p, "cook", seconds, fish, SCENARIO_COOK, spot)
                -- (no message: you see the fish on the grill; Test 34)
                log(string.format("grilling: %d fish, %d s", #fish, seconds))
            end
            if index == 1 then
                pick_fish(spot.name, tr("which_grill"), table.clone(raw), tr("row_cancel"), function(f)
                    grill({ f })
                end, nil, function()
                    open_grill(spot) -- O: back to the grill menu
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
    -- only from the basket, and not while carrying the cooler (Test 60)
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(tr("eat_title"), tr("cooler_put_down_first"))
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

-- From the basket (L1 + D-pad down): eat a fish of your choice, also at full health,
-- or throw one away (Test 33: a basket full of grilled fish could not be emptied).
local function basket_eat_pick()
    if busy() or #basket == 0 then
        return
    end
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(tr("eat_title"), tr("cooler_put_down_first"))
        return
    end
    pick_fish(tr("eat_title"), tr("which_eat"), table.clone(basket), tr("row_cancel"), function(f)
        local ped = player()
        if ped == nil or busy() then
            return
        end
        if not on_foot(ped) then
            notify(tr("eat_title"), tr("on_foot_only"))
            return
        end
        raw_confirm_until = 0
        start_action(ped, "eat", EAT_SECONDS, { f }, SCENARIO_EAT)
        log("eat from the basket: " .. name_of(f))
    end, nil, function()
        basket_menu() -- O: back to the basket menu
    end)
end

local function basket_drop_pick()
    if #basket == 0 then
        return
    end
    pick_fish(tr("mod_name"), tr("which_drop"), table.clone(basket), tr("row_cancel"), function(f)
        remove_fish(f)
        save()
        notify(tr("mod_name"), tr("dropped", name_of(f)))
        log("thrown away: " .. name_of(f))
    end, nil, function()
        basket_menu() -- O: back to the basket menu
    end)
end

basket_menu = function()
    if #basket == 0 or GameUI.is_menu_open() then
        return
    end
    local ok, err = ask({
        options = { tr("row_basket_eat"), tr("row_basket_drop"), tr("row_close") },
        on_select = function(index)
            if index == 1 then
                basket_eat_pick()
            elseif index == 2 then
                basket_drop_pick()
            end
        end,
    })
    if not ok then
        log("basket menu did not open: " .. tostring(err))
    end
end

local function finish_action(ped: string)
    local a = action
    if a == nil then
        return
    end
    action = nil
    stop_scenario(ped)
    grill_show_stop()
    if a.kind == "vomit" then
        return
    end
    if a.kind == "cook" then
        for _, f in a.fish do
            f.cooked = true
        end
        save()
        -- (no message: the grill closes when it is done; Test 34)
        log(string.format("grilled: %d fish (fire: %s)", #a.fish, fire_cost() or "?"))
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
    grill_show_stop()
    if a.kind ~= "vomit" then
        notify(if a.kind == "cook" then tr("grill_cancelled") else tr("eat_cancelled"), why)
    end
end

local turn_line_at = 0.0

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
    if a.start_at and clock >= a.start_at then
        a.start_at = nil
        play_scenario(ped, SCENARIO_COOK, cook_scenario_heading())
    end
    if a.kind == "cook" and not a.turned and a.start_at == nil then
        -- from a bit before half time on; nobody has to
        local left = a.ends - clock
        if left < a.seconds * 0.6 and left > 2.5 and grill_turn(true) then
            if vise.input.pad_just_pressed(TURN_KEYS.pad) or vise.input.just_pressed(TURN_KEYS.key) then
                a.turned = true
                clear_line_message()
                grill_turn(false)
            elseif not show_button() and clock >= turn_line_at then
                turn_line_at = clock + 2.5
                line_message(tr(if #a.fish == 1 then "turn_line" else "turn_lines"), 3000)
            end
        end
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

-- After the fish buyer or the grill: raw fish beyond the basket's size go back into
-- the carried cooler (they were unloaded there for the sale).
local function return_to_cooler()
    local c = cooler
    -- (also while the next menu waits to open: Test 57, the fish to grill went back too early)
    if c == nil or GameUI.is_menu_open() or menu_waiting() or busy() then
        return
    end
    if c.mode == "ground" then
        -- a cooler standing close by (emptied at a fish buyer)
        local ped = player()
        -- (Test 58: "if ped then coords(ped) else ..." kept only x, so y and z were 0
        -- and a cooler next to the grill was never close enough)
        local px, py, pz: number?, number, number = nil, 0, 0
        if ped then
            px, py, pz = coords(ped)
        end
        if px == nil or (c.x - px) ^ 2 + (c.y - py) ^ 2 + (c.z - pz) ^ 2 > COOLER_NEAR_GRILL ^ 2 then
            return
        end
        if #c.fish == 0 and #basket <= BASKET_SIZE then
            cooler_leave_world()
            cooler = nil
            save()
            log("cooler: empty, put away")
            return
        end
    elseif c.mode ~= "carried" then
        return
    end
    if #c.fish == 0 and #basket <= BASKET_SIZE then
        put_away_empty()
        return
    end
    local back = 0
    local i = #basket
    while i >= 1 and #basket > BASKET_SIZE and #c.fish < COOLER_SIZE do
        local f = basket[i]
        if is_raw(f) then
            table.insert(c.fish, { key = f.key, grams = f.grams })
            table.remove(basket, i)
            back += 1
        end
        i -= 1
    end
    if back > 0 then
        save()
        log(string.format("cooler: %d fish back into the cooler", back))
    end
end

local remove_spot: (Shop) -> ()

local function update_shops(ped: string)
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    -- the cooler's fish count too (they are raw): Test 9 showed no markers with a full cooler
    local cb = cooler
    local has_raw = cb ~= nil and #cb.fish > 0
    for _, f in basket do
        if is_raw(f) then
            has_raw = true
            break
        end
    end
    spot_grills_update(ped)
    -- "Grill here" ends once you walk away (and are not grilling there)
    for _, shop in table.clone(shops) do
        if shop.temp and action == nil and (shop.x - px) ^ 2 + (shop.y - py) ^ 2 > 40 * 40 then
            remove_spot(shop)
        end
    end
    for _, shop in shops do
        local dx, dy, dz = shop.x - px, shop.y - py, shop.z - pz
        local near = dx * dx + dy * dy + dz * dz < SHOP_PROMPT_RANGE * SHOP_PROMPT_RANGE
        if shop.kind == "cook" and action ~= nil then
            near = false -- no "START GRILL" while grilling
        end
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
            local label = if shop.kind == "cook"
                then tr("blip_grill")
                elseif shop.name == "Palmer Fisheries" then tr("blip_guarded", (GUARDED.bonus - 1) * 100 + 0.5, (GUARDED.unseen - 1) * 100 + 0.5)
                else tr("blip_shop")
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

remove_spot = function(spot: Shop)
    if spot.prompt then
        pcall(spot.prompt.remove, spot.prompt)
    end
    spot_grill_remove(spot)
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
    if spot.temp then
        return -- quietly: it was only for now
    end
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
        options = { tr("row_own_sell"), tr("row_own_grill"), tr("row_grill_here"), tr("row_cancel") },
        on_select = function(index)
            if index == 3 then
                -- a covered grill 1.2 m in front of you, for now only
                local p = player()
                local ok, gx, gy, gz = false, 0, 0, 0
                if p then
                    ok, gx, gy, gz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", p, 0, 1.2, -0.95)
                end
                if ok and type(gx) == "number" then
                    for _, old in table.clone(shops) do
                        if old.temp then
                            remove_spot(old)
                        end
                    end
                    local jx, jy = coords(p :: string)
                    table.insert(shops, { name = tr("temp_grill"), kind = "cook", x = gx, y = gy, z = gz, prompt = nil, temp = true,
                        tx = jx, ty = jy })
                    log("grill here")
                end
                return
            end
            if index ~= 1 and index ~= 2 then
                return
            end
            local kind = if index == 2 then "cook" else "sell"
            if kind == "cook" and GRILL_SPACING > 0 then
                -- not right next to another grill spot (temporary ones don't count)
                local closest: Shop? = nil
                local best = GRILL_SPACING * GRILL_SPACING
                for _, sp in shops do
                    if sp.kind == "cook" and not sp.temp then
                        local d = (sp.x - x) ^ 2 + (sp.y - y) ^ 2
                        if d < best then
                            closest, best = sp, d
                        end
                    end
                end
                if closest then
                    notify(tr("own_title"), tr("grill_too_close", closest.name, math.floor(math.sqrt(best)), math.floor(GRILL_SPACING)))
                    log("grill spot too close to " .. closest.name)
                    return
                end
            end
            if kind == "cook" then
                -- the grill goes 1.2 m in front of you, not where you stand (Test 14)
                local p = player()
                if p then
                    local okf, fx, fy, fz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", p, 0, 1.2, -0.95)
                    if okf and type(fx) == "number" then
                        x, y, z = fx, fy, fz
                    end
                end
            end
            -- a grill looks at where you stand now
            local jx, jy = coords(ped)
            table.insert(shops, { name = own_name(kind), kind = kind, x = x, y = y, z = z, prompt = nil, own = true,
                tx = if kind == "cook" then jx else nil, ty = if kind == "cook" then jy else nil })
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
            spot_grill_remove(s)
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
    basket_menu()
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
    cooler_marker(nil, 0) -- comes back with the new text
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
        GameUI.close_menu()
        return
    end
    show_basket()
    basket_hint_until = clock + BASKET_SECONDS
end

vise.on_tick(function(dt: number)
    clock += dt
    GameUI.update()
    update_pending_menu(dt)
    sync_save()

    local ped = player()
    if ped == nil then
        return
    end
    close_hint_on_cross()

    if vise.input.just_pressed(KEY_BASKET) then
        if vise.input.is_down("SHIFT") and vise.input.is_down("CTRL") then
            remove_own_spots()
        elseif vise.input.is_down("SHIFT") then
            add_own_spot(ped)
        elseif cooler and cooler.mode == "carried" then
            put_down_cooler(ped)
        else
            toggle_basket()
        end
    end

    -- Eating
    if vise.input.just_pressed(KEY_EAT) or pad_combo(PAD_EAT) then
        try_eat(ped)
    end
    update_action(ped)
    grill_show_update()
    update_sickness(ped)
    update_line()
    buyer.update_stealth(ped, dt)
    update_glow(ped, dt)
    check_drawing()
    update_cooler(ped, dt)
    cooler_marker(ped, dt)
    return_to_cooler()

    -- Controller: show the basket (unless a fish is waiting to be kept)
    if catch == nil and pad_combo(PAD_BASKET) then
        if cooler and cooler.mode == "carried" then
            put_down_cooler(ped)
        else
            toggle_basket()
        end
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
    if cooler and cooler.mode == "carried" then
        local ped = player()
        if ped then
            allow_gestures(ped, true)
        end
    end
    cooler_leave_world()
    grill_show_stop()
    for _, sp in shops do
        spot_grill_remove(sp)
    end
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
