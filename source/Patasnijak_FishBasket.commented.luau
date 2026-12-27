--!strict
-- Fish Basket (Fischkorb) 1.7.0 by Patasnijak - a Luau mod for VISE 0.7.1+, GTA VI 1.0.2.1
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
-- list_menu_helpers.luau) and this mod's own Patasnijak_FishBasket_text.luau in there.

local GameUI = require("game_ui")
local VERSION = "1.7.0"

-- Every text is in its own file (scripts/lib). Without it, or with one from another
-- version, the mod says so in the game instead of just not working.
local TEXT: any
do
    local found, text = pcall(require, "Patasnijak_FishBasket_text")
    local why = if not found or type(text) ~= "table" then "is missing"
        elseif text.version ~= VERSION then "is from another version" else nil
    if why then
        vise.log("fish_basket: scripts/lib/Patasnijak_FishBasket_text.luau " .. why .. ", the mod stays off")
        local shown, waited = 0, 0.0
        vise.on_tick(function(dt: number)
            waited += dt
            if shown < 3 and waited >= 10 then
                waited = 0
                local ok = GameUI.hint("Fish Basket " .. VERSION, "Patasnijak_FishBasket_text.luau " .. why
                    .. ". Run the installer again, or copy the file into scripts/lib.", 8)
                if type(ok) == "number" then shown += 1 end
            end
        end)
        return
    end
    TEXT = text
end

-- ============================================================================
-- SETTINGS
-- ============================================================================

local LANGUAGE = "auto"         -- "auto" = like the game, "en" = English, "de" = Deutsch, "es" = Español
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
-- Speared fish (1.6): a button shows over a fish you hit with the harpoon. Cross / A (E on the
-- keyboard) pulls it in on a rope, with the spear, into the basket; once that is full into the
-- cooler. L1 + D-pad down does the same. Circle / B lets the fish go: the spear comes back.
-- Swim away and the fish is dragged along on the rope.
local SPEAR = {
    auto = false,  -- true = without a button, after "wait" seconds
    rope = 12.0,   -- length of the rope in metres (0 = never a rope, and no question)
    ask = true,    -- each time the diving gear goes on: Cross = with rope, Circle = without (false = always with)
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
    no_rope = false, gear = nil :: any, asked = nil :: number?, ask_end = -9.0, gear_at = 0.0, choose = nil :: any,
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

local SPECIES: { Species } = TEXT.species -- (in scripts/lib/Patasnijak_FishBasket_text.luau)

-- ============================================================================
-- Nothing to change below this line
-- ============================================================================

-- In-game texts. The hint box takes no line breaks; keep menu rows short.

-- What the mod uses right now. With "auto" these follow the game's settings
-- (read every few seconds, see refresh_game_settings); until then English / lb.
local current_lang = if LANGUAGE == "de" or LANGUAGE == "es" then LANGUAGE else "en"
local current_unit = if WEIGHT_UNIT == "kg" then "kg" else "lb"

local function tr(key: string, ...: any): string
    local entry = TEXT.strings[key]
    if entry == nil then
        return key
    end
    local text = entry[current_lang] or entry.en
    if select("#", ...) == 0 then
        return text
    end
    return string.format(text, ...)
end

local function species_name(s: Species): string
    return if current_lang == "de" then s.name elseif current_lang == "es" then TEXT.fish_es[s.key] or s.en else s.en
end

local function rarity_name(r: number): string
    local entry = RARITY[r]
    return if current_lang == "de" then entry.name elseif current_lang == "es" then TEXT.rarity_es[r] else entry.en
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

type Fish = { key: string, grams: number, cooked: boolean?, age: number? } -- age = seconds in the basket
local basket: { Fish } = {}
local earned = 0

-- true in the pause menu: the ticks stop there, but VISE goes on drawing
SPEAR.stopped = function(): boolean
    return vise.perf.now_ms() - SPEAR.tick_ms > 250
end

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

local function notify(title: string, body: string, seconds: number?, plain: boolean?): number?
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
local List = require("list_menu_helpers")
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
    local ok, err = List.open(opts.options)
    if not ok then
        return false, err
    end
    open_list, list_row, list_quiet, list_down = opts, 1, 5, read_menu_buttons()
    return true, nil
end

close_menu = function()
    open_list = nil
    GameUI.close_menu()
end

update_menu = function(dt: number)
    list_t += dt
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
    end
    if pressed(4) or (pressed(3) and List.is_enabled(list_row)) then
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
    list_quiet -= 1
    if list_quiet <= 0 then
        list_quiet = 15
        pcall(vise.native.call, "HUD::_SET_ENTITY_LIST_MENU_HIGHLIGHT", "i32->", list_row - 1)
    end
end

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
    return open_own_list(wrapped)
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
    local text = if grams >= 10000
        then string.format("%.0f", grams / 1000)
        elseif grams >= 1000 then string.format("%.1f", grams / 1000)
        else string.format("%.2f", grams / 1000)
    if current_lang ~= "en" then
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
    box: string?, asked: boolean, wait: number, prompt: any, shown: { Shown }, next_slot: number,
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
    firm: boolean?, dive_told: boolean?, dived: boolean?, dry: boolean?, wet: number?,
    dive: number?, -- filled while diving: seconds on dry land until the box is put behind Jason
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
    return table.concat(parts, ";")
end

local function decode(text: string?)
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
    hooked: number, warned_at: number, strain: number, seen: number, -- strain: seconds above the limit
    high: number, pull: number, load: number, last: number, -- pull: when the tension last went up
}
local line: Line? = nil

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

FRESH.line = function(text: string)
    line_message(fit(text), math.max(4000, #text * 65))
end

local function clear_line_message()
    if line_sub ~= nil then
        pcall(vise.subtitle.clear, line_sub)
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
            vise.ui.draw_text_px(w / 2 + o, ty + o, bar.text, px, c, c, c, bar.a, 1, 1)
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

-- ---------------------------------------------------------------------------
-- Glowing lure (host event "fish_line:tackle" from Patasnijak_FishScale.asi 1.3.0+)
-- ---------------------------------------------------------------------------

local update_glow: (string, number) -> ()
local lure_state: () -> string? -- "water" = the line is out, "rod" = the rod is in his hand, nil = not known
local update_flames: (string, number, { string }, number, boolean, { [string]: number }) -> () -- small flames on the grate of this grill
local fire_cost: (number?) -> string?
local show_button: (({ number })?, string?) -> (boolean, boolean?) -- the button over the grill, this tick; false = VISE can't draw it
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
local GLOW_RINGS = { { 0.92, 0.004, 0.16, 0.12 }, { 0.84, 0.021, 0.16, 0.12 }, { 0.76, 0.043, 0.16, 0.12 }, { 0.68, 0.081, 0.16, 0.12 }, { 0.6, 0.131, 0.16, 0.12 }, { 0.53, 0.187, 0.16, 0.12 }, { 0.46, 0.251, 0.16, 0.12 }, { 0.4, 0.308, 0.16, 0.12 }, { 0.34, 0.375, 0.16, 0.12 }, { 0.29, 0.476, 0.17, 0.13 }, { 0.25, 0.721, 0.24, 0.2 }, { 0.21, 0.917, 0.33, 0.28 }, { 0.17, 1, 0.42, 0.37 }, { 0.13, 1, 0.56, 0.5 }, { 0.09, 1, 0.73, 0.66 }, { 0.05, 1, 0.85, 0.77 } } -- the picture of the glow as circles: size, strength, green, blue
local pic_failed: { [string]: boolean } = {}

local function want_drawing()
    if not hud_alive and draw_wanted_at ~= clock then
        draw_wanted += math.min(clock - draw_wanted_at, 0.1)
    end
    draw_wanted_at = clock
end

-- a filled circle, d pixels wide
local function disc(x: number, y: number, d: number, r: number, g: number, b: number, a: number)
    vise.ui.draw_rect(x - d / 2, y - d / 2, d, d, r, g, b, a, d / 2)
end

local function draw_pic(pic: string, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number): boolean
    if vise.ui.draw_image(pic, x, y, w, h, r, g, b, a) then
        return true
    end
    if not pic_failed[pic] then
        pic_failed[pic] = true
        log("drawn without its picture: " .. pic) -- the file is missing, or VISE draws next to frame generation
    end
    return false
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
SPEAR.to_screen = to_screen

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
SPEAR.hidden = lure_hidden

-- The first thing of this kind (see GLOW_HIDE_FLAGS) on a line, and where
SPEAR.hit_entity = function(): string
    return buffer.tostring(los_entity)
end
SPEAR.hit_point = function(x: number, y: number, z: number, x2: number, y2: number, z2: number, kind: number, ped: string): (boolean, number?, number?, number?)
    local ok, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        x, y, z, x2, y2, z2, kind, ped, 7)
    if not ok or type(probe) ~= "number" or probe == 0 then
        return false
    end
    buffer.writei32(los_hit, 0, 0)
    local ok2, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
        probe, los_hit, los_pos, los_normal, los_entity, false)
    return ok2 and state == 2 and buffer.readi32(los_hit, 0) ~= 0,
        buffer.readf32(los_pos, 0), buffer.readf32(los_pos, 4), buffer.readf32(los_pos, 8)
