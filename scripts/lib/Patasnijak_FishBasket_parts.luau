--!strict
-- Fish Basket: two big parts of the script. draw = everything drawn over the game (lure, button,
-- fire and smoke, rope, tension bar), spear = harpoon fishing. Belongs into scripts/lib (the
-- installer puts it there); Patasnijak_FishBasket.luau does not run without it.
-- Nothing to set in here: the settings are at the top of Patasnijak_FishBasket.luau.
-- K is what the script lends: its functions and settings, and K.clock, K.catch, K.basket,
-- K.cooler, K.reading and K.last_rolled, which are always the script's own values of this moment.

type CoolerBox = any
type Shop = any
type Species = any

local Parts = {}

-- must be the version of the script: a file left over from an older version is noticed
Parts.version = "2.0.0"

function Parts.draw(K: any): any
    local GLOW_DARK = K.GLOW_DARK
    local GLOW_HIDE_BEHIND = K.GLOW_HIDE_BEHIND
    local GLOW_HIDE_FLAGS = K.GLOW_HIDE_FLAGS
    local GLOW_IMAGE = K.GLOW_IMAGE
    local GLOW_LIGHT = K.GLOW_LIGHT
    local GLOW_LIGHT_RANGE = K.GLOW_LIGHT_RANGE
    local GLOW_MAX = K.GLOW_MAX
    local GLOW_MIN = K.GLOW_MIN
    local GLOW_MIN_DISTANCE = K.GLOW_MIN_DISTANCE
    local GLOW_PULSE = K.GLOW_PULSE
    local GLOW_SIZE = K.GLOW_SIZE
    local GRILL_LOOK = K.GRILL_LOOK
    local LURE_GLOW = K.LURE_GLOW
    local SPEAR = K.SPEAR
    local TEXT = K.TEXT
    local TURN_KEYS = K.TURN_KEYS
    local call = K.call
    local coords = K.coords
    local exists = K.exists
    local fit = K.fit
    local handle_from_hex = K.handle_from_hex
    local is_entity = K.is_entity
    local log = K.log
    local model_of = K.model_of
    local notify = K.notify
    local player = K.player
    local tr = K.tr
    local vise = K.vise

-- ---------------------------------------------------------------------------
-- Glowing lure (host event "fish_line:tackle" from Patasnijak_FishScale.asi 1.3.0+)
-- ---------------------------------------------------------------------------

local update_glow: (string, number) -> ()
local lure_state: () -> string? -- "water" = the line is out, "rod" = the rod is in his hand, nil = not known
local update_flames: (string, number, { string }, number, boolean, { [string]: number }) -> () -- small flames on the grate of this grill
local fire_cost: (number?) -> string?
local show_button: (({ number })?, string?) -> (boolean, boolean?) -- the button over the grill, this tick; false = VISE can't draw it
local knob: (string, number, number, number, number, number) -> number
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
    if not hud_alive and draw_wanted_at ~= K.clock then
        draw_wanted += math.min(K.clock - draw_wanted_at, 0.1)
    end
    draw_wanted_at = K.clock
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
    if draw_told or draw_wanted_at < 0 or K.clock - draw_wanted_at < 3 then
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
            notify(tr("draw_title"), tr("draw_off"), 4, false, true)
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
    if GLOW_HIDE_BEHIND and sx ~= nil and K.clock >= glow_check_at then
        glow_check_at = K.clock + 0.1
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
                if o ~= p and o.till > K.clock then
                    near = math.min(near, (o.x - q.x) ^ 2 + (o.y - q.y) ^ 2)
                end
            end
            local score = math.sqrt(near) + 0.03 * math.min(K.clock - q.lit, 6) + 0.03 * math.random()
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
    cell.lit = K.clock
    p.x, p.y, p.blocked = x, y, false
    p.from = K.clock
    local life = FIRE_LIFE_MIN + (FIRE_LIFE_MAX - FIRE_LIFE_MIN) * math.random()
    -- longer in a small gap: only one fits there, and it would be dark too often
    p.till = K.clock + life * (if flame_room(c, x, y, z0) < 0.025 then 2 else 1)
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
        if K.clock >= p.from + p.life then
            -- the first ones start one after the other
            local first = p.life == 0
            p.from = if first then K.clock + n / SMOKE_PUFFS * SMOKE_TIME else K.clock
            p.life = SMOKE_TIME * (0.8 + 0.4 * math.random())
            p.x, p.y = -0.24 + 0.48 * math.random(), -0.08 + 0.2 * math.random()
            p.seen, p.blocked = 1, false
        end
        local age = (K.clock - p.from) / p.life
        if age > 0 then
            local rise = SMOKE_RISE * age ^ 0.85
            -- drifts more the higher it gets
            local x = p.x + (math.noise(p.seed, K.clock * 0.25, rise) * 0.35 + 0.10) * age
            local y = p.y + math.noise(K.clock * 0.25, p.seed, rise) * 0.30 * age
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
    if at == nil or K.clock - at > 0.5 then -- it lies still: twice a second is enough
        fish_frames[e] = read_frame(e) :: any
        fish_frames_at[e] = K.clock
    end
    return fish_frames[e] :: any
end

local function update_marks(f: { V3 }, c: V3, grilled_side: { [string]: number })
    table.clear(marks)
    table.clear(toast)
    for e, side in grilled_side do
        -- not while it is in the air: the game shows it a bit later than it says where it is,
        -- so the brown was ahead of the fish (Test 22)
        lies_since[e] = lies_since[e] or K.clock
        local fade = math.clamp((K.clock - lies_since[e] - 0.08) / 0.5, 0, 1)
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
local ps_mark = TEXT.ps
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
    if K.clock - button_at > 0.3 then
        button_since = K.clock
        if at == nil then
            log("grill: time to turn, controller: " .. tostring(vise.input.pad_type()))
        end
    end
    button_at, button_label = K.clock, label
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
        TEXT.px(vise.ui, x, y, text, px, r, g, b, a, weight, align)
    else -- before VISE 0.9.5: one size only
        vise.ui.draw_text(if align == 1 then x - px * 0.3 else x, y, text, r, g, b, a)
    end
