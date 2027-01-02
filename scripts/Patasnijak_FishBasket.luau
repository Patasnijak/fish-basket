--!strict
-- Fish Basket (Fischkorb) 1.9.0 by Patasnijak - a Luau mod for VISE 0.7.1+, GTA VI 1.0.2.1
-- Keep the fish you catch, grill and eat them, or sell them at fish buyers.
--
-- How it all works: see README.md.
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
-- list_menu_helpers.luau) and this mod's own Patasnijak_FishBasket_text.luau,
-- Patasnijak_FishBasket_parts.luau, Patasnijak_FishBasket_book.luau,
-- Patasnijak_FishBasket_orders.luau and Patasnijak_FishBasket_grill.luau in there.

local GameUI = require("game_ui")
local VERSION = "2.0.0"

-- Every text, two big parts of the script, the fish book and the orders are in their own files (scripts/lib). Without
-- them, or with one from another version, the mod says so in the game instead of just not working.
local TEXT: any, PARTS: any, BOOK_FILE: any, ORDERS_FILE: any
do
    local why: string? = nil
    local function load_file(name: string): any
        local found, file = pcall(require, name)
        local wrong = if not found or type(file) ~= "table" then "is missing"
            elseif file.version ~= VERSION then "is from another version" else nil
        if wrong then
            why = why or (name .. ".luau " .. wrong)
            if not found then
                vise.log("fish_basket: " .. string.sub(tostring(file), 1, 200))
            end
        end
        return file
    end
    TEXT = load_file("Patasnijak_FishBasket_text")
    PARTS = load_file("Patasnijak_FishBasket_parts")
    BOOK_FILE = load_file("Patasnijak_FishBasket_book")
    ORDERS_FILE = load_file("Patasnijak_FishBasket_orders")
    local grill = load_file("Patasnijak_FishBasket_grill")
    if type(TEXT) == "table" then
        TEXT.grill_file = grill
    end
    if why then
        vise.log("fish_basket: scripts/lib/" .. why .. ", the mod stays off")
        local shown, waited = 0, 0.0
        vise.on_tick(function(dt: number)
            waited += dt
            if shown < 3 and waited >= 10 then
                waited = 0
                local ok = GameUI.hint("Fish Basket " .. VERSION, why
                    .. ". Run the installer again, or copy the file into scripts/lib.", 8)
                if type(ok) == "number" then shown += 1 end
            end
        end)
        return
    end
end

-- ============================================================================
-- SETTINGS
-- ============================================================================