end

-- Is there something of this kind between two heights at this place?
-- (and how high it is)
SPEAR.below = function(x: number, y: number, from: number, to: number, kind: number, ped: string): (boolean, number?)
    local hit, _, _, z = SPEAR.hit_point(x, y, from, x, y, to, kind, ped)
    return hit, z
end

-- Does he stand on a boat (or a car)?
SPEAR.on_boat = function(ped: string): boolean
    local x, y, z = coords(ped)
    return x ~= nil and (SPEAR.below(x, y, z + 0.3, z - 2.0, 2, ped)) == true
end

SPEAR.indoors = function(ped: string): boolean
    local ok, id = call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
    if not ok or type(id) ~= "number" or id == 0 or id == -1 then
        return false
    end
    local ok2, valid = call("INTERIOR::IS_VALID_INTERIOR", "i32->b", id)
    return ok2 and valid == true
end

SPEAR.is_boat = function(v: string): boolean
    local m = model_of(v)
    local ok, yes = nil :: any, nil :: any
    if m then
        ok, yes = call("VEHICLE::IS_THIS_MODEL_A_BOAT", "u64->b", m)
    end
    return ok and yes == true
end

-- The boat he stands on or sits in, and only that one (others may lie next to it)
SPEAR.boat_of = function(ped: string): string?
    local v: string? = nil
    local ok, h = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if ok and is_entity(h) and exists(h) then
        v = h
    elseif SPEAR.on_boat(ped) then
        local e = buffer.tostring(los_entity)
        v = if is_entity(e) and exists(e) then e else nil
    end
    if v then
        return if SPEAR.is_boat(v) then v else nil
    end
    return nil
end

-- A free, flat place for the cooler on a boat's deck (boat space), close to Jason if he is
-- aboard. Looks down on a grid of points; nil = none found.
local deck_lo, deck_hi = buffer.create(16), buffer.create(16)
SPEAR.deck = function(v: string, ped: string?): any
    local known = SPEAR.decks[v]
    if known then
        return known
    end
    local m = model_of(v)
    if m == nil or not call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", m, deck_lo, deck_hi) then
        return nil
    end
    local wide = math.min((buffer.readf32(deck_hi, 0) - buffer.readf32(deck_lo, 0)) / 2 - 0.35, 2.0)
    local y0, y1 = buffer.readf32(deck_lo, 4) + 0.5, buffer.readf32(deck_hi, 4) - 0.8
    local top, bottom = buffer.readf32(deck_hi, 8) + 0.3, buffer.readf32(deck_lo, 8)
    if wide < 0.1 or y1 - y0 < 0.5 then
        return nil
    end
    -- where he is, seen from the boat
    local jx, jy: number?, number = nil, 0
    local px, py, pz = nil :: number?, 0, 0
    if ped then
        px, py, pz = coords(ped)
        local vx, vy, vz = coords(v)
        if px and vx and (px - vx) ^ 2 + (py - vy) ^ 2 > 45 * 45 then
            return nil -- nothing to feel from that far away
        end
    end
    if px then
        local ok, lx, ly, lz = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", v, px, py, pz)
        if ok and type(lx) == "number" and math.abs(ly) < 40 and math.abs(lx) < 5 and lz > bottom and lz < top + 2 then
            jx, jy = lx, ly
            top = lz + 0.7 -- under a roof, if he stands under one
            y0, y1 = math.max(y0, ly - 3.5), math.min(y1, ly + 3.5)
        end
    end
    y1 = math.min(y1, y0 + 12)
    local STEP = 0.4
    local nx, ny = math.floor(wide / STEP), math.floor((y1 - y0) / STEP)
    local floor: { [number]: number } = {} -- height of what lies under each point
    local low = math.huge
    for j = 0, ny do
        for i = -nx, nx do
            local x, y = i * STEP, y0 + j * STEP
            local ok1, ax, ay, az = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", v, x, y, top)
            local ok2, bx, by, bz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", v, x, y, bottom)
            if ok1 and ok2 and type(ax) == "number" and type(bx) == "number" then
                local ok, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
                    ax, ay, az, bx, by, bz, 2, ped or v, 7)
                if ok and type(probe) == "number" and probe ~= 0 then
                    buffer.writei32(los_hit, 0, 0)
                    local ok3, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
                        probe, los_hit, los_pos, los_normal, los_entity, false)
                    if ok3 and state == 2 and buffer.readi32(los_hit, 0) ~= 0 then
                        local okl, lx, ly, lz = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", v,
                            buffer.readf32(los_pos, 0), buffer.readf32(los_pos, 4), buffer.readf32(los_pos, 8))
                        if okl and type(lz) == "number" and math.abs(lx - x) < 0.3 and math.abs(ly - y) < 0.3 then
                            floor[j * 100 + i] = lz
                            low = math.min(low, lz)
                        end
                    end
                end
            end
        end
    end
    -- the best: flat all around, low (the deck, not a seat), a step away from Jason
    local best, best_score = nil :: any, -math.huge
    local hits = 0
    for j = 0, ny do
        for i = -nx, nx do
            local z = floor[j * 100 + i]
            if z then
                hits += 1
                local x, y = i * STEP, y0 + j * STEP
                local flat = 0
                for _, n in { 100, -100, 1, -1 } do
                    local z2 = floor[j * 100 + i + n]
                    if z2 and math.abs(z2 - z) < 0.12 then
                        flat += 1
                    end
                end
                local score = flat - (z - low) * 4
                if jx then
                    local d = math.sqrt((x - jx) ^ 2 + (y - jy) ^ 2)
                    score -= if d < 0.8 then 6 else (d - 0.8) * 0.5
                end
                if flat >= 1 and score > best_score then
                    best, best_score = { x = x, y = y, z = z, lid = false, rear = y, boat = true, floor = true }, score
                end
            end
        end
    end
    if best or SPEAR.deck_told ~= v then
        SPEAR.deck_told = v
        log(string.format("boat: %d of %d points on deck, %s", hits, (ny + 1) * (2 * nx + 1),
        if best then string.format("cooler at %.1f, %.1f, %.2f (lowest %.2f)", best.x, best.y, best.z, low) else "no place"))
    end
    if best then
        SPEAR.decks[v] = best
    end
    return best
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
    hud_alive, SPEAR.drawn = true, true
    if SPEAR.stopped() then
        return
    end
    local x = glow_x
    if x == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then
        return
    end
    local size = glow_px * 2 -- core plus halo
    local gx, gy = x * w, glow_y * h
    if not draw_pic(GLOW_IMAGE, gx - size / 2, gy - size / 2, size, size, 1, 1, 1, glow_a) then
        local before = 0 -- each circle adds just what is missing to the strength at its edge
        for _, c in GLOW_RINGS do
            local all = c[2] * glow_a
            disc(gx, gy, size * c[1], 1, c[3], c[4], if c[2] >= 1 then glow_a ^ 3 else 1 - (1 - all) / (1 - before))
            before = math.min(all, 0.99)
        end
    end
end)

-- Fire on the grate, drawn like the lure's dot (no prop of the game brings its own flames,
-- and light alone is invisible outside: Fire Test, Test 9). Each spot glows and sends up a
-- few small soft puffs that rise, shrink and turn from yellow to red (Test 10: one fixed
-- flame picture looked pasted on).
-- The soft dot and the smoke are kept on the graphics card (a "canvas"), not drawn from
-- files: VISE looks a file up on the disk each time it is drawn, and with hundreds of dots
-- the game fell to 8 frames a second (Test 23).
type Pic = { id: number?, pixels: buffer, size: number, failed: number, lobes: { { number } }? }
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