end

-- one button: Cross, Circle or a letter
local function wide(letter: string?, size: number, px: number): number -- how much wider than a round button
    return if letter and #letter > 2 then math.max(0, #letter * px * 0.6 + px - size) else 0
end
local function draw_knob(pic: string, letter: string?, x: number, y: number, size: number, a: number, px: number)
    local tri = pic == "tri" or pic == "square" or pic == "up" or pic == "down" -- (drawn here, no picture)
    local more = wide(letter, size, px)
    if letter and more > 0 then
        local h = size * 0.86
        vise.ui.draw_rect(x - size / 2, y - h / 2, size + more, h, 0.04, 0.04, 0.04, a, h * 0.3)
        vise.ui.draw_rect(x - size / 2 + size * 0.05, y - h / 2 + size * 0.05, size * 0.9 + more, h - size * 0.1, 0.96, 0.96, 0.96, a, h * 0.26)
        text_px(x + more / 2, y - px * 0.6, letter, px, 0.04, 0.04, 0.04, a, 2, 1)
        return
    end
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
    elseif pic == "square" then
        local d = size * 0.19
        vise.ui.draw_rect_outline(x - d, y - d, d * 2, d * 2, 0.04, 0.04, 0.04, a, 0, size * 0.09)
    elseif pic == "up" or pic == "down" then
        local d, s = size * 0.22, if pic == "up" then -1 else 1
        vise.ui.draw_line(x, y - d * s, x, y + d * s, 0.04, 0.04, 0.04, a, size * 0.09)
        vise.ui.draw_line(x, y + d * s, x - d * 0.75, y + d * 0.25 * s, 0.04, 0.04, 0.04, a, size * 0.09)
        vise.ui.draw_line(x, y + d * s, x + d * 0.75, y + d * 0.25 * s, 0.04, 0.04, 0.04, a, size * 0.09)
    elseif tri then
        local d, t, b = size * 0.24, y - size * 0.25, y + size * 0.16
        vise.ui.draw_line(x, t, x + d, b, 0.04, 0.04, 0.04, a, size * 0.09)
        vise.ui.draw_line(x + d, b, x - d, b, 0.04, 0.04, 0.04, a, size * 0.09)
        vise.ui.draw_line(x - d, b, x, t, 0.04, 0.04, 0.04, a, size * 0.09)
    end
end

-- mark = a picture, "tri", "square", "up", "down", or a letter; says how much wider than a round button it is
knob = function(mark: string, x: number, y: number, size: number, a: number, px: number): number
    local drawn = mark == "tri" or mark == "square" or mark == "up" or mark == "down" or string.find(mark, ".png", 1, true) ~= nil
    draw_knob(if drawn then mark else BUTTON_CROSS, if drawn then nil else mark, x, y, size, a, px)
    return if drawn then 0 else wide(mark, size, px)
end

local function draw_button(w: number, h: number)
    -- a few looks for the mark while the grill burns (nothing to see: almost clear, 1 pixel)
    if not ps_mark and ps_looks < 5 then
        ps_looks += 1
        ps_mark = vise.ui.draw_image(PS_MARK, 0, 0, 1, 1, 0, 0, 0, 0.01)
        TEXT.ps = TEXT.ps or (ps_mark and true or false)
    end
    local bx = button_x
    if bx == nil or button_at ~= K.clock then
        return
    end
    local t = K.clock - button_since
    local a = math.min(1, t / 0.25)
    -- pops in, then breathes a little
    local size = h * 0.046 * (0.7 + 0.3 * a) * (1 + 0.05 * math.sin(t * 5))
    local x, y = bx * w, button_y * h
    local pad = TEXT.pad(vise.input)
    local two = SPEAR.second
    local keys = if two and two.at == K.clock then two.keys else nil
    local letter = if not pad then (if keys then keys.yes else TURN_KEYS.key)
        elseif TEXT.xbox(vise.input) then "A"
        else nil
    if letter and not pad then
        letter = TEXT.key_label(letter, TEXT.lang or "en")
    end
    local px = h * 0.024
    draw_knob(BUTTON_CROSS, letter, x, y, size, a, px)
    local label = button_label or tr("turn_label")
    local tx, ty = x + size * 0.68 + wide(letter, size, px), y - px * 0.6
    text_px(tx + 1.5, ty + 1.5, label, px, 0, 0, 0, a * 0.8, 1, 0)
    text_px(tx, ty, label, px, 1, 1, 1, a, 1, 0)
    if two and two.at == K.clock then
        local y2 = y + h * 0.055
        local mark = if not pad then (if keys then keys.no else SPEAR.loose.key) elseif letter == "A" then (if two.tri then "Y" else "B") else nil
        if mark and not pad then
            mark = TEXT.key_label(mark, TEXT.lang or "en")
        end
        tx = x + size * 0.68 + wide(mark, size, px)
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
        fire_grill, fire_since, frame, body_bones = g, K.clock, nil, nil
        table.clear(fish_rods)
        table.clear(fish_seen)
        table.clear(fish_looks)
        table.clear(rods_of)
        table.clear(fish_len)
        table.clear(lies_since)
        table.clear(fish_frames_at)
        burning = false
        fire_lit = K.clock
        for _, p in spots do
            p.till = 0
        end
        for _, p in puffs do
            p.life = 0
        end
    end
    fire_at = K.clock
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
    if frame == nil or K.clock - frame_at > 1 then
        frame, frame_at = read_frame(g), K.clock
    end
    local f = frame
    local okc, wx, wy, wz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if f == nil or not okc or type(wx) ~= "number" then
        return
    end
    -- the fire catches once the fish lie still and we know where they are
    if #fish < fish_total and K.clock - fire_since < 12 then
        return
    end
    if turning then
        turning_until = K.clock + 0.5
    end
    local moving = K.clock < turning_until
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
        fish_seen[e] = fish_seen[e] or K.clock
        local looks = fish_looks[e] or 0
        waiting = waiting or looks == 0
        if K.clock - fish_seen[e] > (if looks == 0 then 0.6 elseif looks == 1 then 3 else math.huge) then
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
        fire_lit = K.clock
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
    if K.clock - smoke_grey_at > 2 then
        smoke_grey, smoke_grey_at = 0.26 + 0.5 * day_light(), K.clock
    end
    update_marks(f, c, grilled_side)
    if SMOKE > 0 then
        update_smoke(g, f, c, z0)
    end
    look_at_cells(c, z0, 14)
    -- up to two burnt out flames per tick start again elsewhere
    local moved = 0
    for _, p in spots do
        if K.clock >= p.till and moved < 2 then
            moved += 1
            move_spot(p, c, z0)
        end
    end
    -- in turn: is anything else solid in front of one (the lid, a wall, another person)
    fire_next = fire_next % #spots + 1
    local q = spots[fire_next]
    if q.till > K.clock then
        local x, y, z = to_world(f, q.x, q.y, z0)
        q.blocked = lure_hidden(g, x, y, z, 0.03)
    end
    local grow = math.clamp((K.clock - fire_lit) / 2, 0, 1) -- the fire catches slowly
    local up_done = false
    for _, p in spots do
        if p.till > K.clock and not p.blocked then
            p.room = flame_room(c, p.x, p.y, z0)
            if p.room > 0 then
                -- slow: swells and sinks; fast: flickers; life: catches and burns out
                local slow = math.noise(K.clock * 0.8 + p.seed, p.seed, 0.5)
                local fast = math.noise(K.clock * 8 + p.seed, p.seed * 0.3, 0.7)
                p.life = math.min(1, (K.clock - p.from) / 0.3, (p.till - K.clock) / 0.6)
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
    if SPEAR.marks_at == K.clock then
        local w, h = vise.ui.viewport_size()
        local px = h * 0.02
        local beat = 0.75 + 0.25 * math.sin(K.clock * 4)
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
    if fire_at ~= K.clock then -- no grill burns
        local roped = SPEAR.lines_at == K.clock
        if button_at == K.clock or roped then -- but there is a speared fish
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
                    local age = (K.clock * (1.7 + 0.25 * (i % 3)) + p.seed + k * 0.2) % 1
                    local rise = FIRE_HEIGHT * f * age
                    local sway = 0.007 * slim * math.sin(K.clock * 9 + i * 3 + k * 2.2 + age * 4) * age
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
        local t = K.clock / 1.1 + k * 0.5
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
    return { update_glow = update_glow, lure_state = lure_state, update_flames = update_flames, fire_cost = fire_cost, show_button = show_button, knob = knob, fish_len = fish_len, check_drawing = check_drawing }