local LANGUAGE = "auto"         -- "auto" = like the game, "en" = English, "de" = Deutsch, "es" = Español, "zh" = 简体中文, "zht" = 繁體中文
-- The keys on the keyboard: easier to change in the app on the phone (Settings). What is chosen there counts more
-- than what stands here, and an update doesn't reset it.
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
local TURN_KEYS = { pad = "CROSS", key = "E", keep = KEY_KEEP, basket = KEY_BASKET, eat = KEY_EAT }
-- The button shown for it: "auto" = by your controller, "X" = PlayStation, "A" = Xbox.
-- VODKA reports every controller as an Xbox one: with PlayStation button prompts set there,
-- the installer adds Patasnijak_FishBasket_ps.png to the scripts folder, and X is shown.
local TURN_BUTTON = "auto"
-- Speared fish (1.6): a button shows over a fish you hit with the harpoon. Cross / A (E on the
-- keyboard) pulls it in on a rope, with the spear, into the basket; once that is full into the
-- cooler. L1 + D-pad down does the same. Circle / B lets the fish go: the spear comes back.
-- Swim away and the fish is dragged along on the rope.
local SPEAR = {
    auto = false,  -- true = without a button, after "wait" seconds
    rope = 12.0,   -- length of the rope in metres (0 = never a rope, and no question)
    ask = true,    -- each time you get a harpoon: Cross = with rope, Circle = without (false = always with).
                   -- What you choose on the equipment page of the app counts more than this.
    ask_keys = { yes = "Y", no = "N" }, -- the same on the keyboard (E and Q do something else on deck)
    shot = 25.0,   -- a hit this far away still counts (the rope then pulls the fish closer)
    loose = { pad = "CIRCLE", key = "Q" }, -- let the fish go
    range = 3.0,   -- metres for any other dead fish
    wait = 1.0,
    most = 10,     -- the game lets him carry this many spears
    speed = 9.0,   -- metres per second while pulling in
    keep_after = 3.5, -- (fishing rod) seconds until the "keep" button shows
    show_lost = true, -- focus (L3 + R3) shows where spears that missed have landed
    trophy = 15,   -- 1 in 15 is an extra heavy one, a trophy (0 = never)
    give_back = true, -- the spear comes back with the fish
    gun = 0x9C7767FE, -- Arras Bullhead
    -- (no settings from here on: the mod fills these in)
    lines = {} :: { any }, lines_at = -1.0, second = nil :: any, to_screen = nil :: any, hidden = nil :: any, on_boat = nil :: any, below = nil :: any,
    no_rope = false, gear = nil :: any, asked = nil :: number?, ask_for = 8, ask_left = 0.0, ask_end = -9.0, quiet = -9.0, loaded = false, mode = "ask", gear_at = 0.0, choose = nil :: any, changed = nil :: any,
    deck_told = nil :: any, hit_point = nil :: any, found_one = nil :: any, not_lost = nil :: any, shot_line = nil :: any, hit_entity = nil :: any, marks = {} :: { any }, marks_at = -1.0, tick_ms = 0.0, stopped = nil :: any, drawn = false, is_boat = nil :: any, indoors = nil :: any, boat_of = nil :: any, deck = nil :: any, into_boat = nil :: any, decks = {} :: { [string]: any }, -- (set by the mod)
}
local BASKET_SIZE = 6           -- how many fish fit in the basket (Jason has it on him; first stop for every catch)
local DELETE_KEPT_FISH = true   -- remove the kept fish from your hand (COOLER = false)
-- Cooler box: once the basket is full, catches go into a cooler that appears behind
-- you. On a boat out at sea it stands on the deck.
-- false = no cooler (keep with L1 + down, like before 1.3).
local COOLER = true
-- Fish go off while you play: a fresh one is worth more, a rotten one nothing.
local FRESH: any = {
    on = true,           -- false = fish stay fresh forever
    bonus = 1.2,         -- a fish just caught is worth this many times its price ...
    bonus_minutes = 30,  -- ... sinking to the normal price within so many minutes
    full_hours = 2,      -- the normal price until then, after that it is worth less and less
    rotten_hours = 5,    -- then it is rotten: nobody buys or eats it (in hours you play, in the basket)
    cooler = 8,          -- in the cooler all that takes so many times as long
    grilled = 4,         -- just grilled = 100 % again, and it goes off so many times slower
    -- a second button at your catch puts it straight on ice (and sets up the cooler if there is none):
    keys = { pad = "TRIANGLE", key = "Y" },
}
-- 0 = look at your catch as long as you like: Cross / A keeps it, Circle / B throws it back.
-- 3 = kept by itself after 3 seconds (like 1.3 to 1.5), good for fishing fast
local RELEASE_SECONDS = 0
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
-- Where the picture of the basket and the cooler is while a menu is open:
--   "left"  = left of the menu
--   "right" = at the right edge (on 16:9 screens it covers long rows of the menu there)
--   "off"   = no picture, only a line of text
local PICTURE_SIDE = "left"
-- How big it is: 1 = normal, 0.7 = smaller (if it still covers the menu)
local PICTURE_SCALE = 1.0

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
local BLIP_RANGE = 1000.0       -- meters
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
-- The line only snaps after this many seconds above the limit. Never in the first
-- "start" seconds after the bite, and never before the warning was "warned" seconds old.
local SNAP_AFTER = { easy = 1.3, normal = 1.5, hard = 1.0, start = 3.0, warned = 1.0,
    reel = { "SPACE", "X" }, -- the keyboard keys that reel in (the game's "hold to reel")
    keys = 1.2 } -- times as long without a controller: a key reels in fully or not at all
local SNAP_RARITY = { 1.0, 0.95, 0.9, 0.85 } -- rarer fish snap the line a bit sooner
local SNAP_WARN = 0.4           -- warn at 40 % of the limit
-- A bar shows how close the line is to snapping, as long as the lure is in the water: green = fine, yellow =
-- careful, red = let go. 0.78 = how far down the screen it stands (0 = top, 1 = bottom);
-- false = no bar, messages only.
local LINE_BAR: number | false = 0.78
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
-- The apps on Jason's phone: the fish book, and the orders of the fish buyers
local PHONE = { book = true, orders = true, equipment = true, -- equipment = take the rod or the harpoon from there
    navi = true } -- with an accepted order the car's navigation shows the way (it never replaces a destination of your own)

local GUARDED = {
    bonus = 1.25,       -- pays this much more: 1.25 = 25 % extra, 1 = off
    unseen = 1.5,       -- ... if you get there unseen and without violence: no shots, no
                        -- melee, nobody fighting you, no wanted level near the place
    range = 200.0,      -- metres around the buyer in which violence counts
    reset = 300,        -- seconds without violence until it counts as unseen again
}

-- Staff: hold L2 (right mouse button) at somebody who works in a restaurant, a market or a bar, and
-- "Greet" in the game's own menu becomes "Sell fish" or "Deliver order" while you have raw fish.
-- The numbers are what they pay: 1.1 = 10 % more than a fish buyer, 0.9 = 10 % less.
-- called = the buyer you call to you with his stand, called_again = minutes until he can come again.
local STAFF = { on = true, restaurant = 1.1, market = 1.0, bar = 0.9, called = 0.6, called_again = 10 }

-- Fish buyers (coordinates from the vise-menu POI catalog).
local SHOPS = {
    -- guarded: they shoot at you there, so it pays GUARDED.bonus. Peterson, across the
    -- water, is the peaceful one (1.5)
    { name = "Palmer Fisheries", x = -5387.36, y = -3110.71, z = 3.93 }, -- in the building, among the guards (2.0)
    { name = "Peterson Fisheries", x = -5293.9, y = -3069.4, z = 3.65 },
    -- at the crates with nets and ropes on the quay (1.5, a player's wish)
    { name = "Fish Bits Seafood Processing", x = -5332.8, y = -2939.6, z = 3.0 },
    { name = "Paul Fisher & Sons", x = -5207.86, y = -3179.40, z = 3.48 }, -- by the water, not at the door (1.8)
    { name = "Kingfishers Dock", x = -3474.0, y = -4553.0, z = 3.0 },
    -- Key Lento
    { name = "Shrimp & Save", x = -2818.27, y = -6313.60, z = 4.65, pays = "restaurant" }, -- at the till (1.8)
    -- Seafood all over Leonida (1.8). door = the point lies at the door: the button moves to the
    -- till once you have spoken to the staff there.
    { name = "Cash's Crawfish", x = -5195.10, y = -3238.47, z = 3.94, pays = "restaurant", crew = true }, -- a stand
    { name = "Chumbox Seafood", x = -2270.97, y = -3476.14, z = 8.62, pays = "restaurant", crew = true }, -- a food truck
    { name = "Ramon's Groceries", x = -2587.51, y = -3286.80, z = 9.89, pays = "market" }, -- a bodega in Hamlet
    { name = "Valentín's Cuban Cuisine", x = -2541.95, y = -3441.40, z = 9.90, pays = "restaurant" },
    { name = "Grassrivers Cafe & Deli", x = -2658.89, y = -4726.37, z = 3.09, pays = "restaurant" },
    { name = "Mariana's Caféteria", x = -2596.63, y = -3179.78, z = 9.49, pays = "restaurant" }, -- Hamlet
    { name = "La Medusa", x = -3316.77, y = -6594.13, z = 3.25, pays = "bar", reach = 18 }, -- Key Lento
    { name = "The Rusty Anchor", x = -2269.12, y = -5271.72, z = 4.44, pays = "bar", reach = 18 }, -- till on the terrace
    { name = "The Cheeky Mutineer", x = -2531.05, y = -5714.67, z = 3.39, pays = "bar", reach = 18 }, -- Key Lento
    { name = "Tiki Touchdown", x = -2485.12, y = -5656.27, z = 3.43, pays = "bar", reach = 18 },
    { name = "Skeeter's", x = -2590.87, y = -3886.60, z = 3.18, pays = "bar", reach = 18 }, -- south of Hamlet
    { name = "LaDonna's Soul Food", x = -2942.20, y = -3257.68, z = 9.58, pays = "restaurant", crew = true }, -- a stand in Hamlet
    { name = "Paradise RV Park Bar", x = -4092.64, y = -3088.34, z = 5.97, pays = "bar", reach = 18, quiet = true }, -- (its grill has the button)
    { name = "Nate's Bar", x = -4987.40, y = -3598.94, z = 3.45, pays = "bar", reach = 18 },
    { name = "Jim's Mini Mart", x = -5145.32, y = -3191.82, z = 3.36, pays = "market" }, -- over the tray in front of the glass
    { name = "Poppers Convenience Store", x = -4931.54, y = -3431.37, z = 3.38, pays = "market" },
    { name = "Chang Thai & Sushi", x = -6701.05, y = -115.81, z = 8.03, pays = "restaurant", reach = 18 },
    { name = "Calypso's Crab House", x = -1049.80, y = 1596.98, z = 4.96, pays = "restaurant", reach = 18 },
    { name = "Craw Mama!", x = 1700.11, y = 1254.50, z = 5.08, pays = "restaurant", reach = 18 },
    { name = "Claws N' All", x = -341.47, y = 27.61, z = 3.60, pays = "restaurant", crew = true, out = { -0.98, 0.20 } }, -- a stand at the marina
    { name = "Sugar Hook'd", x = -243.12, y = 1840.75, z = 3.89, crew = true, out = { -0.98, 0.20 } }, -- a stand
    { name = "Tasty Temaki Tequesta", x = -911.73, y = -1069.11, z = 3.05, pays = "restaurant", reach = 18 },
    { name = "Tasty Temaki Ocean Beach", x = 1637.90, y = 305.77, z = 3.42, pays = "restaurant", reach = 18 },
    { name = "Tasty Temaki Waning Sands", x = -209.53, y = 3997.62, z = 7.00, pays = "restaurant", reach = 18 },
} :: { { name: string, x: number, y: number, z: number, door: boolean?, pays: string?, crew: boolean?, reach: number?, quiet: boolean?, out: { number }? } }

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

local SPECIES: { Species } = TEXT.species -- (in scripts/lib/Patasnijak_FishBasket_text.luau)

-- ============================================================================
-- Nothing to change below this line
-- ============================================================================

-- In-game texts. The hint box takes no line breaks; keep menu rows short.

-- What the mod uses right now. With "auto" these follow the game's settings
-- (read every few seconds, see refresh_game_settings); until then English / lb.
local current_lang = if LANGUAGE == "de" or LANGUAGE == "es" or (TEXT.cjk and TEXT.cn[LANGUAGE]) then LANGUAGE else "en"
if TEXT.cjk then -- (Chinese: the game's own boxes have no letters for it)
    TEXT.cjk.use(current_lang)
    TEXT.cjk.game = LANGUAGE == "auto"
    GameUI = TEXT.cjk.install(GameUI, vise)
    pcall(vise.ui.on_hud, function()
        TEXT.cjk.draw(vise.ui, TEXT.stopped ~= nil and TEXT.stopped())
    end)
end
local current_unit = if WEIGHT_UNIT == "kg" then "kg" else "lb"

local function tr(key: string, ...: any): string
    local entry = TEXT.strings[key]
    if entry == nil then
        return key
    end
    local text = entry[current_lang] or entry.en
    if string.find(text, "L1 ", 1, true) and TEXT.xbox(vise.input) then
        text = string.gsub(text, "L1 ", "LB ")
    end
    if select("#", ...) == 0 then
        return text
    end
    if TEXT.cjk and TEXT.cjk.on and entry[current_lang] then -- (names of places have their own translation)
        local args = { ... }
        for i, v in args do
            args[i] = TEXT.cjk.place[v] or v
        end
        return string.format(text, table.unpack(args))
    end
    return string.format(text, ...)
end

local function species_name(s: Species): string
    return if TEXT.cjk and TEXT.cjk.on then TEXT.cn[current_lang].fish[s.key] or s.en elseif current_lang == "de" then s.name elseif current_lang == "es" then TEXT.fish_es[s.key] or s.en else s.en
end

local function rarity_name(r: number): string
    local entry = RARITY[r]
    return if TEXT.cjk and TEXT.cjk.on then TEXT.cn[current_lang].rarity[r] elseif current_lang == "de" then entry.name elseif current_lang == "es" then TEXT.rarity_es[r] else entry.en
end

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

type Fish = { key: string, grams: number, cooked: boolean?, q: number?, age: number?, how: string?, night: boolean? } -- age = seconds in the basket; q = how well it was grilled (see FRESH.grade)
local basket: { Fish } = {}
local earned = 0

-- true in the pause menu: the ticks stop there, but VISE goes on drawing
SPEAR.stopped = function(): boolean
    return vise.perf.now_ms() - SPEAR.tick_ms > 250
end
TEXT.stopped = SPEAR.stopped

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

-- They are a line of text at the bottom; the game's big panel only comes if that doesn't work, or if panel is true.
local function notify(title: string, body: string, seconds: number?, plain: boolean?, panel: boolean?): number?
    if not panel and FRESH.line(if plain or title == tr("grill_cancelled") or title == tr("eat_cancelled") then title .. ": " .. body else body) then
        return nil
    end
    local secs = math.min(seconds or NOTIFY_SECONDS, 4)
    -- "(X closes)" at the end, so you know how to get rid of it
    local suffix = if plain then "" else tr("x_closes")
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
    if TEXT.cjk and TEXT.cjk.close(id) then
        return
    end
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
local close_menu: () -> ()
local update_menu: (number) -> ()
do
-- The game doesn't tell which row is highlighted, so the presses are counted. VISE's own list
-- only asked the game's controls: when it missed a quick press, "Sell all" was highlighted and
-- the row above it ran. This one also reads the controller and the keyboard themselves, and
-- keeps putting the game's highlight on the counted row, so what you see is what you get.
-- (Found and first solved by BryanCisf.)
local List: any = require("list_menu_helpers")
local POOL, pool_used = List.LABEL_POOL, 0 -- the game's labels that carry our words
if TEXT.cjk then
    List = TEXT.cjk.list(List)
end
local MENU_CONTROLS, MENU_PAD, MENU_KEYS = {}, { "DPAD_UP", "DPAD_DOWN", "A", "B" }, { "UP", "DOWN", "RETURN", "BACK" }
for i, name in { "UP", "DOWN", "ACCEPT", "CANCEL" } do
    MENU_CONTROLS[i] = vise.joaat("INPUT_GAME_MENU_" .. name)
end
local open_list: AskOpts? = nil
local list_row = 1
local list_quiet = 0 -- ticks until the highlight is set again
local list_down: { boolean } = {}
local list_raw = { 0, 0, 0, 0 }
local list_t = 0.0
local list_at = 0.0 -- when the list opened

local function read_menu_buttons(): { boolean }
    local input = vise.input
    local stick = input.pad_axis("LY") or 0
    local down = {}
    for i, control in MENU_CONTROLS do
        local ok, held = pcall(vise.native.call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, control)
        local raw = input.pad_is_down(MENU_PAD[i]) or input.is_down(MENU_KEYS[i])
            or (i == 1 and stick > 0.6) or (i == 2 and stick < -0.6)
        if raw then
            list_raw[i] = list_t + 0.12 -- the game's control comes a little later: still the same press
        end
        down[i] = raw or (ok and held == true and list_t >= list_raw[i])
    end
    return down
end

local function open_own_list(opts: AskOpts): (boolean, string?)
    if TEXT.cjk then
        TEXT.cjk.head = opts
    end
    -- a label that just stood in the last list may still show its old words: others first
    for _ = 1, pool_used do
        table.insert(POOL, table.remove(POOL, 1))
    end
    pool_used = math.min(#opts.options, #POOL)
    local ok, err = List.open(opts.options)
    if not ok then
        return false, err
    end
    open_list, list_row, list_quiet, list_down = opts, 1, 5, read_menu_buttons()
    list_at = list_t
    return true, nil
end

close_menu = function()
    open_list = nil
    GameUI.close_menu()
end

update_menu = function(dt: number)
    list_t += dt
    if TEXT.cjk then
        TEXT.cjk.tick(dt)
    end
    local opts = open_list
    if opts == nil or not List.is_open() then
        open_list = nil
        GameUI.update()
        return
    end
    local before, down = list_down, read_menu_buttons()
    list_down = down
    local function pressed(i: number): boolean
        return down[i] and not before[i]
    end
    local step = (if pressed(2) then 1 else 0) - (if pressed(1) then 1 else 0)
    if step ~= 0 then
        list_row = (list_row - 1 + step) % #opts.options + 1 -- the game wraps too
        list_quiet = 15
        if TEXT.cjk then
            TEXT.cjk.row = list_row
        end
    end
    if pressed(4) or (pressed(3) and list_t - list_at > 0.35 and List.is_enabled(list_row)) then
        close_menu()
        local ok, why = true, nil :: any
        if pressed(4) then
            if opts.on_cancel then
                ok, why = pcall(opts.on_cancel)
            end
        else
            local row = opts.options[list_row]
            log("menu: row " .. list_row .. " of " .. #opts.options)
            ok, why = pcall(opts.on_select, list_row, if type(row) == "table" then row.text else row)
        end
        if not ok then
            log("menu error: " .. tostring(why))
        end
        return
    end
    -- never while a direction is held: the game would move it twice
    if down[1] or down[2] then
        list_quiet = math.max(list_quiet, 5)
        return
    end
    if TEXT.cjk and List.ours() then
        return
    end
    list_quiet -= 1
    if list_quiet <= 0 then
        list_quiet = 15
        pcall(vise.native.call, "HUD::_SET_ENTITY_LIST_MENU_HIGHLIGHT", "i32->", list_row - 1)
    end
end

-- what the game itself has in its list (its rows start at 2), for the log
local function list_rows(): string
    local told = ""
    for n = 0, 5 do
        local ok, yes = pcall(vise.native.call, "HUD::_GET_IS_UI_LIST_MENU_ITEM_ENABLED", "i32->b", n)
        told ..= if not ok then "?" elseif yes == true then "1" else "0"
    end
    return told
end

local menu_t = 0.0
local menu_event_t = -10.0
local menu_pictures = 100 -- since the last list went
local again_at: number? = nil
local pending_menu: AskOpts? = nil
local pending_since = 0.0

local function open_menu_now(opts: AskOpts): (boolean, string?)
    local on_select, on_cancel = opts.on_select, opts.on_cancel
    local wrapped: AskOpts = {
        title = opts.title, body = opts.body, options = opts.options,
        on_select = function(index, label)
            menu_event_t, menu_pictures, again_at = menu_t, 0, nil
            on_select(index, label)
        end,
        on_cancel = function()
            menu_event_t, menu_pictures, again_at = menu_t, 0, nil
            if on_cancel then
                on_cancel()
            end
        end,
    }
    if MENU_INFO_BOX then
        return GameUI.ask(wrapped :: any)
    end
    return open_own_list(wrapped)
end

ask = function(opts: AskOpts): (boolean, string?)
    if menu_t - menu_event_t < 0.5 or menu_pictures < 8 then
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
    menu_pictures += 1
    if again_at and menu_t >= again_at then
        again_at = nil
        log("menu: open, the game has " .. list_rows() .. ", row " .. list_row)
    end
    local p = pending_menu
    if p == nil then
        return
    end
    local held = vise.input.pad_is_down("CROSS") or vise.input.pad_is_down("CIRCLE")
    if menu_t - menu_event_t < 0.35 or menu_pictures < 6 or (held and menu_t - pending_since < 2) then
        return
    end
    pending_menu = nil
    if GameUI.is_menu_open() then
        return
    end
    local ok, err = open_menu_now(p)
    if not ok then
        log("menu did not open: " .. tostring(err))
    else
        log("menu: the next one, after " .. menu_pictures .. " pictures")
        again_at = menu_t + 0.5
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

-- 100 = just caught, 0 = rotten; in steps of 5, so that texts and prices stand still for a while
FRESH.left = function(f: Fish): number
    if not FRESH.on then
        return 100
    end
    local gone = (f.age or 0) / (FRESH.rotten_hours * 3600)
    return math.clamp(math.ceil((1 - gone) * 20 - 0.001) * 5, 0, 100)
end

FRESH.rotten = function(f: Fish): boolean
    return FRESH.left(f) <= 0
end

-- what the price is multiplied with
FRESH.factor = function(f: Fish): number
    if not FRESH.on then
        return 1
    end
    local left = FRESH.left(f)
    local bonus_to = 100 - 100 * FRESH.bonus_minutes / 60 / FRESH.rotten_hours
    local full_to = 100 - 100 * FRESH.full_hours / FRESH.rotten_hours
    if left > bonus_to then
        return 1 + (FRESH.bonus - 1) * (left - bonus_to) / (100 - bonus_to)
    elseif left >= full_to then
        return 1
    end
    return left / full_to
end

FRESH.any_rotten = function(list: { Fish }): boolean
    for _, f in list do
        if FRESH.rotten(f) then
            return true
        end
    end
    return false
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
    return math.floor(price * FRESH.factor(f) + 0.5)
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
    -- two digits like on the game's catch screen, cut off as well: 1058 g = 1.05 kg
    local text = string.format("%.2f", math.max(math.floor(grams / 10 + 1e-6), 1) / 100)
    if grams >= 10000 then -- (25 kg instead of 25.00 kg)
        text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
    end
    if current_lang == "de" or current_lang == "es" then
        text = (string.gsub(text, "%.", ","))
    end
    return text .. " kg"
end

local function is_raw(f: Fish): boolean
    return f.cooked ~= true and not FRESH.rotten(f)
end

local function name_of(f: Fish): string
    local s = by_key[f.key]
    local name = if s then species_name(s) else f.key
    if FRESH.rotten(f) then
        return tr("rotten_name", name)
    end
    return if f.cooked then tr(if (f.q or 0) >= 6 then "grilled_top" elseif (f.q or 0) < 0 then "grilled_bad" else "grilled_name", name) else name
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
    if FRESH.left(f) < 95 then
        tag ..= " · " .. tr("fresh_left", FRESH.left(f))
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
    box: string?, made: { number }?, asked: boolean, wait: number, prompt: any, shown: { Shown }, next_slot: number,
    release: boolean, -- end the catch screen as soon as the box is there
    grounded: number, -- tries left to set the box on the ground
    mode: string, -- "ground", "taking", "carried" or "car"
    held: string?, -- the game's box in his hands that the cooler rides on
    take_from: string?, -- "ground" or "car": where it is being taken from
    take_t: number?, -- when the taking began
    car: string?, -- the car it is in
    spot: { x: number, y: number, z: number, lid: boolean, rear: number, boat: boolean?, floor: boolean? }?, -- where in that car (car space)
    car_wait: number, -- after loading a save: seconds spent looking for the car
    car_model: string?, -- the car's model, to find it again after loading a save
    shut_at: number?, -- close the trunk then
    firm: boolean?, dry: boolean?, wet: number?,
    dive: number?, -- filled while diving: seconds on dry land until the box is put behind Jason
}
local cooler: CoolerBox? = nil
-- set further down: takes the box and its fish out of the world (the data stays)
local cooler_leave_world: () -> () = function() end

local save_gen: number? = nil -- nil = story save storage not available
local save_checked = false

-- The fish book: how often each fish was caught, the heaviest, and the last one (where, when, how).
-- What it looks like is in scripts/lib/Patasnijak_FishBasket_book.luau.
local BOOK = { notes = {} :: { [string]: any }, app = nil :: any, keys = nil :: any, late = nil :: any, look = nil :: number?, look_key = nil :: string?,
    buyers = nil :: any, caught = nil :: any, deliver = nil :: any,
    staff = nil :: any, navi = nil :: any, navi_id = nil :: string?, navi_at = nil :: any, navi_wait = 0.0, riding = false, way = nil :: any, way_map = nil :: any, navi_own = nil :: string?, places = {} :: { [string]: any } }

BOOK.add = function(f: Fish, how: string?, x: number?, y: number?, hour: number?)
    local n = BOOK.notes[f.key]
    if n == nil then
        n = { n = 0, best = 0, trophy = false }
        BOOK.notes[f.key] = n
    end
    n.n += 1
    BOOK.late = { fish = f, note = n, best = n.best, trophy = n.trophy }
    BOOK.weigh(f)
    if how then
        n.how, n.x, n.y, n.hour = how, x, y, hour
        n.spear = n.spear or how == "h" or nil
        if BOOK.app then
            BOOK.app.caught(f.key)
        end
    end
end

-- (the scale may report the real weight a moment after the fish was kept)
BOOK.weigh = function(f: Fish)
    local l, s = BOOK.late, by_key[f.key]
    if l and l.fish == f then
        l.note.best = math.max(l.best, f.grams)
        l.note.trophy = l.trophy or (s ~= nil and size_of(s, f.grams) >= 0.9)
    end
end

BOOK.encode = function(parts: { string })
    for _, s in SPECIES do
        local n = BOOK.notes[s.key]
        if n then
            table.insert(parts, string.format("%%%s,%d,%d,%s,%s,%s,%s", s.key, n.n, n.best, (if n.trophy then "t" else "") .. (if n.spear then "s" else "") .. (n.how or ""),
                if n.hour then tostring(n.hour) else "", if n.x then string.format("%.0f", n.x) else "", if n.y then string.format("%.0f", n.y) else ""))
        end
    end
end

BOOK.decode = function(field: string): boolean
    local key, count, best, flags, hour, x, y = string.match(field, "^%%([%w_]+),(%d+),(%d+),(%a*),(%d*),(%-?%d*),(%-?%d*)$")
    if key == nil then
        return false
    end
    if by_key[key] then
        BOOK.notes[key] = { n = tonumber(count), best = tonumber(best), trophy = string.sub(flags, 1, 1) == "t",
            spear = string.find(flags, "[sh]") ~= nil or nil, how = string.match(flags, "[rh]$"), hour = tonumber(hour), x = tonumber(x), y = tonumber(y) }
    end
    return true
end

-- The first time with the book: the fish he has right now are its first entries
BOOK.first = function(lists: { { Fish } })
    if next(BOOK.notes) == nil then
        for _, list in lists do
            for _, f in list do
                BOOK.add(f)
            end
        end
    end
    BOOK.late = nil
end

local function encode(): string
    local parts = { "1", tostring(earned) }
    for _, f in basket do
        table.insert(parts, f.key .. ":" .. tostring(f.grams) .. (if f.cooked then ":c" else ""))
    end
    if SPEAR.no_rope then
        table.insert(parts, "&norope") -- older versions skip it
    end
    local c = cooler
    if c then
        -- older versions skip these fields
        table.insert(parts, string.format("@%.2f,%.2f,%.2f,%.3f", c.x, c.y, c.z, c.h))
        if c.mode == "car" then
            -- in the car standing there (older versions skip it); 1.4: with the car's model
            table.insert(parts, if c.car_model then "&car," .. c.car_model else "&car")
        end
        if c.dive then
            table.insert(parts, "&sea") -- not standing anywhere yet: comes once he is on land (1.6)
        end
        for _, f in c.fish do
            table.insert(parts, "~" .. f.key .. ":" .. tostring(f.grams))
        end
    end
    -- how old they are, in the same order: basket|cooler, in tens of seconds (older versions skip it)
    if #basket > 0 or (c and #c.fish > 0) then
        local ages = { {}, {} }
        for i, list in { basket, if c then c.fish else {} } do
            for _, f in list do
                table.insert(ages[i], tostring(math.floor((f.age or 0) / 10 + 0.5)))
            end
        end
        table.insert(parts, "&age," .. table.concat(ages[1], ",") .. "|" .. table.concat(ages[2], ","))
    end
    if #basket > 0 or (c and #c.fish > 0) then
        local hows, any = { {}, {} }, false
        for i, list in { basket, if c then c.fish else {} } do
            for _, f in list do
                local how = (if f.how == "h" then "h" else "") .. (if f.night then "n" else "")
                any = any or how ~= ""
                table.insert(hows[i], how)
            end
        end
        if any then
            table.insert(parts, "&how," .. table.concat(hows[1], ",") .. "|" .. table.concat(hows[2], ","))
        end
    end
    do
        local list, any = {}, false
        for _, f in basket do
            any = any or (f.q or 0) ~= 0
            table.insert(list, tostring(f.q or 0))
        end
        if any then
            table.insert(parts, "&done," .. table.concat(list, ",")) -- (2.0)
        end
    end
    BOOK.encode(parts) -- (older versions skip these)
    if BOOK.app and BOOK.app.orders then
        BOOK.app.orders.encode(parts)
    end
    return table.concat(parts, ";")
end

local function decode(text: string?)
    BOOK.notes, BOOK.late, BOOK.navi_id = {}, nil, nil
    if BOOK.app and BOOK.app.orders then
        BOOK.app.orders.reset()
    end
    cooler_leave_world()
    cooler = nil
    basket = {}
    earned = 0
    SPEAR.no_rope = false
    if type(text) ~= "string" or text == "" then
        return
    end
    local fields = string.split(text, ";")
    if fields[1] ~= "1" then
        return
    end
    earned = tonumber(fields[2]) or 0
    -- every fish as it comes (false = not taken over), for the ages behind them
    local all: { { any } } = { {}, {} }
    for i = 3, #fields do
        if BOOK.decode(fields[i]) or (BOOK.app and BOOK.app.orders and BOOK.app.orders.decode(fields[i])) then
            continue
        end
        local how1, how2 = string.match(fields[i], "^&how,([hn,]*)|([hn,]*)$")
        if how1 then
            for n, text in { how1, how2 :: string } do
                for k, how in string.split(text, ",") do
                    local f = all[n][k]
                    if f then
                        f.how = if string.find(how, "h") then "h" else nil
                        f.night = string.find(how, "n") ~= nil or nil
                    end
                end
            end
            continue
        end
        local done = string.match(fields[i], "^&done,([%-%d,]*)$")
        if done then
            for k, q in string.split(done, ",") do
                local f = all[1][k]
                if f and f.cooked then
                    f.q = math.clamp(tonumber(q) or 0, -6, 6)
                end
            end
            continue
        end
        local old1, old2 = string.match(fields[i], "^&age,([%d,]*)|([%d,]*)$")
        if old1 then
            for n, text in { old1, old2 :: string } do
                for k, age in string.split(text, ",") do
                    local f = all[n][k]
                    if f then
                        f.age = (tonumber(age) or 0) * 10
                    end
                end
            end
            continue
        end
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
        if fields[i] == "&norope" then
            SPEAR.no_rope = true
            continue
        end
        if fields[i] == "&sea" then
            if cooler then
                (cooler :: CoolerBox).dive = 0
            end
            continue
        end
        local ckey, cgrams = string.match(fields[i], "^~([%w_]+):(%d+)$")
        if ckey then
            local c = cooler
            local f: Fish? = nil
            if c and by_key[ckey] and #c.fish < COOLER_SIZE then
                f = { key = ckey, grams = tonumber(cgrams) :: number }
                table.insert(c.fish, f :: Fish)
            end
            table.insert(all[2], f or false)
            continue
        end
        local key, grams, flag = string.match(fields[i], "^([%w_]+):(%d+):?(%a*)$")
        -- (a basket from 1.3 held up to 20: nothing is lost, it just takes no new fish until there is room)
        if key then
            local f: Fish? = nil
            if by_key[key] and #basket < math.max(BASKET_SIZE, 40) then
                f = { key = key, grams = tonumber(grams) :: number, cooked = flag == "c" or nil }
                table.insert(basket, f :: Fish)
            end
            table.insert(all[1], f or false)
        end
    end
    BOOK.first({ basket, if cooler then cooler.fish else {} })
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
            SPEAR.loaded = true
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
    local okm, mission = call("VISE::_IS_MISSION_ACTIVE", "->b")
    if okm and mission == true then
        return nil, nil -- (the fish in the mission's own cooler is no catch)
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
    local text = string.format("%s %s", name_of(f), kg(f.grams))
    if FRESH.rotten(f) then
        return text
    end
    if not f.cooked then
        text ..= string.format(" $%d", price or price_of(f))
    end
    return if FRESH.on then text .. " · " .. tr("fresh_left", FRESH.left(f)) else text
end

-- ---------------------------------------------------------------------------
-- Keeping
-- ---------------------------------------------------------------------------

type Catch = { entity: string, species: Species, prompt: any, age: number, gone: number, ready: boolean?, thrown: number?, up: number? }
local catch: Catch? = nil
local handled: { [string]: number } = {} -- fish already handled -> time
local clock = 0
local scan = 0

local function pad_combo(button: string): boolean
    if FRESH.combos == false then
        return false -- (switched off in the app)
    end
    if BOOK.app and BOOK.app.is_open() then
        return false -- the same buttons turn its pages
    end
    return vise.input.pad_is_down(PAD_HOLD) and vise.input.pad_just_pressed(button)
end

-- Who sends orders: every buyer but the guarded one
BOOK.buyers = function(): { string }
    local names = {}
    for _, s in SHOPS do
        if s.name ~= "Palmer Fisheries" and s.name ~= "Kingfishers Dock" then -- (two gang hideouts)
            table.insert(names, s.name)
            BOOK.places[s.name] = { x = s.x, y = s.y }
        end
    end
    return names
end

BOOK.caught = function(f: Fish, how: string)
    local ped = player()
    local x, y
    if ped then
        x, y = coords(ped)
    end
    local ok, hour = call("CLOCK::GET_CLOCK_HOURS", "->i32")
    local h = if ok and type(hour) == "number" and hour >= 0 and hour < 24 then hour else nil
    f.how, f.night = if how == "h" then "h" else nil, (h ~= nil and (h >= 22 or h < 5)) or nil
    BOOK.add(f, how, x, y, h)
    if BOOK.app and BOOK.app.orders then
        BOOK.look, BOOK.look_key = clock + 1, f.key -- the weight and the place are known then
        if vise.storage.get("phone_hint") == nil and vise.storage.get("first_catch_hint") and FRESH.say == nil then
            vise.storage.set("phone_hint", "1") -- once ever, after the first fish has explained the basket
            FRESH.say = { tr("phone_first"), clock + 4 }
            log("phone: map and help explained")
        end
    end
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
        BOOK.weigh(late)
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
    hooked: number, warned_at: number, strain: number, seen: number, -- strain: seconds above the limit
    high: number, pull: number, load: number, last: number, -- pull: when the tension last went up
}
local line: Line? = nil

-- Line messages go to the subtitle line: the hint box would block the reel
-- input while it is shown.
local line_sub: number? = nil

local function line_message(text: string, ms: number): boolean
    local ok, h = pcall(if TEXT.cjk and TEXT.cjk.ready() then TEXT.cjk.subtitle else vise.subtitle.show, text, ms)
    if ok and type(h) == "number" and h ~= 0 then
        line_sub = h
        return true
    end
    log("subtitle not shown: " .. tostring(h))
    return false
end

FRESH.line = function(text: string, ms: number?): boolean
    return line_message(fit(text), ms or math.max(4000, #text * 65))
end

local function clear_line_message()
    if line_sub ~= nil then
        pcall(if TEXT.cjk and line_sub > 910000000 then TEXT.cjk.clear_subtitle else vise.subtitle.clear, line_sub)
        line_sub = nil
    end
end

-- The tension bar. The tick fills in what to show, the HUD callback draws it. It goes by the
-- real time: in the pause menu the ticks stop and the bar has to go away.
local bar: any = { on = -math.huge, drawn = -math.huge, level = 0.0, shown = 0.0, a = 0.0, text = "", snapped = -math.huge, reel = -math.huge, spin = 0.0, mx = 0.0, my = 0.0,
    look_lr = vise.joaat("INPUT_LOOK_LR"), look_ud = vise.joaat("INPUT_LOOK_UD"), look = 0.0, wet = -math.huge }

-- Is he reeling in right now? A fighting fish pulls on the line too, and so does leading it
-- with the rod: neither must count. Controller: the right stick, but only while it turns
-- round and round, or Square / X (the game's "hold to reel"). Keyboard and mouse: Space or
-- X, or the mouse or I J K L round and round.
function bar.reeling(dt: number): boolean
    local i = vise.input
    local x, y = i.pad_axis("RX"), i.pad_axis("RY")
    if math.abs(x) + math.abs(y) < 0.35 then
        x = (if i.is_down(0x4C) then 1 else 0) - (if i.is_down(0x4A) then 1 else 0)
        y = (if i.is_down(0x49) then 1 else 0) - (if i.is_down(0x4B) then 1 else 0)
    end
    if x == 0 and y == 0 then -- the mouse, as the game sees it; smoothed, a hand never draws a clean circle
        local ok1, lx = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, bar.look_lr)
        local ok2, ly = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, bar.look_ud)
        local k = math.min(dt * 12, 1)
        bar.mx += ((if ok1 and type(lx) == "number" and lx == lx then lx else 0) - bar.mx) * k
        bar.my += ((if ok2 and type(ly) == "number" and ly == ly then ly else 0) - bar.my) * k
        if math.abs(bar.mx) + math.abs(bar.my) > 0.04 then
            x, y = bar.mx, bar.my
        end
    else
        bar.mx, bar.my = 0, 0
        if math.abs(x) + math.abs(y) < 0.35 then
            x, y = 0, 0
        end
    end
    if x == 0 and y == 0 then
        bar.spin, bar.angle = 0, nil
    else
        local angle = math.atan2(y, x)
        local turned = if bar.angle then math.abs((angle - bar.angle + math.pi) % (math.pi * 2) - math.pi) else 0
        bar.angle = angle
        bar.spin = math.min(bar.spin * math.exp(-dt * 4) + turned, 1.2)
    end
    if bar.spin > 0.6 or i.pad_is_down("X") then
        return true
    end
    for _, key in SNAP_AFTER.reel do
        if i.is_down(key) then
            return true
        end
    end
    return false
end

function bar.works(): boolean
    return LINE_BAR ~= false and vise.perf.now_ms() - bar.drawn < 1000
end

pcall(vise.ui.on_hud, function()
    local w, h = vise.ui.viewport_size()
    if LINE_BAR == false or w <= 0 or h <= 0 then
        return
    end
    local now = vise.perf.now_ms()
    local dt = math.clamp((now - bar.drawn) / 1000, 0, 0.1)
    bar.drawn = now
    if SPEAR.stopped() then
        bar.a = 0
        return
    end
    bar.a = math.clamp(bar.a + (if now - bar.on < 300 then dt else -dt) * 5, 0, 1)
    if bar.a <= 0 then
        bar.shown = 0
        return
    end
    bar.shown += (bar.level - bar.shown) * math.min(1, dt * 12)
    local v, a = bar.shown, bar.a
    local r, g, b = 0.36, 0.80, 0.42
    if v >= 0.6 then
        r, g, b = 0.95, 0.26, 0.21
        a *= 0.8 + 0.2 * math.sin(now / 60) -- red pulses
    elseif v >= 0.35 then
        r, g, b = 1, 0.80, 0.20
    end
    local bw, bh = h * 0.30, h * 0.014
    local x, y, m = (w - bw) / 2, h * LINE_BAR, h * 0.003
    vise.ui.draw_rect(x - m, y - m, bw + m * 2, bh + m * 2, 0, 0, 0, 0.6 * bar.a, bh / 2 + m)
    do -- at least a green dot
        vise.ui.draw_rect(x, y, math.max(bw * math.min(v, 1), bh), bh, r, g, b, a, bh / 2)
    end
    for _, at in { 0.35, 0.6 } do -- where yellow and red begin
        vise.ui.draw_rect(x + bw * at - 1, y, 2, bh, 0, 0, 0, 0.55 * bar.a)
    end
    local px = h * 0.022
    local ty = y - px * 1.45
    for i = 1, 2 do -- a shadow, then the text
        local o, c = if i == 1 then 1.5 else 0, if i == 1 then 0 else 1
        if vise.ui.draw_text_px then
            TEXT.px(vise.ui, w / 2 + o, ty + o, bar.text, px, c, c, c, bar.a, 1, 1)
        else -- before VISE 0.9.5: one size only
            vise.ui.draw_text(x + o, ty + o, bar.text, c, c, c, bar.a)
        end
    end
end)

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
    if bar.works() then -- the subtitle line often belongs to Jason just then
        bar.snapped = clock
    else
        line_message(tr("line_snapped"), 5000)
    end
    if SNAP_METHOD == "delete_fish" or SNAP_METHOD == "delete_and_line_off" then
        if l.fish and exists(l.fish) then
            delete_entity(l.fish)
        end
    end
    if SNAP_METHOD == "line_off" or SNAP_METHOD == "delete_and_line_off" then
        if l.rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", l.rod, true)
            bar.off_rod, bar.off_until = l.rod, clock + 2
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
    if not bar.seen then
        bar.seen = true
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
        hooked = clock, warned_at = math.huge, strain = 0, seen = clock,
        high = 0, pull = -math.huge, load = 0, last = 0,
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
    -- After letting go the game's value stays up or sinks slowly: only a value that still
    -- goes up (or holds its height) means that he keeps reeling.
    if v >= l.high then
        l.high, l.pull = v, clock
    elseif v < l.high - 0.012 or clock - l.pull > 0.5 then
        l.high, l.pull = v, -math.huge
    end
    l.tension = v
    l.top = math.max(l.top, v)
    l.rod = handle_from_hex(p.rod) or l.rod
    l.at = clock
    local limit = l.limit
    if limit == nil then
        return
    end
    if v >= limit * SNAP_WARN and not l.warned then
        l.warned, l.warned_at = true, clock
        if not bar.works() then
            line_message(tr("line_tight"), 3000)
        end
    elseif v < limit * 0.4 and l.warned then
        l.warned, l.warned_at = false, math.huge
        clear_line_message()
    end
end)

-- What the parts in scripts/lib/Patasnijak_FishBasket_parts.luau may use. These six change all
-- the time, so the parts always ask for them (and "cooler" and "last_rolled" can be set from there).
local LIVE = {
    __index = function(_: any, key: string): any
        if key == "clock" then return clock end
        if key == "cooler" then return cooler end
        if key == "basket" then return basket end
        if key == "catch" then return catch end
        if key == "reading" then return reading end
        if key == "last_rolled" then return last_rolled end
        return nil
    end,
    __newindex = function(_: any, key: string, value: any)
        if key == "cooler" then
            cooler = value
        elseif key == "last_rolled" then
            last_rolled = value
        else
            error("fish_basket: a part may not set " .. key)
        end
    end,
}
local Draw = PARTS.draw(setmetatable({
    GLOW_DARK = GLOW_DARK,
    GLOW_HIDE_BEHIND = GLOW_HIDE_BEHIND,
    GLOW_HIDE_FLAGS = GLOW_HIDE_FLAGS,
    GLOW_IMAGE = GLOW_IMAGE,
    GLOW_LIGHT = GLOW_LIGHT,
    GLOW_LIGHT_RANGE = GLOW_LIGHT_RANGE,
    GLOW_MAX = GLOW_MAX,
    GLOW_MIN = GLOW_MIN,
    GLOW_MIN_DISTANCE = GLOW_MIN_DISTANCE,
    GLOW_PULSE = GLOW_PULSE,
    GLOW_SIZE = GLOW_SIZE,
    GRILL_LOOK = GRILL_LOOK,
    LURE_GLOW = LURE_GLOW,
    SPEAR = SPEAR,
    TEXT = TEXT,
    TURN_KEYS = TURN_KEYS,
    call = call,
    coords = coords,
    exists = exists,
    fit = fit,
    handle_from_hex = handle_from_hex,
    is_entity = is_entity,
    log = log,
    model_of = model_of,
    notify = notify,
    player = player,
    tr = tr,
    vise = vise,
} :: any, LIVE))

local function update_line()
    if bar.off_until ~= nil and clock >= bar.off_until then
        if bar.off_rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", bar.off_rod, false)
        end
        bar.off_until, bar.off_rod = nil, nil
    end
    if LINE_BAR ~= false and SNAP_LIMITS[LINE_SNAP] ~= nil and clock >= bar.look then
        bar.look = clock + 0.25
        if catch == nil and Draw.lure_state() == "water" then
            bar.wet = clock
        end
    end
    local wet = catch == nil and clock - bar.wet < 0.8 -- (a wave or a jump doesn't make the bar blink)
    if wet then -- no fish yet: an empty bar
        bar.on, bar.level, bar.text = vise.perf.now_ms(), 0, tr("bar_ok")
    end
    local l = line
    if l ~= nil and not l.snapped and l.limit ~= nil then
        -- one short pull is no reason to lose the fish: the line has to stay too tight for a while
        local dt = math.min(clock - l.seen, 0.25)
        l.seen = clock
        local hold = (SNAP_AFTER[LINE_SNAP] or 2) * (if TEXT.pad(vise.input) then 1 else SNAP_AFTER.keys)
        if bar.reeling(dt) then
            bar.reel = clock
        end
        local reeling = clock - bar.reel < 0.15 -- (long enough for quick taps)
        -- The game's own tension takes seconds to sink after he lets go. The line's load follows
        -- it up while he reels, but sinks at once when he stops, and goes on from there.
        if reeling then
            l.load += math.max(l.tension - l.last, 0)
        else
            l.load -= l.limit * dt / 0.8
        end
        l.last = l.tension
        l.load = math.clamp(l.load, 0, l.tension)
        if reeling and l.load >= l.limit and clock - l.pull <= 0.5 then
            -- in the first seconds after the bite it only counts so that the line can't be due too soon
            if clock - l.hooked >= SNAP_AFTER.start - hold then
                l.strain = math.min(l.strain + dt, hold)
            end
            if clock - l.warned_at > 2.5 and l.strain < hold then
                l.warned_at = clock - 1.5 -- say it again, it counts as warned
                if not bar.works() then
                    line_message(tr("line_tight"), 3000)
                end
            end
            if l.strain >= hold and clock - l.hooked >= SNAP_AFTER.start
                and clock - l.warned_at >= SNAP_AFTER.warned then
                snap_line(l)
            end
        else
            l.strain = math.max(0, l.strain - dt * 2)
        end
        -- the bar: up to the limit the pull itself, above it how long the line still holds
        local landed = catch ~= nil or (reading ~= nil and reading.at >= l.hooked)
        if not l.snapped and not landed and (wet or clock - l.at < 1.5) then
            bar.on = vise.perf.now_ms()
            local pull = math.min(l.load / l.limit, 1)
            bar.level = 0.5 * pull + 0.5 * math.min(l.strain / hold, 1)
            bar.text = tr(if bar.level >= 0.6 then "bar_stop" elseif bar.level >= 0.35 then "bar_careful" else "bar_ok")
        end
    end
    if clock - bar.snapped < 4 then
        bar.on, bar.level, bar.text = vise.perf.now_ms(), 1, tr("bar_snapped")
    end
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
        end_catch()
        FRESH.line(tr("full_body", BASKET_SIZE))
        log("basket full: " .. c.species.en .. " not kept")
        return
    end
    local fish, weighed = make_fish(c.species)
    table.insert(basket, fish)
    BOOK.caught(fish, "r")
    save()
    end_catch()
    if DELETE_KEPT_FISH then
        delete_entity(c.entity)
    end
    if COOLER and #basket < BASKET_SIZE and vise.storage.get("first_catch_hint") == nil then
        -- once ever: where the cooler is (players of 1.4 looked for it)
        vise.storage.set("first_catch_hint", "1")
        log("first catch: cooler explained")
        FRESH.line(tr("first_catch", name_of(fish), #basket, BASKET_SIZE))
    end
    if FRESH.on and vise.storage.get("fresh_hint") == nil then
        vise.storage.set("fresh_hint", "1") -- explained once ever
        FRESH.say = { tr("fresh_first", FRESH.cooler), clock + 7 }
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

-- The carton he carries the cooler on: the game doesn't always let it be deleted at once (it fell off a boat and swam there)
FRESH.trash = {} :: { { e: string, at: number, n: number, x: number?, y: number, z: number, model: string? } }
function FRESH.throw_away(h: string)
    local x, y, z = coords(h)
    table.insert(FRESH.trash, { e = h, at = clock + 0.3, n = 0, x = x, y = y, z = z, model = model_of(h) })
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", h, false, false)
    delete_object(h)
end
function FRESH.sweep()
    for i = #FRESH.trash, 1, -1 do
        local t = FRESH.trash[i]
        if clock >= t.at then
            t.at, t.n = clock + 0.5, t.n + 1
            local there = exists(t.e)
            if there and t.n <= 20 then
                delete_object(t.e)
                delete_entity(t.e)
            else
                table.remove(FRESH.trash, i)
                if t.n > 1 then
                    log(string.format("cooler: carton %s after %d tries", if there then "hidden, not deleted" else "gone", t.n))
                end
                if t.x and t.model then -- (is there another one? only told)
                    local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", t.x, t.y, t.z, 4.0, t.model, 0, false)
                    if ok and is_entity(h) and h ~= t.e and exists(h) then
                        log("cooler: one more carton lies there, model " .. t.model)
                    end
                end
            end
        end
    end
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
        FRESH.throw_away(held)
    end
    c.held = nil
    if c.mode == "taking" or c.mode == "carried" then
        c.mode = "ground"
    end
    c.box, c.asked, c.wait = nil, false, 0
end

local cut = { at = nil :: number?, since = 0, ticks = 0, fish = nil :: string? } -- at = at the latest then

-- Ends the catch screen the way "throw back" does: rod flag 32. The game then
-- lets go of the fish, and update_cooler lays it into the box.
local function release_catch(ped: string)
    local ok, rod = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
    if ok and is_entity(rod) then
        call("OBJECT::_SET_FISHING_ROD_STATE_FLAGS", "h,i32,b->", rod, 32, true)
        if THROW_ANIM == "cut" then
            cut.at, cut.since, cut.ticks = clock + 0.15, vise.perf.now_ms(), 0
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
    c.made = { c.x, c.y, c.z }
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
    local at = if c.mode == "car" and c.made then c.made else { c.x, c.y, c.z } -- (the car may have driven on)
    for _, mission in { true, false } do
        local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            at[1], at[2], at[3], if c.mode == "car" then 2.5 else 0.8, COOLER_HASH, 0, mission)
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

local function new_cooler(ped: string, beside: boolean?): CoolerBox?
    -- behind him if there is ground, else beside or in front of him (on a jetty with the
    -- water behind him it fell into the sea)
    local firm = false
    local x, y, z: number?, number, number = nil, 0, 0
    local fx, fy, fz: number?, number, number = nil, 0, 0
    local places = { { 0.3, -COOLER_BEHIND }, { 0.3, -1.4 }, { -1.5, -0.3 }, { 1.5, -0.3 }, { 0.3, 1.7 }, { 0, 0.9 } }
    if beside then -- called from the menu: right next to him
        table.insert(places, 1, { -0.95, 0.35 })
        table.insert(places, 1, { 0.95, 0.35 })
    end
    local px, py, pz = coords(ped)
    local boat = SPEAR.boat_of(ped)
    for i, at in places do
        local ok, ax, ay, az = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, at[1], at[2], -0.9)
        if ok and type(ax) == "number" then
            if fx == nil then
                fx, fy, fz = ax, ay, az
            end
            local ground, height = SPEAR.below(ax, ay, az + 1.2, az - 0.8, 1 + 16, ped)
            if ground and boat and SPEAR.below(ax, ay, az + 1.2, az - 1.5, 2, ped) then
                ground = false -- something lying on the deck, not the jetty
            end
            if ground and beside and i <= 2 and px then -- (not into a wall or a car he stands next to)
                local k = 1.4
                ground = not SPEAR.hit_point(px, py, pz - 0.4, px + (ax - px) * k, py + (ay - py) * k, pz - 0.4, 1 + 2 + 16, ped)
            end
            if ground then
                x, y, z = ax, ay, az
                if height and height > az and height < az + 1.2 then
                    z = height + 0.02 -- a jetty higher than the deck he stands on
                end
                firm = true
                if i > 1 then
                    log("cooler: first place not free, place " .. i .. " taken")
                end
                break
            end
        end
    end
    if x == nil then
        x, y, z = fx, fy, fz -- no ground found anywhere: behind him, as before
    end
    if x == nil then
        return nil
    end
    local okh, heading = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    local h = if okh and type(heading) == "number" then heading else 0
    -- sideways to you (the heading may come in degrees or radians)
    h = if math.abs(h) > 6.3 then h + 90 else h + math.pi / 2
    local c: CoolerBox = { x = x, y = y, z = z, h = h, fish = {}, box = nil, asked = false, wait = 0, prompt = nil, shown = {}, next_slot = 0, release = false, grounded = 0,
        mode = "ground", car = nil, spot = nil, car_wait = 0, shut_at = nil, firm = firm }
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

-- Can this catch go into the cooler at once? (standing close by, or on the boat he is on)
FRESH.chill_count = function(): number?
    local c = cooler
    if c == nil then
        return 0
    end
    local can = c.mode == "ground" or (c.mode == "car" and c.spot ~= nil and c.spot.boat == true)
    return if can and #c.fish < COOLER_SIZE then #c.fish else nil
end

-- chosen = the player wants it there, although the basket has room
local function into_cooler(ped: string, chosen: boolean?)
    local c = catch
    if c == nil then
        return
    end
    -- 1.4: the basket comes first (Jason has it on him); the cooler is for when it is full
    if #basket < BASKET_SIZE and not chosen then
        keep_fish()
        return
    end
    local deck = cooler ~= nil and cooler.mode == "car" and cooler.spot ~= nil and cooler.spot.boat == true
    if cooler and not deck and (cooler.mode == "car" or cooler.mode == "taking") then
        -- the cooler is in the car (or just being taken): no room for this one
        keep_fish()
        return
    end
    local px, py, pz = coords(ped)
    local box = cooler
    local first = box == nil
    local near = box ~= nil and not box.dive and px ~= nil
        and dist2(box.x, box.y, box.z, px, py, pz) <= COOLER_NEW_RANGE * COOLER_NEW_RANGE
    if deck or ((box == nil or box.mode == "ground") and not near and ((box and box.dive) or SPEAR.on_boat(ped))) then
        -- out at sea: no box in the water; its fish are kept, and it comes once he is on land
        if box == nil then
            box = new_cooler(ped)
        elseif not deck and box.dive == nil then
            cooler_leave_world()
        end
        if box then
            cooler = box
            handled[c.entity] = clock
            if #box.fish >= COOLER_SIZE then
                end_catch()
                FRESH.line(tr("cooler_full", COOLER_SIZE))
                return
            end
            if not deck then
                box.dive = box.dive or 0 -- (update_cooler puts it onto the boat)
            end
            local fish, weighed = make_fish(c.species)
            table.insert(box.fish, fish)
            BOOK.caught(fish, "r")
            save()
            end_catch()
            delete_entity(c.entity)
            if not chosen then
                FRESH.line(tr("cooler_in", describe(fish), #box.fish, COOLER_SIZE))
            end
            log("into the cooler at sea: " .. describe(fish) .. (if weighed then " (weighed)" else " (estimated)"))
            return
        end
    end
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
        end_catch()
        FRESH.line(tr("cooler_full", COOLER_SIZE))
        return
    end
    local fish, weighed = make_fish(c.species)
    table.insert(cb.fish, fish)
    BOOK.caught(fish, "r")
    save()
    end_catch()
    -- the fish itself goes onto the ice; the oldest one leaves when too many lie there
    in_cooler[c.entity] = true
    cut.fish = c.entity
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
    if first and not chosen then
        FRESH.line(tr("cooler_started", BASKET_SIZE))
    end
    log("into the cooler: " .. describe(fish) .. (if weighed then " (weighed)" else " (estimated)"))
end

local cooler_check = 0.0

local pick_up_cooler: () -> ()
local put_down_cooler: (string) -> ()
local update_carry: (CoolerBox, string, number) -> ()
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
    for _, flags in { 70, 127, 12294 } do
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
local function trunk_spot(v: string): { x: number, y: number, z: number, lid: boolean, rear: number, boat: boolean?, floor: boolean? }?
    if SPEAR.is_boat(v) then
        return SPEAR.deck(v, player())
    end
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
    if SPEAR.decks[v] then
        return true -- a boat's deck is always open
    end
    local ok, r = call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", v, TRUNK_DOOR)
    return ok and type(r) == "number" and r > 0.5
end

local function spot_world(v: string, sp: { x: number, y: number, z: number, lid: boolean, rear: number, boat: boolean?, floor: boolean? }): (number?, number, number)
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
    local z = sp.z
    if sp.floor and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", COOLER_HASH, dims_min, dims_max) then
        local under = buffer.readf32(dims_min, 8)
        if under > -1 and under < 0.5 then
            z -= under -- its underside on the deck
        end
    end
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, box, v, -1,
        sp.x, sp.y, z, 0, 0, math.pi / 2, false, false, false, false, 2)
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
        FRESH.throw_away(held)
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
-- He already carries something of the game (a saddlebag): it is not ours, and must never be taken for the carton
local function carries_other(ped: string): boolean
    if box_in_hands(ped) == nil then
        return false
    end
    FRESH.say = { tr("cooler_carry_other"), clock + 0.3, 6500 } -- (once the menu is closed)
    log("cooler: he carries something else, not taken")
    return true
end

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
    if carries_other(ped) then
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
    local boat = SPEAR.boat_of(ped)
    if boat then
        local ok, lx, ly, lz = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", boat, x :: number, y, z)
        if ok and type(lx) == "number" then
            -- (where the box left his hands is too high: it hung in the air)
            local floor = FRESH.deck_under(boat, ped, lx, ly, x :: number, y, z)
            SPEAR.decks[boat] = if floor then { x = lx, y = ly, z = floor, lid = false, rear = ly, boat = true, floor = true } else nil
            log(if floor then string.format("boat: put down, deck %.2f m below his hands", lz - floor) else "boat: no deck under it, looking for a place")
            if SPEAR.into_boat(c, ped, boat) then
                return
            end
        end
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

-- How high the deck is under this place (boat space); nil = nothing there
FRESH.deck_under = function(v: string, ped: string, lx: number, ly: number, x: number, y: number, z: number): number?
    local ok, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        x, y, z + 0.4, x, y, z - 2, 2, ped, 7)
    if not ok or type(probe) ~= "number" or probe == 0 then
        return nil
    end
    buffer.writei32(probe_hit, 0, 0)
    local ok2, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
        probe, probe_hit, probe_pos, probe_normal, probe_entity, false)
    if not ok2 or state ~= 2 or buffer.readi32(probe_hit, 0) == 0 then
        return nil
    end
    local ok3, hx, hy, hz = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", v,
        buffer.readf32(probe_pos, 0), buffer.readf32(probe_pos, 4), buffer.readf32(probe_pos, 8))
    return if ok3 and type(hz) == "number" and math.abs(hx - lx) < 0.4 and math.abs(hy - ly) < 0.4 then hz else nil
end

SPEAR.into_boat = function(c: CoolerBox, ped: string, v: string): boolean
    local sp = SPEAR.deck(v, ped)
    if sp == nil then
        return false
    end
    c.mode, c.car, c.spot, c.car_wait, c.dive = "car", v, sp, 0, nil
    c.car_model = model_of(v)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
    if c.box and exists(c.box :: string) then
        attach_in_car(c, false)
    end
    save()
    log(string.format("cooler: into the boat (%d fish)", #c.fish))
    return true
end

local function take_out_of_car()
    carry_quiet.until_t = clock + 1.0
    local c, ped = cooler, player()
    if c == nil or ped == nil or c.mode ~= "car" or c.box == nil or hands_full(ped) then
        return
    end
    if carries_other(ped) then
        return
    end
    start_taking(c, ped, "car")
    log("cooler: taking it out of the car")
end

FRESH.take_out = take_out_of_car
FRESH.on_deck = function(c: CoolerBox): boolean
    return c.mode == "car" and c.spot ~= nil and c.spot.boat == true
end

-- A box just made has no breakable pieces yet for a moment: put into the car at once, its lid
-- came open. It waits, still and unseen, until the game says the pieces are held.
FRESH.settle = function(c: CoolerBox)
    local s, box = FRESH.settling, c.box
    if s == nil then
        return
    end
    if box == nil or c.mode ~= "car" then
        FRESH.settling = nil
        return
    end
    local ok, n = call("VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", box, false)
    if clock - s > 0.3 and (not ok or n ~= 0 or clock - s > 2) then
        FRESH.settling = nil
        attach_in_car(c, true)
        log(string.format("cooler: back in the car after %.1f s (lid held: %s)", clock - s, if ok then tostring(n) else "?"))
    end
end

on_box_found = function(c: CoolerBox)
    if c.mode == "car" then
        local box = c.box :: string
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, false, false)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, true)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, false)
        FRESH.settling = clock
    elseif c.mode == "carried" and c.held and exists(c.held :: string) then
        seat_on_box(c)
    end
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
    local oks, swim = call("PED::IS_PED_SWIMMING", "h->b", ped)
    if (oks and swim == true) or SPEAR.on_boat(ped) or SPEAR.indoors(ped) then
        c.dive = 0 -- at sea: onto the boat he is on, or once he is on land
        save()
        return
    end
    save()
    notify(tr("cooler_title"), tr("cooler_car_gone", #c.fish))
end
local near_car: string? = nil
local unload_reach = false

local function trunk_key(): boolean
    return vise.input.pad_just_pressed(TRUNK_KEYS.pad) or vise.input.just_pressed(TRUNK_KEYS.key)
end

-- his line is out: no button at the cooler then
FRESH.casting = function(ped: string): boolean
    return Draw.lure_state() == "water" and hands_full(ped)
end

-- Why there is no button although he stands next to the cooler (once per reason, for the log)
FRESH.no_button = function(ped: string, c: CoolerBox, d2: number)
    local why = if catch then "he holds a catch" elseif FRESH.casting(ped) then "his line is out"
        elseif cannot_carry(ped) then "he swims, sits or lies" elseif c.prompt == nil then "the game made no button" else nil
    if why == nil or d2 > 2.5 * 2.5 then
        FRESH.why, FRESH.why_at = nil, clock
    elseif clock - (FRESH.why_at or clock) > 3 and FRESH.why ~= why then
        FRESH.why = why
        log("cooler: no button: " .. why)
    end
end

-- The cooler was just put down: the animation ends once he wants to walk (it held him for a moment)
FRESH.walk_off = function(ped: string)
    local l = FRESH.let
    if l == nil then
        return
    end
    local c = cooler
    local x, y = coords(ped)
    if x == nil or clock - l.t > 4 or c == nil or c.mode == "taking" or c.mode == "carried" or cannot_carry(ped) or hands_full(ped) then
        FRESH.let = nil
        return
    end
    if l.cut == nil then
        local i = vise.input
        local push = math.abs(i.pad_axis("LX") or 0) > 0.35 or math.abs(i.pad_axis("LY") or 0) > 0.35
        for _, k in { "W", "A", "S", "D" } do
            push = push or i.is_down(k)
        end
        if push and clock - l.t > 0.35 then
            l.cut, l.x, l.y = clock, x, y
            -- (CLEAR_PED_TASKS alone left him standing for 3.5 s: the game waits for its box, which is gone)
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
            log(string.format("cooler: put-down cut short, box %.2f m away", math.sqrt((c.x - x) ^ 2 + (c.y - y) ^ 2)))
        end
    elseif (x - l.x) ^ 2 + (y - l.y) ^ 2 > 0.4 ^ 2 then
        log(string.format("cooler: walked off %.2f s after he pushed (%.2f s after putting it down)", clock - l.cut, clock - l.t))
        FRESH.let = nil
    end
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
            car_saved_at = nil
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
            FRESH.let = { t = clock }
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
            local last = car_saved_at
            if last == nil or (x - last.x) ^ 2 + (y - last.y) ^ 2 > 5 * 5 then
                -- loaded again now, it stands here (before: inside the car it came out of)
                car_saved_at = { x = x, y = y }
                save()
            end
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
                line_message(tr("trunk_load_line", TEXT.key_label(TRUNK_KEYS.key, current_lang)), 3000)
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
            for _, flags in { 70, 127, 12294 } do
                local ok, h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", px, py, pz, 25.0, "0x0000000000000000", flags)
                if ok and is_entity(h) and exists(h) and model_of(h) == c.car_model then
                    found, how = h, "same model nearby"
                    break
                end
            end
        end
        if found == nil and near then
            for _, flags in { 70, 127, 12294 } do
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
        elseif found and SPEAR.is_boat(found) then
            -- his boat, but too far away to feel for its deck: the cooler is on it and shows once
            -- he comes near
            local bx, by, bz = coords(found)
            if bx then
                c.x, c.y, c.z = bx, by, bz
            end
            if c.car_wait >= 0 then
                log("cooler: boat from the save found (" .. how .. "), the box comes when he is near")
            end
            c.car_wait = -1
        else
            -- not found within 15 s (near or far): it stands behind Jason, so it never stays
            -- invisible with its fish (Test 56)
            c.car_wait = math.max(c.car_wait, 0) + 0.5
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
            local oks, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", v)
            if oks and type(speed) == "number" and speed > 1.5 then
                return -- (not beside a car that drives: it would stay on the road)
            end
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
    if FRESH.settling then
        FRESH.settle(c)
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
    if sp and sp.boat then
        local px, py, pz = coords(ped)
        local bx, by, bz = coords(box)
        local d2 = if px and bx then dist2(bx, by, bz, px, py, pz) else math.huge
        local near = d2 < 2.5 * 2.5 and not cannot_carry(ped) and catch == nil and not FRESH.casting(ped) and clock >= carry_quiet.until_t
        if not near then
            drop_prompt(c)
        elseif c.prompt == nil or not c.prompt:exists() then
            c.prompt = GameUI.prompt_on(box, tr("cooler_prompt_menu"), { x = 0, y = 0, z = 0.6 }, function()
                FRESH.open_cooler()
            end)
        end
        if bx == nil then
            FRESH.no_box = FRESH.no_box or not log("cooler: the box on the boat has no place in the world")
        end
        FRESH.no_button(ped, c, d2)
        unload_reach = near and not hands_full(ped) -- (D-pad right works too)
        return
    end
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
        line_message(tr("trunk_unload_line", TEXT.key_label(TRUNK_KEYS.key, current_lang)), 3000)
    end
    unload_reach = reach
end
end

-- Throws the rotten ones out of the basket or the cooler.
FRESH.toss = function(list: { Fish })
    local n = 0
    for i = #list, 1, -1 do
        if FRESH.rotten(list[i]) then
            table.remove(list, i)
            n += 1
        end
    end
    save()
    log(string.format("%d rotten fish thrown away", n))
end

-- Fish between basket and cooler: one by one (the oldest first) or all that fit.
local open_cooler_menu: () -> ()
FRESH.move = function(to_cooler: boolean, page: number?)
    local c = cooler
    -- (into it also when it stands on a boat)
    local function there(): boolean
        return c ~= nil and cooler == c and (c.mode == "ground" or FRESH.on_deck(c))
    end
    if c == nil or not there() then
        return
    end
    local back = if to_cooler then FRESH.basket_menu else open_cooler_menu
    local from, to = if to_cooler then basket else c.fish, if to_cooler then c.fish else basket
    local size = if to_cooler then COOLER_SIZE else BASKET_SIZE
    local list: { Fish } = {}
    for _, f in from do
        if not (to_cooler and f.cooked) then
            table.insert(list, f)
        end
    end
    if #list == 0 then
        back()
        return
    end
    if #to >= size then
        FRESH.line(tr(if to_cooler then "move_cooler_full" else "full_body", size))
        return
    end
    table.sort(list, function(a, b)
        return if (a.age or 0) ~= (b.age or 0) then (a.age or 0) > (b.age or 0) else a.grams > b.grams
    end)
    local first = ((page or 1) - 1) * 8
    if first >= #list then
        first = 0
    end
    local rows, shown = { tr("row_move_all") }, {}
    for i = first + 1, math.min(first + 8, #list) do
        table.insert(rows, row_text(list[i]))
        table.insert(shown, list[i])
    end
    local more = #list > 8
    if more then
        table.insert(rows, tr("row_move_more"))
    end
    table.insert(rows, tr("row_back"))
    local function move(f: Fish)
        local at = table.find(from, f)
        if at and #to < size then
            table.insert(to, table.remove(from, at) :: Fish)
        end
    end
    local ok, err = ask({
        title = tr("cooler_title"),
        options = rows,
        on_cancel = back,
        on_select = function(index)
            if not there() then
                return
            end
            local f = shown[index - 1]
            if index == 1 then
                local before = #to
                for _, one in list do
                    move(one)
                end
                save()
                log(string.format("cooler: %d fish moved %s", #to - before, if to_cooler then "in" else "out"))
            elseif f then
                move(f)
                save()
                log("cooler: " .. f.key .. (if to_cooler then " put in" else " taken out"))
                FRESH.move(to_cooler, page)
            elseif more and index == #shown + 2 then
                FRESH.move(to_cooler, (if first == 0 then 1 else page or 1) + 1)
            else
                back()
            end
        end,
    })
    if not ok then
        log("move menu did not open: " .. tostring(err))
    end
end

-- At the cooler, interact opens a little menu: carry it, or move fish.
FRESH.open_cooler = function()
    open_cooler_menu()
end

open_cooler_menu = function()
    local ped = player()
    if COOLER_CARRY and ped and hands_full(ped) and not GameUI.is_menu_open() then
        notify(tr("cooler_title"), tr(if Draw.lure_state() then "cooler_rod_line" else "cooler_hands_line"))
        log("cooler: hands full, no menu")
        carry_quiet.until_t = clock + 1.0
        return
    end
    local c = cooler
    if c == nil or not (c.mode == "ground" or FRESH.on_deck(c)) or GameUI.is_menu_open() then
        return
    end
    carry_quiet.until_t = clock + 1.0
    local rows, acts = {}, {}
    local function row(key: string, act: () -> (), enabled: boolean?)
        table.insert(rows, { text = tr(key), enabled = enabled ~= false })
        table.insert(acts, act)
    end
    row("row_cooler_carry", if c.mode == "car" then FRESH.take_out else pick_up_cooler)
    row("row_cooler_take_fish", function()
        FRESH.move(false)
    end, #c.fish > 0)
    if FRESH.any_rotten(c.fish) then
        row("row_toss", function()
            FRESH.toss(c.fish)
        end)
    end
    row("row_cooler_away", function()
        cooler_leave_world()
        if #c.fish == 0 then
            cooler = nil
        else -- far below: like one that stands far away
            c.mode, c.car, c.spot, c.z = "ground", nil, nil, -900
            FRESH.line(tr("cooler_stored", #c.fish))
        end
        save()
        log("cooler: put away, fish: " .. #c.fish)
    end)
    row("row_cancel", function() end)
    local ok, err = ask({
        title = tr("cooler_title"),
        body = fit(tr("cooler_menu_body", #c.fish, #basket, BASKET_SIZE)),
        options = rows,
        on_select = function(index)
            if cooler == c and acts[index] then
                acts[index]()
            end
        end,
    })
    if not ok then
        log("cooler menu did not open: " .. tostring(err))
    else
        FRESH.show_cooler(c)
    end
end

-- Where did I leave it? After loading a save the cooler stands where it stood when you saved.
type Marker = { id: number, x: number, y: number, z: number, car: string? }
local marker: Marker? = nil
local marker_check = 0.0
-- Loading a save can take the map markers away: true = set it again. x, y = where it must be
-- (its number may belong to another marker by now). Gives up if that keeps happening.
local markers_lost = 0
SPEAR.marker_lost = function(id: number, x: number?, y: number?): boolean
    if markers_lost >= 40 then
        return false
    end
    local ok, bx, by, bz = call("MAP::GET_BLIP_COORDS", "i32->v3", id)
    if not ok or type(bx) ~= "number" then
        return false
    end
    local none = bx == 0 and by == 0 and bz == 0
    if none then
        GameUI.remove_blip(id) -- (only so that the library forgets it)
    elseif x == nil or y == nil or (bx - x) ^ 2 + (by - y) ^ 2 < 10 * 10 then
        return false
    end
    markers_lost += 1
    log("map marker gone, set again")
    return true
end

cooler_marker = function(ped: string?, dt: number)
    if ped ~= nil then
        FRESH.walk_off(ped)
    end
    marker_check -= dt
    if ped ~= nil and marker_check > 0 then
        return
    end
    marker_check = 0.5
    local c = cooler
    local m = marker
    local want = false
    local car: string? = nil
    if COOLER_BLIP and ped ~= nil and c ~= nil and not c.dive and c.z > -500 and (c.mode == "ground" or c.mode == "car") then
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
    if m and SPEAR.marker_lost(m.id, if m.car then nil else m.x, if m.car then nil else m.y) then
        marker, m = nil, nil
    end
    if want and c and m == nil then
        local at = { coords = { x = c.x, y = c.y, z = c.z }, text = tr("blip_cooler") }
        local id, err = GameUI.blip(if car then { entity = car, text = tr("blip_cooler") } else at)
        if id == nil and car then
            id, err = GameUI.blip(at)
        end
        if id == nil then
            marker_check = 10 -- (tried again later)
            log("no map marker for the cooler: " .. tostring(err))
        else
            marker = { id = id, x = c.x, y = c.y, z = c.z, car = car }
        end
    end
end

local function update_cooler(ped: string, dt: number)
    FRESH.sweep()
    if cut.at ~= nil then
        -- as soon as the game has let go of the fish, his hand can come down
        cut.ticks += 1
        local ok, held = call("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "h->h", ped)
        local free = ok and held ~= cut.fish -- (his rod may stay in it)
        if clock >= (cut.at :: number) or (cut.ticks >= 2 and free) then
            cut.at = nil
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
            log(string.format("cooler: throw-back animation cut after %d ms, hand %s", vise.perf.now_ms() - cut.since, if free then "free" else "not free"))
        end
    end
    local c = cooler
    if c == nil then
        return
    end
    if c.mode ~= "ground" then
        update_carry(c, ped, dt)
        return
    end
    if c.dive then
        -- filled under water
        local ok1, swim = call("PED::IS_PED_SWIMMING", "h->b", ped)
        c.dive = if ok1 and swim == true then 0 else c.dive + dt
        if c.dive < 1.5 then
            return
        end
        local boat = SPEAR.boat_of(ped)
        local at = if boat then new_cooler(ped) else nil
        if boat and not (at and at.firm) and SPEAR.into_boat(c, ped, boat) then
            FRESH.line(tr("cooler_in_boat", #c.fish))
            return
        end
        -- put away, far below: it comes when it is called from the basket menu
        cooler_leave_world()
        c.mode, c.car, c.spot, c.z, c.dive, c.dry, c.wet = "ground", nil, nil, -900, nil, nil, nil
        save()
        log(string.format("cooler: out of the water, put away until it is called (%d fish)", #c.fish))
        FRESH.line(tr("spear_cooler_new", #c.fish))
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
    -- it stands in the sea (saved while diving, or too close to the edge): it is put away instead
    if not c.dry and c.grounded == 0 and exists(box) then
        c.wet = (c.wet or 0) + dt
        if c.wet >= 1 then
            c.dry = true
            local okw, wet = call("ENTITY::IS_ENTITY_IN_WATER", "h->b", box)
            local _, _, bz = coords(box)
            if okw and wet == true and bz < -0.6 then
                log(string.format("cooler: the box stands in the water (z %.1f), it is put away", bz))
                cooler_leave_world()
                c.dive, c.dry, c.wet = 1, nil, nil
                return
            end
        end
    end
    -- "take the cooler" next to the box
    -- (also with the rod in his hand: pressing it then says to put it away; not while the line
    -- is out or he holds a catch)
    local near = d2 < 2.5 * 2.5 and catch == nil and not FRESH.casting(ped)
    local live = c.prompt ~= nil and c.prompt:exists()
    local was = FRESH.button -- where the cooler and he were when the button was made
    if near and live and was and not GameUI.is_menu_open() then
        -- the game can stop showing a button that still exists: a new one then
        local moved = dist2(c.x, c.y, c.z, was.x, was.y, was.z) > 0.12 ^ 2
        if moved or (clock - was.t > 3 and dist2(px, py, pz, was.px, was.py, was.pz) > 0.9 ^ 2) then
            if moved then
                log(string.format("cooler: button made anew, the cooler moved %.2f m", math.sqrt(dist2(c.x, c.y, c.z, was.x, was.y, was.z))))
            end
            pcall(c.prompt.remove, c.prompt)
            c.prompt, live = nil, false
        end
    end
    if near and not live and clock >= carry_quiet.until_t then
        FRESH.button = { x = c.x, y = c.y, z = c.z, px = px, py = py, pz = pz, t = clock }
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
    local prompt, err = nil :: any, nil :: any
    if not SPEAR.drawn then -- VISE draws nothing: the game's own prompt instead of our button
        prompt, err = GameUI.prompt_on(entity, if not COOLER then tr("prompt_keep") elseif #basket < BASKET_SIZE then tr("basket_put_prompt") else tr("cooler_put_prompt"), { x = 0, y = 0, z = 0.4 }, function()
        if COOLER then
            local ped = player()
            if ped then
                into_cooler(ped)
            end
        else
            keep_fish()
        end
    end)
    end
    if prompt == nil and not SPEAR.drawn then
        log("no prompt: " .. tostring(err) .. " (key " .. TURN_KEYS.keep .. " still works)")
    end
    catch = { entity = entity, species = species, prompt = prompt, age = 0, gone = 0 }
    local how = if TEXT.pad(vise.input)
        then tr(if FRESH.combos == false then "how_keep_only" else "how_keep_pad")
        else tr("how_keep_key", TEXT.key_label(TURN_KEYS.keep, current_lang))
    if SPEAR.drawn then
        return -- the button at the fish says it all
    end
    if COOLER then
        notify(species_name(species), tr("cooler_catch", rarity_name(species.rarity)), 4, true)
    else
        notify(species_name(species), tr("catch_body", rarity_name(species.rarity), how), 4, true)
    end
end

local function update_catch(ped: string, dt: number)
    local c = catch
    if c == nil then
        return
    end
    c.age += dt
    local bx, by, bz = coords(c.entity)
    -- The button comes once Jason holds the fish up, not while it comes out of the water
    -- (and X may still be down from landing it)
    if not c.ready and c.age >= SPEAR.keep_after then
        c.ready = true
        log(string.format("catch: button after %.1f s", c.age))
    end
    -- Circle throws it back: the button goes at once and doesn't fly along with the fish
    -- (still in his hands 5 s later: it wasn't thrown, the button comes back)
    if vise.input.pad_just_pressed("CIRCLE") then
        c.thrown = clock
        log("catch: thrown back, the button goes")
    end
    local jx, jy, jz = coords(ped)
    local held = bx ~= nil and jx ~= nil and dist2(bx, by, bz, jx, jy, jz) < 2.2 * 2.2
    local offer = c.ready and c.gone == 0 and held and (c.thrown == nil or clock - c.thrown > 5)
    if offer and bx then
        if c.up == nil then
            -- a hand's breadth above its head: he holds it by the mouth, a quarter of its length
            -- above its middle (0.21 m for a parrotfish of 47 cm)
            local lo, hi = buffer.create(16), buffer.create(16)
            local m = model_of(c.entity)
            local long = 0.47
            if m and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", m, lo, hi) then
                local l = buffer.readf32(hi, 4) - buffer.readf32(lo, 4)
                if l > 0.05 and l < 4 then
                    long = l
                end
            end
            c.up = 0.09 + long * 0.25
        end
        Draw.show_button({ bx, by, bz + c.up }, tr("keep_label"))
        local count = if COOLER and #basket < BASKET_SIZE then FRESH.chill_count() else nil
        if count then
            SPEAR.second = { label = tr("chill_label", count, COOLER_SIZE), at = clock, tri = true, keys = { yes = TURN_KEYS.key, no = FRESH.keys.key } }
            if vise.input.pad_just_pressed(FRESH.keys.pad) or vise.input.just_pressed(FRESH.keys.key) then
                log("catch: straight into the cooler")
                into_cooler(ped, true)
                return
            end
        end
    end
    local pressed = offer
        and (vise.input.pad_just_pressed(TURN_KEYS.pad) or vise.input.just_pressed(TURN_KEYS.key))
    if pressed or vise.input.just_pressed(TURN_KEYS.keep) or pad_combo(PAD_BASKET) then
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
    if COOLER and RELEASE_SECONDS > 0 and still_here and c.age >= RELEASE_SECONDS then
        into_cooler(ped)
        return
    end
    -- Wait as long as the fish is in hand; stop only once it is really gone.
    if c.gone > 1.0 then
        handled[c.entity] = clock
        end_catch()
    end
end

-- harpoon fishing: scripts/lib/Patasnijak_FishBasket_parts.luau
local spear = PARTS.spear(setmetatable({
    BASKET_SIZE = BASKET_SIZE,
    BOOK = BOOK,
    COOLER = COOLER,
    COOLER_KEEP_RANGE = COOLER_KEEP_RANGE,
    COOLER_SIZE = COOLER_SIZE,
    FRESH = FRESH,
    GameUI = GameUI,
    SPEAR = SPEAR,
    TURN_KEYS = TURN_KEYS,
    by_model = by_model,
    call = call,
    cooler_leave_world = cooler_leave_world,
    coords = coords,
    delete_entity = delete_entity,
    describe = describe,
    dist2 = dist2,
    exists = exists,
    handled = handled,
    in_cooler = in_cooler,
    is_entity = is_entity,
    log = log,
    make_fish = make_fish,
    model_of = model_of,
    new_cooler = new_cooler,
    notify = notify,
    player = player,
    save = save,
    show_button = Draw.show_button,
    species_name = species_name,
    tr = tr,
    vise = vise,
} :: any, LIVE))

-- ---------------------------------------------------------------------------
-- Selling
-- ---------------------------------------------------------------------------

-- Spots: "sell" = fish buyer, "cook" = grill spot
type Shop = {
    name: string, kind: string, x: number, y: number, z: number,
    till: boolean?, door: boolean?, crew: boolean?, quiet: boolean?, out: { number }?, factor: number?, hidden: number?, of: string?, reach: number?, -- where staff was met, and what they pay
    prompt: any, blip: number?, blip_failed: boolean?, blip_order: boolean?, blip_full: boolean?, own: boolean?,
    temp: boolean?, -- "Grill here": for now only, not saved
    -- a grill spot's covered grill and coal bag (1.4)
    lid: string?, lid_t: number?, lid_failed: number?,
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
    table.insert(shops, { name = s.name, kind = "sell", x = s.x, y = s.y, z = s.z, prompt = nil, door = s.door, crew = s.crew, reach = s.reach, quiet = s.quiet, out = s.out,
        factor = if s.crew then STAFF.market elseif s.pays then (STAFF :: any)[s.pays] elseif s.door then STAFF.restaurant else nil })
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
    FRESH.sold_at = clock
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

local function pick_fish(title: string, body: string, list: { Fish }, last_row: string, on_pick: (Fish) -> (), on_leave: (() -> ())?, on_back: (() -> ())?, selling: boolean?, cheap: boolean?)
    table.sort(list, function(a, b)
        if cheap then -- the oldest first
            local la, lb = FRESH.left(a), FRESH.left(b)
            if la ~= lb then
                return la < lb
            end
            a, b = b, a
        end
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
local open_shop: (Shop, boolean?) -> ()

local function open_sell_single(shop: Shop, last: string?)
    local raw = fish_where(is_raw)
    if #raw == 0 then
        finish_sell_single()
        return
    end
    local body = (if last then last .. " · " else "") .. tr("which_sell") .. " " .. wallet_text()
    if last then
        FRESH.line(last .. " · " .. wallet_text())
    end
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
        elseif FRESH.any_rotten(sell_source()) then
            notify(shop.name, tr("shop_rotten"))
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
            open_shop(shop, true) -- O: back to "basket or cooler"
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

-- Hands over an order: exactly the fish it needs, out of the basket and the cooler
BOOK.deliver = function(shop: Shop, o: any, fish: { Fish })
    local balance = add_cash(o.pay)
    if balance < 0 then
        notify(tr("shop_title"), tr("pay_failed"))
        log("_ADD_CASH failed")
        return
    end
    local gone: { [Fish]: boolean } = {}
    for _, f in fish do
        gone[f] = true
    end
    local function rest(list: { Fish }): { Fish }
        local keep: { Fish } = {}
        for _, f in list do
            if not gone[f] then
                table.insert(keep, f)
            end
        end
        return keep
    end
    basket = rest(basket)
    if cooler then
        cooler.fish = rest(cooler.fish)
    end
    earned += o.pay
    BOOK.app.orders.done(o, fish)
    save()
    if not SPEAR.drawn then -- (else a receipt is drawn)
        FRESH.line(tr("order_paid", shop.name, o.pay, balance))
    end
end

open_shop = function(shop: Shop, again: boolean?)
    if GameUI.is_menu_open() then
        return
    end
    -- an accepted order of this buyer comes first in his menu
    local order: any, order_fish: { Fish }, order_all, order_text = nil, {}, false, ""
    if BOOK.app and BOOK.app.orders then
        order, order_fish, order_all, order_text = BOOK.app.orders.at(shop.name,
            { basket, if cooler and cooler_at_hand(cooler) then cooler.fish else {} })
    end
    sell_from = "basket"
    buyer.bonus = if shop.name == "Palmer Fisheries" then buyer.guarded_factor() else shop.factor or 1
    local basket_total, basket_raw = source_value(is_raw)
    local c = cooler
    local cooler_total, cooler_raw = 0, 0
    if c then
        for _, f in c.fish do
            if is_raw(f) then
                cooler_total += buyer_price(f)
                cooler_raw += 1
            end
        end
    end
    local here = c ~= nil and cooler_raw > 0 and cooler_at_hand(c)
    -- fish to sell, but in a cooler that isn't here: say so
    local why = if c and cooler_raw > 0 and not here
        then tr(if c.mode == "car" then "shop_cooler_in_car" else "shop_cooler_away", cooler_raw) else nil
    if basket_raw == 0 and not here and order then
        notify(shop.name, fit(tr("order_text", order_text) .. " " .. (why or "")))
        return
    end
    if basket_raw == 0 and not here then
        local rotten = FRESH.any_rotten(basket) or (c ~= nil and FRESH.any_rotten(c.fish))
        if why and FRESH.any_rotten(basket) then
            why = tr("shop_rotten") .. " " .. why
        end
        notify(shop.name, why or tr(if rotten then "shop_rotten" elseif #basket == 0 then "shop_empty" else "shop_only_grilled"))
        return
    end
    -- (the list has no room for text: what this place pays stands at the bottom)
    local pays = if shop.factor and buyer.bonus < 1 then tr("shop_less", (1 - buyer.bonus) * 100 + 0.5)
        elseif buyer.bonus > 1 then tr(if buyer.bonus > GUARDED.bonus then "shop_stealth" else "shop_bonus", (buyer.bonus - 1) * 100 + 0.5)
        else ""
    if (why or pays ~= "") and not again then
        line_message(pays .. (why or ""), 5000)
    end
    -- always choose where from, so you know what you sell (Test 54)
    local ok, err = ask({
        title = shop.name,
        body = fit((if shop.factor and buyer.bonus < 1 then tr("shop_less", (1 - buyer.bonus) * 100 + 0.5)
            elseif buyer.bonus > 1
            then tr(if buyer.bonus > GUARDED.bonus then "shop_stealth" else "shop_bonus", (buyer.bonus - 1) * 100 + 0.5)
            else "")
            .. (if order then tr("order_text", order_text) .. " " else "")
            .. tr("shop_from_body", basket_raw, basket_total, cooler_raw, cooler_total, wallet_text())),
        options = if order then {
            { text = tr("row_order"), enabled = order_all },
            { text = tr("row_from_basket"), enabled = basket_raw > 0 },
            { text = tr("row_from_cooler"), enabled = here },
            { text = tr("row_from_both"), enabled = here and basket_raw > 0 },
            tr("row_cancel"),
        } else {
            { text = tr("row_from_basket"), enabled = basket_raw > 0 },
            { text = tr("row_from_cooler"), enabled = here },
            { text = tr("row_from_both"), enabled = here and basket_raw > 0 },
            tr("row_cancel"),
        },
        on_select = function(index)
            if order then
                index -= 1
            end
            if index == 0 then
                BOOK.deliver(shop, order, order_fish)
            elseif index == 1 then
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
    elseif shop.temp then
        FRESH.stand.asked()
    end
end

-- ---------------------------------------------------------------------------
-- Grilling, eating, nausea
-- ---------------------------------------------------------------------------

-- What the character is doing: grilling, eating or vomiting (a game scenario).
type Action = { kind: string, ends: number, x: number, y: number, z: number, fish: { Fish }, start_at: number?, seconds: number, scene: boolean?, result: any, line_at: number?, served: boolean?, eat: Fish?, left: boolean?, meal: number? }
local action: Action? = nil
local basket_menu: () -> boolean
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

-- What good grilling is worth. q = sides that were perfect (6 = all of them) if none was raw or burnt,
-- else minus the raw and burnt ones.
FRESH.grade = function(q: number): number
    return if q >= 6 then 1.5 elseif q >= 0 then 1 + 0.05 * q else math.max(0.4, 1 + 0.1 * q)
end

-- Health in % of max that this fish restores.
local function heal_percent(f: Fish): number
    local pct = math.clamp(HEAL_BASE + HEAL_PER_SQRT_KG * math.sqrt(f.grams / 1000), HEAL_BASE, HEAL_MAX)
    -- old fish fills less, in step with its price
    return math.min(100, (if f.cooked then pct * FRESH.grade(f.q or 0) else pct * RAW_HEAL_FACTOR) * math.min(FRESH.factor(f), 1))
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
-- takes its place) and Jason steps in front of it. Since 2.0 three fillets lie on the grate and
-- he turns them himself (Patasnijak_FishBasket_grill.luau); if that can't be shown, he cooks
-- with the game's own "flat-top meat" scenario for a while.
local grill_show_start: (string, Shop?) -> ()
local grill_show_stop: () -> ()
local grill_show_update: () -> ()
local spot_grills_update: (string) -> ()
local spot_grill_remove: (Shop) -> ()
do
local GRILL_OPEN = "0xB60B26AE0328AAEC"  -- prop_am_bbq_08a (lid open) -- vise-validate: model-hash
local GRILL_SHUT = "0xB966D8C6DBBAA916"  -- prop_am_bbq_08b (covered) -- vise-validate: model-hash
local COAL_BAG = "0x7771A82575EA2ED3"    -- prop_am_charcoal_bbq_fireking_01a -- vise-validate: model-hash
local FADE = 0.06 -- the new grill stands at once, the old one goes this much later (a slow fade flickers with upscaling)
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
local GRILL_LOAD = 60.0                  -- the covered grill stands while you are this close
local NO_ONE = string.rep("\0", 16)

type Show = {
    grill: string?, lid: string?,
    want: { x: number, y: number, z: number, tx: number, ty: number, t: number }?,
    fade_t: number?,
    hidden: boolean?, -- the open grill stands there unseen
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
                local gone = (sp.lid and not exists(sp.lid :: string)) or (sp.coal and not exists(sp.coal :: string))
                if gone and show == nil and closing == nil then
                    -- loading a save takes them out of the world: set up again
                    log("grill: gone at " .. sp.name .. ", set up again")
                    spot_grill_remove(sp)
                end
                if sp.tx == nil then
                    sp.tx, sp.ty = px, py -- a fixed spot: it looks at where you come from
                end
                if sp.lid == nil and sp.lid_t == nil and clock >= (sp.lid_failed or 0) then
                    clear_leftovers(sp.x, sp.y, sp.z)
                    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GRILL_SHUT, sp.x, sp.y, sp.z, false)
                    sp.lid_t = clock
                elseif sp.lid == nil and sp.lid_t then
                    local g = find_object(GRILL_SHUT, sp.x, sp.y, sp.z, 3.0)
                    if g then
                        sp.lid, sp.lid_t = g, nil
                        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g, true, true)
                        call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", g, false, false)
                        local _, _, gz = coords(g)
                        if sp.own and math.abs(gz - sp.z) > 0.6 then
                            log(string.format("grill: %.1f m off in height at %s, put back", gz - sp.z, sp.name))
                            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", g, sp.x, sp.y, sp.z, false, false, false, 0.0)
                        end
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
                        sp.lid_t, sp.lid_failed = nil, clock + 20 -- tried again then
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

grill_show_start = function(ped: string, spot: Shop?)
    grill_show_stop()
    place_jason = false
    open_heading = nil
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
    show = { want = { x = x, y = y, z = z, tx = tx or x, ty = ty or y, t = clock }, lid = lid }
    -- (no covered grill: Jason stays as he stands)
    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GRILL_OPEN, x, y, z, false)
end

grill_show_stop = function()
    local sh = show
    show = nil
    if FRESH.grill then
        FRESH.grill.stop()
    end
    if sh == nil then
        return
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

-- the open grill, once it stands and Jason is in front of it
FRESH.open_grill = function(): string?
    local sh = show
    local g = if sh then sh.grill else nil
    return if g and exists(g) then g else nil
end

FRESH.show_grill = function()
    local sh = show
    if sh and sh.hidden then
        sh.hidden = nil
        if sh.grill and exists(sh.grill) then
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", sh.grill, true)
        end
        if sh.lid then
            sh.fade_t = clock -- (the covered one goes)
        end
    end
end

grill_show_update = function()
    local cl = closing
    if cl then
        local k = math.min(1, (clock - cl.t) / FADE)
        alpha(cl.lid, 255)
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
        alpha(sh.grill, 255)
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
                local okp, jx, jy, jz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, if FRESH.grill then FRESH.grill.side else JASON_SIDE, (if FRESH.grill then FRESH.grill.ahead else GRILL_DIST) * FRONT, 1.0)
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
                        a.start_at = clock + (if a.scene then 0.1 else 1.0)
                        a.x, a.y, a.z = jx, jy, jz
                    end
                    log("grill: Jason steps up to the grill")
                end
            end
            if FRESH.grill then
                sh.hidden = true -- (FRESH.show_grill)
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", g, false)
            elseif sh.lid then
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
    if FRESH.grill and FRESH.grill.running() then
        return -- (the scene has its own fire)
    end
    -- Fire under the grate: none of the game's props brings its own flames (Fire Test
    -- 0.1), so three small burners flicker on their own. Deep red and dim on purpose:
    -- a bright light turns white on the picture (Test 8). Brighter = more orange.
    local t0 = vise.perf.now_ms()
    Draw.update_flames(g, GRATE_Z, {}, 0, false, {})
    Draw.fire_cost(vise.perf.now_ms() - t0)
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

local GOLDEN_FROM = 6 -- perfect sides: this one fills him up completely
FRESH.grill = TEXT.grill_file.new({
    call = call, log = log, player = player, health = health, text = TEXT, tr = tr,
    turn_key = function(): string
        return TURN_KEYS.key
    end,
    bite_key = function(): string
        for _, k in { TURN_KEYS.key, TURN_KEYS.keep, TURN_KEYS.basket, TURN_KEYS.eat, FRESH.keys.key } do
            if k == "Q" then
                return TURN_KEYS.key -- (he gave Q to something else)
            end
        end
        return "Q"
    end,
    knob = Draw.knob,
    ready = FRESH.show_grill,
    gauge = function(): boolean
        return FRESH.gauge ~= false
    end,
    may_eat = function(r: any): boolean
        -- with full health only a perfect one is offered
        local ped = player()
        local hp, max = nil, 0
        if ped then
            hp, max = health(ped)
        end
        local q = if r.raw + r.burnt > 0 then -(r.raw + r.burnt) else r.green
        return q >= GOLDEN_FROM or (hp ~= nil and hp < max)
    end,
    more = function(): boolean
        local a, ped = action, player()
        if a == nil or ped == nil then
            return false
        end
        a.eat = nil
        local hp, max = health(ped)
        if hp and hp < max then
            for _, f in a.fish do
                if table.find(basket, f) and (a.eat == nil or f.grams < (a.eat :: Fish).grams) then
                    a.eat = f
                end
            end
        end
        return a.eat ~= nil
    end,
    bite = function(n: number, of: number)
        local a, ped = action, player()
        local f = if a then a.eat else nil
        if f == nil or ped == nil then
            return
        end
        if n == 1 then
            remove_fish(f)
            save()
        end
        if a and a.meal then
            a.meal = n
        end
        local hp, max = health(ped)
        if hp then
            set_health(ped, math.min(max, hp + max * heal_percent(f) / 100 / of))
        end
        if n >= of then
            log(string.format(if a and a.meal then "eaten: %s, +%d %%" else "eaten at the grill: %s, +%d %%", name_of(f), heal_percent(f)))
            if (f.q or 0) >= GOLDEN_FROM then
                if max > 0 then
                    set_health(ped, max) -- (a perfect one fills him up whatever its size)
                end
                FRESH.line(tr("grill_golden"))
            end
        end
    end,
})
pcall(vise.ui.on_hud, function()
    if not SPEAR.stopped() then
        local fine, why = pcall(FRESH.grill.draw, vise.ui.viewport_size())
        if not fine and FRESH.grill_told ~= why then
            FRESH.grill_told = why
            log("grill: drawing: " .. string.sub(tostring(why), 1, 200))
        end
    end
end)

local function start_action(ped: string, kind: string, seconds: number, fish: { Fish }, scenario: number, spot: Shop?)
    local x, y, z = coords(ped)
    if x == nil then
        return
    end
    action = { kind = kind, ends = clock + seconds, x = x, y = y, z = z, fish = fish, seconds = seconds }
    if kind == "eat" and FRESH.grill then
        local a = action :: Action
        a.scene, a.served, a.left, a.eat, a.meal, a.line_at = true, true, true, fish[1], 0, clock + 4
        FRESH.grill.meal(ped)
        return
    end
    if kind == "cook" then
        -- the grill comes first; the scenario needs a moment to load (Grill Test 0.3)
        call("STREAMING::_REQUEST_SCENARIO_TYPE_FOR_PED", "h,u32,i32,i32->i32", ped, scenario, 0, 0)
        grill_show_start(ped, spot)
        local a = action :: Action
        a.start_at = clock + 1.0
        a.scene = FRESH.grill ~= nil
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
            else tr(if FRESH.any_rotten(basket) then "rotten_only" else "all_grilled"))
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
    table.sort(raw, function(a, b)
        local pa, pb = price_of(a), price_of(b)
        return if pa ~= pb then pa > pb else a.grams > b.grams
    end)
    local several = if #raw > 1 then 1 else 0 -- (then "Grill all" stands on top)
    local rows: { string } = if several == 1 then { tr("row_grill_all") } else {}
    for n = 1, math.min(#raw, 9) do
        table.insert(rows, row_text(raw[n]))
    end
    table.insert(rows, tr("row_cancel"))
    local ok, err = ask({
        title = spot.name,
        body = fit(tr("which_grill")),
        options = rows,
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
            if several == 1 and index == 1 then
                grill(raw)
            elseif index < #rows then
                grill({ raw[index - several] })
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
        if f.cooked and not FRESH.rotten(f) then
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
        notify(tr("eat_title"), tr(if FRESH.any_rotten(basket) then "rotten_only" else "no_fish"))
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
local function basket_eat_pick(only: number?)
    if busy() or #basket == 0 then
        return
    end
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(tr("eat_title"), tr("cooler_put_down_first"))
        return
    end
    local good = {}
    for _, f in basket do
        if not FRESH.rotten(f) then
            table.insert(good, f)
        end
    end
    if #good == 0 then
        notify(tr("eat_title"), tr("rotten_only"))
        return
    end
    local kinds: { { Fish } } = { {}, {} } -- grilled, raw
    for _, f in good do
        table.insert(kinds[if f.cooked then 1 else 2], f)
    end
    local two = #kinds[1] > 0 and #kinds[2] > 0
    if two and not only then
        local ok, err = ask({
            title = tr("eat_title"), body = tr("which_eat"),
            options = { tr("eat_grilled", #kinds[1]), tr("eat_raw", #kinds[2]), tr("row_back") },
            on_select = function(i)
                if kinds[i] then
                    FRESH.eat_pick(i)
                else
                    basket_menu()
                end
            end,
            on_cancel = function()
                basket_menu()
            end,
        })
        log(if ok then string.format("eat: %d grilled, %d raw", #kinds[1], #kinds[2]) else "eat menu did not open: " .. tostring(err))
        return
    end
    pick_fish(tr("eat_title"), tr("which_eat"), if two and only then kinds[only] else good, tr("row_cancel"), function(f)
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
        if two then
            basket_eat_pick() -- O: back to the two kinds
        else
            basket_menu() -- O: back to the basket menu
        end
    end)
end

FRESH.eat_pick = basket_eat_pick

local function basket_drop_pick()
    if #basket == 0 then
        return
    end
    pick_fish(tr("mod_name"), tr("which_drop"), table.clone(basket), tr("row_cancel"), function(f)
        remove_fish(f)
        save()
        log("thrown away: " .. name_of(f))
        FRESH.drop() -- the next one?
    end, nil, function()
        basket_menu() -- O: back to the basket menu
    end, nil, true)
end

FRESH.drop = basket_drop_pick

basket_menu = function(): boolean
    if GameUI.is_menu_open() then
        return false
    end
    local rows, acts = {}, {}
    local function row(key: string, act: () -> (), enabled: boolean?)
        table.insert(rows, { text = tr(key), enabled = enabled ~= false })
        table.insert(acts, act)
    end
    if #basket > 0 then
        row("row_basket_eat", function()
            basket_eat_pick()
        end)
        local me, box = player(), cooler
        if me and box and on_foot(me) and not box.dive and (box.mode == "ground" or (box.mode == "car" and box.spot and box.spot.boat)) then
            local x, y, z = coords(me)
            if x and dist2(box.x, box.y, box.z, x, y, z) <= COOLER_NEW_RANGE ^ 2 then
                local raw = false
                for _, f in basket do
                    raw = raw or not f.cooked
                end
                row("row_cooler_put_fish", function()
                    FRESH.move(true)
                end, raw and #box.fish < COOLER_SIZE)
            end
        end
        row("row_basket_drop", basket_drop_pick)
    end
    if FRESH.any_rotten(basket) then
        row("row_toss", function()
            FRESH.toss(basket)
        end)
    end
    local ped = player()
    local c = cooler
    if COOLER and ped and (c == nil or ((c.mode == "ground" or c.mode == "car") or c.dive)) and on_foot(ped) then
        local x, y, z = coords(ped)
        local far = if c and x then math.sqrt(dist2(c.x, c.y, c.z, x, y, z)) else 0
        local waits = c ~= nil and c.dive ~= nil
        if SPEAR.indoors(ped) or waits then
            if waits or c == nil or far > COOLER_NEW_RANGE then
                row(if waits then "row_cooler_waits" else "row_cooler_inside", function() end, false)
            end
        elseif c == nil or far > COOLER_NEW_RANGE then
            row(if c then "row_cooler_here" else "row_cooler_new", function()
                local at = new_cooler(ped, true)
                if at == nil then
                    notify(tr("cooler_title"), tr("cooler_no_place"))
                    return
                end
                if cooler then
                    if cooler.mode == "car" then
                        log("cooler: out of the car or off the boat it was left in")
                    end
                    cooler_leave_world()
                    at.fish = cooler.fish
                end
                local boat = SPEAR.boat_of(ped)
                if boat and SPEAR.into_boat(at, ped, boat) then
                    cooler = at -- he stands on it: there, at once
                    save()
                    log("cooler: set up from the menu, on the boat")
                    FRESH.line(tr("cooler_in_boat", #at.fish))
                    return
                end
                if SPEAR.on_boat(ped) and not at.firm then
                    at.dive = 0 -- (update_cooler puts it onto the boat)
                end
                cooler = at
                save()
                log("cooler: set up from the menu")
            end)
            if c and c.z > -500 then
                rows[#rows].text ..= TEXT.far(far, current_unit)
            end
        end
    end
    if SPEAR.rope > 0 and SPEAR.gear == true then
        row(if SPEAR.no_rope then "row_rope_on" else "row_rope_off", function()
            SPEAR.no_rope = not SPEAR.no_rope
            SPEAR.asked = nil
            if SPEAR.mode ~= "ask" then
                SPEAR.mode = if SPEAR.no_rope then "without" else "with"
                vise.storage.set("fish_basket_rope", SPEAR.mode)
            end
            save()
            log("harpoon: " .. (if SPEAR.no_rope then "without" else "with") .. " rope (menu)")
        end)
    end
    if #rows == 0 then
        return false
    end
    row("row_close", function() end)
    local ok, err = ask({
        options = rows,
        on_select = function(index)
            if acts[index] then
                acts[index]()
            end
        end,
    })
    if not ok then
        log("basket menu did not open: " .. tostring(err))
    end
    return ok
end

FRESH.basket_menu = basket_menu

FRESH.served = function(a: Action)
    local r = a.result
    if r and r.raw >= 4 then
        FRESH.line(tr("grill_still_raw"))
        log("grill: served raw, the fish stay as they are")
        return
    end
    local q = if r == nil then 0 elseif r.raw + r.burnt > 0 then -(r.raw + r.burnt) else r.green
    for _, f in a.fish do
        f.cooked, f.age, f.q = true, 0, if q ~= 0 then q else nil
    end
    save()
    log(string.format("grilled: %d fish (fire: %s)", #a.fish, Draw.fire_cost() or "?"))
end

local function finish_action(ped: string)
    local a = action
    if a == nil then
        return
    end
    action = nil
    if not a.served then
        stop_scenario(ped)
    end
    grill_show_stop()
    if a.kind == "vomit" then
        return
    end
    if a.kind == "cook" then
        if not a.served then
            FRESH.served(a)
        end
        return
    end
    -- Eating
    local f = a.fish[1]
    local hp, max = health(ped)
    local gained = 0
    if a.meal then -- (bite by bite, he has his health already)
        if a.meal == 0 then
            log("put back into the basket: " .. name_of(f))
            return
        end
        gained = math.floor(heal_percent(f) * a.meal / 5 + 0.5)
        if f.cooked then
            return
        end
    else
        remove_fish(f)
        save()
    end
    if hp ~= nil and not a.meal then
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

local function update_action(ped: string, dt: number)
    local a = action
    if a == nil then
        return
    end
    local x, y, z = coords(ped)
    if x == nil or not on_foot(ped) then
        if a.served then
            finish_action(ped) -- (what he doesn't eat goes into the basket)
        else
            cancel_action(ped, tr("not_on_foot"))
        end
        return
    end
    local dx, dy, dz = x - a.x, y - a.y, z - a.z
    if a.served then
        if a.left == nil and dx * dx + dy * dy + dz * dz > 2.2 * 2.2 then
            a.left = true
            log("grill: he walked off, it closes")
            local scene = FRESH.grill
            scene.leave()
            FRESH.grill = nil -- (only the grill closes, he goes on eating)
            grill_show_stop()
            FRESH.grill = scene
        end
    elseif dx * dx + dy * dy + dz * dz > 3.0 * 3.0 then
        cancel_action(ped, if a.kind == "cook" then tr("walked_from_grill") else tr("walked_away"))
        return
    end
    if a.start_at and clock >= a.start_at then
        local g = if a.scene then FRESH.open_grill() else nil
        if a.scene and g == nil and clock < a.start_at + 3 then
            return -- (the grill is still on its way)
        end
        a.start_at = nil
        a.scene = g ~= nil and FRESH.grill.start(g, ped)
        if a.scene then
            a.line_at = clock + 3
        else
            FRESH.show_grill()
            log("grill: the old way, " .. a.seconds .. " s")
            a.ends = clock + a.seconds
            play_scenario(ped, SCENARIO_COOK)
        end
    end
    if a.scene then
        a.ends = math.huge
        if a.start_at then
            return
        end
        local fine, r = pcall(FRESH.grill.update, dt, ped, GameUI.is_menu_open() or (BOOK.app ~= nil and BOOK.app.is_open()))
        if not fine then -- (a mistake in the scene must not stop the whole mod)
            log("grill: " .. string.sub(tostring(r), 1, 200))
            pcall(FRESH.grill.stop)
            r = "failed"
        end
        if r == "failed" and a.meal then
            if a.meal > 0 then
                finish_action(ped)
                return
            end
            log("eating: his arm can't be moved, the old way")
            a.scene, a.served, a.meal, a.ends = false, nil, nil, clock + a.seconds
            play_scenario(ped, SCENARIO_EAT)
        elseif r == "failed" then
            a.scene, a.ends = false, clock + a.seconds
            FRESH.show_grill()
            log("grill: the scene can't be shown, the old way, " .. a.seconds .. " s")
            play_scenario(ped, SCENARIO_COOK)
        elseif r == "hurt" then
            if a.served then
                finish_action(ped)
            else
                cancel_action(ped, tr("grill_hurt"))
            end
        elseif r == "left" then
            cancel_action(ped, tr("walked_from_grill"))
        elseif r == "stopped" then
            cancel_action(ped, tr("grill_stopped"))
        elseif r == "over" then
            finish_action(ped)
        elseif r then
            a.result = r
            if FRESH.grill.running() then
                -- they are done; he may eat one of them right here, bite by bite
                FRESH.served(a)
                a.served, a.eat = true, a.fish[1]
                for _, f in a.fish do
                    a.eat = if f.grams < (a.eat :: Fish).grams then f else a.eat
                end
            else
                finish_action(ped)
            end
        elseif a.meal and not FRESH.grill.drawn() and clock >= (a.line_at or 0) then
            FRESH.grill.alone()
        elseif not a.meal and not FRESH.grill.drawn() and clock >= (a.line_at or 0) then
            -- VISE can't draw (frame generation): the keys at least
            a.line_at = clock + 9
            line_message(tr("grill_keys"), 8000)
        end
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
    elseif c.mode ~= "carried" then
        return
    end
    local back = 0
    local i = #basket
    while i >= 1 and #basket > BASKET_SIZE and #c.fish < COOLER_SIZE do
        local f = basket[i]
        if not f.cooked then
            table.insert(c.fish, { key = f.key, grams = f.grams, age = f.age })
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

-- Can he see the place of this button? Two looks, from the eyes and from the chest, that end a bit before
-- it (the counter itself is no wall). Anything unclear counts as seen: better a button too many.
BOOK.sees = function(ped: string, shop: Shop, px: number, py: number, pz: number): boolean
    local dx, dy, dz = shop.x - px, shop.y - py, shop.z - pz
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    if d < 1.2 then
        return true
    end
    local k = (d - 0.4) / d
    local hit, a, b, c = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
    for _, up in { 0.65, 0.2 } do
        local ok, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
            px, py, pz + up, px + dx * k, py + dy * k, pz + up + (dz + 0.3 - up) * k, 19, ped, 4) -- 19: walls, vehicles and things
        if not ok or type(probe) ~= "number" or probe == 0 then
            return true
        end
        local ok2, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
            probe, hit, a, b, c, false)
        if not ok2 or state ~= 2 or buffer.readi32(hit, 0) == 0 then
            return true
        end
    end
    return false
end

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
        if near and shop.kind == "sell" and (BOOK.staff.at(shop) or (shop.till and dx * dx + dy * dy + dz * dz > 64)) then
            near = false
        end
        if near and shop.kind == "sell" then
            if BOOK.sees(ped, shop, px, py, pz) then
                shop.hidden = nil
            else
                shop.hidden = (shop.hidden or 0) + 1
                -- (a button that stands goes away only after two looks: somebody may walk past a post)
                near = shop.prompt ~= nil and (shop.hidden :: number) < 2
            end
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
        -- a buyer who waits for an order is always on the map, with a name of his own
        local waits, full = false, false
        if shop.kind == "sell" and BLIP_MODE ~= "off" and BOOK.app and BOOK.app.orders then
            waits, full = BOOK.app.orders.wants(shop.name)
        end
        want = (want or waits) and not shop.till
        if shop.blip and (shop.blip_order ~= waits or shop.blip_full ~= full) then
            GameUI.remove_blip(shop.blip)
            shop.blip = nil
        end
        shop.blip_order, shop.blip_full = waits, full
        local blip = shop.blip
        if blip and SPEAR.marker_lost(blip, shop.x, shop.y) then
            shop.blip, blip = nil, nil
        end
        if want and blip == nil and not shop.blip_failed then
            local label = if shop.name == "Palmer Fisheries" then tr("blip_guarded", (GUARDED.bonus - 1) * 100 + 0.5, (GUARDED.unseen - 1) * 100 + 0.5)
                else tr(if shop.kind == "cook" then "blip_grill" else "blip_shop")
            label = if waits then tr("blip_order", shop.name)
                elseif shop.own or shop.temp then label
                else shop.name .. " (" .. label .. ")"
            local id, err = GameUI.blip({ coords = { x = shop.x, y = shop.y, z = shop.z }, text = label, style = if full then 0x1857A152 else nil }) -- a pink one (the style of missions; other styles take no colour): all fish at hand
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

-- Staff (1.8). The game has models of its own for every job; these are the ones that buy fish.
-- (a function of its own: the script is close to Luau's limit of 200 locals)
PARTS.staff(setmetatable({
    FRESH = FRESH,
    BOOK = BOOK,
    GameUI = GameUI,
    STAFF = STAFF,
    TEXT = TEXT,
    busy = busy,
    call = call,
    cooler_at_hand = cooler_at_hand,
    coords = coords,
    exists = exists,
    is_entity = is_entity,
    is_raw = is_raw,
    log = log,
    model_of = model_of,
    open_shop = open_shop,
    player = player,
    tr = tr,
    vise = vise,
} :: any, {
    __index = function(t: any, key: string): any
        return if key == "shops" then shops else LIVE.__index(t, key)
    end,
    __newindex = LIVE.__newindex,
})) -- (scripts/lib/Patasnijak_FishBasket_parts.luau)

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

FRESH.grill_here = function()
    -- a covered grill 1.2 m in front of you, for now only
    local p = player()
    local ok, gx, gy, gz = false, 0, 0, 0
    if p then
        ok, gx, gy, gz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", p, 0, 1.2, -0.95)
    end
    if ok and type(gx) == "number" then
        for _, old in table.clone(shops) do
            if old.temp and old.kind == "cook" then
                remove_spot(old)
            end
        end
        local jx, jy = coords(p :: string)
        table.insert(shops, { name = tr("temp_grill"), kind = "cook", x = gx, y = gy, z = gz, prompt = nil, temp = true,
            tx = jx, ty = jy })
        log("grill here")
    end
end

FRESH.stand = TEXT.grill_file.stand({
    call = call, log = log, tr = tr, factor = STAFF.called, again = STAFF.called_again, now = function(): number return vise.time.now() end, indoors = SPEAR.indoors, on_boat = SPEAR.on_boat, hit = SPEAR.hit_point, below = SPEAR.below,
    clock = function(): number return clock end,
    add = function(s: Shop) table.insert(shops, s) end,
    remove = function(s: Shop) if table.find(shops, s) then remove_spot(s) end end,
    standing = function(s: Shop): boolean return table.find(shops, s) ~= nil end,
    say = function(text: string) FRESH.say = { text, clock + 0.3, 5000 } end,
    keeper = function(e: string) FRESH.keepers = FRESH.keepers or {} FRESH.keepers[e] = true end, -- (no market staff, also when he has left)
    mark = function(e: string, off: boolean?)
        handled[e] = if off then nil else math.huge
        in_cooler[e] = if off then nil else true
    end,
})
FRESH.fresh_fish = function(): number -- what a buyer would take: in the basket, or in the cooler if it is at hand
    local n = 0
    for _, list in { basket, if cooler and cooler_at_hand(cooler) then cooler.fish else {} } do
        for _, f in list do
            n += if is_raw(f) then 1 else 0
        end
    end
    return n
end
FRESH.call_buyer = function(ped: string)
    if FRESH.fresh_fish() == 0 then
        log("stand: no fresh fish, he does not come")
        FRESH.say = { tr("stand_no_fish"), clock + 0.3, 5000 }
        return
    elseif FRESH.stand.wait() > 0 then
        log("stand: he comes again in " .. FRESH.stand.wait_text())
        FRESH.say = { tr("stand_wait", FRESH.stand.wait_text()), clock + 0.3, 5000 }
        return
    end
    FRESH.stand.come(ped)
end
FRESH.stand_tick = function()
    local left = FRESH.fresh_fish() > 0
    FRESH.stand.update(FRESH.sold_at or -1, left, GameUI.is_menu_open() or menu_waiting())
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
            options = { tr(if spot.kind == "cook" then "row_own_remove_grill" else "row_own_remove_sell"), tr("row_cancel") },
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
    local ok, err = ask({
        title = tr("own_title"),
        body = tr("own_body"),
        options = { tr("row_own_sell"), tr("row_own_grill") .. (if GRILL_SPACING > 0 and closest then " (" .. tr("own_near") .. ")" else ""), tr("row_grill_here"), tr("row_stand_here"), tr("row_cancel") },
        on_select = function(index)
            if index == 3 then
                FRESH.grill_here()
                return
            elseif index == 4 then
                FRESH.call_buyer(ped)
                return
            end
            if index ~= 1 and index ~= 2 then
                return
            end
            local kind = if index == 2 then "cook" else "sell"
            if kind == "cook" and GRILL_SPACING > 0 then
                if closest then
                    FRESH.say = { tr("grill_too_close", closest.name, math.floor(math.sqrt(best)), math.floor(GRILL_SPACING)), clock + 0.3, 7000 }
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
            FRESH.say = { tr(if kind == "cook" then "own_grill_added" else "own_sell_added"), clock + 0.3, 5000 }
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

-- What lies in the basket or the cooler: as text, the price of it all, what it heals
FRESH.hud_ms, FRESH.panel_a = -math.huge, 0
FRESH.list = function(list: { Fish }): (string, number, number, { any })
    -- Group by species, most valuable first: "Koi ×1 $120 · Spanish Mackerel ×2 $30"
    type Group = { name: string, count: number, value: number, trophy: boolean, left: number, heal: number, bad: boolean?, fish: any?, most: number? }
    local groups: { [string]: Group } = {}
    local order: { Group } = {}
    local food, total = 0, 0
    for _, f in list do
        local s = by_key[f.key]
        local id = f.key .. (if FRESH.rotten(f) then ":r" elseif f.cooked then ":c" .. (f.q or 0) else "")
        local g = groups[id]
        if g == nil then
            g = { name = name_of(f), count = 0, value = 0, trophy = false, left = 100, heal = 0 }
            groups[id] = g
            table.insert(order, g)
        end
        g.count += 1
        g.bad, g.fish = FRESH.rotten(f), f
        local price = if f.cooked then 0 else price_of(f)
        g.value += price
        total += price
        g.left = math.min(g.left, FRESH.left(f)) -- (several: from the oldest ...
        g.most = math.max(g.most or 0, FRESH.left(f)) -- ... to the newest)
        if f.cooked then
            g.heal += heal_percent(f)
            food += heal_percent(f)
        end
        if s and not f.cooked and size_of(s, f.grams) >= 0.9 then
            g.trophy = true
        end
    end
    table.sort(order, function(a, b)
        return a.value > b.value
    end)
    local parts = {}
    for _, g in order do
        local value = if g.value > 0 then string.format(" $%d", g.value) elseif g.heal > 0 then tr("food_short", g.heal + 0.5) else ""
        if FRESH.on and g.left > 0 then
            value ..= " (" .. tr("fresh_left", g.left) .. ")"
        end
        table.insert(parts, string.format("%s ×%d%s%s", g.name, g.count, value, if g.trophy then tr("trophy_short") else ""))
    end
    return table.concat(parts, " · "), total, food, order
end

-- The basket or cooler as a picture; it is drawn in the text module (VISE's size limit). FRESH.panel makes the rows
-- anew a few times a second, so they are right while you move fish.
pcall(vise.ui.on_hud, function()
    local now = vise.perf.now_ms()
    FRESH.panel_a = math.min(1, FRESH.panel_a + math.clamp((now - FRESH.hud_ms) / 1000, 0, 0.1) * 7)
    FRESH.hud_ms = now
    if FRESH.shown and vise.ui.draw_text_px and not SPEAR.stopped() and PICTURE_SIDE ~= "off" then
        TEXT.draw_box(vise.ui, FRESH.shown, FRESH.panel_a, tr, FRESH.on, if FRESH.panel_until then "middle" else PICTURE_SIDE, PICTURE_SCALE)
    end
end)

-- Shows it as long as the menu is there (`make` returns what is in it)
FRESH.open_panel = function(make: () -> any, seconds: number?)
    FRESH.panel_until = if seconds then clock + seconds else nil
    FRESH.panel, FRESH.panel_seen, FRESH.panel_next, FRESH.panel_a = make, clock, clock + 0.3, 0
    FRESH.shown = make()
    FRESH.panel_ms, FRESH.panel_text = vise.perf.now_ms(), nil
end

FRESH.close_panel = function()
    if FRESH.panel then
        FRESH.panel, FRESH.shown = nil, nil
        clear_line_message()
    end
end

FRESH.follow_menu = function()
    if FRESH.panel == nil then
        return
    end
    local drawn = FRESH.hud_ms > FRESH.panel_ms and vise.ui.draw_text_px ~= nil and PICTURE_SIDE ~= "off"
    if drawn and FRESH.panel_text then
        FRESH.panel_text = nil
        clear_line_message()
    elseif not drawn and FRESH.panel_text == nil and vise.perf.now_ms() - FRESH.panel_ms > 700 then
        FRESH.panel_text = true
        local p = FRESH.shown
        line_message(fit(p.title .. " · " .. (if p.text ~= "" then p.text else p.empty) .. (if p.foot ~= "" then " · " .. p.foot else "")), 6000)
        log("basket/cooler as text: VISE doesn't draw (yet)")
    end
    if FRESH.panel_until then
        if clock > FRESH.panel_until or GameUI.is_menu_open() or vise.input.pad_just_pressed("CROSS") or vise.input.pad_just_pressed("CIRCLE") then
            FRESH.close_panel()
        end
    elseif GameUI.is_menu_open() or menu_waiting() then
        FRESH.panel_seen = clock
        if clock > FRESH.panel_next then
            FRESH.panel_next = clock + 0.3
            FRESH.shown = FRESH.panel()
        end
    elseif clock - FRESH.panel_seen > 0.2 then
        FRESH.close_panel()
    end
end

-- One fish, or several of a kind, for the picture
FRESH.cell = function(key: string, name: string, f: Fish, value: number, heal: number, left: number, bad: boolean, trophy: boolean, most: number?): any
    local s = by_key[key]
    local line = if bad then "$0" elseif value > 0 then string.format("$%d", value) else string.gsub(tr("food_short", heal + 0.5), "^ ", "")
    if FRESH.on and not bad then
        line ..= " · " .. (if most and most > left then tr("fresh_range", left, most) else tr("fresh_left", left))
    end
    return { key = key, name = name, line = line, left = left, bad = bad, trophy = trophy, cooked = f.cooked == true,
        size = if s then size_of(s, f.grams) else 0.5 }
end

FRESH.cooler_info = function(c: CoolerBox): any
    -- where it is, if it isn't right here
    local foot = ""
    if c.mode == "car" then
        foot = tr(if c.spot and c.spot.boat then "cooler_at_boat" else "cooler_at_car")
    elseif c.mode == "ground" and not c.dive then
        local me = player()
        local x, y, z
        if me then
            x, y, z = coords(me)
        end
        local away = if x then math.sqrt(dist2(c.x, c.y, c.z, x, y, z)) else 0
        foot = if c.z < -500 then tr("cooler_at_away") elseif away > 5 then tr("cooler_at_m", away + 0.5) else ""
    end
    do
        local text, total, _, rows = FRESH.list(c.fish)
        local cells = {}
        for _, g in rows do
            table.insert(cells, FRESH.cell(g.fish.key, if g.count > 1 then string.format("%d × %s", g.count, g.name) else g.name,
                g.fish, g.value, g.heal, g.left, g.bad, g.trophy, g.most))
        end
        return { box = "cooler", title = tr("cooler_value", #c.fish, COOLER_SIZE, total), cells = cells, foot = foot, text = text, empty = tr("cooler_none") }
    end
end

FRESH.show_cooler = function(c: CoolerBox)
    FRESH.open_panel(function()
        local p = FRESH.cooler_info(c)
        p.left = if #basket > 0 then FRESH.basket_info() else nil
        return p
    end)
end

FRESH.basket_info = function(): any
    local foot = ""
    if cooler then
        local _, worth = FRESH.list(cooler.fish)
        foot = string.gsub(tr("cooler_count", #cooler.fish), "^ · ", "") .. (if worth > 0 then string.format(" ($%d)", worth) else "")
    end
    local text, total, food = FRESH.list(basket)
    local cells = {}
    for _, f in basket do
        local s = by_key[f.key]
        table.insert(cells, FRESH.cell(f.key, name_of(f) .. (if is_raw(f) then " · " .. kg(f.grams) else ""), f, if f.cooked then 0 else price_of(f), heal_percent(f),
            FRESH.left(f), FRESH.rotten(f), s ~= nil and not f.cooked and size_of(s, f.grams) >= 0.9))
    end
    -- only grilled ones: they can't be sold, so what they are worth as food
    return { box = "basket", cells = cells, foot = foot, text = text, empty = tr("basket_empty", BASKET_SIZE, earned),
        title = if #basket == 0 then tr("mod_name") elseif total == 0 and food > 0 then tr("basket_food", #basket, BASKET_SIZE, food + 0.5)
            else tr("basket_title", #basket, BASKET_SIZE, total) }
end

local function show_basket()
    local menu, me = basket_menu(), player()
    if not menu and cooler and me and not on_foot(me) and not GameUI.is_menu_open() then
        FRESH.line(tr("cooler_on_foot"))
    end
    FRESH.open_panel(function()
        local p = FRESH.basket_info()
        p.right = if cooler and #cooler.fish > 0 then FRESH.cooler_info(cooler) else nil
        return p
    end, if menu then nil else 6) -- (nothing to choose: for some seconds)
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- Following the game's settings (language, weight unit)
-- ---------------------------------------------------------------------------

local last_lang_id: number? = nil
local last_metric: boolean? = nil

-- Re-labels everything that shows text after a language change.
local function relabel_spots()
    cooler_marker(nil, 0) -- comes back with the new text
    for _, shop in shops do
        if shop.own then
            shop.name = own_name(shop.kind)
        elseif shop.till and not shop.of then
            shop.name = tr(if shop.factor == STAFF.restaurant then "staff_restaurant" elseif shop.factor == STAFF.bar then "staff_bar" else "staff_market")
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
    if TEXT.cjk and TEXT.cn[LANGUAGE] and last_lang_id == nil then
        -- set by hand: what the game writes itself stays English only if it surely speaks another language
        local ok, id = call("LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
        if ok and type(id) == "number" then
            last_lang_id = id
            TEXT.cjk.game = not TEXT.not_chinese(id)
            log(string.format("game language id %d, names on its map: %s", id, if TEXT.cjk.game then "Chinese" else "English"))
            relabel_spots()
        end
    end
    if LANGUAGE == "auto" then
        local ok, id = call("LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
        if ok and type(id) == "number" then
            if id ~= last_lang_id then
                last_lang_id = id
                log(string.format("game language id %d", id))
            end
            local lang = TEXT.languages[bit32.band(id, 0xFFFFFFFF)] or "en"
            if TEXT.cjk and TEXT.cn[lang] and not TEXT.cjk.seen() then
                lang = "en"
            end
            if lang ~= current_lang then
                current_lang, TEXT.lang = lang, lang
                if TEXT.cjk then
                    TEXT.cjk.use(lang)
                end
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
    if FRESH.panel then
        FRESH.close_panel()
        close_menu()
        return
    end
    show_basket()
end

-- Time goes by for every fish; says once when one in the basket starts to lose its price.
FRESH.wait, FRESH.unsaved, FRESH.say = 0, 0, nil
FRESH.tick = function(dt: number)
    if not FRESH.on then
        FRESH.speak()
        return
    end
    FRESH.wait += math.min(dt, 1)
    if FRESH.wait >= 1 then
        local passed = FRESH.wait
        FRESH.wait = 0
        FRESH.unsaved += passed
        local full = 100 - 100 * FRESH.full_hours / FRESH.rotten_hours
        local max = FRESH.rotten_hours * 3600
        local c = cooler
        for n, list in { basket, if c then c.fish else {} } do
            for _, f in list do
                local before = FRESH.left(f)
                f.age = math.min((f.age or 0) + (if n == 2 then passed / FRESH.cooler elseif f.cooked then passed / FRESH.grilled else passed), max)
                local now = FRESH.left(f)
                if now ~= before and (now == 0 or (n == 1 and before >= full and now < full)) then
                    f.age = if now == 0 then max else f.age
                    FRESH.say = { tr(if now == 0 then "fresh_gone" elseif f.cooked then "fresh_warn_grilled" else "fresh_warn", species_name(by_key[f.key])), clock }
                    log(string.format("fresh: %s at %d %%", f.key, now))
                end
            end
        end
        if FRESH.unsaved >= 60 then
            FRESH.unsaved = 0
            if #basket > 0 or (c and #c.fish > 0) then
                save()
            end
        end
    end
    FRESH.speak()
end
FRESH.speak = function()
    local say = FRESH.say
    if say and clock >= say[2] and catch == nil and not GameUI.is_menu_open() and not menu_waiting() and not busy()
        and vise.perf.now_ms() - bar.on > 1500 then -- (not while a fish pulls at the line)
        FRESH.say = nil
        FRESH.line(say[1], say[3])
    end
end

-- In a car (or boat) with an accepted order: the game's own navigation shows where to go next.
-- Each goal is set once; what the player sets or removes himself is left alone.
-- The way on the map. `ROUTE` = the game's GPS slot (0 is the player's own destination, 1 belongs to missions)
local ROUTE = { slot = 2, pink = 0x0490DEB3, style = 0x1857A152, on = nil :: any, plain = false }

function ROUTE.off()
    local r = ROUTE.on
    if r then
        ROUTE.on = nil
        call("PATH::_STOP_ROUTE_IN_GPS_SLOT", "i32->", ROUTE.slot) -- the route first, then its marker
        GameUI.remove_blip(r.blip)
    end
end

BOOK.way_map = {
    get = function(): any
        local r = ROUTE.on
        if r and SPEAR.marker_lost(r.blip, r.x, r.y) then -- (a loaded game: the marker is gone)
            ROUTE.off()
            BOOK.navi_id = nil
            log("way: its marker is gone")
            r = nil
        end
        if r then
            return r
        end
        return if ROUTE.plain then GameUI.map.destination.get() else nil
    end,
    set_coords = function(at: any, name: string, by_itself: boolean?): (boolean, string?)
        ROUTE.off()
        if not ROUTE.plain then
            local spot = { x = at.x, y = at.y, z = at.z }
            if BOOK.app and BOOK.app.orders and BOOK.app.orders.wants(name) then
                name = tr("blip_order", name) -- (it lies on the buyer's own marker)
            end
            local id = GameUI.blip({ coords = spot, style = ROUTE.style, text = name }) or GameUI.blip({ coords = spot, style = ROUTE.style })
            local ok, started = false, nil :: any
            if id then
                ok, started = call("VISE::_START_GPS_ROUTE_TO_BLIP", "i32,u32,u32,i32->i32", ROUTE.slot, ROUTE.pink, 0, id)
            end
            if ok and started == 1 then
                ROUTE.on = { x = at.x, y = at.y, blip = id }
                return true, nil
            end
            if id then
                GameUI.remove_blip(id)
            end
            ROUTE.plain = true
            log("way: no pink route (" .. tostring(started) .. "), the game's own destination is used")
            if by_itself then
                return false, "again" -- (he may have set one himself: that is looked at first)
            end
        end
        return GameUI.map.destination.set_coords(at)
    end,
    clear = function()
        if ROUTE.on then
            ROUTE.off()
        elseif ROUTE.plain then
            GameUI.map.destination.clear()
        end
    end,
}

BOOK.navi = function(ped: string, dt: number)
    local map = GameUI.map and GameUI.map.destination and BOOK.way_map
    BOOK.navi_wait -= dt
    if BOOK.navi_wait > 0 or not (BOOK.app and BOOK.app.orders) then
        return
    end
    BOOK.navi_wait = 1
    local okv, inside = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    BOOK.riding = okv and inside == true
    if map == nil then
        return
    end
    -- chosen on the map page: over once he is there, or once the destination is another one
    local way = BOOK.way
    if way then
        local to = map.get()
        local x, y = coords(ped)
        if clock - way.at < 2.5 then
            -- (the game needs a moment for a new one)
        elseif to == nil or (to.x - way.x) ^ 2 + (to.y - way.y) ^ 2 > 150 * 150 then
            BOOK.way = nil
        elseif x and (x - way.x) ^ 2 + (y - way.y) ^ 2 < way.near * way.near then
            BOOK.way = nil
            map.clear()
            log("map: arrived, navigation off")
            return
        end
    end
    if not PHONE.navi then
        return
    end
    local now, at = map.get(), BOOK.navi_at
    local ours = now ~= nil and at ~= nil and (now.x - at.x) ^ 2 + (now.y - at.y) ^ 2 < 150 * 150
    if not ours then
        BOOK.navi_at = nil
    end
    local px, py = coords(ped)
    local goal = BOOK.app.orders.goal()
    if goal == nil then
        BOOK.navi_id = nil
        if ours then
            map.clear()
            log("navi: off, nothing to do any more")
        end
        return
    end
    if ours and px and (px - at.x) ^ 2 + (py - at.y) ^ 2 < (if at.fish then 80 else 45) ^ 2 then
        map.clear()
        BOOK.navi_at = nil
        log(if at.fish then "navi: arrived at the fishing place" else "navi: arrived at the buyer")
        return
    end
    if not BOOK.riding or goal.id == BOOK.navi_id or px == nil then
        return
    end
    if now ~= nil and not ours then -- his own destination stays; told once
        if BOOK.navi_own ~= goal.id then
            BOOK.navi_own = goal.id
            FRESH.say = { tr("navi_own"), clock + 0.5 }
            log("navi: not set, there is a destination of his own (" .. goal.id .. ")")
        end
        return
    end
    local x, y, z, name = goal.x, goal.y, 0, ""
    if goal.buyer then
        for _, s in SHOPS do
            if s.name == goal.buyer then
                x, y, z, name = s.x, s.y, s.z, s.name
            end
        end
    else
        name = species_name(by_key[goal.fish])
    end
    BOOK.navi_id = goal.id
    if x == nil then
        FRESH.say = { if goal.water then tr("navi_water", goal.water) else tr("navi_unknown", name), clock + 0.5 }
        log("navi: not set, no place known for " .. goal.id)
        return
    elseif (px - x) ^ 2 + (py - y) ^ 2 < 120 * 120 then
        FRESH.say = { tr(if goal.buyer then "navi_here_buyer" else "navi_here", name), clock + 0.5 }
        log("navi: not set, he is there already (" .. goal.id .. ")")
        return
    end
    local ok, err = map.set_coords({ x = x, y = y, z = z }, name, true)
    if err == "again" then
        BOOK.navi_id = nil
        return
    end
    log(string.format("navi: %s (%s) to %.0f %.0f, from %.0f %.0f", name, if ok then goal.id else tostring(err), x, y, px, py))
    if ok then
        BOOK.navi_at = { x = x, y = y, fish = goal.fish }
        FRESH.say = { tr(if goal.buyer then "navi_buyer" else "navi_fish", name), clock + 0.5 }
    end
end

-- The keys that can be chosen on the settings page: where each one is kept, and what it was in this file
BOOK.keys = {
    order = { "basket", "eat", "keep", "act", "cooler", "loose", "trunk" },
    at = {
        basket = { TURN_KEYS, "basket" }, eat = { TURN_KEYS, "eat" }, keep = { TURN_KEYS, "keep" }, act = { TURN_KEYS, "key" },
        cooler = { FRESH.keys, "key" }, loose = { SPEAR.loose, "key" }, trunk = { TRUNK_KEYS, "key" },
    } :: { [string]: { any } },
    first = {} :: { [string]: string },
}
-- What is shown: chosen on the settings page of the app, kept in VISE's storage. Nothing chosen = as it stands in this file.
BOOK.options = (function(): { any }
    local function option(id: string, values: { string }, first: string, apply: (string) -> ()): any
        local at = table.find(values, vise.storage.get("fish_basket_" .. id)) or table.find(values, first) or 1
        apply(values[at])
        local o: any = { id = id, values = values }
        o.now = function(): number
            return at
        end
        o.set = function(n: number)
            at = n
            vise.storage.set("fish_basket_" .. id, values[n])
            apply(values[n])
        end
        return o
    end
    return {
        option("markers", { "near", "always", "off" }, BLIP_MODE, function(v: string)
            BLIP_MODE = v
        end),
        option("cooler", { "on", "off" }, if COOLER_BLIP then "on" else "off", function(v: string)
            COOLER_BLIP = v == "on"
        end),
        option("notes", { "all", "ready" }, if ORDERS_FILE.notes_first == "ready" then "ready" else "all", function(v: string)
            FRESH.notes_mode = v
        end),
        option("gauge", { "on", "off" }, "on", function(v: string)
            FRESH.gauge = v == "on"
        end),
        option("pad", { "on", "off" }, "on", function(v: string)
            FRESH.combos = v == "on"
        end),
    }
end)()
TEXT.lang = current_lang
TEXT.symbols_file = TURN_BUTTON
BOOK.keys.symbols = function(other: boolean?): string -- "X" (PlayStation) or "A" (Xbox); true = the other one from now on
    local now = if TEXT.xbox(vise.input) then "A" else "X" -- (nothing chosen yet: what fits the runner and the controller)
    if other then
        now = if now == "A" then "X" else "A"
        -- the same as in the runner: nothing of his own any more, it follows the runner
        TEXT.symbols = if TEXT.runner == now then nil else now
        vise.storage.set("fish_basket_symbols", TEXT.symbols or "auto")
        vise.storage.set("fish_basket_symbols_runner", TEXT.runner or "")
        log("button symbols: " .. now)
    end
    return now
end
-- What the runner has set (from the plugin, every few seconds). His own choice counts until he changes the runner.
vise.events.on("fish_scale:prompts", function(payload: any)
    local says = if type(payload) == "table" and type(payload.value) == "string" then TEXT.runner_says[payload.value] else nil
    if says == nil or says == TEXT.runner then
        return
    end
    TEXT.runner = says
    local seen = vise.storage.get("fish_basket_symbols_runner")
    if TEXT.symbols then
        if TEXT.symbols == says or (type(seen) == "string" and seen ~= "" and seen ~= says) then
            TEXT.symbols = nil
            vise.storage.set("fish_basket_symbols", "auto")
        end
        vise.storage.set("fish_basket_symbols_runner", says)
    end
    log("button prompts of the runner: " .. payload.value .. (if TEXT.symbols then ", his own choice counts: " .. TEXT.symbols else ""))
end)
BOOK.keys.get = function(id: string): string
    local w = BOOK.keys.at[id]
    return w[1][w[2]]
end
BOOK.keys.keep_all = function()
    local own: { [string]: string } = {}
    table.clear(TEXT.own_keys)
    for _, id in BOOK.keys.order do
        local key = BOOK.keys.get(id)
        table.insert(TEXT.own_keys, key)
        if key ~= BOOK.keys.first[id] then
            own[id] = key
        end
    end
    vise.storage.set("fish_basket_keys", own)
end
-- One that is used already changes places with it. nil = the one from this file again. Returns what else has changed.
BOOK.keys.set = function(id: string, key: string?): string?
    local w, old = BOOK.keys.at[id], BOOK.keys.get(id)
    local new, other = key or BOOK.keys.first[id], nil :: string?
    for _, o in BOOK.keys.order do
        if o ~= id and new ~= old and BOOK.keys.get(o) == new then
            other = o
            local v = BOOK.keys.at[o]
            v[1][v[2]] = old
        end
    end
    w[1][w[2]] = new
    BOOK.keys.keep_all()
    log(string.format("key: %s = %s%s", id, new, if other then ", " .. other .. " = " .. old else ""))
    return other
end
BOOK.keys.reset = function() -- every one as in this file
    for _, id in BOOK.keys.order do
        local w = BOOK.keys.at[id]
        w[1][w[2]] = BOOK.keys.first[id]
    end
    BOOK.keys.keep_all()
    log("keys: all back to default")
end
BOOK.keys.label = function(key: string): string
    return TEXT.key_label(key, current_lang)
end
BOOK.keys.pressed = function(): string? -- a key that can be chosen, just pressed
    for _, key in TEXT.can_be_key do
        if vise.input.just_pressed(key) then
            return key
        end
    end
    return nil
end
BOOK.keys.refused = function(): string? -- one that the game needs itself, just pressed
    for _, key in TEXT.game_needs do
        if vise.input.just_pressed(key) then
            return key
        end
    end
    return nil
end
BOOK.keys.shared = function(id: string): boolean -- does the game use it too?
    local key = BOOK.keys.get(id)
    return key ~= BOOK.keys.first[id] and table.find(TEXT.game_uses, key) ~= nil
end
;(function() -- (a function: Luau allows 200 locals side by side)
    local symbols = vise.storage.get("fish_basket_symbols")
    if symbols == "X" or symbols == "A" then
        TEXT.symbols = symbols
    end
    local own: any = vise.storage.get("fish_basket_keys")
    local n = 0
    for _, id in BOOK.keys.order do
        BOOK.keys.first[id] = BOOK.keys.get(id)
        local key = if type(own) == "table" then own[id] else nil
        if type(key) == "string" and table.find(TEXT.can_be_key, key) then
            local w = BOOK.keys.at[id]
            w[1][w[2]] = key
            n += 1
        end
    end
    local seen: { [string]: boolean } = {}
    for _, id in BOOK.keys.order do -- (one that isn't allowed any more is the first one again: two could be the same)
        if seen[BOOK.keys.get(id)] then
            n = 0
        end
        seen[BOOK.keys.get(id)] = true
    end
    for _, id in BOOK.keys.order do
        if n == 0 then
            local w = BOOK.keys.at[id]
            w[1][w[2]] = BOOK.keys.first[id]
        end
        table.insert(TEXT.own_keys, BOOK.keys.get(id))
    end
    if n > 0 then
        log(n .. " keys of his own")
    end
end)()
do
    local kept = vise.storage.get("fish_basket_rope")
    SPEAR.mode = if kept == "ask" or kept == "with" or kept == "without" then kept elseif SPEAR.ask then "ask" else "with"
end
-- the app's page "Basket"
FRESH.mine = {
    look = function(): any
        local ped = player()
        local x, y = nil, 0
        if ped then
            x, y = coords(ped)
        end
        local hp, max = nil, 0
        if ped then
            hp, max = health(ped)
        end
        local eat, gain = "none", 0
        if hp and hp >= max then
            eat = "full"
            for _, f in basket do
                gain = if FRESH.rotten(f) then gain else -1 -- (there is one to choose)
            end
        elseif hp then
            local f, cooked = pick_food((max - hp) / max * 100)
            eat = if f == nil then "none" elseif cooked then "grilled" else "raw"
            gain = if f then heal_percent(f) else 0
        end
        return { fresh = FRESH.fresh_fish(), wait = if FRESH.stand.wait() > 0 then FRESH.stand.wait_text() else nil, less = (1 - STAFF.called) * 100 + 0.5, fish = #basket, size = BASKET_SIZE, carried = cooler ~= nil and (cooler.mode == "carried" or cooler.mode == "taking"),
            foot = ped ~= nil and on_foot(ped), busy = busy(), eat = eat, gain = gain, full = if hp then math.clamp(hp / max, 0, 1) else nil, at = if x then { x = x, y = y } else nil }
    end,
    places = function(): { any } -- the grills that are always there, and his own places
        local out = {}
        for _, s in shops do
            if not s.temp and (s.own or s.kind == "cook") then
                table.insert(out, { x = s.x, y = s.y, name = if s.own then own_name(s.kind) else s.name, kind = s.kind, own = s.own, spot = s })
            end
        end
        return out
    end,
    remove = function(spot: Shop) remove_spot(spot) end,
    act = function(id: string)
        local ped = player()
        if ped == nil then
            return
        elseif id == "basket" then
            if cooler and cooler.mode == "carried" then
                put_down_cooler(ped)
            else
                toggle_basket()
            end
        elseif id == "eat" or id == "eat_raw" then
            local hp, max = health(ped)
            if hp and hp >= max then
                basket_eat_pick()
                return
            end
            raw_confirm_until = if id == "eat_raw" then clock + 1 else 0
            try_eat(ped)
        elseif id == "grill" then
            FRESH.grill_here()
        elseif id == "stand" then
            FRESH.call_buyer(ped)
        elseif id == "own" then
            add_own_spot(ped)
        end
    end,
}
if PHONE.book or PHONE.orders or PHONE.equipment then
    BOOK.app = BOOK_FILE.start({
        mine = FRESH.mine, combos = function() return FRESH.combos ~= false end,
        options = BOOK.options, notes_mode = function() return FRESH.notes_mode end,
        keys = BOOK.keys, help = TEXT.help, cn = TEXT.cn, cjk = TEXT.cjk,
        rope = function(on: boolean?): string? -- "ask", "with" or "without"; on = the next one of them
            if SPEAR.rope <= 0 then
                return nil
            end
            if on then
                SPEAR.mode = if SPEAR.mode == "ask" then "with" elseif SPEAR.mode == "with" then "without" else "ask"
                vise.storage.set("fish_basket_rope", SPEAR.mode)
                SPEAR.changed = function(): boolean return not BOOK.app.is_open() end
                log("harpoon: rope: " .. SPEAR.mode .. " (app)")
            end
            return SPEAR.mode
        end,
        show_gear = PHONE.equipment, carries = function() return cooler ~= nil and (cooler.mode == "carried" or cooler.mode == "taking") end,
        show_book = PHONE.book, orders = if PHONE.orders then ORDERS_FILE else nil,
        by_key = by_key, raw = is_raw, price = price_of, left = FRESH.left, fresh_on = FRESH.on, save = save,
        basket = function() return basket end,
        cooler_fish = function() return if cooler then cooler.fish else {} end,
        buyers = BOOK.buyers(), places = BOOK.places,
        in_car = function() return BOOK.riding end,
        earned = function() return earned end,
        going = function(x: number, y: number): boolean -- is the way to this place on?
            local w = BOOK.way
            return w ~= nil and w.x == x and w.y == y
        end,
        stay = function()
            BOOK.way = nil
            BOOK.way_map.clear()
        end,
        go = function(x: number, y: number, buyer: string?): boolean -- chosen on the map: a destination of his own
            local map = GameUI.map and GameUI.map.destination and BOOK.way_map
            if map == nil then
                return false
            end
            local z, name = 0, buyer or tr("fish_place")
            for _, s in SHOPS do
                if s.name == buyer then
                    z = s.z
                end
            end
            local ok, err = map.set_coords({ x = x, y = y, z = z }, name)
            if ok then
                BOOK.navi_at = nil
                BOOK.way = { x = x, y = y, near = if buyer then 45 else 80, at = clock }
            else
                log("map: no navigation: " .. tostring(err))
            end
            return ok == true
        end,
        pos = function()
            local ped = player()
            local x, y
            if ped then
                x, y = coords(ped)
            end
            return if x then { x = x, y = y } else nil
        end,
        later = function(text: string) FRESH.say = { text, clock + 3 } end,
        pad = function() return TEXT.pad(vise.input) end,
        xbox = function() return TEXT.xbox(vise.input) end,
        menu = function() return GameUI.is_menu_open() or FRESH.shown ~= nil end,
        vise = vise, call = call, log = log, species = SPECIES, name = species_name, rarity = rarity_name, kg = kg,
        lang = function() return current_lang end,
        unit = function() return current_unit end,
        notes = function() return BOOK.notes end,
        busy = function(): string?
            if catch then return "a fish is in his hands" end
            if action then return "he is busy" end
            if GameUI.is_menu_open() then return "a menu is open" end
            return nil
        end,
    })
end

vise.on_tick(function(dt: number)
    clock += dt
    SPEAR.tick_ms = vise.perf.now_ms()
    TEXT.look(vise.input)
    update_menu(dt)
    update_pending_menu(dt)
    sync_save()

    if BOOK.app then
        BOOK.app.tick(dt)
        if BOOK.look and clock >= BOOK.look then
            BOOK.look = nil
            BOOK.app.orders.look(BOOK.look_key)
        end
    end

    local ped = player()
    if ped == nil then
        return
    end
    close_hint_on_cross()
    FRESH.follow_menu()
    FRESH.tick(dt)
    BOOK.navi(ped, dt)

    local in_app = BOOK.app ~= nil and BOOK.app.is_open() -- (there the keys are chosen, or turn its pages)
    if not in_app and vise.input.just_pressed(TURN_KEYS.basket) then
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
    if (not in_app and vise.input.just_pressed(TURN_KEYS.eat)) or pad_combo(PAD_EAT) then
        try_eat(ped)
    end
    update_action(ped, dt)
    grill_show_update()
    update_sickness(ped)
    update_line()
    buyer.update_stealth(ped, dt)
    Draw.update_glow(ped, dt)
    spear.update(ped, dt)
    Draw.check_drawing()
    update_cooler(ped, dt)
    cooler_marker(ped, dt)
    return_to_cooler()
    FRESH.stand_tick()

    -- Controller: show the basket (unless a fish is waiting to be kept)
    if catch == nil and pad_combo(PAD_BASKET) and not spear.take() then
        if cooler and cooler.mode == "carried" then
            put_down_cooler(ped)
        else
            toggle_basket()
        end
    end
    if FRESH.combos ~= false and vise.input.pad_is_down(PAD_HOLD) and vise.input.pad_is_down(PAD_SPOT) then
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

    BOOK.staff.tick(ped, dt)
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
            local c, here = cooler, new_cooler(ped)
            if c and here then
                -- the script is reloaded: the cooler stands behind him afterwards
                c.x, c.y, c.z, c.h, c.mode = here.x, here.y, here.z, here.h, "ground"
                pcall(save)
            end
        end
    end
    if BOOK.app then
        BOOK.app.stop()
    end
    BOOK.staff.stop()
    FRESH.stand.clear()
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