local DOT_EDGE = { 245, 233, 221, 208, 196, 184, 173, 161, 150, 139, 129, 119, 109, 100, 91, 82, 74, 66, 58, 51, 44, 38, 32, 26, 21, 16, 12, 9, 5, 3, 1, 0, 0 } -- strength from the middle outwards
local ONE_LOBE = { { 0.5, 0.5, 1, 1 } }
local function paint(p: Pic, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    if p.id then
        p.failed = if vise.ui.canvas_draw(p.id, x, y, w, h, r, g, b, a) then 0 else p.failed + 1
    else -- soft edges from a few see-through circles
        for _, l in p.lobes or ONE_LOBE do
            local lw, lh, la = l[3] * w, l[3] * h, math.min(l[4] * a, 1)
            local cx, cy = x + l[1] * w, y + l[2] * h
            local n = if p.lobes then 12 else math.clamp(lw // 3.2, 5, 20)
            local before = 0
            for i = 1, n do
                local k = 1 - (i - 0.65) / n
                local e = math.max(k - 0.5 / n, 0) * 32
                local at = e // 1
                local all = la * (DOT_EDGE[at + 1] + (DOT_EDGE[at + 2] - DOT_EDGE[at + 1]) * (e - at)) / 255
                if all > before then
                    vise.ui.draw_rect(cx - lw * k / 2, cy - lh * k / 2, lw * k, lh * k, r, g, b, 1 - (1 - all) / (1 - before), math.min(lw, lh) * k / 2)
                    before = math.min(all, 0.99)
                end
            end
        end
    end
end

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
-- without pictures: the same two clouds from eight soft spots each (x, y, size, strength)
SMOKE_PICS[1].lobes = { { 0.53, 0.41, 0.78, 0.99 }, { 0.7, 0.64, 0.56, 0.18 }, { 0.19, 0.59, 0.56, 0.18 }, { 0.77, 0.38, 0.47, 0.19 }, { 0.47, 0.34, 0.34, 0.28 }, { 0.62, 0.2, 0.47, 0.15 }, { 0.83, 0.58, 0.38, 0.21 }, { 0.45, 0.66, 0.78, 0.2 } }
SMOKE_PICS[2].lobes = { { 0.44, 0.52, 0.94, 0.44 }, { 0.61, 0.31, 0.53, 0.95 }, { 0.36, 0.55, 0.72, 0.44 }, { 0.62, 0.56, 0.69, 0.32 }, { 0.27, 0.48, 0.56, 0.39 }, { 0.48, 0.25, 0.41, 0.34 }, { 0.73, 0.36, 0.53, 0.45 }, { 0.5, 0.66, 0.91, 0.29 } }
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
local ps_mark = pcall(require, "Patasnijak_FishBasket_ps") -- (put into scripts/lib by the installer)
local ps_looks = 0
local button_at = -9.0 -- when it was last asked for
local button_since = 0.0
local button_x: number? = nil
local button_y = 0.0
local button_label: string? = nil

-- at = a place in the world instead of over the grill
show_button = function(at: ({ number })?, label: string?): (boolean, boolean?)
    local f = frame
    if at then
        want_drawing()
    end
    if not hud_alive or (f == nil and at == nil) then
        return false
    end
    if clock - button_at > 0.3 then
        button_since = clock
        if at == nil then
            log("grill: time to turn, controller: " .. tostring(vise.input.pad_type()))
        end
    end
    button_at, button_label = clock, label
    local x, y, z
    if at then
        x, y, z = at[1], at[2], at[3]
    elseif f then
        x, y, z = to_world(f, BUTTON_AT[1], BUTTON_AT[2], BUTTON_AT[3])
    end
    local sx, sy = to_screen(x, y, z)
    button_x, button_y = sx, sy or 0
    return true, sx ~= nil
end

local function text_px(x: number, y: number, text: string, px: number, r: number, g: number, b: number, a: number, weight: number, align: number)
    if vise.ui.draw_text_px then
        vise.ui.draw_text_px(x, y, text, px, r, g, b, a, weight, align)
    else -- before VISE 0.9.5: one size only
        vise.ui.draw_text(if align == 1 then x - px * 0.3 else x, y, text, r, g, b, a)
    end
end

-- one button: Cross, Circle or a letter
local function draw_knob(pic: string, letter: string?, x: number, y: number, size: number, a: number, px: number)
    local tri = pic == "tri"
    if not draw_pic(if letter or tri then BUTTON_EMPTY else pic, x - size / 2, y - size / 2, size, size, 1, 1, 1, a) then
        disc(x, y, size * 0.97, 0.04, 0.04, 0.04, a)
        disc(x, y, size * 0.89, 0.96, 0.96, 0.96, a)
        if letter or tri then
            -- (the mark follows below)
        elseif pic == BUTTON_CROSS then
            local d = size * 0.21
            vise.ui.draw_line(x - d, y - d, x + d, y + d, 0.04, 0.04, 0.04, a, size * 0.11)
            vise.ui.draw_line(x - d, y + d, x + d, y - d, 0.04, 0.04, 0.04, a, size * 0.11)
            for i = 0, 3 do -- round ends
                disc(x + (if i < 2 then d else -d), y + (if i % 2 == 0 then d else -d), size * 0.11, 0.04, 0.04, 0.04, a)
            end
        else
            disc(x, y, size * 0.58, 0.04, 0.04, 0.04, a)
            disc(x, y, size * 0.38, 0.96, 0.96, 0.96, a)
        end
    end
    if letter then
        text_px(x, y - px * 0.6, letter, px, 0.04, 0.04, 0.04, a, 2, 1)
    elseif tri then
        local d, t, b = size * 0.24, y - size * 0.25, y + size * 0.16
        vise.ui.draw_line(x, t, x + d, b, 0.04, 0.04, 0.04, a, size * 0.09)
        vise.ui.draw_line(x + d, b, x - d, b, 0.04, 0.04, 0.04, a, size * 0.09)
        vise.ui.draw_line(x - d, b, x, t, 0.04, 0.04, 0.04, a, size * 0.09)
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
    local two = SPEAR.second
    local keys = if two and two.at == clock then two.keys else nil
    local letter = if not pad then (if keys then keys.yes else TURN_KEYS.key)
        elseif TURN_BUTTON == "A" or (TURN_BUTTON ~= "X" and not ps_mark and vise.input.pad_type() == "xbox") then "A"
        else nil
    local px = h * 0.024
    draw_knob(BUTTON_CROSS, letter, x, y, size, a, px)
    local label = button_label or tr("turn_label")
    local tx, ty = x + size * 0.68, y - px * 0.6
    text_px(tx + 1.5, ty + 1.5, label, px, 0, 0, 0, a * 0.8, 1, 0)
    text_px(tx, ty, label, px, 1, 1, 1, a, 1, 0)
    if two and two.at == clock then
        local y2 = y + h * 0.055
        local mark = if not pad then (if keys then keys.no else SPEAR.loose.key) elseif letter == "A" then (if two.tri then "Y" else "B") else nil
        draw_knob(if two.tri then "tri" else "Patasnijak_FishBasket_circle.png", mark, x, y2, size, a, px)
        text_px(tx + 1.5, y2 - px * 0.6 + 1.5, two.label, px, 0, 0, 0, a * 0.8, 1, 0)
        text_px(tx, y2 - px * 0.6, two.label, px, 1, 1, 1, a, 1, 0)
    end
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
    if SPEAR.stopped() then
        return
    end
    if SPEAR.marks_at == clock then
        local w, h = vise.ui.viewport_size()
        local px = h * 0.02
        local beat = 0.75 + 0.25 * math.sin(clock * 4)
        for _, m in (if w > 0 and h > 0 then SPEAR.marks else {}) do
            local x, y = m[1] * w, m[2] * h
            if m[3] then
                vise.ui.draw_line(x, y, m[3] * w, m[4] * h, 0.4, 0.95, 1, 0.25 * beat, h / 130)
                vise.ui.draw_line(x, y, m[3] * w, m[4] * h, 0.85, 1, 1, beat, h / 480)
            end
            text_px(x + 1.5, y + px * 0.4 + 1.5, m.text, px, 0, 0, 0, 0.8, 1, 1)
            text_px(x, y + px * 0.4, m.text, px, 0.75, 1, 1, 1, 1, 1)
        end
    end
    if fire_at ~= clock then -- no grill burns
        local roped = SPEAR.lines_at == clock
        if button_at == clock or roped then -- but there is a speared fish
            local bw, bh = vise.ui.viewport_size()
            if bw > 0 and bh > 0 then
                for _, rope in (if roped then SPEAR.lines else {}) do
                    for i = 2, #rope do
                        local p, q = rope[i - 1], rope[i]
                        local va = (p.v + q.v) / 2 -- hidden behind Jason or a rock: not drawn
                        if p.x and q.x and va > 0.02 then
                            vise.ui.draw_line(p.x * bw, p.y * bh, q.x * bw, q.y * bh, 0.75, 0.78, 0.72, 0.75 * va, math.max(1, bh / 720))
                        end
                    end
                end
                draw_button(bw, bh)
            end
        end
        return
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
    if bar.off_until ~= nil and clock >= bar.off_until then
        if bar.off_rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", bar.off_rod, false)
        end
        bar.off_until, bar.off_rod = nil, nil
    end
    if LINE_BAR ~= false and SNAP_LIMITS[LINE_SNAP] ~= nil and clock >= bar.look then
        bar.look = clock + 0.25
        if catch == nil and lure_state() == "water" then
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
        local hold = (SNAP_AFTER[LINE_SNAP] or 2) * (if vise.input.pad_connected() then 1 else SNAP_AFTER.keys)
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
    -- behind him if there is ground, else beside or in front of him (on a jetty with the
    -- water behind him it fell into the sea)
    local firm = false
    local x, y, z: number?, number, number = nil, 0, 0
    local fx, fy, fz: number?, number, number = nil, 0, 0
    for i, at in { { 0.3, -COOLER_BEHIND }, { 0.3, -1.4 }, { -1.5, -0.3 }, { 1.5, -0.3 }, { 0.3, 1.7 }, { 0, 0.9 } } do
        local ok, ax, ay, az = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, at[1], at[2], -0.9)
        if ok and type(ax) == "number" then
            if fx == nil then
                fx, fy, fz = ax, ay, az
            end
            local ground, height = SPEAR.below(ax, ay, az + 1.2, az - 0.8, 1 + 16, ped)
            if ground then
                x, y, z = ax, ay, az
                if height and height > az and height < az + 1.2 then
                    z = height + 0.02 -- a jetty higher than the deck he stands on
                end
                firm = true
                if i > 1 then
                    log("cooler: no ground behind him, place " .. i .. " taken")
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
    c.mode, c.car, c.spot, c.car_wait, c.dive, c.dive_told = "car", v, sp, 0, nil, nil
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
    return lure_state() == "water" and hands_full(ped)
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
        line_message(tr("trunk_unload_line"), 3000)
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
        notify(tr("cooler_title"), tr(if lure_state() then "cooler_rod_line" else "cooler_hands_line"))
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
    if #c.fish == 0 then
        row("row_cooler_away", function()
            cooler_leave_world()
            cooler = nil
            save()
            log("cooler: put away")
        end)
    end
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
local marker_failed = false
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
    marker_check -= dt
    if ped ~= nil and marker_check > 0 then
        return
    end
    marker_check = 0.5
    local c = cooler
    local m = marker
    local want = false
    local car: string? = nil
    if COOLER_BLIP and ped ~= nil and c ~= nil and not c.dive and (c.mode == "ground" or c.mode == "car") then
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
        -- filled under water: the box comes once Jason is out of it, on foot
        local ok1, swim = call("PED::IS_PED_SWIMMING", "h->b", ped)
        local ok2, veh = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
        local in_car = ok2 and veh == true
        if (ok1 and swim == true) or SPEAR.indoors(ped) then
            c.dive = 0 -- (not into somebody's bedroom either)
            return
        end
        c.dive += dt
        if c.dive < 1.5 then
            return
        end
        local boat = SPEAR.boat_of(ped)
        if in_car and not boat then
            c.dive = 0
            return
        end
        -- firm ground right next to him (a boat at the jetty): there, else on the boat
        local at = new_cooler(ped)
        local ashore = at ~= nil and at.firm == true
        if boat and not ashore and SPEAR.into_boat(c, ped, boat) then
            notify(tr("cooler_title"), tr("cooler_in_boat", #c.fish), 4)
            return
        end
        if in_car and not ashore then
            c.dive = 0
            return
        end
        if not ashore and SPEAR.on_boat(ped) then
            -- no place on this boat: a box on the deck would stay behind in the air when the boat leaves
            c.dive = 0.5
            if not c.dive_told then
                c.dive_told = true
                log("cooler: he stands on a boat, the box waits for land")
                notify(tr("cooler_title"), tr("spear_cooler_wait", #c.fish), 4)
            end
            return
        end
        if at == nil then
            return
        end
        c.x, c.y, c.z, c.h, c.dive = at.x, at.y, at.z, at.h, nil
        c.dived, c.dry, c.wet, c.dive_told = true, nil, nil, nil
        save()
        log(string.format("cooler: out of the water, the box comes (%d fish)", #c.fish))
        notify(tr("cooler_title"), tr("spear_cooler_new", #c.fish), 4)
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
    -- it stands in the sea (saved while diving, or too close to the edge): it comes to him instead
    if not c.dry and c.grounded == 0 and exists(box) then
        c.wet = (c.wet or 0) + dt
        if c.wet >= 1 then
            c.dry = true
            local okw, wet = call("ENTITY::IS_ENTITY_IN_WATER", "h->b", box)
            local _, _, bz = coords(box)
            if okw and wet == true and (c.dived or bz < -0.6) then
                log(string.format("cooler: the box stands in the water (z %.1f), it comes to him", bz))
                cooler_leave_world()
                c.dive, c.dry, c.wet = -2, nil, nil
                return
            end
        end
    end
    -- "take the cooler" next to the box
    -- (also with the rod in his hand: pressing it then says to put it away; not while the line
    -- is out or he holds a catch)
    local near = d2 < 2.5 * 2.5 and catch == nil and not FRESH.casting(ped)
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
        log("no prompt: " .. tostring(err) .. " (key " .. KEY_KEEP .. " still works)")
    end
    catch = { entity = entity, species = species, prompt = prompt, age = 0, gone = 0 }
    local how = if vise.input.pad_connected()
        then tr("how_keep_pad")
        else tr("how_keep_key", KEY_KEEP)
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
        show_button({ bx, by, bz + c.up }, tr("keep_label"))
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
    if pressed or vise.input.just_pressed(KEY_KEEP) or pad_combo(PAD_BASKET) then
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

-- ---------------------------------------------------------------------------
-- Speared fish (1.6): the game leaves them on the sea bed
-- ---------------------------------------------------------------------------

local spear = { target = nil :: string?, update = nil :: any, take = nil :: any }
do
    type Seen = { hp: number?, hits: number?, species: Species, dead_at: number?, x: number, y: number, z: number, near: number, told: boolean, roped: boolean, hit: boolean?, alive: boolean, taut: boolean?, got: boolean?, paid: boolean?, room: number?, free: { number }? }
    local land: { x: number, y: number, z: number }? = nil -- where Jason last stood on dry land
    local seen: { [string]: Seen } = {}
    local count, probe, t_probe, t_check, lines = 0, 0, 0.0, 0.0, 0
    local prompt: any = nil
    local offered_at = 0.0
    local was_in, last_weapon = false, nil :: any
    -- where to look for fish: x (right), y (ahead), z (up) from Jason, radius
    local LOOK = {
        { 0, 3, 0, 2.5 }, { 0, 0, -3, 2.5 }, { 0, 7, 0, 4 }, { 3, 0, 0, 2.5 }, { -3, 0, 0, 2.5 },
        { 0, 12, 0, 5 }, { 0, 3, -2.5, 2.5 }, { 0, -3, 0, 2.5 }, { 0, 0, 3, 2.5 }, { 0, 18, 0, 6 },
    }
    -- from a boat or a jetty, with the harpoon in his hands: down into the water
    local LOOK_DOWN = {
        { 0, 5, -3, 3 }, { 0, 9, -3, 4 }, { 0, 14, -4, 5 }, { 0, 4, -6, 3.5 }, { 4, 6, -3, 3.5 }, { -4, 6, -3, 3.5 },
        { 0, 19, -5, 6 }, { 0, 10, -7, 4 },
    }
    -- ... and along the view, where he aims: metres, radius
    local AIM = { { 5, 3 }, { 9, 3.5 }, { 13, 4 }, { 18, 5 }, { 23, 6 } }
    local armed, t_armed, aim = false, 0.0, 0
    -- On a boat or on land Cross is "jump" and Circle an attack or cover: not while they mean
    -- "take fish" and "let go" (under water he may still swim up).
    local MUTED = {}
    for _, name in { "INPUT_JUMP", "INPUT_DUCK", "INPUT_COVER", "INPUT_MELEE_ATTACK_LIGHT",
        "INPUT_MELEE_ATTACK_HEAVY" } do
        table.insert(MUTED, vise.joaat(name))
    end
    local mute_until = -99.0
    local function mute_buttons()
        if (armed or clock < SPEAR.ask_end) and clock < mute_until then
            for _, control in MUTED do
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, true)
            end
        end
    end
    local shot_told, hit_at, hunt = -99.0, -99.0, 0
    local lost_shot = -99.0
    local shot_at = -99.0 -- when a spear was fired last
    type Reel = { e: string, s: Seen, t: number, time: number, x: number, y: number, z: number }
    local reel: Reel? = nil
    local last_n: number? = nil -- spears at the last look
    local paid_at = -99.0 -- when one was given back last
    local ammo_top = 0 -- the most spears he had on this dive: never more than that come back

    local function note(msg: string)
        lines += 1
        if lines <= 150 then
            log("spear: " .. msg)
        end
    end

    local function drop_prompt()
        if prompt then
            pcall(prompt.remove, prompt)
        end
        prompt, spear.target = nil, nil
    end

    -- The cooler for a speared fish; nil and the reason when it can't go in
    local function cooler_for(ped: string, only_look: boolean?): (CoolerBox?, string?)
        local c = cooler
        if not COOLER then
            return nil, tr("full_body", BASKET_SIZE)
        end
        local on_deck = c ~= nil and c.mode == "car" and c.spot ~= nil and c.spot.boat == true
        if c and c.mode ~= "ground" and not on_deck then
            return nil, tr("spear_cooler_away")
        end
        if c and #c.fish >= COOLER_SIZE then
            return nil, tr("spear_cooler_full")
        end
        if on_deck then
            return c, nil
        end
        if only_look then
            return c, nil
        end
        local px, py, pz = coords(ped)
        local at = land or { x = px or 0, y = py, z = pz }
        if c == nil then
            c = new_cooler(ped)
            if c == nil then
                return nil, tr("full_body", BASKET_SIZE)
            end
            -- (saved at the last place on land, so it is never lost on the sea bed)
            c.x, c.y, c.z, c.dive = at.x, at.y, at.z, 0
            cooler = c
            note("the cooler waits until he is out of the water")
        elseif c.dive == nil and px and dist2(c.x, c.y, c.z, px, py, pz) > COOLER_KEEP_RANGE * COOLER_KEEP_RANGE then
            cooler_leave_world()
            c.x, c.y, c.z, c.dive = at.x, at.y, at.z, 0
            note("the cooler from elsewhere comes along")
        end
        return c, nil
    end

    local hand_hash = vise.joaat("skel_r_hand")
    if hand_hash >= 2147483648 then
        hand_hash -= 4294967296
    end
    local function hand_of(ped: string): (number?, number, number)
        local px, py, pz = coords(ped)
        local ok, i = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, hand_hash)
        if ok and type(i) == "number" and i >= 0 then
            local okp, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
            if okp and type(x) == "number" and px and dist2(x, y, z, px, py, pz) < 25 then
                return x, y, z
            end
        end
        return px, py, pz
    end

    local function spears(ped: string): (number?, number)
        local ok, kind = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", ped, SPEAR.gun)
        if not ok or type(kind) ~= "number" or kind == 0 then
            return nil, 0
        end
        local okn, n = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", ped, kind)
        return if okn and type(n) == "number" then n else nil, kind
    end

    -- The game's own spear sticks in the fish, and Jason picks it up when the fish comes close:
    -- then none is given back, or the one given before is taken away again.
    local function watch_spears(ped: string)
        local n, kind = spears(ped)
        local before = last_n
        last_n = n
        if n and before and n < before then
            shot_at = clock
            SPEAR.shot_line()
            note(string.format("shot, spears %d -> %d%s", before, n, if armed then " (from the boat or land)" else ""))
        end
        if n == nil or before == nil or n <= before then
            return
        end
        local px, py, pz = coords(ped)
        local got: Seen? = if reel then reel.s else nil
        local undo = clock - paid_at < 3
        if got == nil or got.got then
            for e, s in seen do
                if s.dead_at and px and exists(e) and (s.roped or s.hit or s.paid) then
                    local fx, fy, fz = coords(e)
                    if fx and dist2(fx, fy, fz, px, py, pz) < 25 then
                        got = s
                        if s.paid then
                            break
                        end
                    end
                end
            end
        end
        if (got and got.paid) or (undo and (got == nil or got.got)) then
            if got then
                got.paid = false
            end
            paid_at = -99
            call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, kind, n - 1, 0)
            last_n = n - 1
            note(string.format("picked up a spear he had back already: %d -> %s", n, tostring((spears(ped)))))
        elseif got and not got.got then
            got.got = true
            note(string.format("the game gave the spear back: %d -> %d", before, n))
        elseif got == nil and n == before + 1 then
            SPEAR.found_one(ped)
        end
    end

    local function spear_back(ped: string, s: Seen)
        if not s.roped and not s.hit then
            return
        end
        watch_spears(ped)
        s.roped, s.hit = false, false
        local n, kind = spears(ped)
        if SPEAR.give_back and not s.got and n and n < ammo_top then
            call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, kind, math.min(n + 1 + (s.hits or 0), ammo_top), 0) -- (all that hit it)
            last_n = math.min(n + 1 + (s.hits or 0), ammo_top)
            s.paid, paid_at = true, clock
            note(string.format("spear back: %d -> %s (had %d)", n, tostring((spears(ped))), ammo_top))
        else
            note(string.format("no spear missing: %s (had %d)", tostring(n), ammo_top))
        end
    end

    -- The rope from his hand to the fish, as points on the screen. Points behind Jason, a rock
    -- or a boat are left out; a third of them is checked each tick.
    local ROPE_POINTS = 21
    local ropes, rope_ms, rope_n = 0, 0.0, 0
    local function draw_rope(ped: string, e: string, s: Seen, fx: number, fy: number, fz: number, slack: number)
        local hx, hy, hz = hand_of(ped)
        if hx == nil then
            return
        end
        local t0 = vise.perf.now_ms()
        local seen_at = s.free
        local fresh = seen_at == nil
        if seen_at == nil then
            seen_at = table.create(ROPE_POINTS, 1)
            s.free = seen_at
        end
        ropes += 1
        local far = math.sqrt(dist2(fx, fy, fz, hx, hy, hz))
        local points = {}
        for i = 1, ROPE_POINTS do
            local t = ((i - 1) / (ROPE_POINTS - 1)) ^ 1.5 -- closer together near Jason
            local x, y = hx + (fx - hx) * t, hy + (fy - hy) * t
            local z = hz + (fz - hz) * t - far * 0.5 * slack * t * (1 - t) -- hangs through while it is loose
            local sx, sy = SPEAR.to_screen(x, y, z)
            if sx and (fresh or (i + ropes) % 3 == 0) then
                seen_at[i] = if SPEAR.hidden(e, x, y, z, 0.06) then 0 else 1
            end
            points[i] = { x = sx, y = sy, v = seen_at[i] }
        end
        if SPEAR.lines_at ~= clock then
            SPEAR.lines, SPEAR.lines_at = {}, clock
        end
        table.insert(SPEAR.lines, points)
        rope_ms += vise.perf.now_ms() - t0
        rope_n += 1
        if rope_n == 300 then
            note(string.format("rope: %.2f ms per tick", rope_ms / rope_n))
        end
    end

    -- Where the fish goes: the cooler, or nil for the basket. false = no room anywhere.
    local function room_for(ped: string, only_look: boolean?): (boolean, CoolerBox?)
        if #basket < BASKET_SIZE then
            return true, nil
        end
        local box, why = cooler_for(ped, only_look)
        if box == nil and why then
            notify(tr("full_title"), why or "", 4)
            note("no room, the fish stays")
            return false, nil
        end
        return true, box
    end

    local function pocket(ped: string, e: string, s: Seen)
        local ok, box = room_for(ped)
        if not ok then
            return
        end
        handled[e] = clock
        if reading then
            reading.used = true -- a weight from the rod is not this fish's
        end
        local fish = make_fish(s.species)
        last_rolled = nil
        if s.room then
            -- no scale out here: the weight follows from the size (a 53 cm mackerel: about 1.2 kg)
            local sp = s.species
            local kilos = math.clamp(s.room * 90, sp.min, sp.max * 0.8) * (0.85 + 0.3 * math.random())
            if SPEAR.trophy > 0 and math.random() * SPEAR.trophy < 1 then
                kilos = sp.min + (sp.max - sp.min) * (0.91 + 0.09 * math.random())
            end
            fish.grams = math.max(math.floor(kilos * 1000 + 0.5), 1)
        end
        if box then
            table.insert(box.fish, fish)
        else
            table.insert(basket, fish)
        end
        save()
        if exists(e) then
            delete_entity(e)
        end
        spear_back(ped, s)
        if box then
            FRESH.line(tr("cooler_in", describe(fish), #box.fish, COOLER_SIZE))
        end
        note(string.format("taken%s: %s, %.0f s after it died", if box then " into the cooler" else "",
            describe(fish), clock - (s.dead_at or clock)))
    end

    -- true = there was a speared fish to take
    spear.take = function(): boolean
        if reel then
            return true
        end
        local e = spear.target
        local s = if e then seen[e] else nil
        local ped = player()
        if e == nil or s == nil or ped == nil or catch ~= nil or not exists(e) then
            return false
        end
        if not (room_for(ped, true)) then
            s.told = true
            return true
        end
        drop_prompt()
        seen[e] = nil
        count -= 1
        handled[e] = clock
        local fx, fy, fz = coords(e)
        local hx, hy, hz = hand_of(ped)
        if fx == nil or hx == nil then
            pocket(ped, e, s)
            return true
        end
        local far = math.sqrt(dist2(fx, fy, fz, hx, hy, hz))
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", e, false, false)
        reel = { e = e, s = s, t = 0, time = math.clamp(far / SPEAR.speed, 0.35, 2.5), x = fx, y = fy, z = fz }
        local lo, hi = buffer.create(16), buffer.create(16)
        local m = model_of(e)
        if m and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", m, lo, hi) then
            local w, l, h = buffer.readf32(hi, 0) - buffer.readf32(lo, 0), buffer.readf32(hi, 4) - buffer.readf32(lo, 4),
                buffer.readf32(hi, 8) - buffer.readf32(lo, 8)
            if w > 0.01 and l > 0.03 and h > 0.01 and l < 8 then
                s.room = w * l * h
            end
            note(string.format("size of %s: %.2f x %.2f x %.2f m", s.species.en, w, l, h))
        end
        note(string.format("pulling in from %.1f m", far))
        return true
    end

    local function pull(ped: string, dt: number)
        local r = reel
        if r == nil then
            return
        end
        r.t += dt
        watch_spears(ped)
        local k = math.min(r.t / r.time, 1)
        local hx, hy, hz = hand_of(ped)
        if k >= 1 or hx == nil or not exists(r.e) then
            reel = nil
            pocket(ped, r.e, r.s)
            return
        end
        k = k * k * (3 - 2 * k) -- starts and ends softly
        local x, y, z = r.x + (hx - r.x) * k, r.y + (hy - r.y) * k, r.z + (hz - r.z) * k
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", r.e, x, y, z, false, false, false, 0.0)
        if r.s.roped then
            draw_rope(ped, r.e, r.s, x, y, z, 0)
        end
    end

    local function is_dead(e: string): (boolean, number?)
        local ok, dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", e)
        if ok and dead == true then
            return true
        end
        local okh, hp = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", e)
        if not okh or type(hp) ~= "number" then
            return false, nil
        end
        return hp <= 0, hp
    end

    -- One fish into the list, however it was found; true = it is new
    local function meet(ped: string, e: string, how: string): boolean
        if e == ped or seen[e] or handled[e] or in_cooler[e] or not is_entity(e) or count >= 90 then
            return false
        end
        local m = model_of(e)
        local s = if m then by_model[m] else nil
        if s == nil then
            handled[e] = clock
            return false
        end
        local fx, fy, fz = coords(e)
        local alive = not is_dead(e)
        seen[e] = { species = s, dead_at = nil, x = fx or 0, y = fy, z = fz, near = 0, told = false, roped = false, alive = alive }
        count += 1
        if not alive and (clock - shot_at < 8 or (hit_at < shot_at and clock - shot_at < 30)) then
            seen[e].alive = true -- hit before we knew it: it was his spear
            note("already hit when found (" .. how .. ")")
        elseif not alive then
            note(s.en .. " lies here dead")
        end
        return true
    end

    local function probe_at(ped: string, x: number, y: number, z: number, r: number, way: number?): boolean
        local out = buffer.create(16)
        local w = way or 0
        local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            x, y, z, r, true, true, out, w == 1, w == 2, false, w == 3)
        return ok and found == true and meet(ped, buffer.readstring(out, 0, 16), "way " .. w)
    end

    -- What he aims at: the fish under the crosshair, and the line of his shot
    local me: number? = nil
    local aimed: string? = nil
    local ray = nil :: { number }? -- x, y, z, direction
    local shot_ray = nil :: { number }?
    local step = 0
    local function take_aim(ped: string)
        if me == nil then
            local ok, id = call("PLAYER::GET_PLAYER_INDEX", "->i32")
            me = if ok and type(id) == "number" then id else 0
        end
        local out = buffer.create(32)
        local ok, yes = call("PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT", "i32,buf->b", me, out)
        if ok and yes == true then
            local e = buffer.readstring(out, 0, 16)
            if is_entity(e) and exists(e) then
                meet(ped, e, "aim")
                if seen[e] then
                    aimed = e
                end
            end
        end
        local okc, cx, cy, cz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        local px, py, pz = coords(ped)
        if not okc or type(cx) ~= "number" or px == nil then
            return
        end
        local dx, dy, dz = px - cx, py - cy, pz + 0.6 - cz
        local len = math.sqrt(dx * dx + dy * dy + dz * dz)
        if len < 0.3 or len > 15 then
            return
        end
        dx, dy, dz = dx / len, dy / len, dz / len
        local okr, rx, _, rz = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
        if okr and type(rx) == "number" then
            local fx, fy, fz = -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx)
            if fx * dx + fy * dy + fz * dz > 0.6 then -- (else the angles mean something else: past his head then)
                dx, dy, dz = fx, fy, fz
            end
        end
        ray = { cx, cy, cz, dx, dy, dz, len }
    end

    local flown = nil :: { number }? -- the line of the last shot, to look for the fish that has the spear
    local sought = 0
    SPEAR.shot_line = function()
        shot_ray, flown, sought = ray, ray, 0
    end
    -- No hit fish known yet: which one was in the line of the shot, and is one lying under it?
    -- (small steps, or in a school a living fish close by is found instead)
    local function seek(ped: string)
        local a = flown
        if a == nil or hit_at >= shot_at or clock - shot_at > 30 then
            return
        end
        local x, y, z = a[1], a[2], a[3]
        if clock - shot_at < 0.4 then
            local d, f = a[7] + 0.5, a[7] + 28
            if SPEAR.hit_point(x + a[4] * d, y + a[5] * d, z + a[6] * d, x + a[4] * f, y + a[5] * f, z + a[6] * f, 4 + 8, ped) then
                meet(ped, SPEAR.hit_entity(), "shot")
            end
        end
        for _ = 1, 6 do
            local d = a[7] + 1 + sought % 22
            probe_at(ped, x + a[4] * d, y + a[5] * d, z + a[6] * d - sought // 22 % 6, 1, sought // 132 % 4)
            sought += 1
        end
    end

    -- A look along that line; after a shot also below it, where the hit fish sinks
    local function along(ped: string, n: number, drop: number, r: number, way: number?)
        local a = ray
        if a then
            for _ = 1, n do
                step = step % 15 + 1
                local d = a[7] + step * 1.6
                probe_at(ped, a[1] + a[4] * d, a[2] + a[5] * d, a[3] + a[6] * d - drop, r, way)
            end
        end
    end

    local function look(ped: string)
        local list = if armed then LOOK_DOWN else LOOK
        probe = probe % #list + 1
        local l = list[probe]
        local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, l[1], l[2], l[3])
        if armed and probe % 2 == 0 then
            -- the camera looks over his shoulder: from it past his head is about where he aims
            local okc, cx, cy, cz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
            local px, py, pz = coords(ped)
            if okc and type(cx) == "number" and px then
                local dx, dy, dz = px - cx, py - cy, pz + 0.6 - cz
                local len = math.sqrt(dx * dx + dy * dy + dz * dz)
                if len > 0.3 and len < 15 then
                    aim = aim % #AIM + 1
                    local far = AIM[aim][1] / len
                    ok, x, y, z = true, px + dx * far, py + dy * far, pz + 0.6 + dz * far
                    l = { 0, 0, 0, AIM[aim][2] }
                end
            end
        end
        if not ok or type(x) ~= "number" then
            return
        end
        probe_at(ped, x, y, z, l[4])
    end

    -- Every tick: a fish on the rope can't be further away than the rope is long
    local function drag(ped: string)
        local hx, hy, hz = hand_of(ped)
        if hx == nil then
            return
        end
        for e, s in seen do
            if s.roped and exists(e) then
                local fx, fy, fz = coords(e)
                if fx then
                    local d = math.sqrt(dist2(fx, fy, fz, hx, hy, hz))
                    if d > SPEAR.rope then
                        -- (a far hit comes closer bit by bit, not with a jump)
                        local to = math.max(SPEAR.rope, d - 0.12)
                        local k = to / d
                        fx, fy, fz = hx + (fx - hx) * k, hy + (fy - hy) * k, hz + (fz - hz) * k
                        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e, fx, fy, fz, false, false, false, 0.0)
                        if not s.taut then
                            s.taut = true
                            note("rope tight, the fish is dragged along")
                        end
                    end
                    draw_rope(ped, e, s, fx, fy, fz, math.clamp(1 - d / SPEAR.rope, 0, 1))
                end
            end
        end
    end

    -- Spears that missed: where the line of the shot meets the ground
    type Lost = { x: number, y: number, z: number, dx: number, dy: number, dz: number, at: number, near: number, far: number, shot: number }
    local lost: { Lost } = {}
    local focus, t_focus = false, 0.0
    local both_down, shown_until = false, -99.0
    local function lose(ped: string)
        local a = shot_ray
        shot_ray = nil
        if a == nil then
            return
        end
        local d1, d2 = a[7] + 1, a[7] + 45
        local hit, x, y, z = SPEAR.hit_point(a[1] + a[4] * d1, a[2] + a[5] * d1, a[3] + a[6] * d1,
            a[1] + a[4] * d2, a[2] + a[5] * d2, a[3] + a[6] * d2, 1 + 2 + 16, ped)
        if not hit then -- too far: it sinks after about 25 m
            local d = a[7] + 25
            local fx, fy, fz = a[1] + a[4] * d, a[2] + a[5] * d, a[3] + a[6] * d
            hit, x, y, z = SPEAR.hit_point(fx, fy, fz, fx, fy, fz - 80, 1 + 16, ped)
        end
        if not hit or x == nil or y == nil or z == nil then
            note("missed spear: no ground found")
            return
        end
        table.insert(lost, { x = x, y = y, z = z, dx = a[4], dy = a[5], dz = a[6], at = clock, near = 0, shot = shot_at,
            far = math.sqrt(dist2(x, y, z, a[1], a[2], a[3])) })
        if #lost > 12 then
            table.remove(lost, 1)
        end
        note(string.format("missed spear: about %.0f m away (%d lie around)", math.sqrt(dist2(x, y, z, a[1], a[2], a[3])), #lost))
    end

    -- Picked one up: its mark goes
    local function found_one(ped: string)
        local px, py, pz = coords(ped)
        local best, best_d = nil :: number?, 7.5 * 7.5
        for i, l in lost do
            local d = if px then dist2(l.x, l.y, l.z, px, py, pz) else math.huge
            if d < best_d then
                best, best_d = i, d
            end
        end
        if best then
            local l = table.remove(lost, best) :: any
            -- where it really was, seen along the shot: further (+) or shorter, right (+) or left
            local flat = math.max(math.sqrt(l.dx * l.dx + l.dy * l.dy), 0.01)
            local ux, uy = l.dx / flat, l.dy / flat
            local ex, ey = (px or 0) - l.x, py - l.y
            note(string.format("lost spear picked up, %.1f m from its mark: %.1f along, %.1f right, %.1f up (shot %.0f m, slope %.2f)",
                math.sqrt(best_d), ex * ux + ey * uy, ex * uy - ey * ux, pz - l.z, l.far, l.dz / flat))
        else
            note(string.format("another spear picked up, the %d marks stay", #lost)) -- (an old one that lay there)
        end
    end
    SPEAR.found_one = found_one

    -- It hit a fish after all: that shot has no lost spear
    SPEAR.not_lost = function()
        for i = #lost, 1, -1 do
            if lost[i].shot == shot_at then
                table.remove(lost, i)
                note("no lost spear, it hit")
            end
        end
    end

    local function show_lost(ped: string, dt: number)
        local stuck: { [string]: Seen } = {} -- hit without the rope: the spear is still in the fish
        for e, s in seen do
            if s.hit and not s.roped and not s.got and s.dead_at and exists(e) then
                stuck[e] = s
            end
        end
        if not SPEAR.show_lost or (#lost == 0 and next(stuck) == nil and clock - shot_at > 5) then
            return
        end
        t_focus += dt
        if t_focus >= 0.03 then
            t_focus = 0
            local ok, on = call("PLAYER::IS_SPECIAL_ABILITY_ACTIVE", "h,i32->b", ped, 0)
            local active = ok and on == true
            -- L3 + R3 count by themselves too: the ability can be empty or not allowed here
            local both = vise.input.pad_is_down("LS") and vise.input.pad_is_down("RS")
            if both and not both_down then
                note(string.format("L3 + R3 (focus %s, %d lost spears)", if active then "on" else "off", #lost))
                shown_until = clock + 12
            end
            both_down = both
            local now = active or clock < shown_until
            if now ~= focus then
                focus = now
                note(if now then "focus on, " .. #lost .. " lost spears" else "focus off")
            end
        end
        local px, py, pz = coords(ped)
        if px == nil then
            return
        end
        -- all ten in his hands: the game lets him take no more, so there is nothing to look for
        local full = last_n ~= nil and (last_n :: number) >= SPEAR.most
        local marks = {}
        for i = #lost, 1, -1 do
            local l = lost[i]
            local d = math.sqrt(dist2(l.x, l.y, l.z, px, py, pz))
            l.near = if d < 1.5 then l.near + dt else 0
            if l.near > 3 or clock - l.at > 900 then
                table.remove(lost, i) -- he looked there: it isn't
                note("mark removed")
            elseif focus and not full and d < 150 then
                local x, y = SPEAR.to_screen(l.x, l.y, l.z)
                if x and y then
                    -- a spear of 90 cm, the way it flew
                    local x2, y2 = SPEAR.to_screen(l.x - l.dx * 0.9, l.y - l.dy * 0.9, l.z - l.dz * 0.9)
                    table.insert(marks, { x, y, if y2 then x2 else nil, y2, text = string.format("%s  %.0f m", tr("spear_mark"), d) })
                end
            end
        end
        for e, s in (if focus then stuck else {}) do
            local fx, fy, fz = coords(e)
            local x, y = nil :: number?, nil :: number?
            if fx then
                x, y = SPEAR.to_screen(fx, fy, fz)
            end
            if fx and x and y then
                table.insert(marks, { x, y, text = string.format("%s: %s  %.0f m", tr("spear_mark"),
                    species_name(s.species), math.sqrt(dist2(fx, fy, fz, px, py, pz))) })
            end
        end
        if focus then
            SPEAR.marks, SPEAR.marks_at = marks, clock
        end
    end

    -- Circle: the fish comes off the spear and sinks
    local function let_loose(ped: string)
        local e = spear.target
        local s = if e then seen[e] else nil
        if s == nil or not s.roped then
            return
        end
        spear_back(ped, s)
        drop_prompt()
        note("let go: " .. s.species.en)
    end

    local function leave()
        local ped = player()
        for _, s in seen do
            if ped and s.roped then
                spear_back(ped, s) -- out of the water the rope comes off
            end
        end
        drop_prompt()
        seen, count = {}, 0
    end

    -- The harpoon comes with the diving gear and goes with it: when it turns up, he has just
    -- put the gear on. Then: Cross = with rope, Circle = without. No answer before
    -- he is in the water: with rope.
    SPEAR.choose = function(ped: string, dt: number, wet: boolean)
        SPEAR.gear_at += dt
        if SPEAR.gear_at >= 0.2 then
            SPEAR.gear_at = 0
            local ok, has = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, SPEAR.gun, 0, false)
            if ok then
                if has == true and SPEAR.gear == false and not wet then
                    SPEAR.asked = clock
                    note("diving gear on")
                    if SPEAR.no_rope then -- asked anew each time
                        SPEAR.no_rope = false
                        save()
                    end
                    if not SPEAR.drawn then -- VISE draws nothing: in words
                        notify(tr("rope_ask"), tr("rope_ask_text"), 4)
                    end
                elseif has ~= true or wet then
                    SPEAR.asked = nil
                end
                SPEAR.gear = has == true
            end
        end
        local asked = SPEAR.asked
        if asked == nil or wet or catch ~= nil or GameUI.is_menu_open() then
            return
        end
        local x, y, z = coords(ped)
        if x == nil then
            return
        end
        show_button({ x, y, z + 1.1 }, tr("rope_yes"))
        SPEAR.second = { label = tr("rope_no"), at = clock, keys = SPEAR.ask_keys }
        mute_until = clock + 0.4
        SPEAR.ask_end = mute_until
        if clock - asked < 0.4 then
            return -- (a press from before doesn't count)
        end
        -- Circle wins when both are reported at once
        local o, n = vise.input.pad_just_pressed(SPEAR.loose.pad), vise.input.just_pressed(SPEAR.ask_keys.no)
        local cross, y_key = vise.input.pad_just_pressed(TURN_KEYS.pad), vise.input.just_pressed(SPEAR.ask_keys.yes)
        if o or n or cross or y_key then
            local yes = not (o or n)
            note(string.format("%s rope after %.1f s (%s%s%s%s)", if yes then "with" else "without", clock - asked,
                if o then "O" else "", if cross then "X" else "", if n then "N" else "", if y_key then "Y" else ""))
            SPEAR.asked = nil
            if not yes then
                SPEAR.no_rope = true
                save()
            end
        end
    end

    spear.update = function(ped: string, dt: number)
        local ok1, swim = call("PED::IS_PED_SWIMMING", "h->b", ped)
        local ok2, dive = call("PED::IS_PED_SWIMMING_UNDER_WATER", "h->b", ped)
        local wet = (ok1 and swim == true) or (ok2 and dive == true)
        if SPEAR.ask and SPEAR.rope > 0 then
            SPEAR.choose(ped, dt, wet)
        end
        t_armed += dt
        if wet then
            armed = false
        elseif t_armed >= 0.2 then
            t_armed = 0
            local okg, g = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
            if armed ~= (okg and g == SPEAR.gun) then
                armed = not armed
                note(if armed then "harpoon in his hands out of the water" else "harpoon put away")
            end
        end
        local is_in = wet or armed
        show_lost(ped, dt)
        if reel then
            mute_until = clock + 0.4
        end
        mute_buttons()
        if is_in ~= was_in then
            was_in = is_in
            note(if is_in then "in the water" else "out of the water")
            if not is_in then
                leave()
            end
            ammo_top, last_n = 0, nil
        end
        if reel then
            pull(ped, dt)
            return
        end
        if not is_in and catch == nil then
            t_check += dt
            if t_check >= 0.5 then
                t_check = 0
                local okv, veh = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
                local lx, ly, lz = coords(ped)
                if lx and not (okv and veh == true) then
                    land = { x = lx, y = ly, z = lz - 0.9 }
                end
            end
        end
        if not is_in or catch ~= nil then
            return
        end
        drag(ped)
        local te = spear.target
        if te and exists(te) then
            local ts = seen[te]
            local tx, ty, tz = coords(te)
            local drawn, visible = false, true
            if tx and not SPEAR.auto then
                drawn, visible = show_button({ tx, ty, tz + 0.35 }, tr("spear_label"))
                if visible then
                    mute_until = clock + 0.4
                end
            end
            if ts and ts.roped then
                SPEAR.second = { label = tr("loose_label"), at = clock }
                if (visible or not drawn)
                    and (vise.input.pad_just_pressed(SPEAR.loose.pad) or vise.input.just_pressed(SPEAR.loose.key)) then
                    let_loose(ped)
                    return
                end
            end
            -- (Cross is also "swim up": it only counts while you see the button)
            if vise.input.just_pressed(KEY_KEEP) or (not SPEAR.auto and (visible or not drawn)
                and (vise.input.pad_just_pressed(TURN_KEYS.pad) or vise.input.just_pressed(TURN_KEYS.key))) then
                spear.take()
                if reel then
                    return
                end
            elseif not SPEAR.auto and tx and not drawn and prompt == nil and clock - offered_at > 1 then
                -- VISE draws nothing: the game's own prompt
                offered_at = clock
                prompt = GameUI.prompt_on(te, tr("basket_put_prompt"), { x = 0, y = 0, z = 0.3 }, function()
                    spear.take()
                end)
                note("no drawing: the game's prompt " .. (if prompt then "ok" else "failed"))
            end
        end
        t_probe += dt
        if t_probe >= 0.06 then
            t_probe = 0
            look(ped)
            seek(ped)
            if last_weapon == SPEAR.gun then
                watch_spears(ped)
                if clock - shot_at > 3 then
                    take_aim(ped)
                    along(ped, 2, 0, 1.5)
                else
                    -- just fired: the line stays as it was, and the fish may have died already
                    local since = clock - shot_at
                    hunt = hunt % 4 + 1
                    along(ped, 4, math.min(since * 0.5, 1.5), 1.5 + since * 0.5, hunt - 1)
                end
                if lost_shot ~= shot_at and clock - shot_at > 0.5 then
                    lost_shot = shot_at
                    if hit_at < shot_at then
                        lose(ped)
                    end
                end
                if shot_told ~= shot_at and clock - shot_at > 3 then
                    shot_told = shot_at
                    local e = aimed
                    note(string.format("shot: %s (aimed at %s%s, knows %d fish)", if hit_at >= shot_at then "hit" else "no hit",
                        if e and seen[e] then seen[e].species.en else "nothing",
                        if e and exists(e) and is_dead(e) then ", dead" else "", count))
                    aimed = nil
                end
            end
        end
        t_check += dt
        if t_check < 0.2 then
            return
        end
        t_check = 0
        local okw, w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
        if okw and w ~= last_weapon then
            last_weapon = w
            note("in his hands: " .. tostring(w) .. (if dive == true then " (diving)" else ""))
        end
        local px, py, pz = coords(ped)
        if px == nil then
            return
        end
        if last_weapon == SPEAR.gun then
            watch_spears(ped)
            ammo_top = math.max(ammo_top, last_n or 0)
        end
        local best: string?, best_d = nil, math.huge
        for e, s in seen do
            local fx, fy, fz = nil :: number?, 0, 0
            if exists(e) then
                fx, fy, fz = coords(e)
            end
            local d2 = if fx then (fx - px) ^ 2 + (fy - py) ^ 2 + (fz - pz) ^ 2 else math.huge
            if fx == nil or d2 > (if s.dead_at then 60 * 60 else 40 * 40) then
                if s.dead_at then
                    note(string.format("%s gone %.0f s after it died (%s)", s.species.en, clock - s.dead_at,
                        if fx then "far away" else "removed by the game"))
                end
                seen[e] = nil
                count -= 1
                if e == spear.target then
                    drop_prompt()
                end
                continue
            end
            local dead, hp = false, nil :: number?
            if s.dead_at == nil then
                dead, hp = is_dead(e)
                if hp and not dead then
                    if s.hp and hp < s.hp and clock - shot_at < 5 and last_weapon == SPEAR.gun then
                        hit_at = clock
                        s.hits = (s.hits or 0) + 1
                        SPEAR.not_lost()
                        note(string.format("%s hit and alive, health %d -> %d (hit %d)", s.species.en, s.hp, hp, s.hits))
                    end
                    s.hp = hp
                end
            end
            if dead then
                s.dead_at, s.x, s.y, s.z = clock, fx, fy, fz
                hit_at = clock
                if s.alive and clock - shot_at < 30 then
                    SPEAR.not_lost()
                end
                s.hit = s.alive and last_weapon == SPEAR.gun and d2 < SPEAR.shot * SPEAR.shot
                s.roped = s.hit == true and SPEAR.rope > 0 and not SPEAR.no_rope
                note(string.format("%s died, %.1f m away%s, spears %s, health %s, %d hits before", s.species.en, math.sqrt(d2),
                    if s.roped then ", on the rope" else "", tostring((spears(ped))), tostring(s.hp), s.hits or 0))
            end
            if s.dead_at then
                local reach = if s.roped then 60 else SPEAR.range
                if e == spear.target and d2 < (reach + 0.7) ^ 2 then
                    best, best_d = e, -1 -- stay with the one already offered
                elseif d2 < reach * reach and d2 < best_d then
                    best, best_d = e, d2
                end
            end
        end
        if best ~= spear.target then
            drop_prompt()
            if best then
                spear.target, offered_at = best, clock
                note(string.format("next to %s", seen[best].species.en))
            end
        end
        if spear.target and prompt and not prompt:exists() then
            prompt = nil
        end
        local e = spear.target
        local s = if e then seen[e] else nil
        if SPEAR.auto and e and s and not s.told then
            s.near += 0.2
            if s.near >= SPEAR.wait then
                spear.take()
            end
        end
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
    if basket_raw == 0 and not here then
        local rotten = FRESH.any_rotten(basket) or (c ~= nil and FRESH.any_rotten(c.fish))
        if why and FRESH.any_rotten(basket) then
            why = tr("shop_rotten") .. " " .. why
        end
        notify(shop.name, why or tr(if rotten then "shop_rotten" elseif #basket == 0 then "shop_empty" else "shop_only_grilled"))
        return
    end
    if why then
        line_message(why, 5000)
    end
    -- always choose where from, so you know what you sell (Test 54)
    local ok, err = ask({
        title = shop.name,
        body = fit((if buyer.bonus > 1
            then tr(if buyer.bonus > GUARDED.bonus then "shop_stealth" else "shop_bonus", (buyer.bonus - 1) * 100 + 0.5)
            else "")
            .. tr("shop_from_body", basket_raw, basket_total, cooler_raw, cooler_total, wallet_text())),
        options = {
            { text = tr("row_from_basket"), enabled = basket_raw > 0 },
            { text = tr("row_from_cooler"), enabled = here },
            { text = tr("row_from_both"), enabled = here and basket_raw > 0 },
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

-- Health in % of max that this fish restores.
local function heal_percent(f: Fish): number
    local pct = math.clamp(HEAL_BASE + HEAL_PER_SQRT_KG * math.sqrt(f.grams / 1000), HEAL_BASE, HEAL_MAX)
    -- old fish fills less, in step with its price
    return (if f.cooked then pct else pct * RAW_HEAL_FACTOR) * math.min(FRESH.factor(f), 1)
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
local function basket_eat_pick()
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
    pick_fish(tr("eat_title"), tr("which_eat"), good, tr("row_cancel"), function(f)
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
        log("thrown away: " .. name_of(f))
    end, nil, function()
        basket_menu() -- O: back to the basket menu
    end)
end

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
        row("row_basket_eat", basket_eat_pick)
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
    if COOLER and ped and (c == nil or (c.mode == "ground" and not c.dive)) and on_foot(ped) and not SPEAR.indoors(ped) then
        local x, y, z = coords(ped)
        if c == nil or (x and dist2(c.x, c.y, c.z, x, y, z) > COOLER_NEW_RANGE ^ 2) then
            row(if c then "row_cooler_here" else "row_cooler_new", function()
                local at = new_cooler(ped)
                if at == nil then
                    notify(tr("cooler_title"), tr("cooler_no_place"))
                    return
                end
                if cooler then
                    cooler_leave_world()
                    at.fish = cooler.fish
                end
                if SPEAR.on_boat(ped) and not at.firm then
                    at.dive = 0 -- (update_cooler puts it onto the boat)
                end
                cooler = at
                save()
                log("cooler: set up from the menu")
            end)
        end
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
            f.cooked, f.age = true, 0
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
        if blip and SPEAR.marker_lost(blip, shop.x, shop.y) then
            shop.blip, blip = nil, nil
        end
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
        local id = f.key .. (if FRESH.rotten(f) then ":r" elseif f.cooked then ":c" else "")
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
    if FRESH.shown and vise.ui.draw_text_px and not SPEAR.stopped() then
        TEXT.draw_box(vise.ui, FRESH.shown, FRESH.panel_a, tr, FRESH.on)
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
    local drawn = FRESH.hud_ms > FRESH.panel_ms and vise.ui.draw_text_px ~= nil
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
        foot = if away > 5 then tr("cooler_at_m", away + 0.5) else ""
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
    FRESH.open_panel(function()
        local p = FRESH.basket_info()
        p.right = if cooler and #cooler.fish > 0 then FRESH.cooler_info(cooler) else nil
        return p
    end, if basket_menu() then nil else 6) -- (nothing to choose: for some seconds)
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
            local lang = TEXT.languages[bit32.band(id, 0xFFFFFFFF)] or "en"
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
    local say = FRESH.say
    if say and clock >= say[2] and catch == nil and not GameUI.is_menu_open() and not menu_waiting() and not busy() then
        FRESH.say = nil
        FRESH.line(say[1])
    end
end

vise.on_tick(function(dt: number)
    clock += dt
    SPEAR.tick_ms = vise.perf.now_ms()
    update_menu(dt)
    update_pending_menu(dt)
    sync_save()

    local ped = player()
    if ped == nil then
        return
    end
    close_hint_on_cross()
    FRESH.follow_menu()
    FRESH.tick(dt)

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
    spear.update(ped, dt)
    check_drawing()
    update_cooler(ped, dt)
    cooler_marker(ped, dt)
    return_to_cooler()

    -- Controller: show the basket (unless a fish is waiting to be kept)
    if catch == nil and pad_combo(PAD_BASKET) and not spear.take() then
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
            local c, here = cooler, new_cooler(ped)
            if c and here then
                -- the script is reloaded: the cooler stands behind him afterwards
                c.x, c.y, c.z, c.h, c.mode = here.x, here.y, here.z, here.h, "ground"
                pcall(save)
            end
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