end

function Parts.spear(K: any): any
    local BASKET_SIZE = K.BASKET_SIZE
    local BOOK = K.BOOK
    local COOLER = K.COOLER
    local COOLER_KEEP_RANGE = K.COOLER_KEEP_RANGE
    local COOLER_SIZE = K.COOLER_SIZE
    local FRESH = K.FRESH
    local GameUI = K.GameUI
    local SPEAR = K.SPEAR
    local TURN_KEYS = K.TURN_KEYS
    local by_model = K.by_model
    local call = K.call
    local cooler_leave_world = K.cooler_leave_world
    local coords = K.coords
    local delete_entity = K.delete_entity
    local describe = K.describe
    local dist2 = K.dist2
    local exists = K.exists
    local handled = K.handled
    local in_cooler = K.in_cooler
    local is_entity = K.is_entity
    local log = K.log
    local make_fish = K.make_fish
    local model_of = K.model_of
    local new_cooler = K.new_cooler
    local notify = K.notify
    local player = K.player
    local save = K.save
    local show_button = K.show_button
    local species_name = K.species_name
    local tr = K.tr
    local vise = K.vise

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
        if (armed or K.clock < SPEAR.ask_end) and K.clock < mute_until then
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
        local c = K.cooler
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
            K.cooler = c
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
            shot_at = K.clock
            SPEAR.shot_line()
            note(string.format("shot, spears %d -> %d%s", before, n, if armed then " (from the boat or land)" else ""))
        end
        if n == nil or before == nil or n <= before then
            return
        end
        local px, py, pz = coords(ped)
        local got: Seen? = if reel then reel.s else nil
        local undo = K.clock - paid_at < 3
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
        local owed = (s.hits or 0) + (if s.got then 0 else 1) -- all that hit it, but the one the game gave back
        if SPEAR.give_back and owed > 0 and n and n < ammo_top then
            call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, kind, math.min(n + owed, ammo_top), 0)
            last_n = math.min(n + owed, ammo_top)
            s.paid, paid_at = true, K.clock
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
        if SPEAR.lines_at ~= K.clock then
            SPEAR.lines, SPEAR.lines_at = {}, K.clock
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
        if #K.basket < BASKET_SIZE then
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
        handled[e] = K.clock
        if K.reading then
            K.reading.used = true -- a weight from the rod is not this fish's
        end
        local fish = make_fish(s.species)
        K.last_rolled = nil
        if s.room then
            -- no scale out here: the weight follows from the size (a 53 cm mackerel: about 1.2 kg)
            local sp = s.species
            local kilos = math.clamp(s.room * 90, sp.min, sp.max * 0.8) * (0.85 + 0.3 * math.random())
            kilos = math.max(kilos, sp.min * (1 + 0.1 * math.random()))
            if SPEAR.trophy > 0 and math.random() * SPEAR.trophy < 1 then
                kilos = sp.min + (sp.max - sp.min) * (0.91 + 0.09 * math.random())
            end
            fish.grams = math.max(math.floor(kilos * 1000 + 0.5), 1)
        end
        if box then
            table.insert(box.fish, fish)
        else
            table.insert(K.basket, fish)
        end
        BOOK.caught(fish, "h")
        save()
        if exists(e) then
            delete_entity(e)
        end
        spear_back(ped, s)
        if box then
            FRESH.line(tr("cooler_in", describe(fish), #box.fish, COOLER_SIZE))
        end
        note(string.format("taken%s: %s, %.0f s after it died", if box then " into the cooler" else "",
            describe(fish), K.clock - (s.dead_at or K.clock)))
    end

    -- true = there was a speared fish to take
    spear.take = function(): boolean
        if reel then
            return true
        end
        local e = spear.target
        local s = if e then seen[e] else nil
        local ped = player()
        if e == nil or s == nil or ped == nil or K.catch ~= nil or not exists(e) then
            return false
        end
        if not (room_for(ped, true)) then
            s.told = true
            return true
        end
        drop_prompt()
        seen[e] = nil
        count -= 1
        handled[e] = K.clock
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

    -- The list holds 90 fish, the nearest ones: in a crowded reef a new one takes the place of the
    -- furthest living fish. One that is dead, or that he aims at, always gets in.
    local SEEN_MAX = 90
    local far_one: string?, far_d2 = nil, 0.0 -- found with every check, 5 times a second
    local full_told = false
    local function make_room(d2: number, must: boolean): boolean
        if count < SEEN_MAX then
            return true
        end
        if not full_told then
            full_told = true
            note("many fish here: only the nearest " .. SEEN_MAX .. " are watched")
        end
        local e = far_one
        if e and seen[e] and (must or d2 < far_d2) then
            seen[e], far_one = nil, nil
            count -= 1
            return true
        end
        return must and count < SEEN_MAX + 30
    end

    -- One fish into the list, however it was found; true = it is new
    local function meet(ped: string, e: string, how: string): boolean
        if e == ped or seen[e] or handled[e] or in_cooler[e] or not is_entity(e) then
            return false
        end
        local m = model_of(e)
        local s = if m then by_model[m] else nil
        if s == nil then
            handled[e] = K.clock
            return false
        end
        local fx, fy, fz = coords(e)
        local alive = not is_dead(e)
        local px, py, pz = coords(ped)
        local d2 = if fx and px then dist2(fx, fy, fz, px, py, pz) else math.huge
        if not make_room(d2, not alive or how == "aim" or how == "shot") then
            return false
        end
        seen[e] = { species = s, dead_at = nil, x = fx or 0, y = fy, z = fz, near = 0, told = false, roped = false, alive = alive }
        count += 1
        if not alive and (K.clock - shot_at < 8 or (hit_at < shot_at and K.clock - shot_at < 30)) then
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
        if a == nil or hit_at >= shot_at or K.clock - shot_at > 30 then
            return
        end
        local x, y, z = a[1], a[2], a[3]
        if K.clock - shot_at < 0.4 then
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
        local okw, wet = call("PED::IS_PED_SWIMMING", "h->b", ped)
        if okw and wet == false then
            local bx, by = x - a[4] * 0.6, y - a[5] * 0.6 -- (it bounces back a little)
            local below, _, _, gz = SPEAR.hit_point(bx, by, z + 0.1, bx, by, z - 12, 1 + 16, ped)
            if below and gz and z - gz > 0.3 then
                x, y, z = bx, by, gz
            end
        end
        table.insert(lost, { x = x, y = y, z = z, dx = a[4], dy = a[5], dz = a[6], at = K.clock, near = 0, shot = shot_at,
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
        if not SPEAR.show_lost or (#lost == 0 and next(stuck) == nil and K.clock - shot_at > 5) then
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
                shown_until = K.clock + 12
            end
            both_down = both
            local now = active or K.clock < shown_until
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
            if l.near > 3 or K.clock - l.at > 900 then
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
            SPEAR.marks, SPEAR.marks_at = marks, K.clock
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
    -- put the gear on (or taken one from somebody). Then: Cross = with rope, Circle = without.
    -- No answer for SPEAR.ask_for seconds, or he is in the water: with rope.
    -- It can be changed later in the basket menu.
    SPEAR.choose = function(ped: string, dt: number, wet: boolean)
        SPEAR.gear_at += dt
        if SPEAR.gear_at >= 0.2 then
            SPEAR.gear_at = 0
            local ok, has = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, SPEAR.gun, 0, false)
            local ok1, dark = call("CAMERA::IS_SCREEN_FADED_OUT", "->b")
            local ok2, loads = call("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "->b")
            if (ok1 and dark == true) or (ok2 and loads == true) then
                SPEAR.quiet = K.clock + 3
            end
            if SPEAR.loaded then
                SPEAR.loaded, SPEAR.quiet = false, K.clock + 8
            end
            if K.clock < SPEAR.quiet then -- a save is being loaded: what he has then was there before
                SPEAR.gear, SPEAR.asked = nil, nil
            elseif ok then
                if SPEAR.gear == true and has ~= true then
                    note("harpoon gone")
                end
                if SPEAR.mode ~= "ask" and SPEAR.no_rope ~= (SPEAR.mode == "without") then
                    SPEAR.no_rope, SPEAR.asked = SPEAR.mode == "without", nil -- (a loaded save can say something else)
                    save()
                end
                if SPEAR.changed and (SPEAR.mode ~= "ask" or has ~= true) then
                    SPEAR.changed = nil
                elseif SPEAR.changed and SPEAR.changed() then
                    SPEAR.changed = nil
                    note("rope: asked again, changed in the app")
                    if SPEAR.no_rope then
                        SPEAR.no_rope = false
                        save()
                    end
                    if not wet then
                        SPEAR.asked, SPEAR.ask_left = K.clock, SPEAR.ask_for
                    end
                end
                if has == true and SPEAR.gear == false and SPEAR.mode ~= "ask" then
                    note("a harpoon, " .. SPEAR.mode .. " rope as chosen in the app")
                elseif has == true and SPEAR.gear == false and not wet then
                    SPEAR.asked, SPEAR.ask_left = K.clock, SPEAR.ask_for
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
        if asked == nil or wet or K.catch ~= nil or GameUI.is_menu_open() then
            return
        end
        local x, y, z = coords(ped)
        if x == nil then
            return
        end
        SPEAR.ask_left -= dt -- (only counts while it is asked: not in a menu)
        if SPEAR.ask_left <= 0 then
            SPEAR.asked = nil
            note("no answer: with rope")
            return
        end
        show_button({ x, y, z + 1.1 }, tr("rope_yes"))
        SPEAR.second = { label = tr("rope_no"), at = K.clock, keys = SPEAR.ask_keys }
        mute_until = K.clock + 0.4
        SPEAR.ask_end = mute_until
        if K.clock - asked < 0.4 then
            return -- (a press from before doesn't count)
        end
        -- Circle wins when both are reported at once
        local o, n = vise.input.pad_just_pressed(SPEAR.loose.pad), vise.input.just_pressed(SPEAR.ask_keys.no)
        local cross, y_key = vise.input.pad_just_pressed(TURN_KEYS.pad), vise.input.just_pressed(SPEAR.ask_keys.yes)
        if o or n or cross or y_key then
            local yes = not (o or n)
            note(string.format("%s rope after %.1f s (%s%s%s%s)", if yes then "with" else "without", K.clock - asked,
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
        if SPEAR.rope > 0 then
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
            mute_until = K.clock + 0.4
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
        if not is_in and K.catch == nil then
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
        if not is_in or K.catch ~= nil then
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
                    mute_until = K.clock + 0.4
                end
            end
            if ts and ts.roped then
                SPEAR.second = { label = tr("loose_label"), at = K.clock }
                if (visible or not drawn)
                    and (vise.input.pad_just_pressed(SPEAR.loose.pad) or vise.input.just_pressed(SPEAR.loose.key)) then
                    let_loose(ped)
                    return
                end
            end
            -- (Cross is also "swim up": it only counts while you see the button)
            if vise.input.just_pressed(TURN_KEYS.keep) or (not SPEAR.auto and (visible or not drawn)
                and (vise.input.pad_just_pressed(TURN_KEYS.pad) or vise.input.just_pressed(TURN_KEYS.key))) then
                spear.take()
                if reel then
                    return
                end
            elseif not SPEAR.auto and tx and not drawn and prompt == nil and K.clock - offered_at > 1 then
                -- VISE draws nothing: the game's own prompt
                offered_at = K.clock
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
                if K.clock - shot_at > 3 then
                    take_aim(ped)
                    along(ped, 2, 0, 1.5)
                else
                    -- just fired: the line stays as it was, and the fish may have died already
                    local since = K.clock - shot_at
                    hunt = hunt % 4 + 1
                    along(ped, 4, math.min(since * 0.5, 1.5), 1.5 + since * 0.5, hunt - 1)
                end
                if lost_shot ~= shot_at and K.clock - shot_at > 0.5 then
                    lost_shot = shot_at
                    if hit_at < shot_at then
                        lose(ped)
                    end
                end
                if shot_told ~= shot_at and K.clock - shot_at > 3 then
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
        far_one, far_d2 = nil, 0
        for e, s in seen do
            local fx, fy, fz = nil :: number?, 0, 0
            if exists(e) then
                fx, fy, fz = coords(e)
            end
            local d2 = if fx then (fx - px) ^ 2 + (fy - py) ^ 2 + (fz - pz) ^ 2 else math.huge
            if fx == nil or d2 > (if s.dead_at then 60 * 60 else 40 * 40) then
                if s.dead_at then
                    note(string.format("%s gone %.0f s after it died (%s)", s.species.en, K.clock - s.dead_at,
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
                    if s.hp and hp < s.hp and K.clock - shot_at < 5 and last_weapon == SPEAR.gun then
                        hit_at = K.clock
                        s.hits = (s.hits or 0) + 1
                        SPEAR.not_lost()
                        note(string.format("%s hit and alive, health %d -> %d (hit %d)", s.species.en, s.hp, hp, s.hits))
                    end
                    s.hp = hp
                end
                if not dead and d2 > far_d2 and e ~= aimed and s.hits == nil then
                    far_one, far_d2 = e, d2
                end
            end
            if dead then
                s.dead_at, s.x, s.y, s.z = K.clock, fx, fy, fz
                hit_at = K.clock
                if s.alive and K.clock - shot_at < 30 then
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
                spear.target, offered_at = best, K.clock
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
    return spear
end

function Parts.staff(K: any): any
    local BOOK = K.BOOK
    local GameUI = K.GameUI
    local STAFF = K.STAFF
    local TEXT = K.TEXT
    local busy = K.busy
    local call = K.call
    local cooler_at_hand = K.cooler_at_hand
    local coords = K.coords
    local exists = K.exists
    local is_entity = K.is_entity
    local is_raw = K.is_raw
    local log = K.log
    local model_of = K.model_of
    local open_shop = K.open_shop
    local player = K.player
    local tr = K.tr
    local vise = K.vise

    local MODELS = TEXT.staff
    local job: { [string]: string } = {}
    for kind, lines in MODELS do
        for _, line in lines do
            for _, hex in string.split(line, " ") do
                job["0x" .. hex] = kind
            end
        end
    end

    -- Mini markets have the staff of liquor stores and petrol stations: these buy fish only at food markets (x y)
    -- model, kind, x, y, metres: no staff by the lists (no name), so only at this one place
    local works_for: { [string]: string } = {} -- (who sells for a buyer of the list that is further away)
    local ONLY_HERE = TEXT.only_here
    local ONLY_MART = "7D023DCE2FE11E84 365BC2CCB8FAF1F3 8E717F7A58C010DD F3BFD1424BB6885D"
    local MARTS = string.split(TEXT.marts, " ")
    local function at_a_mart(x: number, y: number): boolean
        for i = 1, #MARTS, 2 do
            if (tonumber(MARTS[i]) :: number - x) ^ 2 + (tonumber(MARTS[i + 1]) :: number - y) ^ 2 < 35 * 35 then
                return true
            end
        end
        return false
    end

    type Clerk = { e: string, kind: string, x: number, y: number, z: number, d: number }
    local GREET, CHOOSE = vise.joaat("INTERACT_GREET"), vise.joaat("INPUT_CONTEXT_A")
    local STORAGE_TILLS = "fish_basket_tills3"
    local known: { [string]: string } = {} -- people around him: their job, "" = none that buys fish
    local fresh: { string } = {} -- not looked at yet
    local clerks: { Clerk } = {}
    local words: string?, able = nil, true -- what stands there instead of "Greet"
    local text: string? = nil -- what should stand there
    local scan, look, was, told = 0.0, 0.0, true, ""
    local waiting: { clerk: Clerk, at: number, deliver: boolean? }? = nil

    local function say_in_menu(s: string?)
        if s == words or not able then
            return
        end
        local ok, done
        if s then
            local b = buffer.create(#s + 1)
            buffer.writestring(b, 0, s)
            ok, done = call("VISE::_SET_TEXT_LABEL", "u32,buf->b", GREET, b)
            if not ok or done ~= true then
                able = false -- then the button at the till stays, as before
                log("staff: the game's menu can't be used (" .. tostring(done) .. ")")
                call("VISE::_CLEAR_TEXT_LABEL", "u32->b", GREET)
                return
            end
        else
            call("VISE::_CLEAR_TEXT_LABEL", "u32->b", GREET)
        end
        words = s
    end

    -- The buyer he called: "Calm down" sells as well if he is cross, and he can't be insulted
    local DEFUSE, INSULT = vise.joaat("INTERACT_DEFUSE"), vise.joaat("INPUT_CONTEXT_X")
    local soft: string? = nil
    local function only_sell(s: string?)
        if GameUI.is_menu_open() then
            soft = nil -- (the list borrows this label, and gives it back empty)
            return
        end
        if s ~= soft then
            soft = s
            if s then
                local b = buffer.create(#s + 1)
                buffer.writestring(b, 0, s)
                call("VISE::_SET_TEXT_LABEL", "u32,buf->b", DEFUSE, b)
            else
                call("VISE::_CLEAR_TEXT_LABEL", "u32->b", DEFUSE)
            end
        end
    end

    local function yes(name: string, e: string): boolean
        local ok, r = call(name, "h->b", e)
        return ok and r == true
    end

    -- Everybody around, a few each tick
    local function look_around(dt: number)
        scan -= dt
        if scan <= 0 and #fresh == 0 then
            scan = 1.5
            local ok, n = call("VISE::_POOL_SNAPSHOT", "i32->i32", 0)
            local now: { [string]: string } = {}
            for i = 0, math.min(if ok and type(n) == "number" then n else 0, 300) - 1 do
                local ok2, e = call("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, i)
                if ok2 and is_entity(e) then
                    if known[e] then
                        now[e] = known[e]
                    else
                        table.insert(fresh, e)
                    end
                end
            end
            known = now
        end
        for _ = 1, 10 do
            local e = table.remove(fresh)
            if e == nil then
                break
            end
            local model = if exists(e) then model_of(e) else nil
            if model and model ~= "0x0000000000000000" then -- (else he is still loading: asked again with the next look)
                known[e] = job[model] or ""
                for _, o in ONLY_HERE do
                    if o[1] == string.sub(model, 3) then
                        local x, y = coords(e)
                        if x and (x - (o[3] :: any)) ^ 2 + (y - (o[4] :: any)) ^ 2 < (o[5] :: any) ^ 2 then
                            known[e] = o[2] :: any
                            works_for[e] = o[6] :: any
                        end
                    end
                end
                if string.find(ONLY_MART, string.sub(model, 3), 1, true) then
                    local x, y = coords(e)
                    known[e] = if x and at_a_mart(x, y) then "market" else ""
                end
            end
        end
    end

    local function whom(ped: string): string?
        local out = buffer.create(32)
        local ok, r = call("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,b,b->b", 0, out, false, false)
        local e = buffer.readstring(out, 0, 16)
        return if ok and r == true and is_entity(e) and e ~= ped then e else nil
    end

    -- A buyer of the list is a buyer here too (with his orders); else a place of its own
    local function place_of(c: Clerk): Shop
        local best: Shop?, far = nil, math.huge
        for _, s in K.shops do
            if works_for[c.e] and s.name == works_for[c.e] then
                return s
            end
            if s.kind == "sell" and not s.own and (not s.till or s.of) then
                local d = (s.x - c.x) ^ 2 + (s.y - c.y) ^ 2 + (s.z - c.z) ^ 2
                local reach = s.reach or (if s.door then 25 else 10)
                if d < reach * reach and d < far then
                    best, far = s, d
                end
            end
        end
        return best or { name = tr("staff_" .. c.kind), kind = "sell", x = c.x, y = c.y, z = c.z, prompt = nil,
            factor = (STAFF :: any)[c.kind] }
    end

    local function what_to_say(c: Clerk): string?
        local lists = { K.basket, if K.cooler and cooler_at_hand(K.cooler) then K.cooler.fish else {} }
        local raw = place_of(c).temp == true -- (who was called always asks for fish; if there is none, he says so)
        for _, list in { K.basket, if K.cooler then K.cooler.fish else {} } do -- (a cooler left in the car: his menu says so)
            for _, f in list do
                raw = raw or is_raw(f)
            end
        end
        if not raw then
            return nil
        end
        if BOOK.app and BOOK.app.orders then
            local order, _, all = BOOK.app.orders.at(place_of(c).name, lists)
            if order and all then
                return if TEXT.cjk and TEXT.cjk.on and not TEXT.cjk.game then TEXT.strings.staff_order.en else tr("staff_order")
            end
        end
        return if TEXT.cjk and TEXT.cjk.on and not TEXT.cjk.game then TEXT.strings.staff_sell.en else tr("staff_sell") -- (in the game's own menu: its letters)
    end

    -- Where he stood when he spoke to somebody: there is the button when nobody is there
    local function add_till(kind: string, x: number, y: number, z: number, of: string?)
        table.insert(K.shops, { name = of or tr("staff_" .. kind), of = of, kind = "sell", x = x, y = y, z = z, prompt = nil, till = true,
            tx = nil, ty = nil, factor = (STAFF :: any)[kind] })
    end
    local function to_the_till(x: number, y: number, z: number)
        for _, s in K.shops do
            if s.door and (s.x - x) ^ 2 + (s.y - y) ^ 2 + (s.z - z) ^ 2 < 40 * 40 then
                s.x, s.y, s.z, s.door = x, y, z, nil
                if s.prompt then
                    pcall(s.prompt.remove, s.prompt)
                    s.prompt = nil
                end
                return
            end
        end
    end
    -- Bars without a cash register in reach: no button there, only the staff (x, y, z, radius)
    local NO_TILL = {
        { -2261.70, -5264.70, 4.10, 7 }, -- The Rusty Anchor, the bar inside
    } :: { { number } }
    local function no_till(x: number, y: number, z: number): boolean
        for _, p in NO_TILL do
            if (p[1] - x) ^ 2 + (p[2] - y) ^ 2 + (p[3] - z) ^ 2 < p[4] * p[4] then
                return true
            end
        end
        return false
    end
    -- Is there a button near this member of the staff?
    local function has_button(c: Clerk): boolean
        for _, s in K.shops do
            if s.kind == "sell" and not s.quiet and (s.x - c.x) ^ 2 + (s.y - c.y) ^ 2 + (s.z - c.z) ^ 2 < 12 * 12 then
                return true
            end
        end
        return false
    end
    local function remember(c: Clerk, x: number, y: number, z: number)
        if no_till(x, y, z) then
            return
        end
        local list = vise.storage.get(STORAGE_TILLS)
        local parts = if type(list) == "string" and list ~= "" then string.split(list, ";") else {}
        local place = place_of(c)
        for _, s in K.shops do
            if s.kind == "sell" and s ~= place and (s.x - c.x) ^ 2 + (s.y - c.y) ^ 2 + (s.z - c.z) ^ 2 < 10 * 10 then
                return
            end
        end
        local kind = c.kind
        if place.door then
            kind = "door" -- its button moves from the door to here
        elseif table.find(K.shops, place) then
            return
        end
        if #parts >= 80 then
            table.remove(parts, 1)
        end
        table.insert(parts, string.format("%s,%.2f,%.2f,%.2f", kind, x, y, z))
        vise.storage.set(STORAGE_TILLS, table.concat(parts, ";"))
        if kind == "door" then
            to_the_till(x, y, z)
        else
            add_till(kind, x, y, z)
        end
        log(string.format("staff: %s remembered at %.1f %.1f %.1f", c.kind, x, y, z))
    end
    -- Tills looked up in the game: kind, x, y, z of the cash register
    local KNOWN_TILLS = TEXT.tills
    local function has_till(x: number, y: number, z: number): boolean
        for _, s in K.shops do
            if s.kind == "sell" and not s.own and not s.door and (s.x - x) ^ 2 + (s.y - y) ^ 2 + (s.z - z) ^ 2 < 14 * 14 then
                return true
            end
        end
        return false
    end
    if STAFF.on then
        for _, t in KNOWN_TILLS do
            add_till(t[1] :: any, t[2] :: any, t[3] :: any, t[4] :: any, t[5] :: any)
        end
        local list = vise.storage.get(STORAGE_TILLS)
        for kind, x, y, z in string.gmatch(if type(list) == "string" then list else "", "(%a+),(%-?[%d.]+),(%-?[%d.]+),(%-?[%d.]+)") do
            if kind == "door" and tonumber(x) and tonumber(y) and tonumber(z) then
                to_the_till(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number)
            elseif MODELS[kind] and tonumber(x) and tonumber(y) and tonumber(z)
                and not has_till(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number)
                and not no_till(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number) then
                add_till(kind, tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number)
            end
        end
    end

    -- Somebody new at a till (the game changes the staff): he works there if nobody known does.
    local function new_one(e: string): boolean
        local x, y, z = coords(e)
        for _, s in K.shops do
            if x and s.kind == "sell" and not s.own and not s.temp and math.abs(s.z - z) < 2 then
                local r, dx, dy = if s.crew then 2.5 else 4, x - s.x, y - s.y
                if dx * dx + dy * dy < r * r and not (s.out and dx * s.out[1] + dy * s.out[2] > 0) then
                    for _, c in clerks do
                        if (c.x - s.x) ^ 2 + (c.y - s.y) ^ 2 < 25 then
                            return false
                        end
                    end
                    if yes("PED::IS_PED_USING_ANY_SCENARIO", e) then
                        known[e], works_for[e] = "market", s.name
                        log("staff: a new one at " .. s.name)
                        return true
                    end
                end
            end
        end
        return false
    end

    local started, ready = false, false
    local strangers: { [string]: boolean } = {}
    local greeted: { [string]: boolean } = {} -- the game greets everybody once only, then its row is grey
    local speaking, noted = false, ""
    BOOK.staff = {
        no_till = NO_TILL,
        at = function(shop: Shop): boolean -- no button there now?
            if STAFF.on and able then
                if not ready then
                    return true -- not looked yet: no button that goes away again at once
                end
                if speaking or shop.quiet then
                    return true -- the game's own menu is open, with "Order" on the same button
                end
                if shop.crew then
                    local me = player()
                    local mx, my
                    if me then
                        mx, my = coords(me)
                    end
                    for _, c in clerks do
                        local wx, wy = shop.x - c.x, shop.y - c.y -- from the staff out of the window
                        local w = math.sqrt(wx * wx + wy * wy)
                        if w < 6 and mx then
                            if shop.out then -- where its window looks to
                                wx, wy, w = shop.out[1], shop.out[2], 1
                            end
                            -- only for somebody outside at the window, not behind or beside the truck
                            return w > 0.2 and ((mx :: number - shop.x) * wx + (my :: number - shop.y) * wy) / w < 0.2
                        end
                    end
                    return true -- nobody in the truck: closed
                end
                if not shop.door then
                    return false -- at the till it always stands, whether somebody is there or not
                end
                local r = 14 -- (at a door only while nobody of the staff is around)
                for _, c in clerks do
                    if not greeted[c.e] and (shop.x - c.x) ^ 2 + (shop.y - c.y) ^ 2 + (shop.z - c.z) ^ 2 < r * r then
                        return true
                    end
                end
            end
            return false
        end,
        stop = function()
            call("VISE::_CLEAR_TEXT_LABEL", "u32->b", GREET)
            only_sell(nil)
        end,
        tick = function(ped: string, dt: number)
            if not STAFF.on or not able then
                return
            end
            if not started then
                started = true
                call("VISE::_CLEAR_TEXT_LABEL", "u32->b", GREET) -- (left from before a reload)
                call("VISE::_CLEAR_TEXT_LABEL", "u32->b", DEFUSE)
            end
            look_around(dt)
            local px, py, pz = coords(ped)
            if px == nil then
                return
            end
            look -= dt
            if look <= 0 then
                look = 0.4
                ready = ready or (started and scan > 0 and #fresh == 0)
                clerks = {}
                if not BOOK.riding then
                    for e, kind in known do
                        if kind ~= "" and exists(e) then
                            local x, y, z = coords(e)
                            local d = if x then math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2) else math.huge
                            -- (no question for a scenario: a barkeeper who walks to the next guest has none)
                            if x and d < 14 and not yes("ENTITY::IS_ENTITY_DEAD", e) then
                                if not (K.FRESH and K.FRESH.keepers and K.FRESH.keepers[e]) then table.insert(clerks, { e = e, kind = kind, x = x, y = y, z = z, d = d }) end
                            end
                        end
                    end
                    table.sort(clerks, function(a: Clerk, b: Clerk)
                        return a.d < b.d
                    end)
                end
                text = if clerks[1] and clerks[1].d < 7 then what_to_say(clerks[1]) else nil
            end
            local first = clerks[1]
            local target = if first and first.d < 7 then whom(ped) else nil
            if look == 0.4 and not BOOK.riding and (target == nil or known[target] ~= nil and known[target] == "") then
                for _, s in K.shops do
                    if s.kind == "sell" and (s.x - px) ^ 2 + (s.y - py) ^ 2 < 30 * 30 then
                        local who = target or whom(ped)
                        local model = if who and known[who] == "" then model_of(who) else nil
                        if model and not strangers[model] then
                            strangers[model] = true
                            log(string.format("staff: not known at %s: %s, he stands at %.2f %.2f %.2f", s.name, model, px, py, pz))
                        end
                        if model and new_one(who :: string) then
                            look = 0 -- (his menu says so at once)
                        end
                        break
                    end
                end
            end
            local clerk: Clerk? = nil
            for _, c in clerks do
                if c.e == target then
                    clerk = c
                end
            end
            if clerk and told ~= clerk.e then
                told = clerk.e
                if (clerk.x - px) ^ 2 + (clerk.y - py) ^ 2 < 3.5 ^ 2 and math.abs(clerk.z - pz) < 1.5 then
                    -- the counter in front of him, not where he stands himself
                    local far = math.max(math.sqrt((clerk.x - px) ^ 2 + (clerk.y - py) ^ 2), 0.1)
                    local k = math.min(0.9 / far, 0.6)
                    remember(clerk, px + (clerk.x - px) * k, py + (clerk.y - py) * k, pz + 0.1)
                end
            end
            -- a guest next to the staff is only greeted
            speaking = target ~= nil
            -- greeted once, the game's row is grey: then it says "Greet" again, and the button at the till sells
            local new = clerk ~= nil and (not greeted[clerk.e] or not has_button(clerk)) -- (a grey row still answers)
            if target == nil then
                for _, c in clerks do
                    new = new or (c.d < 7 and (not greeted[c.e] or not has_button(c)))
                end
            end
            say_in_menu(if new then text else nil)
            local called = clerk ~= nil and place_of(clerk).temp == true
            if target == nil then
                for _, c in clerks do
                    called = called or (c.d < 7 and place_of(c).temp == true)
                end
            elseif called then
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, INSULT, true)
            end
            only_sell(if called then words else nil)
            if clerk and noted ~= clerk.e then
                noted = clerk.e
                log(string.format("staff: spoken to (%s, %.1f m, scenario %s), menu says %s", clerk.kind, clerk.d,
                    tostring(yes("PED::IS_PED_USING_ANY_SCENARIO", clerk.e)), tostring(words)))
            elseif target == nil then
                noted = ""
            end

            local down = true -- (the button is only asked for while it matters, and a new press counts)
            if clerk or waiting then
                local ok, held = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, CHOOSE)
                down = ok and held == true
            end
            if down and not was and clerk and not words then
                greeted[clerk.e] = true
            end
            if down and not was and clerk and words and waiting == nil and K.catch == nil and not busy() and not GameUI.is_menu_open() then
                local aims, at = call("PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT", "i32,buf->b", 0, buffer.create(32))
                if not (aims and at == true) then
                    waiting = { clerk = clerk, at = K.clock, deliver = words == tr("staff_order") }
                    greeted[clerk.e] = true
                    log("staff: chosen at the " .. clerk.kind)
                end
            end
            was = down
            -- the menu opens once he has let go of L2 (or after a moment)
            local w = waiting
            if w and K.clock - w.at > 0.4 and not down and (target == nil or K.clock - w.at > 1.5) then
                waiting = nil
                local place = place_of(w.clerk)
                local order, fish, all = nil, {}, false
                if w.deliver then
                    order, fish, all = BOOK.app.orders.at(place.name, { K.basket, if K.cooler and cooler_at_hand(K.cooler) then K.cooler.fish else {} })
                end
                if order and all then
                    BOOK.deliver(place, order, fish)
                else
                    open_shop(place)
                end
            end
        end,
    }
    return true
end

return Parts
