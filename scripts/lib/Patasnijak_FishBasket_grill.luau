--!strict
-- Fish Basket: the grill. Three fillets on the grate, Jason turns and presses them with a spatula. Belongs into
-- scripts/lib (the installer puts it there); Patasnijak_FishBasket.luau does not run without it.
-- His arm is worked out here joint by joint and set with VISE's ped bone natives; no file of the game is in here.
local Grill = {}
Grill.version = "2.0.0"


-- K: call, log, player(), health(ped), turn_key(), text (Patasnijak_FishBasket_text), tr(key, ...), knob(mark, x, y, size, a, px) (Draw.knob), gauge() (show the fish?), ready() (everything is there: show the open grill), may_eat(result), bite(n, of) (he took one), more() (another one?)
function Grill.new(K: any): any
local FILLET = "0xCCBDA30DFAC8593F" -- the piece from the mission -- vise-validate: model-hash
local SPATULA = "0xE3F687668F96AB72" -- from the mission -- vise-validate: model-hash
local FISH, EDGE = "Patasnijak_FishBasket/grill_fish_2.png", "Patasnijak_FishBasket/grill_line.png"
local ATTACH = "h,h,i32,v3,v3,b,b,b,b,i32->"
local NOBODY = string.rep("\0", 16)
local GRATE, GAP, AHEAD, ASIDE, SHOULDER = 0.91, 0.19, 0.48, 0.19, 0.2
-- seconds per side: good (gold) from, perfect (green) from, perfect until, burnt from, end of the fish
local GOLD, GREEN, GREEN_END, BURNT, FULL = 19.4, 22.0, 22.8, 25.4, 32
type Piece = { req: number, e: string?, req2: number, e2: string?, burn: { number }, heat: { number }, side: number, turn: number?, spins: number, flare: number, sx: number?, sy: number, wait: number, go: number, carry: number, press: number, seen: boolean, lean: number, pose: { { number } }, ride: { number }?, dx: number, dy: number, down: boolean, out: boolean?, done: boolean? }
local scene_start, aim_x, aim_y = 0.0, 0.0, 1.0
-- The grip: bones after the wrist, degrees (thumb, index, middle, ring and little finger).
local GRIP = {
    { 1, -26, 34, 21 },
    { 2, -1, 0, -6 },
    { 3, -2, 2, -24 },
    { 6, 77, 2, 4 },
    { 7, 22, 2, -29 },
    { 8, 0, 0, -77 },
    { 9, 0, 0, -14 },
    { 14, 90, 5, -1 },
    { 15, 5, 6, -56 },
    { 16, 0, 0, -66 },
    { 17, 0, 0, -46 },
    { 21, 106, 10, -6 },
    { 22, -4, -7, -65 },
    { 23, 0, 0, -64 },
    { 24, 0, 0, -28 },
    { 28, 125, 15, -9 },
    { 29, -11, -29, -79 },
    { 30, 0, 0, -44 },
    { 31, 0, 0, -18 },
} :: { { number } }
local HOLD_AT = { 0.092, -0.013, -0.051 } -- where the handle lies, seen from his wrist (x = fingers, y = thumb, z = back of the hand)
local BLADE, UP = { 0.768, 0.634, 0.095 }, { -0.636, 0.734, 0.240 } -- where the blade points and which way is up, seen from his hand
local held = {} :: { number }
local DEEP = 0.04 -- how far the blade lies below the handle; how much the handle slopes
local wrist, elbow, gripped, told = -1, -1, 0, 0.0
local turn_grill = 0.0
local TOGETHER = 0.005 -- the two halves of a fillet sit this much closer
local roll_now = 0.0
local blade_x, blade_y = 0.0, 0.0
local slope_now, blade_z = 0.12, 0.0 -- (blade_z: how high the blade was a moment ago)
local shoulder, clavicle = -1, -1
local shown = false -- the spatula
local fire: any = nil -- (made below)
local extra_bend = 0.0
local still_a, still_b, still_c, still_for = 0.0, 0.0, 0.0, 0.0
local rest_upper, rest_hand, swivel = {} :: { number }, {} :: { number }, 0.35
local back_bones, back_rest = { -1, -1, -1, -1 }, {} :: { { number } }
local left_bones, left = { -1, -1, -1, -1 }, {} :: { { number } }
local helper_step = 0 -- his helper bones: 0 = not looked at yet, 1..5 = being tried, 6 = ready, 7 = not possible
local free_feet = false -- he eats and may walk about
local meal = false -- no grill, only eating: a fish from the basket
local left_now = 1.0 -- how much his left arm is held
local walked_at = -9.0 -- when he last walked with his burger
local to_elbow, to_wrist = {} :: { number }, {} :: { number }
local hinge_upper, hinge_fore = { 0, 0, 1 }, { 0, 0, 1 }
local LIFT_S = 0.36 -- seconds the blade lifts the fillet before it flies
local shut = 0.0 -- how far the hand has closed (0 to 1)
local on, clock, busy_until, way, chosen = false, 0.0, 0.0, 1, 2
local tool_req, tool = 0, nil :: string?
local hand_bone, held_way = -1, 0
local reach_x, reach_y, reach_z = 0.0, -0.3, 1.1 -- where his hand is asked to be (grill frame)
local low, high, two_halves = 0.0, 0.03, true
local grill = nil :: string?
local pieces = {} :: { Piece }
local cooking, stick_free = false, true
local started, ready_at, end_at = 0.0, 0.0, 0.0
local life: number? = nil -- his health at the start
local scene: any = {}

local function log(s: string)
    K.log("grill: " .. s)
end
local call = K.call
local home: any = { x = nil, y = 0.0, z = 0.0, turn = 0.0, away = nil, back = 0 } -- where he stands at the grill
local function seated(ped: string): boolean
    local ok, yes = call("TASK::IS_PED_ACTIVE_IN_SCENARIO", "h,b->b", ped, false)
    return ok and yes == true
end
-- While the fillets lie on the grate nobody sits down: see stays() below. (The game's "Sit" listens neither to a switched off control,
-- nor to a marker that is off, nor to the player's control: Tests 33 to 35. What helps: its task is stopped as long as the button is held.)
local seats: any = { held = 0.0, until_ = -9.0 } -- (one table: a function may only have 200 locals)
function seats.back()
    if seats.stopped then
        log("sitting down stopped " .. seats.stopped .. " times")
    end
    seats.held, seats.until_, seats.stopped = 0, -9, nil
end
local function there(e: string?): boolean
    if e == nil or e == NOBODY or not vise.native.handle_valid(e) then
        return false
    end
    local ok, yes = call("ENTITY::DOES_ENTITY_EXIST", "h->b", e)
    return ok and yes == true
end
local function remove(e: string?)
    if e and there(e) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", e, false, false)
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
        local b = buffer.create(16)
        buffer.writestring(b, 0, e, 16)
        call("ENTITY::DELETE_ENTITY", "buf->", b)
    end
end
local function create(model: string, x: number, y: number, z: number): number
    local ok, req = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", model, x, y, z, false)
    return if ok and type(req) == "number" then req else 0
end
-- 1 = still coming, 2 = there, 3 = it did not work
local function created(req: number): (number, string?)
    if req == 0 then
        return 3, nil
    end
    local ok, state, e = call("VISE::_CREATE_RESULT", "u32->i32,h", req)
    if not ok or state == 0 then
        return 3, nil
    end
    if state == 1 then
        return 1, nil
    end
    call("VISE::_CREATE_RELEASE", "u32->", req)
    return state, if state == 2 and there(e) then e else nil
end

local function open_hand(ped: string)
    if gripped ~= 0 then
        gripped, shut = 0, 0
        call("VISE::_PED_BONE_CLEAR_ALL", "h->b", ped)
    end
end
local eat_stop: () -> () = function() end -- (made below)
local function stop(why: string)
    if not on then
        return
    end
    on = false
    if fire then
        fire.stop()
    end
    -- (what is still on its way is fetched and taken away as well)
    for _, p in pieces do
        if p.e == nil and p.req ~= 0 then
            local _, e = created(p.req)
            p.e = e
        end
        remove(p.e)
        if p.e2 == nil and p.req2 ~= 0 then
            local _, e = created(p.req2)
            p.e2 = e
        end
        remove(p.e2)
    end
    if tool == nil then
        local _, e = created(tool_req)
        tool = e
    end
    remove(tool)
    tool, held_way = nil, 0
    eat_stop()
    seats.back()
    grill, pieces = nil, {}
    local ped = K.player()
    if ped then
        open_hand(ped)
        call("PED::SET_PED_CAN_PLAY_AMBIENT_ANIMS", "h,b->", ped, true)
        call("PED::SET_PED_CAN_PLAY_AMBIENT_BASE_ANIMS", "h,b->", ped, true)
    end
    if cooking and ped and not free_feet then
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    end
    cooking = false
    log("scene over: " .. why)
end

-- g = the open grill: it stands already, its front looks at him
function scene.start(g: string, ped: string): boolean
    if on then
        stop("again")
    end
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", g, true)
    if not ok or type(x) ~= "number" then
        return false
    end
    on, cooking, chosen, started, ready_at, end_at, stick_free = true, false, 1, clock, 0, 0, false
    scene.turned, scene.off_since = false, nil
    life = K.health(ped)
    reach_x, reach_y, reach_z, roll_now, slope_now, swivel, shut = 0, -0.3, 1.1, 0, 0.12, 0.35, 0
    still_for, blade_z, held_way = 0, 0, 0
    to_elbow, to_wrist, left, shown = {}, {}, {}, false
    back_rest, extra_bend = {}, 0
    helper_step, free_feet, left_now, walked_at, meal = 0, false, 1, -9, false
    seats.back()
    home.x, home.away, home.back = nil, nil, 0
    grill, pieces = g, {}
    for n = 1, 3 do
        table.insert(pieces, { req = create(FILLET, x, y, z + 0.5), e = nil, req2 = create(FILLET, x, y, z + 0.5), e2 = nil, burn = { -1, -1 }, heat = { 0, 0 }, side = 1, turn = nil, spins = 1, flare = 0, sx = nil, sy = 0, wait = 3 * (n - 1), go = 0, carry = 0, press = -9, seen = false, lean = 0, pose = {}, ride = nil, dx = 0, dy = 0, down = false })
    end
    tool_req = create(SPATULA, x, y, z + 0.5) -- (inside the grill's cabinet, out of sight)
    busy_until = clock + 0.4
    log("scene starts")
    return true
end

local function attach(e: string?, x: number, y: number, z: number, rx: number, ry: number, rz: number)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH, e, grill, -1, x, y, z, rx, ry, rz, false, false, false, false, 2)
end

local function put(p: Piece, i: number)
    if grill == nil or p.e == nil then
        return
    end
    if p.turn and p.ride and (p.out or clock - p.turn < LIFT_S) then
        return -- (it hangs on the blade itself)
    end
    p.ride = nil
    local up, lean, off, roll = 0.0, 0.0, 0.0, if p.side == 2 then math.pi else 0.0
    if p.turn then
        -- it rides up on the blade, is tossed over once, and comes down on the grate
        local t = clock - p.turn
        local fly = if p.spins > 1 then 0.9 else 0.5
        local k = math.clamp((t - LIFT_S) / fly, 0, 1)
        lean, off = p.lean * (1 - k), 1 - k
        up = p.carry * (1 - k) + 4 * (if p.spins > 1 then 0.26 else 0.06) * k * (1 - k)
        roll += (k - 1) * math.pi * p.spins -- (it ends on the new side)
        if k >= 1 then
            p.turn = nil
        end
    end
    -- half 1 is grilled on side 2 when it looks up, half 2 the other way round; pushed together a little
    local thick = math.max(high, -low) - TOGETHER
    local z = GRATE + up + thick
    local sx, sz = math.sin(roll) * TOGETHER, math.cos(roll) * TOGETHER
    local mx, my = (i - 2) * GAP + p.dx * off, p.dy * off
    p.pose = { { mx - sx, my, z - sz, -lean * aim_y, roll + lean * aim_x }, { mx + sx, my, z + sz, -lean * aim_y, roll + lean * aim_x + math.pi } }
    attach(p.e, mx - sx, my, z - sz, -lean * aim_y, roll + lean * aim_x, 0)
    if not p.seen then
        p.seen = true
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.e, true)
        if p.e2 then
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.e2, true)
        end
    end
    if p.e2 then
        attach(p.e2, mx + sx, my, z + sz, -lean * aim_y, roll + lean * aim_x + math.pi, 0)
    end
end

-- the game's own browning
local function brown(e: string?, level: number)
    if e then
        local ok, err = call("OBJECT::_SET_ENTITY_BURN_LEVEL", "h,f32,b->", e, level, false)
        if not ok then
            log("burn level: " .. tostring(err))
        end
    end
end
local function browning(p: Piece)
    for s = 1, 2 do
        local level = math.floor(p.heat[s] / FULL * 40 + 0.5) / 40
        if level ~= p.burn[s] then
            p.burn[s] = level
            if two_halves then
                -- side 1 lies down at first: that is the half that is turned over
                brown(if s == 1 then p.e2 else p.e, level)
            end
        end
    end
    if not two_halves then
        brown(p.e, math.max(p.burn[3 - p.side], 0)) -- one piece: shows the side that looks up
    end
end

local function signed(name: string): number
    local n = vise.joaat(name) :: number
    return if n >= 0x80000000 then n - 0x100000000 else n
end
local ELBOW = signed("skel_r_forearm")
local HAND, HAND2 = signed("ph_r_hand"), signed("skel_r_hand") -- where props are held; else the wrist

local function where(ped: string, g: string, bone: number): (number?, number, number)
    local ok, wx, wy, wz = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, bone)
    if ok and type(wx) == "number" then
        local ok2, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", g, wx, wy, wz)
        if ok2 and type(x) == "number" then
            return x, y, z
        end
    end
    return nil, 0, 0
end

-- Rotations as nine numbers, row by row.
type Mat = { number }
local function mul(a: Mat, b: Mat): Mat
    local r = table.create(9, 0)
    for i = 0, 2 do
        for j = 1, 3 do
            r[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j]
        end
    end
    return r
end
local function flip(a: Mat): Mat -- the way back
    return { a[1], a[4], a[7], a[2], a[5], a[8], a[3], a[6], a[9] }
end
-- the game's angles: z * x * y
local function from_game(x: number, y: number, z: number): Mat
    local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return { cz * cy - sz * sx * sy, -sz * cx, cz * sy + sz * sx * cy,
        sz * cy + cz * sx * sy, cz * cx, sz * sy - cz * sx * cy,
        -cx * sy, sx, cx * cy }
end
local function to_game(m: Mat): (number, number, number)
    return math.asin(math.clamp(m[8], -1, 1)), math.atan2(-m[7], m[9]), math.atan2(-m[2], m[5])
end
-- VISE's angles: z * y * x, degrees
local function to_vise(m: Mat): (number, number, number)
    return math.deg(math.atan2(m[8], m[9])), math.deg(math.asin(math.clamp(-m[7], -1, 1))), math.deg(math.atan2(m[4], m[1]))
end
-- first axis along (ax, ay, az), third as near as possible to (ux, uy, uz)
local function axes(ax: number, ay: number, az: number, ux: number, uy: number, uz: number): Mat
    local l = math.max(math.sqrt(ax * ax + ay * ay + az * az), 1e-6)
    ax, ay, az = ax / l, ay / l, az / l
    local d = ax * ux + ay * uy + az * uz
    ux, uy, uz = ux - ax * d, uy - ay * d, uz - az * d
    l = math.max(math.sqrt(ux * ux + uy * uy + uz * uz), 1e-6)
    ux, uy, uz = ux / l, uy / l, uz / l
    return { ax, uy * az - uz * ay, ux, ay, uz * ax - ux * az, uy, az, ux * ay - uy * ax, uz }
end
local function bone_turn(ped: string, bone: number): Mat?
    local ok, x, y, z = call("ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE", "h,i32,b,i32->v3", ped, bone, false, 2)
    return if ok and type(x) == "number" then from_game(x, y, z) else nil
end

-- ---------------------------------------------------------------------------
-- Fire and smoke, taken over from the mod (Patasnijak_FishBasket_parts.luau), with a flare for
-- pressing and dark smoke for what burns.
-- ---------------------------------------------------------------------------
type FireFood = { x: number, y: number, z: number, heat: number, on: boolean } -- a fillet, seen from the grill; heat of the side over the fire
local function make_fire(K: any): any
local call = K.call
local GLOW_HIDE_FLAGS = 1
local glow_bx, glow_by = buffer.create(4), buffer.create(4)
local los_hit, los_pos, los_normal, los_entity = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local fit = function(t: string, n: number): string
    return string.sub(t, 1, n)
end
local log = K.log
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
local fire_lit = 0.0 -- the flames start
local fire_next = 0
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
        log(string.format("%d of %d body bones found (%s)", #names, #BODY_BONES, fit(table.concat(names, " "), 150)))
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
        table.insert(cells, { x = -0.34 + col * CELL, y = -0.13 + row * 0.031, open = false, lit = 0 })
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
local SMOKE_PUFFS = 30
local SMOKE_TIME = 4.5 -- seconds a wisp lasts
local SMOKE_RISE = 0.95 -- metres it rises
type Puff = {
    x: number, y: number, seed: number, from: number, life: number, pic: Pic,
    seen: number, blocked: boolean, -- seen: 0 = behind Jason or a wall, 1 = in full view
    sx: number?, sy: number, size: number, a: number, dark: number, thick: number,
}
local puffs: { Puff } = {}
for n = 1, SMOKE_PUFFS do
    puffs[n] = { x = 0, y = 0, seed = n * 7.3, from = 0, life = 0, pic = SMOKE_PICS[n % 2 + 1],
        seen = 0, blocked = false, sy = 0, size = 0, a = 0, dark = 0, thick = 1 }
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


-- Where the next wisp comes from: the grill itself a little, a fillet more the longer it lies, a burnt one a lot.
local function smoke_from(food: { FireFood }): (number, number, number, number)
    local all = 0.8
    local shares = {}
    for n, q in food do
        shares[n] = if not q.on then 0 elseif q.heat >= K.burnt then 5 else 0.25 + 0.75 * math.min(q.heat / K.gold, 1)
        all += shares[n]
    end
    local pick = math.random() * all
    for n, q in food do
        pick -= shares[n]
        if pick < 0 then
            local burnt = math.clamp((q.heat - K.burnt) / 3, 0, 1)
            return q.x + 0.05 * (math.random() - 0.5), q.y + 0.05 * (math.random() - 0.5), burnt, 1 + 1.1 * burnt
        end
    end
    return -0.24 + 0.48 * math.random(), -0.08 + 0.2 * math.random(), 0, 0.7
end

local function update_smoke(g: string, f: { V3 }, c: V3, z0: number, food: { FireFood })
    smoke_next = smoke_next % #puffs + 1
    for n, p in puffs do
        if K.clock >= p.from + p.life then
            local first = p.life == 0
            p.from = if first then K.clock + n / SMOKE_PUFFS * SMOKE_TIME else K.clock
            p.life = SMOKE_TIME * (0.8 + 0.4 * math.random())
            p.x, p.y, p.dark, p.thick = smoke_from(food)
            p.seen, p.blocked = 1, false
        end
        local age = (K.clock - p.from) / p.life
        p.sx = nil
        if age > 0 then
            local rise = SMOKE_RISE * age ^ 0.85
            local x = p.x + (math.noise(p.seed, K.clock * 0.25, rise) * 0.35 + 0.10) * age
            local y = p.y + math.noise(K.clock * 0.25, p.seed, rise) * 0.30 * age
            local z = z0 + 0.04 + rise
            local size = 0.07 + 0.36 * age
            local wx, wy, wz = to_world(f, x, y, z)
            if n == smoke_next then
                p.blocked = lure_hidden(g, wx, wy, wz, 0.05)
            end
            local free = if p.blocked then 0 else math.clamp(room_at(c, x, y, z, body_rods, 1) / (size * 0.3), 0, 1)
            p.seen += (free - p.seen) * 0.25
            local d = math.sqrt((c[1] - x) ^ 2 + (c[2] - y) ^ 2 + (c[3] - z) ^ 2)
            local sx, sy = to_screen(wx, wy, wz)
            p.a = math.min(0.75, 0.45 * p.thick * math.min(1, age / 0.12) * (1 - age) ^ 1.1 * p.seen * math.clamp((d - 0.5) / 0.6, 0, 1))
            p.size = size / math.max(d, 0.5)
            p.sx, p.sy = sx, sy or 0
        end
    end
end

-- The flare when he presses: fat drips into the fire, tongues shoot up around the fillet.
type Tongue = { x: number, y: number, seed: number, tall: number, sx: number?, sy: number, free: number }
local flare: { Tongue } = {}
local flare_from, flare_x, flare_y = -9.0, 0.0, 0.0
local FLARE_TIME = 1.9
local function flare_now(): number -- how strong it burns at this moment
    local t = (K.clock - flare_from) / FLARE_TIME
    return if t <= 0 or t >= 1 then 0 else math.min(1, t / 0.07) * (1 - t) ^ 1.1
end

local fire = {}
local alive = false
function fire.start(g: string, since: number?)
    frame, body_bones, alive, fire_grill = nil, nil, true, g
    fire_lit, flare_from = K.clock - (since or 0), -9
    for _, p in spots do
        p.till = 0
    end
    for _, p in puffs do
        p.life, p.sx = 0, nil
    end
end
function fire.stop()
    alive = false
end
function fire.flare(x: number, y: number)
    flare_from, flare_x, flare_y = K.clock, x, y
    table.clear(flare)
    for n = 1, 20 do
        local w = n / 20 * 2 * math.pi + math.random() * 0.3
        local r = 0.040 + 0.030 * math.random()
        flare[n] = { x = x + math.sin(w) * r, y = y + math.cos(w) * r, seed = math.random() * 9, tall = 0.6 + 0.7 * math.random(), sy = 0, free = 0 }
    end
end

-- once per tick; rods = what hides flames besides his body (fillets, blade)
function fire.update(grate: number, ped: string?, food: { FireFood }, rods: { Rod })
    if not alive then
        return
    end
    local g = fire_grill
    ready_pic(dot)
    ready_pic(SMOKE_PICS[1])
    ready_pic(SMOKE_PICS[2])
    if frame == nil or K.clock - frame_at > 1 then
        frame, frame_at = read_frame(g), K.clock
    end
    local f = frame
    local okc, wx, wy, wz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if f == nil or not okc or type(wx) ~= "number" then
        for _, p in spots do
            p.sx = nil
        end
        return
    end
    fish_rods = rods
    if ped then
        read_body(f, ped)
    end
    local z0 = grate - 0.01
    local c = to_grill(f, wx, wy, wz)
    for i = #body_rods, 1, -1 do
        if room_at(c, 0, 0, grate, { body_rods[i] }, 1) > 0.7 then
            table.remove(body_rods, i)
        end
    end
    fire_d = math.max(math.sqrt(c[1] ^ 2 + c[2] ^ 2 + (c[3] - z0) ^ 2), 0.3)
    if K.clock - smoke_grey_at > 2 then
        smoke_grey, smoke_grey_at = 0.26 + 0.5 * day_light(), K.clock
    end
    update_smoke(g, f, c, z0, food)
    look_at_cells(c, z0, 14)
    local moved = 0
    for _, p in spots do
        p.sx = nil
        if K.clock >= p.till and moved < 2 then
            moved += 1
            move_spot(p, c, z0)
        end
    end
    fire_next = fire_next % #spots + 1
    local q = spots[fire_next]
    if q.till > K.clock then
        local x, y, z = to_world(f, q.x, q.y, z0)
        q.blocked = lure_hidden(g, x, y, z, 0.03)
    end
    local grow = math.clamp((K.clock - fire_lit) / 2, 0, 1)
    local up_done = false
    for _, p in spots do
        if p.till > K.clock and not p.blocked then
            p.room = flame_room(c, p.x, p.y, z0)
            if p.room > 0 then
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
    local strong = flare_now()
    for _, p in flare do
        p.sx = nil
        if strong > 0 then
            p.free = math.clamp(math.min(room_at(c, p.x, p.y, z0 + 0.03, fish_rods, FISH_FLAT) / 0.012, room_at(c, p.x, p.y, z0 + 0.08, body_rods, 1) / 0.03), 0, 1)
            local x, y, z = to_world(f, p.x, p.y, z0)
            local sx, sy = to_screen(x, y, z)
            p.sx, p.sy = sx, sy or 0
        end
    end
    -- light: three burners that flicker by themselves, and the flare
    for b = 1, 3 do
        local t = K.clock * (10.5 + b * 1.3) + b * 40
        local k = math.floor(t)
        local a0, a1 = math.noise(k * 0.77, b * 9.1, 0.5), math.noise((k + 1) * 0.77, b * 9.1, 0.5)
        local l = math.clamp(0.5 + (a0 + (a1 - a0) * (t - k)) * 1.5, 0.06, 1) * grow
        local x, y, z = to_world(f, (b - 2) * 0.22, 0, grate - 0.08)
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, 255, math.floor(22 + 38 * l), 2, 0.6 + 0.25 * l, 4.5 * l)
    end
    if strong > 0 then
        local x, y, z = to_world(f, flare_x, flare_y - 0.03, grate + 0.14)
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, 255, 110, 24, 1.6, 7 * strong * (0.8 + 0.2 * math.sin(K.clock * 37)))
    end
end

function fire.draw(w: number, h: number)
    if not alive or w <= 0 or h <= 0 then
        return
    end
    local m = h * 1.07 / fire_d -- pixels per metre at that distance (about 50 degrees of view)
    local ux, uy = up_x * w, up_y * h
    local function puff(x: number, y: number, pw: number, ph: number, green: number, blue: number, a: number)
        paint(dot, x - pw / 2, y - ph / 2, pw, ph, 1, green, blue, a)
    end
    for i, p in spots do
        local sx = p.sx
        if sx then
            local x, y, f = sx * w, p.sy * h, p.f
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
                        0.72 - 0.55 * age, 0.25 * (1 - age) ^ 2, 0.6 * f * (1 - age) ^ 0.7 * math.min(1, age / 0.12))
                end
            end
        end
    end
    -- the flare
    local strong = flare_now()
    if strong > 0 then
        for i, p in flare do
            local sx = p.sx
            if sx and p.free > 0.05 then
                local x, y = sx * w, p.sy * h
                puff(x, y, m * 0.08, m * 0.05, 0.4, 0.05, 0.35 * strong * p.free)
                for k = 0, 7 do
                    local age = (K.clock * 2.6 + p.seed + k / 8) % 1
                    local rise = 0.30 * p.tall * (0.35 + 0.65 * strong) * age
                    local sway = 0.02 * math.sin(K.clock * 11 + i * 2.1 + k * 1.7 + age * 5) * age
                    local size = m * 0.058 * (1 - 0.72 * age) * (0.55 + 0.55 * strong)
                    puff(x + m * sway + ux * rise, y + uy * rise, size, size * 1.5,
                        0.80 - 0.60 * age, 0.35 * (1 - age) ^ 2, 0.80 * strong ^ 0.5 * p.free * (1 - age) ^ 0.7 * math.min(1, age / 0.1))
                end
            end
        end
        -- fat spits
        for k = 1, 9 do
            local age = (K.clock - flare_from) / (0.45 + 0.05 * k)
            local p = flare[(k * 5) % #flare + 1]
            local sx = p and p.sx
            if sx and age > 0 and age < 1 then
                local side = math.sin(p.seed * 7 + k) * 0.13 * age
                local up = 0.05 + (0.30 + 0.03 * k) * age * (1.25 - age)
                local size = math.max(m * 0.007 * (1 - 0.6 * age), 1.5)
                puff(sx * w + m * side + ux * up, p.sy * h + uy * up, size, size, 0.65, 0.2, 0.95 * (1 - age))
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
    for _, p in puffs do
        local sx = p.sx
        if sx and p.a > 0.004 then
            local pw = p.size * h * 1.07 * (0.9 + 0.2 * math.sin(p.seed))
            local ph = p.size * h * 1.07 * (1.1 + 0.2 * math.cos(p.seed))
            local grey = smoke_grey * (1 - 0.78 * p.dark)
            paint(p.pic, sx * w - pw / 2, p.sy * h - ph / 2, pw, ph, grey, grey, grey * 1.03, p.a)
        end
    end
end
return fire
end

local FK: any = { call = call, log = log, clock = 0.0, gold = GOLD, burnt = BURNT }
fire = make_fire(FK)

-- ---------------------------------------------------------------------------
-- The helper bones of his right arm: elbow, biceps, twisting forearm. The game works them out before VISE turns his arm,
-- so they stayed where the game's arm would be (the elbow looked like a rubber hose). Here they are placed for OUR arm.
-- ---------------------------------------------------------------------------
-- Jason's helper bones: how the game places them in its own movements, measured over 60 poses and fitted. From the wrist
-- (bone number - wrist): the arm bone they are seen from (1 = collar bone, 2 = upper arm, 3 = forearm), turn at rest (degrees), then nine
-- rows (see "signs" below) of turn (degrees) and place (mm)
local HELPERS = {
    { 47, 3, 2.9, -5.8, -2.6, { -1.3, 13.8, 1.9, -0.6, -6.5, 2.8, -0.3, -12.7, -0.2, 2.2, 1.8, 5.9, 0.1, 2.8, -1.4, 0, -1.4, -0.7, 6.1, 0.9, 1.2, -1, 0.1, 0.9, -0.1, -0.3, 0.1, -0.4, 2.6, -4.4, -0.4, 0.5, -0.1, -0.9, 0.9, -0.5, 1, 3, -0.9, 1.1, -4.7, 5.6, 0.8, 0.1, -0.3, -0.5, 0.2, -0.1, 0, -0.6, 0.2, 0.3, -0.2, 1 } },
    { 48, 3, -23.2, 2.3, 8.4, { 2.1, 11.7, -42.6, -1.3, 60, 47.5, -4, -12.8, 52.3, 20.8, -57.4, 10.2, 1.8, 4.5, -20, 6.6, 27, -0.8, 4.1, -4.1, 12.2, 12.1, -18, -1.9, -0.2, -0.4, 0.9, -0.5, 1.6, -3.8, 0.5, 1.2, -3.6, -6, 1, 2.3, 2.3, 2.5, -9.9, 4.3, 8.7, -3.4, 0, -1.1, 3.1, 6.4, -0.5, -2.8, -0.5, -0.9, 3, 1.4, -3.7, 0.3 } },
    { 49, 3, 2.9, -5.8, -2.6, { -1.3, 13.8, 1.9, -24.9, -35.4, 2.7, -0.3, -12.7, -0.2, -6.2, 0.1, -0.5, 0.1, 2.8, -1.4, 1.2, 0.2, 0.5, 6.1, 0.9, 1.2, -1.2, -2.6, -2.7, -0.1, -0.3, 0.1, -0.2, 2.6, -4.5, -0.4, 0.5, -0.1, 0.3, 0.5, 2.4, 1, 3, -0.9, 3, -4.7, 3.1, 0.8, 0.1, -0.3, -0.6, -0.1, -0.3, 0, -0.6, 0.2, -0.5, -0.5, 0 } },
    { 50, 3, 1.8, -6.2, -10.7, { -3.2, 13.3, 2.2, -17.7, 48.2, 0.7, 1.5, -12.7, -0.5, -2.4, 2.6, 0.3, -0.3, 2.8, -1.3, 2.6, -0.9, 0.6, 5.9, 1.7, 1.2, -3.5, 4.2, 6.9, -0.1, -0.3, 0.1, -0.2, 2.5, -4.2, -0.5, 0.4, 0, 0.3, -1.3, 0.1, 0.6, 3, -0.8, 1.1, -3.5, 5.3, 0.8, 0.2, -0.3, -0.5, 1.1, 0.9, 0.1, -0.6, 0.1, -0.5, 0.4, 0.6 } },
    { 51, 3, 1.2, 2.9, -162.5, { 0.3, -1.1, -25.1, 49.6, -63.9, 27.3, -0.5, 4.5, 15.3, 4.3, 22.8, -39.3, 0.2, -3.2, 1.2, -14.2, -2.5, 7.3, -3.6, 5.1, 1.2, 1.7, 3, 3.6, 0.1, -0.1, 0.2, 0.6, 0.5, -1.8, 0.8, -1.2, 0.2, -0.6, 2.5, -0.1, -1.3, 0.1, -1.3, -4.5, -8.9, 12.4, -1.1, 1.7, -0.1, 0.5, 0.6, 0.9, -0.2, 0.6, -0.1, 1.2, -0.1, -1 } },
    { 52, 3, 13.1, -5.4, 0.7, { -31.3, 13.7, -1.5, 78.2, -8.1, -3.1, 19.3, -12.6, 2.1, 0.5, -0.3, -4.9, -4.2, 2.8, -0.5, -0.2, -0.1, 3.8, 12.5, 1.2, -0.9, -0.3, -3.3, 0, 0.7, -0.3, 0, -0.2, 0, -0.9, 1.3, 0.3, -0.1, 0, 2.2, -1.1, -8.4, 3.3, -0.1, 1.9, -5.2, 4.7, -4, 0.3, 0.1, 0.1, -0.7, 0, 0.5, -0.5, 0.1, -0.1, -0.4, -0.7 } },
    { 53, 3, 12.4, 0, 0, { -12.4, 0, -0.1, 154.9, -0.5, 8.7, 0.3, 0, 0, 0.4, -0.5, 0.3, 0, 0, 0, -0.1, 0.1, 0, 28.4, 0, 0, 0.2, 0, -0.1, -0.1, 0, 0, 0.1, -0.2, -0.4, 0, 0, 0, -0.4, 1.1, -0.9, 0.3, 0, -0.1, 1.6, -1.5, 1.2, -0.1, 0, 0, -0.5, 0.2, -0.3, -0.1, 0, 0, -0.3, 0, 0.4 } },
    { 54, 3, 22.5, 1.7, 0.6, { -22.3, 0, 0.8, 228.8, 3.3, 2.2, 0.5, 0.1, 0, 0, -1, -0.6, -0.1, -0.1, -0.1, 0, 0.2, 0.3, 51.3, 3, 1.9, 0, 0.3, 0.1, -0.2, -0.1, 0.1, 0.3, 0, -0.2, -0.1, -0.6, -0.6, 0.6, 1.6, 0.1, 0.7, 1.2, 1.3, -1.1, -3, -0.8, -0.1, 1, 0.4, -0.2, 0.7, -0.1, -0.2, 0.1, 0.2, 0, -0.3, 0.2 } },
    { 55, 3, 22.5, -1.9, -3.4, { -22, 0.8, 2.5, 252.4, 2.5, 11.4, 0.7, -4.3, -2, -16.6, -3.5, 6.5, -0.2, 1.5, 0.1, 4.3, 0.2, -1.9, 51.4, 5.8, 4.8, 7.4, 4.3, -3.4, -0.3, 0, -0.9, 1, 1.7, -0.1, 0.4, 0.6, 2.8, 7.9, 2.1, -2.6, 1.2, -2.7, 1.8, -15.3, -4.1, 11.1, 1.2, 5.1, 21.4, 8.2, 31.2, 0.3, 1, -17.6, 12.9, -19.1, 4.5, 31.1 } },
    { 56, 3, 22.5, 1.7, 0.6, { -22.3, 0, 0.8, 265.6, 6.3, 3, 0.5, 0.1, 0, 0.6, -0.9, 0.3, -0.1, -0.1, -0.1, -0.2, 0.1, -0.1, 51.3, 3, 1.9, -0.3, 1.9, -1, -0.2, -0.1, 0.1, -0.1, -0.2, -0.3, -0.1, -0.6, -0.6, 0, 0.6, -0.1, 0.7, 1.2, 1.3, 0.4, 0.2, 0.9, -0.1, 1, 0.4, -0.2, 1, -0.6, -0.2, 0.1, 0.2, -0.3, -0.2, 0.4 } },
    { 57, 3, 22.5, 2.2, -3.6, { -22.2, -1.2, 9.3, 257.4, 4.9, -6.5, 0.6, -0.2, -5.5, -6.9, -5.1, -3.2, -0.1, 0.2, 1.3, 1.4, 1.5, 0.4, 51, 6, 8.7, 4.5, 8.1, -0.2, -0.1, -0.4, -0.7, 0.3, -0.4, 0.3, 0, -1.6, 0.1, 3.9, -1, 4.6, 0.7, 0.8, 8.2, -8.7, 0.1, -9.6, -0.4, 3.4, 15.9, 4.7, 21.8, -0.8, 0, -1, 10.9, 8.3, 6.3, 15.6 } },
    { 59, 3, 22.5, 1.7, 0.6, { -22.3, 0, 0.8, 267.3, -63.9, 17.5, 0.5, 0.1, 0, 0.1, 0.9, -0.8, -0.1, -0.1, -0.1, -0.1, -2.8, -1.1, 51.3, 3, 1.9, 0.1, 40, -86.9, -0.2, -0.1, 0.1, -0.1, 1.9, 1.7, -0.1, -0.6, -0.6, -0.2, -15.8, -4.9, 0.7, 1.2, 1.3, 1.7, 32.1, 12.8, -0.1, 1, 0.4, 0.1, 20.9, 3.7, -0.2, 0.1, 0.2, -0.3, 4, 3.3 } },
    { 60, 3, 22.6, -2.6, 1.3, { -22.9, 0.6, -8.9, 272.4, -0.1, 3.6, 1, -4.1, 4.8, -8, -3.7, -0.4, -0.2, 1.2, -1.7, 2.2, 0.9, -0.2, 51.2, 2.4, -2.1, 3.9, 7.7, 0.1, -0.3, 0.2, -0.8, 2.4, -2.5, -0.3, 0.4, 2.3, 4.1, -4.3, 5.8, 1.8, 0.4, -3.9, -6.7, 5.3, -2.7, 2.3, 0.6, 2.7, 7.6, 1.8, 24.5, 0.8, -0.1, -16.2, 3.2, 0.4, 10.7, 14 } },
    { 61, 3, 22.3, -3, -6.7, { -19, -6.5, 14.8, 268.3, 17, 13.5, 0.6, -7.9, -6.3, -17.2, -16.1, -0.6, -0.1, 2.4, 1.2, 4.2, 4.1, -0.8, 51.4, 8.9, 7, 17.6, 20.6, -0.8, -0.1, 0, 0.3, -1.5, -0.9, 0.7, -0.4, 3.1, -0.9, 4.5, -2.6, 2.7, 4.2, -12, 10.8, 7.5, 16, 13.2, 1.9, 5, 26.2, 35.6, 53.4, 1.9, 1.5, -18.7, 16.4, 22.4, 24.9, 28.7 } },
    { 64, 2, -12.7, 0.8, 36.8, { 24.6, -4, -23.7, 197.9, 30.8, -14.7, -21.7, 4, -0.2, 11.3, 4.7, 14, 3.6, -1.6, 12.9, 0.5, 0.5, -3.1, -1.3, -1, -5.7, 2.9, 4.2, 3.2, -0.1, 1.3, -0.1, 0.3, 0.2, -0.3, 1.6, 2.4, 5.3, -2.8, -1.3, -2.3, 2.6, -2.3, 2.2, 0.5, -0.5, -1, -0.2, -1.4, -2.8, 1.5, 1.6, 0.7, -0.4, 0.6, -2, 0.8, 0.5, 0.5 } },
    { 65, 2, 0.6, -1.1, 28.1, { -0.3, -1.5, -14.9, 184.2, -58.2, 1.5, 0.1, 4.7, -9.5, 103.8, 43.9, -6.6, 0.2, -3.2, 16.7, -14.6, -14.1, 1.2, 0.5, 1, -1.5, 5.2, 4.5, -0.6, 0, 0.2, -0.6, 2.1, 1.1, -0.9, -0.5, -0.4, -1.1, 0.6, -2, 0.1, 0.3, -1.6, 7, -20.9, -7.8, 0.6, 0.3, 0.4, 0, 1.6, 1.1, -0.2, 0.1, 0.4, -1.4, 2.2, 2.7, -0.5 } },
    { 66, 2, 11, 0, 0, { -5.4, 0, 0, -0.8, -1.5, -0.1, -0.3, 0, 0, -0.1, -0.2, 0, 0, 0, 0, 0, 0.1, 0, 0, 0, 0, 0, 0, 0, -47.1, 0, 0, 0, 0, 0, 19.3, 0, 0, 0, -0.1, 0, 14.6, -0.1, 0, -0.9, -1.6, -0.1, -0.5, 0, 0, 0, -0.1, 0, 1.2, 0, 0, 0.1, 0.1, 0 } },
    { 67, 2, 9.1, 3.7, -1.5, { 1.8, -15.5, 9.9, -7.9, -23.2, -21.3, 0.7, 0.4, 0.6, -0.2, -3.3, 2.4, -0.5, -0.2, -0.3, 0, 1.3, -0.9, 0.3, 0.1, 0.1, 0.2, 0.1, 0.1, -47, -0.8, -2.3, -1, 6.8, 9.8, 12.5, 4.4, -3.2, -2.6, 3.6, 0.5, 21.1, -15.4, 11, -16.2, -19.4, -27.8, -0.7, 0.1, -0.1, 0.8, -0.1, -0.1, 1.1, 0.1, 0.3, 0.3, -0.4, 0.7 } },
    { 68, 2, 9.1, 3.7, -1.5, { 1.8, -15.5, 9.9, 86.3, -16, 0.7, 0.7, 0.4, 0.6, 0.1, -1.6, 1.9, -0.5, -0.2, -0.3, 0, 0.4, -0.5, 0.3, 0.1, 0.1, 0.2, 0.1, -0.4, -47, -0.8, -2.3, -1.2, 3.2, 10, 12.5, 4.4, -3.2, -4.3, 1.4, -7.5, 21.1, -15.4, 11, -4.3, -8.5, 0.1, -0.7, 0.1, -0.1, 0.6, 0.2, -0.3, 1.1, 0.1, 0.3, 0.6, -0.1, 0.1 } },
    { 69, 2, 15, -2.6, 22.3, { -34.1, 14.9, -23.1, -33.1, 24.2, -54.4, -1.3, 1.7, 13.9, -38.1, -43.9, 3.2, 0.2, 0, -1.2, 16.7, 14.2, 0.6, -3.5, -1.4, -1, -2.2, -6.3, 1, -46.4, 6.6, 1.1, -5.2, 15.5, -2.4, 22.2, -1.1, 0.3, 15.9, -11.3, 30, -19.7, 15.7, -8.5, -13, -24.8, -65.8, 0, -0.4, 0.7, -0.2, -1.7, 0.3, -4.6, 0.6, -3.3, 0.6, -6.9, -0.2 } },
    { 70, 2, 5.1, 0, 0, { -3.6, -0.1, 0, 205, -1.9, -1, -0.3, -0.1, 0, 0.3, -0.2, 0.1, 0.1, 0, 0, 0, 0, 0.1, 0, 0, 0, -0.3, 0, -0.1, -22.9, 0, 0, -0.6, 0.2, -0.5, 9.3, 0, 0, 0.2, 0.4, -0.4, 5.9, -0.1, 0, 0.3, -2.2, -0.6, -0.2, 0, 0, -0.1, 0.1, -0.2, 0.4, 0, 0, 0, 0.7, 0 } },
    { 71, 2, 10.5, 0.7, 5.5, { -16.6, -2, -8, 310.6, -5.5, 7.5, 4.1, 1.9, 8.3, -10.6, 3.5, -3.4, -1.1, -0.4, -1.9, -1, -2.3, 0.7, 0.3, 0.1, 0.7, -1.1, -0.6, -0.1, -24.2, 2.4, -3.8, -0.9, 5.9, -6.6, 10.8, -1, 1.3, 0.3, -0.5, 2.7, -3.2, -1.3, 1.2, 3.9, -6.5, 3.1, -0.2, 0, 0.1, -0.2, -0.4, -0.1, 0.8, 0, 0.6, -0.2, -0.3, -0.1 } },
    { 72, 2, 10.5, 0.7, 5.5, { -16.6, -2, -8, 237.5, 35.1, -26.1, 4.1, 1.9, 8.3, -13.8, -1.3, 2.2, -1.1, -0.4, -1.9, 0, -1.6, -1.7, 0.3, 0.1, 0.7, -1.5, -1.4, -0.2, -24.2, 2.4, -3.8, 1.8, 0.3, -22.2, 10.8, -1, 1.3, -1.4, 1.3, 10.4, -3.2, -1.3, 1.2, 2.1, -8.4, -1.9, -0.2, 0, 0.1, -0.5, -0.9, -0.7, 0.8, 0, 0.6, 0.1, -0.5, 0.5 } },
    { 73, 2, 1.7, -2.1, -72.2, { 40.2, -1.7, 10.1, 243.4, -34.5, -16.3, -8.4, -2.6, -3.8, -23.3, -71.7, 22.7, 3.3, 0.3, -1.1, 32.1, 34.5, -6.3, -0.1, -0.7, 1.1, -7.2, -6.6, 5.4, -7.6, -21.3, 1, -0.2, -1.6, 30.3, -23.6, 10.1, -2.6, 5.4, 0.4, -17.7, 35.7, 4.2, 2.3, 3.8, 11.6, -12.2, 3.4, -0.1, 0.5, 1.4, -0.5, 1.4, 2, 0, 0.7, -6.9, -4.9, 2.8 } },
    { 74, 2, 8.4, 0, 0, { -4.8, -0.1, 0, 104.6, -2.1, 0.3, -0.3, 0, 0, 0.1, 0, -0.1, 0.1, 0, 0, 0, 0.1, 0.2, 0, 0, 0, -0.1, -0.3, -0.1, -36.4, 0, 0, -0.1, 0.3, -0.8, 14.9, 0, 0, -0.3, 0.4, -0.5, 10.5, -0.2, 0.1, 2.3, -2.2, 0.8, -0.4, 0, 0, 0, -0.3, -0.2, 0.8, 0, 0, 0, 0.2, 0.1 } },
    { 75, 2, 8.4, 0, 0, { -4.8, -0.1, 0, 155.3, -1.7, -1.2, -0.3, 0, 0, 0, -0.3, 0, 0.1, 0, 0, 0, 0.1, 0, 0, 0, 0, 0, -0.1, -0.3, -36.4, 0, 0, -0.1, 0.6, -0.5, 14.9, 0, 0, -0.3, -0.1, 0, 10.5, -0.2, 0.1, 1.5, -2.3, -1.2, -0.4, 0, 0, 0.4, -0.2, 0.2, 0.8, 0, 0, 0.3, 0.4, -0.4 } },
    { 76, 2, 8.1, 0.2, 1, { -0.5, -0.8, 3.7, 159.5, -11.6, -6.4, -0.8, 0.1, 4, 0.1, 1.2, -0.9, 0.1, 0, -0.8, 1.2, -0.9, 0.9, -0.5, 0.2, 0.2, -1.1, 0.7, -3.8, -39.6, 0.4, -0.6, -3, 4.5, -5.5, 16.7, -1, -0.7, 2.9, 0.7, -1.9, 15.9, -1.1, 8.3, 5.3, -10.6, -15.1, -0.4, -0.1, 0, 0.9, -1.1, 0.1, 0.2, 0.3, 0.5, -0.4, 2.4, -3.6 } },
    { 77, 2, 68, 8.9, 9.4, { 52.3, -40.8, 4.2, -166.4, -60.9, -137.2, 0.4, 0.4, 0.2, -4.7, -6.8, 28.5, -0.4, -0.2, -0.1, 2.1, 4, -11.6, 1, -0.2, 0.1, -4.2, -3.5, 19, -35.5, 1.8, -7.5, -7.1, 53.3, -21, 35.6, -7.3, 5.8, -172.7, 2.1, 75.4, 76.9, -46.2, 8.4, -302.5, -118.5, -174.2, 1.2, -0.4, 0.2, -5.1, 0.9, 4.5, -0.2, 0, 0, 3.3, -10.6, 11.3 } },
    { 78, 2, -12.6, 2.8, -4.1, { 9.9, -18.6, 7, 107.2, -139.4, -69.1, -5.5, -0.4, -2.2, 39.1, 0.1, 0.6, 1.4, -0.1, 0.1, 1.5, 2.1, 0.3, -0.1, -1.9, 0.7, 5.1, -0.4, 1, -41.3, -5.9, -2.1, 5, 14.7, 81.2, 11, 2.6, 3.2, -19.1, -2.6, -15.7, 22.9, -19.7, 6.5, -6.3, -40.8, -116.9, -1, 0.1, 0.3, 4.3, 1.3, 4.3, 2.2, -2.5, 0.9, -0.3, -1.5, -1.4 } },
    { 80, 1, -2, -1, 12.6, { -9.2, 57, 33.2, 273.7, -64.6, -120.6, -0.6, -9.9, -5.5, 2.6, 9.4, -2, -0.7, 6.2, 2.8, 0, -4.3, -0.2, 2.5, -3, -4.7, -10.2, 1.3, 2.9, -3.3, -1.6, -3.1, -14.9, -13.3, -0.8, 3.1, -41.4, -32.3, -41.4, 11.2, 39.2, -9.7, 51.3, 26.1, 45.4, -124, -9.7, 2.5, -2.1, -3.1, -3.5, 4.9, 6.4, 0.9, 1.9, -0.7, -12.3, -12.8, -4 } },
    { 81, 1, -5.6, 11.1, 25.9, { 6.4, 3.1, -24.7, 308.4, -42.5, 32.3, -1.8, -7.7, -4, -2.6, 8.2, -8.9, 0.2, 5.2, 1.9, 3.3, -4.2, 4.1, 2.8, -3, -3.8, -13.9, 3.2, 0.2, -2.9, -0.3, -3.2, -17.4, -14.8, -1.5, -0.7, -35.7, -27.9, -43.3, 16.6, 11.9, 6.6, -5.2, -35.3, 95.6, -90.3, 184.4, 2.5, -2.2, -2.2, -4.5, 7.2, 3.9, 1.6, 1, -1.4, -10.7, -11.5, -1.2 } },
    { 82, 1, 76.2, 63.1, -31.4, { 23.7, -28.3, 76.9, 70.8, -58.9, 67.7, 0.9, -2.6, 0.4, 0.8, 2.8, -2.9, -1, 1.5, -1.8, 1.2, 0.6, 2.1, 1.7, -0.7, 2.6, -3.4, -5, -2.3, -1, -1.2, 0.7, -1.1, 2.5, 0.3, -22.3, 40.9, -6, 24.9, 2, -1.6, 20.5, -21.7, 79.5, -92.4, -35.5, -26.5, 0.8, 1, -0.3, -1, -4.2, 0.3, -0.3, -0.2, 1.3, -2.2, -0.3, -0.9 } },
    { 83, 1, 76.2, 63.1, -31.4, { 23.7, -28.3, 76.9, 185.1, -57.2, -46.2, 0.9, -2.6, 0.4, -3.9, -5.7, 0.3, -1, 1.5, -1.8, 2.1, 5.8, 0.2, 1.7, -0.7, 2.6, -2.1, -8.6, -1.2, -1, -1.2, 0.7, -2.1, -0.8, 1.9, -22.3, 40.9, -6, 12.3, 77, 12.1, 20.5, -21.7, 79.5, -50.1, -56.9, -98, 0.8, 1, -0.3, 1.5, -3.4, 0.4, -0.3, -0.2, 1.3, 0.2, 1, -6 } },
    { 86, 1, -16.2, -126.6, -82.9, { 9.2, -14.6, 2, 133.5, 11.5, 70.9, 2.3, -4.8, -0.8, -0.1, 0.2, -1, -0.4, 1.5, 1.6, 0.1, 1.7, 0.8, -1.5, 8.3, -3.2, -0.1, -4.9, -1.1, 1.9, 4.4, -2.6, -0.5, 1.9, -0.1, -4.6, 0.9, 1.3, 2.5, 4.6, 4.8, 10.4, -19.5, 4.8, -2.6, 25, -12.3, -2, 10.8, -2.3, 0.1, -4, -0.4, -0.2, -5.9, 1, -0.1, -0.1, -0.5 } },
    { 87, 1, 53.6, -109.4, -124.5, { 42.1, -3, -6.6, 126.6, -78.4, 9.5, 2.4, 4.6, 2.1, 7.8, 5.7, 0.1, -0.6, -2.4, -0.9, -3.6, -2.1, 0.6, -2.1, -1.5, -1.8, 1.1, -0.4, -1.8, 2.7, 0.1, 0.7, 1, 0.8, 1.4, -8.8, 17.3, -0.9, 24.8, 51, -2, 44.7, 2.1, -6.7, -42.9, -36.6, 7.9, -3.8, -4.5, -2.2, -2, -1.9, -1.7, 1.5, 0.1, 0.4, -1.7, -2.2, 0.1 } },
    { 88, 1, -5.1, 30.4, 15.5, { -10.7, 3.7, -6.4, 97.2, 1.1, 78.6, -1.5, 0.5, -0.9, 0.5, 2.8, -0.7, -0.1, 0, -0.1, -0.1, 0.1, 0.5, 2.3, -0.8, 1.4, -0.1, -3.7, -0.7, -1.3, 0.4, -0.7, -0.2, 2.2, 0.7, 1.7, -0.6, 1.1, -0.4, -2.6, 0.1, -12.5, 4.4, -7.6, 2.8, 18.9, 1.1, 2.5, -0.8, 1.5, -0.4, -4.1, -0.6, -0.2, 0.1, -0.1, 0.4, 0.3, -0.4 } },
    { 89, 1, 20.7, -148.1, 6.9, { 10.7, 3.4, 6.4, 97.2, 1.1, 78.6, 1.5, 0.5, 0.9, 0.5, 2.8, -0.7, 0.1, 0, 0.1, -0.1, 0.1, 0.5, -2.3, -0.8, -1.4, -0.1, -3.7, -0.7, 1.3, 0.4, 0.7, -0.2, 2.2, 0.7, -1.7, -0.5, -1.1, -0.4, -2.6, 0.1, 12.6, 4, 7.5, 2.8, 18.9, 1.1, -2.5, -0.8, -1.5, -0.4, -4.1, -0.6, 0.2, 0, 0.1, 0.4, 0.3, -0.4 } },
    { 91, 1, 1.3, 33.1, 24, { -9.8, 4.8, -6.9, 137.3, -49.2, -1.8, -1.4, 0.7, -1, 0.7, 0.2, 1.9, -0.1, 0.1, -0.1, -0.1, -0.1, 0, 2.1, -1.1, 1.5, -0.2, 0.4, -2.4, -1.2, 0.6, -0.8, -0.3, -0.2, 1.4, 1.6, -0.8, 1.1, -1.6, -0.3, -2.1, -11.5, 5.6, -8.1, 5, -3, 10.6, 2.3, -1.1, 1.6, -0.3, 0.4, -2.5, -0.1, 0, -0.1, 0.1, 0, 0.3 } },
    { 93, 1, 11.9, 102.4, 115, { 12.1, 12.1, -2.7, 112.6, 13.6, 60, 1.7, 1, -0.6, 0.8, 1.8, -0.5, 0.1, -0.3, 0, -0.3, 0.2, 0.2, -2.5, -1.1, 0.9, -0.1, -2.9, 0, 1.1, -1.8, -1.7, 0.2, 1.7, -0.2, -2, -2.9, 0.2, -0.1, -3.5, -0.1, 14.2, 13.3, -3, 1.8, 16.7, -0.5, -2.5, -0.6, 2.1, -0.1, -3.4, 0.4, 0, -1.3, -0.9, 0.3, 0.3, -0.5 } },
} :: { { any } }
local SIGN_LOW = { 1.00, 0.40, 0.16, -0.46, -0.90, -0.03, -0.99, -0.49, -0.30 }
local SIGN_HIGH = { 1.00, 2.37, 5.62, 1.10, 0.28, 0.54, -0.69, 0.52, 0.48 }

type Place = { m: Mat, x: number, y: number, z: number }
type Helper = { bone: number, seat: number, rest: Mat, w: { number }, on: number, l: Place?, d: Place?, far: Place?, free: boolean?, lost: number?, good: Place?, good_for: number?, runs: number? } -- on: -1..-4 = arm bone, 0 = something else (far = where that stands, seen from the arm bone), else a helper
local helpers = {} :: { Helper }
-- This one at the shoulder doesn't follow what it is given (Test 25: it ran 1 m away and pulled a hole into the shoulder): the game keeps it
local FREE = { [83] = true } :: { [number]: boolean }

-- a turn about the axis (x, y, z), its length in degrees
local function about(x: number, y: number, z: number): Mat
    local a = math.sqrt(x * x + y * y + z * z)
    if a < 1e-6 then
        return { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
    end
    x, y, z = x / a, y / a, z / a
    local c, s = math.cos(math.rad(a)), math.sin(math.rad(a))
    local k = 1 - c
    return { c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k }
end
local function spot(p: Place, x: number, y: number, z: number): (number, number, number)
    local m = p.m
    return p.x + m[1] * x + m[2] * y + m[3] * z, p.y + m[4] * x + m[5] * y + m[6] * z, p.z + m[7] * x + m[8] * y + m[9] * z
end
-- b seen from a
local function from_place(a: Place, b: Place): Place
    local m = flip(a.m)
    local x, y, z = b.x - a.x, b.y - a.y, b.z - a.z
    return { m = mul(m, b.m), x = m[1] * x + m[2] * y + m[3] * z, y = m[4] * x + m[5] * y + m[6] * z, z = m[7] * x + m[8] * y + m[9] * z }
end
local function twist_of(m: Mat): number
    local t = 2 * math.atan2(m[8] - m[6], 1 + m[1] + m[5] + m[9])
    return math.atan2(math.sin(t), math.cos(t))
end
local function seen_place(ped: string, g: string, home: Mat, b: number): Place?
    local m = bone_turn(ped, b)
    local x, y, z = where(ped, g, b)
    return if m and x then { m = mul(home, m), x = x, y = y, z = z } else nil
end
local function put_helper(ped: string, h: Helper, weight: number)
    local l = h.l
    if l and not h.free then
        local x, y, z = to_vise(l.m)
        call("VISE::_PED_BONE_SET_ROTATION", "h,i32,f32,f32,f32,f32->b", ped, h.bone, x, y, z, weight)
        call("VISE::_PED_BONE_SET_OFFSET", "h,i32,f32,f32,f32,f32->b", ped, h.bone, l.x, l.y, l.z, weight)
    end
end

-- where each one belongs for this arm (places: collar bone, upper arm, forearm, hand)
local function wish(arms: { Place })
    local collar, upper, fore = flip(arms[1].m), flip(arms[2].m), flip(arms[3].m)
    local a, e, r = mul(collar, arms[2].m), mul(upper, arms[3].m), mul(fore, arms[4].m)
    local bend = math.atan2(e[4], e[1])
    local signs = { 1, bend, bend * bend, twist_of(r), twist_of(a), a[4], a[7], r[4], r[7] }
    for n = 1, 9 do
        signs[n] = math.clamp(signs[n], SIGN_LOW[n], SIGN_HIGH[n])
    end
    for _, h in helpers do
        local v = { 0, 0, 0, 0, 0, 0 }
        for n = 1, 9 do
            for k = 1, 6 do
                v[k] += h.w[(n - 1) * 6 + k] * signs[n]
            end
        end
        local p = arms[h.seat]
        local x, y, z = spot(p, v[4] / 1000, v[5] / 1000, v[6] / 1000)
        h.d = { m = mul(p.m, mul(h.rest, about(v[1], v[2], v[3]))), x = x, y = y, z = z }
    end
end

-- Which bone does each one hang on? Every one is held for a few pictures exactly where it stands; what that does to it
-- tells. Called while his arm hangs still; true = done.
local function helpers_ready(ped: string, g: string): boolean
    if helper_step >= 6 then
        return true
    end
    local home = from_game(0, 0, -turn_grill)
    local arms = {} :: { Place }
    for n, b in { clavicle, shoulder, elbow, wrist } do
        local p = seen_place(ped, g, home, b)
        if p == nil then
            helper_step = 7
            return true
        end
        arms[n] = p
    end
    if helper_step == 0 then
        helper_step = 1
        helpers = {}
        for _, q in HELPERS do
            table.insert(helpers, { bone = wrist + q[1], seat = q[2], rest = about(q[3], q[4], q[5]), w = q[6], on = 0, l = nil, d = nil, free = FREE[q[1]] })
        end
        -- only an arm that is built the way it was measured
        wish(arms)
        local good = {}
        for _, h in helpers do
            local p, d = seen_place(ped, g, home, h.bone), h.d
            if p and d and (p.x - d.x) ^ 2 + (p.y - d.y) ^ 2 + (p.z - d.z) ^ 2 < 0.05 ^ 2 then
                h.l = from_place(arms[h.seat], p)
                table.insert(good, h)
            end
        end
        log(string.format("helper bones: %d of %d as measured", #good, #helpers))
        if #good < #helpers * 0.7 then
            helpers, helper_step = {}, 7
            return true
        end
        helpers = good
        for _, h in helpers do
            put_helper(ped, h, 1)
        end
        return false
    end
    helper_step += 1
    if helper_step < 6 then
        return false
    end
    local now = {} :: { Place? }
    for n, h in helpers do
        now[n] = seen_place(ped, g, home, h.bone)
    end
    local told_on = {}
    local kept = {} :: { Helper }
    for n, h in helpers do
        local p, l = now[n], h.l
        if p and l and not h.free then
            -- the bone it hangs on stands here
            local m = mul(p.m, flip(l.m))
            local x, y, z = p.x - (m[1] * l.x + m[2] * l.y + m[3] * l.z), p.y - (m[4] * l.x + m[5] * l.y + m[6] * l.z), p.z - (m[7] * l.x + m[8] * l.y + m[9] * l.z)
            local best = 1.0
            local function try(c: Place?, id: number)
                if c then
                    local k = mul(flip(c.m), m)
                    local miss = math.sqrt((c.x - x) ^ 2 + (c.y - y) ^ 2 + (c.z - z) ^ 2) / 0.008 + math.acos(math.clamp((k[1] + k[5] + k[9] - 1) / 2, -1, 1)) / 0.10
                    if miss < best then
                        best, h.on = miss, id
                    end
                end
            end
            for k = 1, 4 do
                try(arms[k], -k)
            end
            for k, other in helpers do
                if k ~= n then
                    try(now[k], other.bone)
                end
            end
            table.insert(told_on, string.format("%d:%s", h.bone - wrist, if h.on == 0 then "?" elseif h.on < 0 then tostring(h.on) else tostring(h.on - wrist)))
        end
        table.insert(kept, h)
    end
    log("they hang on " .. table.concat(told_on, " "))
    helpers = kept
    return true
end

-- a seen from b, back to front
local function back(a: Place): Place
    return from_place(a, { m = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }, x = 0, y = 0, z = 0 })
end
local function onto(a: Place, b: Place): Place
    local x, y, z = spot(a, b.x, b.y, b.z)
    return { m = mul(a.m, b.m), x = x, y = y, z = z }
end
local helpers_told = 0.0
-- Now and then the game shows him for a picture without our arm. What is seen then must not be learned from.
local slip = { fore = nil :: Place?, rest = 0, told = 0.0 }
local function helpers_set(ped: string, g: string, arms: { Place }, weight: number)
    if helper_step ~= 6 then
        return
    end
    local home = from_game(0, 0, -turn_grill)
    local tell = if clock >= helpers_told then {} else nil :: { string }?
    local seats = {} :: { Place? }
    for k, b in { clavicle, shoulder, elbow } do
        seats[k] = seen_place(ped, g, home, b)
    end
    local fore, before = seats[3], slip.fore
    if fore and before and (fore.x - before.x) ^ 2 + (fore.y - before.y) ^ 2 + (fore.z - before.z) ^ 2 > 0.07 ^ 2 then
        if slip.rest == 0 and clock >= slip.told then
            slip.told = clock + 1
            log("for a picture he was without our arm")
        end
        slip.rest = 4
    elseif slip.rest > 0 then
        slip.rest -= 1
    end
    slip.fore = { m = arms[3].m, x = arms[3].x, y = arms[3].y, z = arms[3].z }
    if tell then
        helpers_told = clock + 4
        for _, h in helpers do
            local p, d = seen_place(ped, g, home, h.bone), h.d
            local off = if p and d then math.sqrt((p.x - d.x) ^ 2 + (p.y - d.y) ^ 2 + (p.z - d.z) ^ 2) * 1000 else 999
            if off > 12 then
                table.insert(tell, string.format("%d:%.0f", h.bone - wrist, off))
            end
        end
        log("helper bones more than 12 mm off: " .. (if #tell == 0 then "none" else table.concat(tell, " ")))
    end
    wish(arms)
    local place = {} :: { [number]: Place }
    for k = 1, 4 do
        place[-k] = arms[k]
    end
    for _, h in helpers do
        if h.d and not h.free then
            place[h.bone] = h.d
        end
    end
    for _, h in helpers do
        local seat, d = place[h.on], h.d
        if h.free then
            seat = nil
        elseif h.on == 0 and d then
            -- nobody knows what it hangs on: but what it was given and where it stands tell where that is
            local now, had, arm_bone = seen_place(ped, g, home, h.bone), h.l, seats[h.seat]
            -- it runs away instead of coming closer: let it go, before it pulls at his skin
            if slip.rest > 0 then
                now = nil
            end
            local off = if now then math.sqrt((now.x - d.x) ^ 2 + (now.y - d.y) ^ 2 + (now.z - d.z) ^ 2) else 1
            if off < 0.010 and h.far then -- (it stands where it belongs: remembered, to come back to)
                h.good_for = (h.good_for or 0) + 1
                if (h.good_for :: number) > 20 then
                    h.good, h.good_for = h.far, 0
                end
            end
            if now and h.far and weight > 0.99 and (now.x - d.x) ^ 2 + (now.y - d.y) ^ 2 + (now.z - d.z) ^ 2 > 0.05 ^ 2 then
                h.lost = h.lost or clock
                h.runs = h.runs or 0
                if h.good and (h.runs :: number) < 8 and clock - (h.lost or clock) > 0.15 then
                    h.far, h.lost, h.runs, now = h.good, nil, (h.runs :: number) + 1, nil
                    log(string.format("helper bone %d ran away, back to where it was good", h.bone - wrist))
                elseif clock - (h.lost or clock) > 0.8 then
                    h.free = true
                    call("VISE::_PED_BONE_CLEAR", "h,i32->b", ped, h.bone)
                    log(string.format("helper bone %d ran away, the game has it again", h.bone - wrist))
                end
            else
                h.lost = nil
            end
            if now and had and arm_bone then
                local far = from_place(arm_bone, onto(now, back(had)))
                local old = h.far
                if old == nil then
                    h.far = far
                elseif math.abs(far.x) + math.abs(far.y) + math.abs(far.z) < 1.5 then
                    -- (slowly: what is seen is a picture or two old)
                    local k, way = 0.25, mul(flip(old.m), far.m)
                    local turn = math.acos(math.clamp((way[1] + way[5] + way[9] - 1) / 2, -1, 1))
                    local sn = 2 * math.sin(turn)
                    if turn < 3 then
                        local u = if sn > 1e-4 then math.deg(turn) * k / sn else 0
                        h.far = { m = mul(old.m, about((way[8] - way[6]) * u, (way[3] - way[7]) * u, (way[4] - way[2]) * u)),
                            x = old.x + (far.x - old.x) * k, y = old.y + (far.y - old.y) * k, z = old.z + (far.z - old.z) * k }
                    end
                end
            end
            seat = if h.far then onto(arms[h.seat], h.far) else nil
        end
        if seat and d and not h.free then
            h.l = from_place(seat, d)
            put_helper(ped, h, weight)
        end
    end
end

-- ---------------------------------------------------------------------------
-- Eating at the grill: a fish burger in his right hand, bite by bite
-- ---------------------------------------------------------------------------
local LO, HI = buffer.create(16), buffer.create(16)
local BURGER = "0xFA90E116FA4F184A" -- from the mission -- vise-validate: model-hash
local BITES = 5
local SIZES = { 0.93, 0.86, 0.79, 0.72 } -- of the burger after each bite
-- one bite: up to his mouth, there, down again (seconds)
local UP_S, STAY_S, DOWN_S = 0.85, 0.35, 0.75
-- How a man holds it, measured in the game: seen from his wrist (x = fingers, y = thumb, z = back of the hand)
-- where its middle lies and how it is turned (its top at the fingertips, the thumb on the other side)
local BURGER_AT = { 0.124, 0.034, -0.068 }
local BURGER_TURN = { 0.540, -0.275, 0.795, 0.790, 0.490, -0.368, -0.289, 0.827, 0.482 }
local BURGER_GRIP = {
    { 1, -27.1, 43.8, 27.6 }, { 2, 1.6, -1.6, -5.9 }, { 3, 0, -0.6, -17.5 },
    { 6, 80.8, -2.2, 10.5 }, { 7, 18.4, 3.0, -19.8 }, { 8, 0, 0, -24.4 }, { 9, -0.3, -1.0, -11.7 },
    { 14, 90.1, 0, 4.6 }, { 15, 5.5, 0, -16.9 }, { 16, 0, 0, -38.7 }, { 17, 0, 0, -24.2 },
    { 21, 100.0, 7.0, -1.4 }, { 22, 2.3, 3.4, -13.0 }, { 23, 0, 0, -38.1 }, { 24, 0, 0, -12.6 },
    { 28, 113.0, 7.9, -2.1 }, { 29, 2.9, -6.6, -20.8 }, { 30, 0, 0, -19.1 }, { 31, 0, 0, -19.8 },
} :: { { number } }
-- the more is eaten, the further his fingers close (degrees if it were all gone)
local CLOSE = { [3] = 18, [7] = 19, [8] = 19, [9] = 11, [15] = 16, [16] = 16, [17] = 10, [22] = 15, [23] = 15, [24] = 9, [29] = 18, [30] = 18, [31] = 11 } :: { [number]: number }
-- before him, seen from his shoulder; his hand there: along the fingers, back of the hand
local HOLD_FROM, HOLD_X, HOLD_Z = { 0.095, 0.378, -0.212 }, { 0.250, 0.967, -0.041 }, { 0.677, -0.205, -0.707 }
-- at his mouth, seen from his head (x = up, y = forward, z = left): the same
-- (a little lower than measured: between his open teeth)
local BITE_FROM, BITE_X, BITE_Z = { -0.034, 0.128, -0.012 }, { 0.786, -0.498, 0.366 }, { 0.617, 0.662, -0.425 }
local SPATULA_GRIP, SPATULA_AT = GRIP, HOLD_AT
local eat_from: number? = nil -- since when he eats
local burger_req, burger, burger_held = 0, nil :: string?, false
local bites, bite_at, bitten = 0, -9.0, true
local head_bone = -1
local choice: number?, chosen_at = nil, 0.0 -- the last fillet on the spatula: 0 = asks, 1 = eat it, 2 = into the basket
local eat_x, eat_y, eat_z = 0.0, 0.0, 0.0
local again = false -- one is eaten, there is another one
local last_aim = {} :: { number }
local to_x, to_z = { -0.6, 0.6, 0.5 }, { 0.6, 0.6, 0 } -- his hand now: fingers, back of the hand

-- it waits under the ground until he takes it: so his hand is never empty
local function new_burger(ped: string)
    if burger ~= nil or burger_req ~= 0 then
        return
    end
    local okp, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if okp and type(x) == "number" then
        burger_req, burger_held = create(BURGER, x, y, z - 3), false
    end
end

local function close_hand(size: number)
    local t = {}
    for n, b in BURGER_GRIP do
        t[n] = { b[1], b[2], b[3] - (if b[1] == 1 then 15 else 0) * (1 - size), b[4] - (CLOSE[b[1]] or 0) * (1 - size) }
    end
    GRIP, gripped = t, 0
end

local calm = { still = 0.0, moved = 0.0, n = 0.0, told = 0.0, chest = 0.0, way = 1, tried = nil :: number?, rest = {} :: { Mat } } -- (one table: a file may only have 200 locals)
local chest = nil :: number?

-- is his hand at his mouth, or on its way there?
local function at_mouth(): boolean
    return clock - bite_at < UP_S + STAY_S and bites <= BITES
end

-- While he eats, everything is seen from himself instead of from the grill: so he may walk about.
local function face(e: string)
    local ok0, ox, oy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, 0, 0)
    local ok1, qx, qy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 1, 0, 0)
    if ok0 and ok1 and type(ox) == "number" and type(qx) == "number" then
        turn_grill = math.atan2(qy - oy, qx - ox)
    end
end

-- written down once: he walks about with his burger
local walk_x, walk_y = nil :: number?, 0.0
local function may_walk(ped: string)
    local ok, x, y = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok or type(x) ~= "number" or walk_x == math.huge then
        return
    end
    if walk_x == nil then
        walk_x, walk_y = x, y
    elseif (x - (walk_x :: number)) ^ 2 + (y - walk_y) ^ 2 > 0.4 ^ 2 then
        walk_x = math.huge
        log("eating: he walks")
    end
end

-- After a while the game lets him fold his arms. Ours stay down, but his shoulders and their muscles are folded already
-- and swell, both of them. Its resting movements are switched off for that, but after half a
-- minute of standing one comes all the same. Then he is set back: the gentle ways first, and the one that helped is kept.
-- (CLEAR_PED_TASKS_IMMEDIATELY lets his arms drop for a picture, he twitched like a robot in Test 60: only if nothing else helps.)
local CALM_WAYS = { "stand still", "second task", "all tasks" }
function calm.reset()
    calm.still, calm.moved, calm.n, calm.rest, calm.tried = 0, 0, 0, {}, nil
end
function calm.update(ped: string, dt: number)
    local oks, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
    if #to_elbow == 0 or not oks or type(speed) ~= "number" or speed > 0.15 or back_bones[4] < 0 or left_bones[1] < 0 then
        calm.still, calm.moved = 0, 0
        return
    end
    calm.still += dt
    if calm.still < 1.2 then -- (he may just have stopped)
        return
    end
    local back, right, left_one = bone_turn(ped, back_bones[4]), bone_turn(ped, clavicle), bone_turn(ped, left_bones[1])
    if back == nil or right == nil or left_one == nil then
        return
    end
    local off = { 0, 0 }
    for n, b in { right, left_one } do
        local m = mul(flip(back), b)
        if calm.rest[n] == nil then
            calm.rest[n] = m
        end
        local d = mul(flip(calm.rest[n]), m)
        off[n] = math.deg(math.acos(math.clamp((d[1] + d[5] + d[9] - 1) / 2, -1, 1)))
    end
    if clock >= calm.told then
        calm.told = clock + 2
        log(string.format("collar bones %.1f / %.1f degrees off, he stands for %.0f s", off[1], off[2], calm.still))
    end
    local most = math.max(off[1], off[2])
    if calm.tried and clock - calm.tried > 1.3 then -- did it help?
        calm.tried = nil
        log(string.format("way %d (%s): %.1f / %.1f degrees now", calm.way, CALM_WAYS[calm.way], off[1], off[2]))
        if most > 9 then
            calm.way = calm.way % #CALM_WAYS + 1
            calm.moved = 1
        end
    end
    calm.moved = if most > 11 then calm.moved + dt else 0
    if calm.moved > 0.3 and calm.tried == nil and clock - bite_at > UP_S + STAY_S + DOWN_S and clock - calm.n > (if calm.way == #CALM_WAYS then 6 else 1.3) then
        -- (he breathes and looks around: up to 8 degrees are normal)
        log(string.format("his arms are kept from folding (%.1f / %.1f degrees, after %.0f s), way %d", off[1], off[2], calm.still, calm.way))
        calm.n, calm.moved, calm.tried = clock, 0, clock
        if calm.way == 1 then
            call("TASK::TASK_STAND_STILL", "h,i32->", ped, 50)
        elseif calm.way == 2 then
            call("TASK::CLEAR_PED_SECONDARY_TASK", "h->", ped)
        else
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
        end
    end
end

-- R1: a short press is one bite; held until the ring is full, he eats it up by himself.
local held_for, auto_at = 0.0, nil :: number?
local RING_FROM, RING_S, CHEW_S = 0.18, 0.75, 3.3

local function eat_start(ped: string)
    held_for, auto_at, chest = 0, nil, nil
    calm.reset()
    walk_x = nil
    -- his hand is where it was, now seen from him
    local ok2, wx, wy, wz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", grill, reach_x, reach_y, reach_z)
    if ok2 and type(wx) == "number" and not meal then
        local ok3, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", ped, wx, wy, wz)
        if ok3 and type(x) == "number" then
            reach_x, reach_y, reach_z = x, y, z
        end
    end
    free_feet = true
    seats.back() -- (now he may sit down)
    face(ped)
    -- his back is his own again (his left arm as soon as he walks)
    for n = 1, 4 do
        call("VISE::_PED_BONE_CLEAR", "h,i32->b", ped, back_bones[n])
    end
    eat_from, bites, bite_at, bitten, again = clock, 0, -9, true, false
    remove(tool)
    tool = nil
    HOLD_AT = BURGER_AT
    close_hand(1)
    if #last_aim == 9 then
        to_x, to_z = { last_aim[1], last_aim[4], last_aim[7] }, { last_aim[3], last_aim[6], last_aim[9] }
    end
    local ok, b = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, signed("skel_head"))
    head_bone = if ok and type(b) == "number" then b else -1
    new_burger(ped)
    log("he has a burger now")
end

-- How far his chest is turned against his hips (he looks around, the camera too): the burger stays before his chest. Held
-- before his hips, his upper arm was wrung against his shoulder, and the muscle swelled.
local function turned_chest(ped: string, g: string, dt: number): number
    local lx, ly = where(ped, g, left_bones[2])
    local rx, ry = where(ped, g, shoulder)
    if lx and rx and (rx - lx) ^ 2 + (ry - ly) ^ 2 > 0.15 ^ 2 then
        local now = math.clamp(math.atan2(ry - ly, rx - lx), -0.9, 0.9)
        local c = chest or now
        chest = c + (now - c) * math.min(1, dt * 7)
        if clock >= calm.chest then
            calm.chest = clock + 4
            log(string.format("his chest is turned %.0f degrees", math.deg(now)))
        end
    end
    return chest or 0
end

-- once per tick: where the burger's middle shall be (grill frame), and how he holds his hand for it
local function eat_to(ped: string, g: string, dt: number): (number, number, number)
    local sx, sy, sz = where(ped, g, shoulder)
    if sx == nil then
        sx, sy, sz = 0.16, -0.12, 0.47
    end
    local way = turned_chest(ped, g, dt)
    local cw, sw = math.cos(way), math.sin(way)
    local x, y, z = sx :: number + HOLD_FROM[1] * cw - HOLD_FROM[2] * sw, sy + HOLD_FROM[1] * sw + HOLD_FROM[2] * cw, sz + HOLD_FROM[3]
    eat_x, eat_y, eat_z = x, y, z
    -- 0 = before him, 1 = at his mouth
    local t, k = clock - bite_at, 0
    if t < UP_S then
        k = math.max(t, 0) / UP_S
    elseif t < UP_S + STAY_S then
        k = 1
    elseif t < UP_S + STAY_S + DOWN_S then
        k = 1 - (t - UP_S - STAY_S) / DOWN_S
    end
    k = k * k * (3 - 2 * k)
    local ax = { HOLD_X[1] * cw - HOLD_X[2] * sw, HOLD_X[1] * sw + HOLD_X[2] * cw, HOLD_X[3] }
    local az = { HOLD_Z[1] * cw - HOLD_Z[2] * sw, HOLD_Z[1] * sw + HOLD_Z[2] * cw, HOLD_Z[3] }
    if k > 0 and head_bone >= 0 then
        local hx, hy, hz = where(ped, g, head_bone)
        local m = bone_turn(ped, head_bone)
        if hx and m then
            m = mul(from_game(0, 0, -turn_grill), m)
            -- the smaller it is, the closer comes his hand
            local b = { BITE_FROM[1], BITE_FROM[2] - 0.047 * (1 - (SIZES[bites] or 1)), BITE_FROM[3] }
            local function from_head(v: { number }, n: number): number
                return m[n * 3 - 2] * v[1] + m[n * 3 - 1] * v[2] + m[n * 3] * v[3]
            end
            x += (hx + from_head(b, 1) - x) * k
            y += (hy + from_head(b, 2) - y) * k
            z += (hz + from_head(b, 3) - z) * k
            for n = 1, 3 do
                ax[n] += (from_head(BITE_X, n) - ax[n]) * k
                az[n] += (from_head(BITE_Z, n) - az[n]) * k
            end
        end
    end
    local f = math.min(1, dt * (if eat_from and clock - eat_from < 0.9 then 7 else 18))
    for n = 1, 3 do
        to_x[n] += (ax[n] - to_x[n]) * f
        to_z[n] += (az[n] - to_z[n]) * f
    end
    return x, y, z
end

-- the burger comes into his hand; bites. true = it is eaten or put away
local function eat_update(ped: string, quiet: boolean, dt: number): boolean
    may_walk(ped)
    calm.update(ped, dt)
    if not again and not burger_held and burger == nil and burger_req ~= 0 then
        local state, e = created(burger_req)
        if state ~= 1 then
            burger_req, burger = 0, e
            log("burger " .. tostring(e ~= nil))
            if e then
                call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", e, false, false)
                local mx, my, mz = 0.0, 0.0, 0.0
                if call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", BURGER, LO, HI) then
                    mx, my, mz = (buffer.readf32(LO, 0) + buffer.readf32(HI, 0)) / 2, (buffer.readf32(LO, 4) + buffer.readf32(HI, 4)) / 2, (buffer.readf32(LO, 8) + buffer.readf32(HI, 8)) / 2
                    log(string.format("burger's middle %.3f %.3f %.3f, size %.3f %.3f %.3f", mx, my, mz, buffer.readf32(HI, 0) - buffer.readf32(LO, 0), buffer.readf32(HI, 4) - buffer.readf32(LO, 4), buffer.readf32(HI, 8) - buffer.readf32(LO, 8)))
                end
                local m = BURGER_TURN
                local ax, ay, az = to_game(m)
                call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH, e, ped, wrist, BURGER_AT[1] - m[1] * mx - m[2] * my - m[3] * mz, BURGER_AT[2] - m[4] * mx - m[5] * my - m[6] * mz,
                    BURGER_AT[3] - m[7] * mx - m[8] * my - m[9] * mz, ax, ay, az, false, false, false, false, 2)
                burger_held = true
            end
        end
    end
    local t = clock - bite_at
    if not bitten and t >= UP_S + 0.15 then
        bitten = true
        bites += 1
        K.bite(bites, BITES)
        if bites >= BITES then
            remove(burger)
            burger, burger_held = nil, false
        elseif burger then
            local ok, err = call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", burger, SIZES[bites])
            close_hand(SIZES[bites]) -- (his fingers close around the smaller one)
            log(string.format("bite %d, size %.2f %s", bites, SIZES[bites], if ok then "" else tostring(err)))
        end
    end
    local pad = vise.input
    held_for = if not quiet and (pad.pad_is_down("R1") or pad.is_down(K.bite_key())) then held_for + dt else 0
    if auto_at == nil and bites < BITES and held_for >= RING_FROM + RING_S then
        auto_at = clock
        log("he eats it up by himself")
    end
    if bites >= BITES then
        if not again then
            local down = t > UP_S + STAY_S + DOWN_S
            again = down and K.more()
            if again then
                new_burger(ped)
            end
            return down and not again
        end
        if quiet then
            return false
        end
        if pad.pad_just_pressed("R1") or pad.just_pressed(K.bite_key()) then
            bites, bite_at, bitten, again, eat_from = 0, -9, true, false, clock
            held_for, auto_at = 0, nil
            close_hand(1)
            log("he has a burger now")
        end
        return pad.pad_just_pressed("CIRCLE") or pad.just_pressed("BACKSPACE")
    end
    if quiet or eat_from == nil or clock - eat_from < 0.8 or shut < 0.7 then
        return false
    end
    if (pad.pad_just_pressed("R1") or pad.just_pressed(K.bite_key())) and t > UP_S + STAY_S + DOWN_S * 0.8 then
        bite_at, bitten = clock, false
    elseif auto_at and t > CHEW_S then
        bite_at, bitten = clock, false
    elseif auto_at == nil and (pad.pad_just_pressed("CIRCLE") or pad.just_pressed("BACKSPACE")) and bitten then
        return true
    end
    return false
end

eat_stop = function()
    if burger == nil and burger_req ~= 0 then
        local _, e = created(burger_req)
        burger = e
    end
    remove(burger)
    burger, burger_req, eat_from, burger_held = nil, 0, nil, false
    choice, again = nil, false
    GRIP, HOLD_AT = SPATULA_GRIP, SPATULA_AT
end

-- His hand goes to the chosen fillet and holds the spatula so that its blade gets there.
local blade_rod: any = nil
local function arm(ped: string, dt: number)
    local g, p = if eat_from then ped else grill, pieces[chosen]
    if eat_from then
        face(ped)
    end
    if g == nil or p == nil or wrist < 0 or (tool == nil and eat_from == nil) then
        return
    end
    local fx = (chosen - 2) * GAP
    -- 1 = his head: he looks at the chosen one
    if eat_from == nil then
        call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", ped, 1, g, -1, fx, 0.0, GRATE, 0, 300, 300)
    elseif at_mouth() then -- (to the burger)
        call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", ped, 1, g, -1, 0.28, 0.48, 0.46, 0, 300, 300)
    end
    if #held == 0 then
        held = axes(-BLADE[1], -BLADE[2], -BLADE[3], UP[1], UP[2], UP[3])
    end
    -- the spatula goes on where his arm points: from his shoulder to the fillet, a little to the left of it
    local way_to = math.atan2(fx - (SHOULDER - ASIDE), AHEAD) - 0.32
    local ax, ay = math.sin(way_to), math.cos(way_to)
    local back = 0.33 -- from the handle to the fillet: the blade waits before it, so its colour can be seen
    local lift = 0.05 -- of the blade above the grate
    local slope = 0.16 -- the handle stands up a little: so the spatula reaches over the front edge of the grill
    local tilt = 0.0 -- he turns his hand over with the fillet
    if p.turn then
        local t = clock - p.go
        if p.turn > clock then
            -- down before the fillet, then along the grate under it
            -- first the tip, steeply over the front edge of the grill down to the grate; then flat and forward
            if not p.down and (blade_z < 0.018 or t > 0.4) then
                p.down = true
            end
            back, lift = if p.down then 0.23 else 0.29, 0
            slope = if p.down then 0.14 else 0.42
        else
            local t2 = clock - p.turn
            if t2 < LIFT_S then
                local k = t2 / LIFT_S
                back, lift, slope = 0.23, 0.08 * k * k * (3 - 2 * k), 0.14 - 0.04 * k
            elseif p.out then
                -- off the grate with it, up and towards him
                local k = math.clamp((t2 - LIFT_S) / 0.4, 0, 1)
                k = k * k * (3 - 2 * k)
                back, lift, slope = 0.23 + 0.13 * k, 0.08 + 0.09 * k, 0.10
            else
                -- the flick of the hand, then out of the way
                local k = math.clamp((t2 - LIFT_S) / 0.3, 0, 1)
                back, lift, tilt = 0.23 + 0.10 * k, 0.08 - 0.03 * k, 0.8 * math.sin(k * math.pi)
            end
        end
    elseif clock - p.press < 0.8 then
        -- the blade comes from above and presses on the fillet
        local t = clock - p.press
        back, lift, slope = 0.215, if t > 0.25 and t < 0.6 then 0.04 else 0.08, 0.1
    end
    local tx, ty, tz = fx - ax * back, -ay * back, GRATE + 0.010 + lift + (0.277 * slope + DEEP) / math.sqrt(1 + slope * slope)
    if eat_from then
        tx, ty, tz = eat_to(ped, g, dt)
    end
    local f = math.min(1, dt * (if eat_from then (if clock - eat_from < 0.9 then 7 else 18) else 12))
    aim_x += (ax - aim_x) * f
    roll_now += (tilt - roll_now) * f
    slope_now += (slope - slope_now) * f
    aim_y += (ay - aim_y) * f
    reach_x += (tx - reach_x) * f
    reach_y += (ty - reach_y) * f
    reach_z += (tz - reach_z) * f
    -- the grill's own turn, taken off: everything below is seen from the grill
    local home = from_game(0, 0, -turn_grill)
    local function seen(bone: number): Mat?
        local m = if bone > 0 then bone_turn(ped, bone) else nil
        return if m then mul(home, m) else nil
    end
    local hand, fore, upper, collar = seen(wrist), seen(elbow), seen(shoulder), seen(clavicle)
    local wx, wy, wz = where(ped, g, wrist)
    local ex, ey, ez = where(ped, g, elbow)
    local sx, sy, sz = where(ped, g, shoulder)
    if hand == nil or fore == nil or upper == nil or collar == nil or wx == nil or ex == nil or sx == nil then
        if clock >= told then
            told = clock + 2
            log("an arm bone is missing")
        end
        return
    end
    -- how long his arm is, and where the next joint lies seen from each bone: once, before it is moved
    if #to_elbow == 0 then
        -- only when he stands quite still: a moving arm would be measured wrong
        local mx, my, mz = hand[1] + fore[2] + upper[3], wx + ex + sx, wy + ey + sy + wz + ez + sz
        local moved = math.abs(mx - still_a) + math.abs(my - still_b) + math.abs(mz - still_c)
        still_a, still_b, still_c = mx, my, mz
        still_for = if moved < 0.012 then still_for + dt else 0
        if clock - scene_start < 0.5 or (still_for < 0.15 and clock - scene_start < 3) then
            return
        end
        local function from_bone(m: Mat, x: number, y: number, z: number): { number }
            return { m[1] * x + m[4] * y + m[7] * z, m[2] * x + m[5] * y + m[8] * z, m[3] * x + m[6] * y + m[9] * z }
        end
        to_elbow, to_wrist = from_bone(upper, ex - sx, ey - sy, ez - sz), from_bone(fore, wx - ex, wy - ey, wz - ez)
        local e1, e2 = { ex - sx, ey - sy, ez - sz }, { wx - ex, wy - ey, wz - ez }
        local cx, cy, cz = e1[2] * e2[3] - e1[3] * e2[2], e1[3] * e2[1] - e1[1] * e2[3], e1[1] * e2[2] - e1[2] * e2[1]
        local bent = math.sqrt(cx * cx + cy * cy + cz * cz)
        if bent > 0.008 then -- (his arm hangs a little bent: shows the axis his elbow really bends about)
            hinge_upper, hinge_fore = from_bone(upper, cx / bent, cy / bent, cz / bent), from_bone(fore, cx / bent, cy / bent, cz / bent)
        end
        rest_upper, rest_hand = mul(flip(collar), upper), mul(flip(fore), hand)
        log(string.format("arm: shoulder %.2f %.2f %.2f, to elbow %.3f %.3f %.3f, to wrist %.3f %.3f %.3f, bent %.4f, hinge %.2f %.2f %.2f / %.2f %.2f %.2f", sx, sy, sz,
            to_elbow[1], to_elbow[2], to_elbow[3], to_wrist[1], to_wrist[2], to_wrist[3], bent,
            hinge_upper[1], hinge_upper[2], hinge_upper[3], hinge_fore[1], hinge_fore[2], hinge_fore[3]))
        local spine = { seen(back_bones[1]), seen(back_bones[2]), seen(back_bones[3]), seen(back_bones[4]) }
        if #spine == 4 then
            for n = 2, 4 do
                back_rest[n - 1] = mul(flip(spine[n - 1] :: Mat), spine[n] :: Mat)
            end
        end
    end
    -- The left arm hangs quietly: else the game folds his arms after a while. Taken over as it hangs at the start.
    if #left == 0 and left_bones[1] > 0 then
        local turns = { seen(left_bones[1]), seen(left_bones[2]), seen(left_bones[3]), seen(left_bones[4]) }
        local _, _, top = where(ped, g, left_bones[2])
        local lx, _, low_z = where(ped, g, left_bones[4])
        if lx and #turns == 4 and top - low_z > 0.4 then
            for n = 2, 4 do
                table.insert(left, mul(flip(turns[n - 1] :: Mat), turns[n] :: Mat))
            end
            log(string.format("left arm hangs, %.2f below the shoulder", top - low_z))
        end
    end
    if not helpers_ready(ped, g) then
        return
    end
    -- where the handle is now
    local hx = wx + hand[1] * HOLD_AT[1] + hand[2] * HOLD_AT[2] + hand[3] * HOLD_AT[3]
    local hy = wy + hand[4] * HOLD_AT[1] + hand[5] * HOLD_AT[2] + hand[6] * HOLD_AT[3]
    local hz = wz + hand[7] * HOLD_AT[1] + hand[8] * HOLD_AT[2] + hand[9] * HOLD_AT[3]
    -- the spatula's blade is at its -x, its flat side looks along z: so his hand has to stand
    local want = axes(-aim_x, -aim_y, slope_now, math.sin(roll_now) * aim_y, -math.sin(roll_now) * aim_x, math.cos(roll_now))
    local aim = mul(want, flip(held))
    if eat_from then
        aim = axes(to_x[1], to_x[2], to_x[3], to_z[1], to_z[2], to_z[3])
    end
    last_aim = aim
    -- his wrist then has to be here, seen from his shoulder
    local vx = reach_x - (aim[1] * HOLD_AT[1] + aim[2] * HOLD_AT[2] + aim[3] * HOLD_AT[3]) - sx
    local vy = reach_y - (aim[4] * HOLD_AT[1] + aim[5] * HOLD_AT[2] + aim[6] * HOLD_AT[3]) - sy
    local vz = reach_z - (aim[7] * HOLD_AT[1] + aim[8] * HOLD_AT[2] + aim[9] * HOLD_AT[3]) - sz
    local a = math.sqrt(to_elbow[1] ^ 2 + to_elbow[2] ^ 2 + to_elbow[3] ^ 2)
    local b = math.sqrt(to_wrist[1] ^ 2 + to_wrist[2] ^ 2 + to_wrist[3] ^ 2)
    local far = math.max(math.sqrt(vx * vx + vy * vy + vz * vz), 0.01)
    local d = math.clamp(far, math.abs(a - b) + 0.02, a + b - 0.004)
    vx, vy, vz = vx / far, vy / far, vz / far
    local c1 = (a * a + d * d - b * b) / (2 * a * d)
    local s1 = math.sqrt(math.max(0, 1 - c1 * c1))
    -- The elbow may swing around the line from shoulder to hand. (px, py, pz) = straight down, (qx, qy, qz) = outwards.
    local px, py, pz = vx * vz, vy * vz, vz * vz - 1
    local l = math.max(math.sqrt(px * px + py * py + pz * pz), 1e-4)
    px, py, pz = px / l, py / l, pz / l
    local qx, qy, qz = vy * pz - vz * py, vz * px - vx * pz, vx * py - vy * px
    if qx < 0 then
        qx, qy, qz = -qx, -qy, -qz
    end
    local in_upper = flip(axes(to_elbow[1], to_elbow[2], to_elbow[3], hinge_upper[1], hinge_upper[2], hinge_upper[3]))
    local in_fore = flip(axes(to_wrist[1], to_wrist[2], to_wrist[3], hinge_fore[1], hinge_fore[2], hinge_fore[3]))
    local out_x, out_y = math.cos(if eat_from then chest or 0 else 0), math.sin(if eat_from then chest or 0 else 0)
    local function pose(angle: number): (Mat, Mat, number)
        local cs, sn = math.cos(angle), math.sin(angle)
        local ox, oy, oz = px * cs + qx * sn, py * cs + qy * sn, pz * cs + qz * sn
        local ux, uy, uz = vx * c1 + ox * s1, vy * c1 + oy * s1, vz * c1 + oz * s1 -- shoulder to elbow
        local gx, gy, gz = (vx * d - ux * a) / b, (vy * d - uy * a) / b, (vz * d - uz * a) / b -- elbow to wrist
        -- the elbow is a hinge: it only bends about one axis (the same for every arm position, also a straight one)
        local nx, ny, nz = oy * vz - oz * vy, oz * vx - ox * vz, ox * vy - oy * vx
        return mul(axes(ux, uy, uz, nx, ny, nz), in_upper), mul(axes(gx, gy, gz, nx, ny, nz), in_fore), (ux * out_x + uy * out_y) * a -- (so far beside his shoulder)
    end
    -- how far a bone is wrung about its own length, compared with the arm as it hangs
    local function wrung(rest: Mat, m: Mat): number
        local r = mul(flip(rest), m)
        local w = math.sqrt(math.max(1 + r[1] + r[5] + r[9], 1e-6)) / 2
        local t = 2 * math.atan2((r[8] - r[6]) / (4 * w), w)
        return math.atan2(math.sin(t), math.cos(t))
    end
    local best, best_cost, up_twist, hand_twist = swivel, math.huge, 0.0, 0.0
    for n = -3, 9 do
        local angle = n * 0.12
        local u, f2, elbow_x = pose(angle)
        local t1, t2 = wrung(rest_upper, mul(flip(collar), u)), wrung(rest_hand, mul(flip(f2), aim))
        local inside = math.max(0, 0.03 - elbow_x) -- (into his chest)
        local cost = t1 * t1 + 0.5 * t2 * t2 + (if eat_from then 6 * (angle - 0.32) ^ 2 else 0.5 * (angle - 0.35) ^ 2) + 150 * inside * inside
        if cost < best_cost then
            best, best_cost, up_twist, hand_twist = angle, cost, t1, t2
        end
    end
    swivel += (best - swivel) * math.min(1, dt * 5)
    local r_upper, r_fore = pose(swivel)
    shut = math.min(1, shut + dt * 1.6)
    local ease = shut * shut * (3 - 2 * shut)
    local all = true
    local function set(bone: number, m: Mat)
        local x, y, z = to_vise(m)
        local ok, yes = call("VISE::_PED_BONE_SET_ROTATION", "h,i32,f32,f32,f32,f32->b", ped, bone, x, y, z, ease)
        all = all and ok and yes == true
    end
    -- The game moves the arm first, roughly to the same place (4 = the right arm): it shapes his muscles and
    -- his elbow for that pose. Its hand lands beside its target, the three numbers make up for that (measured).
    -- The exact pose is then put on top.
    if eat_from == nil then
        call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", ped, 4, g, -1, reach_x - 0.21, reach_y + 0.15, reach_z + 0.02, 0, 150, 250)
    end
    -- He bends forward a very little, spread over three joints of his back. A bit more only when his arm is too
    -- short: exactly as much as is missing (his body sways by itself).
    extra_bend = math.clamp(extra_bend + (far - (a + b - 0.018)) / 0.36 * math.min(1, dt * 14), 0, 0.16)
    local under = if #back_rest == 3 then seen(back_bones[1]) else nil
    if under and eat_from == nil then
        for n = 1, 3 do
            local bent = mul(from_game((if eat_from then -0.027 * math.max(0, 1 - (clock - eat_from) / 0.8) else -0.027) - extra_bend / 3, 0, 0), mul(under, back_rest[n])) -- (upright while he eats)
            set(back_bones[n + 1], mul(flip(under), bent))
            under = bent
        end
    end
    set(shoulder, mul(flip(collar), r_upper))
    set(elbow, mul(flip(r_upper), r_fore))
    set(wrist, mul(flip(r_fore), aim))
    local cx, cy, cz = where(ped, g, clavicle)
    if cx then
        local ux, uy, uz = sx + r_upper[1] * to_elbow[1] + r_upper[2] * to_elbow[2] + r_upper[3] * to_elbow[3],
            sy + r_upper[4] * to_elbow[1] + r_upper[5] * to_elbow[2] + r_upper[6] * to_elbow[3], sz + r_upper[7] * to_elbow[1] + r_upper[8] * to_elbow[2] + r_upper[9] * to_elbow[3]
        helpers_set(ped, g, { { m = collar, x = cx, y = cy, z = cz }, { m = r_upper, x = sx, y = sy, z = sz }, { m = r_fore, x = ux, y = uy, z = uz },
            { m = aim, x = ux + r_fore[1] * to_wrist[1] + r_fore[2] * to_wrist[2] + r_fore[3] * to_wrist[3], y = uy + r_fore[4] * to_wrist[1] + r_fore[5] * to_wrist[2] + r_fore[6] * to_wrist[3],
                z = uz + r_fore[7] * to_wrist[1] + r_fore[8] * to_wrist[2] + r_fore[9] * to_wrist[3] } }, ease)
    end
    -- (also while he eats: else the game folds it before his chest. It is his own while he walks.)
    local want_left = 1
    if eat_from then
        local oks, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
        want_left = if oks and type(speed) == "number" and (speed > 0.25 or seated(ped)) then 0 else 1
        walked_at = if oks and type(speed) == "number" and speed > 0.25 then clock else walked_at
    end
    left_now += (want_left - left_now) * math.min(1, dt * 5)
    for n, m in left do
        local x, y, z = to_vise(m)
        call("VISE::_PED_BONE_SET_ROTATION", "h,i32,f32,f32,f32,f32->b", ped, left_bones[n + 1], x, y, z, ease * left_now)
    end
    -- where the blade really is: the fillet only goes up when it lies under it, and rides on it
    local now = mul(hand, held)
    local bx, by, bz = hx - now[1] * 0.27 - now[3] * DEEP, hy - now[4] * 0.27 - now[6] * DEEP, hz - now[7] * 0.27 - now[9] * DEEP - GRATE
    blade_x, blade_y, blade_z = bx, by, bz
    -- the blade hides the flames behind it
    blade_rod = { a = { hx - now[1] * 0.19 - now[3] * DEEP, hy - now[4] * 0.19 - now[6] * DEEP, hz - now[7] * 0.19 - now[9] * DEEP },
        b = { hx - now[1] * 0.255 - now[3] * DEEP, hy - now[4] * 0.255 - now[6] * DEEP, hz - now[7] * 0.255 - now[9] * DEEP }, r = 0.045 }
    if p.turn then
        if p.turn <= clock and clock - p.turn < LIFT_S and #p.pose == 2 then
            -- lifting: it is fixed to the blade, so both go up as one
            local back_way = flip(now)
            if p.ride == nil then
                for n, e in { p.e or "", p.e2 or "" } do
                    local q = p.pose[n]
                    if e ~= "" then
                        local x, y, z = q[1] - hx, q[2] - hy, q[3] - hz
                        local lx, ly, lz = back_way[1] * x + back_way[2] * y + back_way[3] * z, back_way[4] * x + back_way[5] * y + back_way[6] * z,
                            back_way[7] * x + back_way[8] * y + back_way[9] * z
                        local ax2, ay2, az2 = to_game(mul(back_way, from_game(q[4], q[5], 0)))
                        call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH, e, tool, -1, lx, ly, lz, ax2, ay2, az2, false, false, false, false, 2)
                    end
                end
                local x, y, z = fx - hx, -hy, GRATE + p.carry - hz
                p.ride = { back_way[1] * x + back_way[2] * y + back_way[3] * z, back_way[4] * x + back_way[5] * y + back_way[6] * z,
                    back_way[7] * x + back_way[8] * y + back_way[9] * z }
            end
            -- where it is when it leaves the blade
            local r = p.ride :: { number }
            p.dx = hx + now[1] * r[1] + now[2] * r[2] + now[3] * r[3] - fx
            p.dy = hy + now[4] * r[1] + now[5] * r[2] + now[6] * r[3]
            p.carry = math.clamp(hz + now[7] * r[1] + now[8] * r[2] + now[9] * r[3] - GRATE, 0, 0.16)
            p.lean = slope_now
        elseif clock - p.turn < LIFT_S then -- (also while the blade is still on its way)
            -- the blade's tip pushes in under the near edge and lifts it, the far edge follows once the tip gets there
            local tip = by + 0.007
            local near = if tip > -0.045 then math.max(bz, 0) + (tip + 0.045) * slope_now + 0.003 else 0
            local distant = if tip > 0.02 then (math.max(bz, 0) + 0.002) * math.min(1, (tip - 0.02) / 0.02) else 0
            p.lean = math.clamp((near - distant) / 0.085, 0, 0.35)
            p.carry = math.clamp((near + distant) / 2, 0, 0.14)
        end
        local t = clock - p.go
        if p.turn > clock and ((t > 0.35 and bz < 0.019 and by > 0.02) or t > 0.8) then
            p.turn = clock
            log(string.format("under it after %.2f s: blade %.1f/%.1f/%.1f, fillet %.0f up %.1f lean %.2f", t, bx * 100, by * 100, bz * 100, fx * 100, p.carry * 100, p.lean))
        end
    end
    if gripped ~= way or shut < 1 then
        for _, b in GRIP do
            call("VISE::_PED_BONE_SET_ROTATION", "h,i32,f32,f32,f32,f32->b", ped, wrist + b[1], b[2], b[3], b[4], ease)
        end
        gripped = way
    end
    if held_way ~= way and eat_from == nil then
        held_way = way
        local ax, ay, az = to_game(held)
        call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH, tool, ped, wrist, HOLD_AT[1], HOLD_AT[2], HOLD_AT[3], ax, ay, az, false, false, false, false, 2)
    end
    if not shown and shut > 0.7 and eat_from == nil then
        shown = true
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", tool, true)
    end
    if clock >= told then
        told = clock + 2
        local off, bend = mul(flip(aim), hand), mul(flip(r_fore), aim)
        log(string.format("p%d blade %.1f/%.1f/%.1f, handle %.1f/%.1f/%.1f wanted %.1f/%.1f/%.1f, elbow %.0f/%.0f/%.0f swing %.0f wrung %.0f / %.0f, reach %.2f of %.2f bend %.2f, hand off %d, wrist %d deg, %s", chosen,
            bx * 100, by * 100, bz * 100, hx * 100, hy * 100, (hz - GRATE) * 100, reach_x * 100, reach_y * 100, (reach_z - GRATE) * 100,
            ex * 100, ey * 100, (ez - GRATE) * 100, math.deg(swivel), math.deg(up_twist), math.deg(hand_twist), far, a + b, extra_bend,
            math.deg(math.acos(math.clamp((off[1] + off[5] + off[9] - 1) / 2, -1, 1))),
            math.deg(math.acos(math.clamp((bend[1] + bend[5] + bend[9] - 1) / 2, -1, 1))), tostring(all)))
    end
end

local function turn(spins: number) -- 0 = not over, but off the grate
    local p = pieces[chosen]
    if p == nil or p.done or p.turn or clock - p.press < 0.6 then
        return
    end
    p.side = if spins == 0 then p.side else 3 - p.side
    p.turn, p.spins, p.go, p.carry, p.lean, p.out = math.huge, spins, clock, 0, 0, spins == 0
    p.dx, p.dy, p.ride, p.down = 0, 0, nil, false
    scene.turned = scene.turned or spins ~= 0
    log(string.format("piece %d turned (%s), sides %.1f / %.1f", chosen, if spins > 1 then "trick" elseif spins == 0 then "served" else "plain", p.heat[1], p.heat[2]))
end

-- the place of the buttons on the screen: right of the grate, or beside what he holds
local knobs_at: { number }? = nil
local knobs_seen, knobs_x = 1.0, nil :: number? -- (while he eats: how clear they are, and how far from his middle)
local function on_screen(e: string?, x: number, y: number, z: number): (number?, number)
    local ok, wx, wy, wz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, x, y, z)
    if ok and type(wx) == "number" then
        local ok2, seen = call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", wx, wy, wz, LO, HI)
        if ok2 and seen == true then
            return buffer.readf32(LO, 0), buffer.readf32(HI, 0)
        end
    end
    return nil, 0
end
local function place_knobs()
    if eat_from then
        -- beside him, at the height of his chest: right of everything of him, whatever side the camera looks from.
        -- Gone while he walks, back when he stands still.
        knobs_seen = math.clamp(knobs_seen + (if auto_at and not again then (if clock - auto_at < 0.4 then 0.08 else -0.15) elseif clock - walked_at > 0.35 or held_for > RING_FROM then 0.08 else -0.15), 0, 1)
        local ped = K.player()
        local mx, my = on_screen(ped, 0, 0, 0.28)
        knobs_at = nil
        if mx == nil then
            return
        end
        local far = on_screen(ped, eat_x, eat_y, eat_z) or mx
        for n = 0, 7 do
            far = math.max(far, on_screen(ped, 0.36 * math.cos(n * math.pi / 4), 0.36 * math.sin(n * math.pi / 4), 0.28) or mx)
        end
        local away = far - mx
        knobs_x = if knobs_x then knobs_x + (away - (knobs_x :: number)) * 0.15 else away -- (calm, though he sways)
        knobs_at = { mx + (knobs_x :: number), my }
        return
    end
    knobs_seen, knobs_x = 1, nil
    local x, y, z = 0.42, 0.0, GRATE + 0.10
    if choice == 0 then
        x, y, z = blade_x, blade_y, GRATE + math.max(blade_z, 0)
    end
    knobs_at = nil
    local ok, wx, wy, wz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", grill, x, y, z)
    if ok and type(wx) == "number" then
        local ok2, seen = call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", wx, wy, wz, LO, HI)
        if ok2 and seen == true then
            knobs_at = { buffer.readf32(LO, 0), buffer.readf32(HI, 0) }
        end
    end
end

-- what became of the six sides
local function count(): any
    local r = { green = 0, gold = 0, raw = 0, burnt = 0 }
    for _, p in pieces do
        for _, h in p.heat do
            local k = if h >= BURNT then "burnt" elseif h >= GREEN and h < GREEN_END then "green" elseif h >= GOLD then "gold" else "raw"
            r[k] += 1
        end
    end
    log(string.format("served: %d perfect, %d good, %d raw, %d burnt", r.green, r.gold, r.raw, r.burnt))
    return r
end

local HOLD = {} :: { number }
for _, n in { "INPUT_MOVE_LR", "INPUT_MOVE_UD", "INPUT_JUMP", "INPUT_DUCK", "INPUT_COVER", "INPUT_ENTER", "INPUT_RELOAD", "INPUT_SPRINT",
    "INPUT_MELEE_ATTACK_LIGHT", "INPUT_MELEE_ATTACK_HEAVY" } do
    HOLD[#HOLD + 1] = vise.joaat(n) :: number
end

-- He stands at the grill, and there he stays.
local function stays(ped: string): boolean
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    local okh, turn = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if not ok or type(x) ~= "number" or not okh or type(turn) ~= "number" or clock - scene_start < 0.6 then
        return true
    end
    if home.x == nil then
        home.x, home.y, home.z, home.turn = x, y, z, turn
        return true
    end
    -- the button of "Sit" is held: whatever that starts is stopped at once, before he makes a step
    local pad = vise.input
    local now = pad.pad_is_down("TRIANGLE") or pad.is_down("E") or pad.is_down("F")
    seats.held = if now then seats.held + (clock - (seats.last or clock)) else 0
    seats.last = clock
    if seats.held > 0.25 then
        seats.until_ = clock + 1.2
    end
    local far = math.sqrt((x - home.x) ^ 2 + (y - home.y) ^ 2)
    local off = math.abs(math.atan2(math.sin(turn - home.turn), math.cos(turn - home.turn)))
    local moved = far > 0.06 or off > 0.12 or seated(ped)
    if far > 3 then
        log("he is far away from the grill")
        return false
    end
    if moved or (clock < seats.until_ and clock - (seats.cleared or -9) > 0.08) then
        seats.cleared = clock
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
        call("PED::SET_PED_CAN_PLAY_AMBIENT_ANIMS", "h,b->", ped, false)
        call("PED::SET_PED_CAN_PLAY_AMBIENT_BASE_ANIMS", "h,b->", ped, false)
        if moved then
            if clock - (seats.counted or -9) > 1 then
                seats.stopped = (seats.stopped or 0) + 1
                log(string.format("he wanted to go: %.0f cm, %.0f degrees, button held %.2f s", far * 100, math.deg(off), seats.held))
            end
            seats.counted = clock
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, home.x, home.y, home.z, false, false, false, 0.0)
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, home.turn)
        end
    end
    return true
end

-- The last one stays on the spatula until the player says what becomes of it (if there is anything to choose)
local function waits(p: Piece, quiet: boolean): boolean
    if choice == 1 or choice == 2 then
        return false
    end
    if choice == nil then
        for _, q in pieces do
            if q ~= p and not q.done then
                return false
            end
        end
        local r = count()
        if r.raw >= 4 or not K.may_eat(r) then
            choice = 2
            return false
        end
        choice, chosen_at = 0, clock
        local ped = K.player()
        if ped then
            new_burger(ped) -- (ready at once if he wants one)
        end
        log("on the spatula: eat it or put it away?")
    end
    local pad = vise.input
    if quiet or clock - chosen_at < 0.3 then
        return true
    end
    if pad.pad_just_pressed("CROSS") or pad.just_pressed(K.turn_key()) or pad.just_pressed("ENTER") then
        choice = 1
    elseif pad.pad_just_pressed("CIRCLE") or pad.just_pressed("BACKSPACE") then
        choice = 2
    end
    return choice == 0
end

-- Once per tick. nil = goes on; "failed" = it can't be shown here; "hurt" = somebody attacks him; else the result.
-- He takes a fish out of his basket and eats it, without a grill
function scene.meal(ped: string)
    if on then
        stop("again")
    end
    on, cooking, chosen, started, ready_at, end_at = true, false, 1, clock, 0, 0
    life = K.health(ped)
    reach_x, reach_y, reach_z, roll_now, slope_now, swivel, shut = 0.25, 0.26, 0.1, 0, 0.12, 0.35, 0
    still_for, blade_z, held_way, tool_req = 0, 0, 0, 0
    to_elbow, to_wrist, left, shown, last_aim = {}, {}, {}, false, {}
    to_x, to_z = table.clone(HOLD_X), table.clone(HOLD_Z)
    back_rest, extra_bend = {}, 0
    helper_step, free_feet, left_now, walked_at, meal = 0, true, 1, -9, true
    knobs_seen = 0
    grill = ped -- (everything is seen from himself)
    pieces = { { req = 0, e = nil, req2 = 0, e2 = nil, burn = { -1, -1 }, heat = { 0, 0 }, side = 1, turn = nil, spins = 1, flare = 0, sx = nil, sy = 0, wait = 0, go = 0, carry = 0, press = -9, seen = false, lean = 0, pose = {}, ride = nil, dx = 0, dy = 0, down = false, done = true } }
    busy_until = clock + 0.1
    log("a fish from the basket")
end
-- the buttons can't be shown (frame generation): he eats it up by himself
function scene.alone()
    if auto_at == nil and bites < BITES then
        auto_at = clock
        log("nothing can be shown, he eats it up by himself")
    end
end
-- he went away with his burger, the grill is closed
function scene.leave()
    fire.stop()
end
scene.side, scene.ahead = -ASIDE, AHEAD -- where he stands
function scene.update(dt: number, ped: string, quiet: boolean): any
    clock += dt
    if not on then
        return "failed"
    end
    local i = vise.input
    if not free_feet and (grill == nil or not there(grill)) then
        stop("the grill is gone")
        return "failed"
    end
    local hp = K.health(ped)
    if hp and life and hp < life - 1 then
        stop("he was hurt")
        return "hurt"
    end
    for n, c in HOLD do
        if free_feet and n <= 2 and not (meal and helper_step < 6 and clock - started < 4) then
            continue -- (he walks; only while his arm is measured he stands still)
        end
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, true)
    end
    if not free_feet then
        if cooking then
        end
        if cooking and not stays(ped) then
            stop("he left")
            return "left"
        end
        if cooking then
            calm.update(ped, dt)
        end
    end
    local ready = true
    for n, p in pieces do
        if p.e == nil and not p.done then
            local state, e = created(p.req)
            if state == 1 and clock - started < 15 then
                ready = false
            elseif e == nil then
                p.req = 0
                log(string.format("fillet %d did not come (%d)", n, state))
                stop("no fillet")
                return "failed"
            else
                p.e = e
                call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", e, false, false)
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, false) -- until it lies on the grate
                log(string.format("fillet %d is there", n))
            end
        end
    end
    if tool == nil and tool_req ~= 0 then
        local state, e = created(tool_req)
        if state == 1 and clock - started < 15 then
            ready = false
        else
            tool_req, tool = 0, e
            if e then
                call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", e, false, false)
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, false) -- until he holds it
            end
            log("spatula " .. tostring(e ~= nil))
        end
    end
    for _, p in pieces do
        if p.e2 == nil and p.req2 ~= 0 then
            local state, e = created(p.req2)
            if state == 1 and clock - started < 15 then
                ready = false
            else
                p.req2, p.e2 = 0, e
                if e then
                    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", e, false, false)
                    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, false)
                end
            end
        end
    end
    if not ready then
        return nil
    end
    if eat_from then
        if eat_update(ped, quiet, dt) then
            stop("eaten")
            return "over"
        end
    elseif tool == nil and not meal then
        stop("no spatula")
        return "failed"
    end
    if not cooking and not meal and clock >= busy_until and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", FILLET, LO, HI) then
        low, high = buffer.readf32(LO, 8), buffer.readf32(HI, 8)
        two_halves = math.abs(low + high) > 0.006 and pieces[1].e2 ~= nil
        log(string.format("fillet z %.3f to %.3f", low, high))
        if not two_halves then -- (a whole piece: the second one would sit inside the first)
            for _, p in pieces do
                remove(p.e2)
                p.e2 = nil
            end
        end
    end
    if not cooking and clock >= busy_until then
        cooking = true
        if not meal and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", SPATULA, LO, HI) then
            log(string.format("spatula y %.3f to %.3f, z %.3f to %.3f", buffer.readf32(LO, 4), buffer.readf32(HI, 4), buffer.readf32(LO, 8), buffer.readf32(HI, 8)))
            DEEP = math.clamp(-buffer.readf32(LO, 8), 0, 0.09)
        end
        local ok, h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
        -- he stands before the grill, a little to the left: so his right arm reaches all three without crossing his chest
        local okp, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        local okt, sx, sy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", grill, -ASIDE, -AHEAD, 0)
        if not meal and okp and okt and type(px) == "number" and type(sx) == "number" then
            log(string.format("he stood %d cm off", math.sqrt((px - sx) ^ 2 + (py - sy) ^ 2) * 100))
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, sx, sy, pz, false, false, false, 0.0)
            local okh, gh = call("ENTITY::GET_ENTITY_HEADING", "h->f32", grill)
            if okh and type(gh) == "number" then
                call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, gh)
            end
        end
        -- the game shall not mix in movements of its own
        call("PED::SET_PED_CAN_PLAY_AMBIENT_ANIMS", "h,b->", ped, false)
        call("PED::SET_PED_CAN_PLAY_AMBIENT_BASE_ANIMS", "h,b->", ped, false)
        scene_start, held_way = clock, 0
        wrist, elbow = -1, -1
        local okw, w0 = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, HAND2)
        local oke, e0 = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, ELBOW)
        if okw and type(w0) == "number" and w0 > 0 then
            wrist = w0
            elbow = if oke and type(e0) == "number" and e0 > 0 then e0 else w0 - 1
            local okc, c0 = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, signed("skel_r_clavicle"))
            local oku, u0 = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, signed("skel_r_upperarm"))
            clavicle = if okc and type(c0) == "number" then c0 else -1
            for n, name in { "skel_l_clavicle", "skel_l_upperarm", "skel_l_forearm", "skel_l_hand" } do
                local okl, l0 = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, signed(name))
                left_bones[n] = if okl and type(l0) == "number" then l0 else -1
            end
            for n, name in { "skel_spine0", "skel_spine1", "skel_spine2", "skel_spine3" } do
                local okl, l0 = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, signed(name))
                back_bones[n] = if okl and type(l0) == "number" then l0 else -1
            end
            shoulder = if oku and type(u0) == "number" then u0 else -1
        end
        -- can VISE move his bones here? Without that there is no scene (the mod then grills the old way)
        local can, yes = false, false
        if wrist > 0 and shoulder > 0 and clavicle > 0 then
            can, yes = call("VISE::_PED_BONE_SET_ROTATION", "h,i32,f32,f32,f32,f32->b", ped, wrist + GRIP[1][1], GRIP[1][2], GRIP[1][3], GRIP[1][4], 0.0)
        end
        if not can or yes ~= true then
            gripped = 1
            stop("his arm can't be moved")
            return "failed"
        end
        local ok0, ox, oy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", grill, 0, 0, 0)
        local ok1, qx, qy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", grill, 1, 0, 0)
        if ok0 and ok1 and type(ox) == "number" and type(qx) == "number" then
            turn_grill = math.atan2(qy - oy, qx - ox)
        end
        if meal then
            eat_start(ped)
            return nil
        end
        fire.start(grill, 2)
        K.ready()
        log(string.format("wrist %d elbow %d grill turned %.2f", wrist, elbow, turn_grill))
        local okb, bone = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, HAND)
        hand_bone = if okb and type(bone) == "number" then bone else -1
        if hand_bone < 0 then
            okb, bone = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, HAND2)
            hand_bone = if okb and type(bone) == "number" then bone else -1
            log("no ph_r_hand")
        end
        log(string.format("hand bone %d, halves %s", hand_bone, tostring(two_halves)))
    end

    if not cooking then
        return nil -- (he is still on his way to the grill)
    end
    if meal then
        arm(ped, dt)
        place_knobs()
        return nil
    end
    -- the sticks of the controller, or the keys
    local at_work = pieces[chosen]
    local free = at_work.turn == nil and clock - at_work.press > 0.8
    local pad = vise.input
    local x = pad.pad_axis("LX")
    local move = if pad.just_pressed("RIGHT") or pad.just_pressed("D") then 1 elseif pad.just_pressed("LEFT") or pad.just_pressed("A") then -1 else 0
    if math.abs(x) < 0.3 then
        stick_free = true
    elseif stick_free and math.abs(x) > 0.55 then
        stick_free, move = false, if x > 0 then 1 else -1
    end
    if quiet then
        move = 0
    end
    if move ~= 0 and free then
        local n = chosen + move
        while pieces[n] and pieces[n].done do
            n += move
        end
        chosen = if pieces[n] then n else chosen
    end
    if quiet or eat_from or choice or clock - scene_start < 1 then
        -- (a menu or the phone is open, or he has only just taken the spatula)
    elseif pad.pad_just_pressed("CROSS") or pad.just_pressed(K.turn_key()) or pad.just_pressed("ENTER") then
        turn(1)
    elseif pad.pad_just_pressed("TRIANGLE") or pad.just_pressed("UP") or pad.just_pressed("W") then
        turn(3)
    elseif pad.pad_just_pressed("SQUARE") or pad.just_pressed("DOWN") or pad.just_pressed("S") then
        local p = pieces[chosen]
        if not p.done and p.turn == nil and clock - p.press > 0.8 then
            p.press = clock
        end
    elseif pad.pad_just_pressed("CIRCLE") or pad.just_pressed("BACKSPACE") then
        if scene.turned then
            turn(0)
        else
            scene.off_since = clock -- (let go: served; held: he stops)
        end
    end
    if scene.off_since then
        if quiet or scene.turned then
            scene.off_since = nil
        elseif not (pad.pad_is_down("CIRCLE") or pad.is_down("BACKSPACE")) then
            scene.off_since = nil
            turn(0)
        elseif clock - scene.off_since >= RING_FROM + RING_S then
            scene.off_since = nil
            log("stopped by hand, nothing was turned yet")
            return "stopped"
        end
    end
    -- nobody there any more: all three black on one side for a while
    local black, left_there = 0, 0
    for n, p in pieces do
        if p.out and not p.done and p.turn and clock - p.turn > LIFT_S + 0.4 and not waits(p, quiet) then
            -- it is off the grate: the next one
            remove(p.e)
            remove(p.e2)
            p.e, p.e2, p.req, p.req2, p.turn, p.ride, p.done = nil, nil, 0, 0, nil, nil, true
            for _, m in { n + 1, n + 2, n - 1, n - 2 } do
                if chosen == n and pieces[m] and not pieces[m].done then
                    chosen = m
                end
            end
        end
        if not p.done then
            left_there += 1
            black += if p.heat[p.side] >= FULL and p.turn == nil then 1 else 0
        end
    end
    if left_there == 0 and end_at == 0 and eat_from == nil then
        end_at = clock
    end
    ready_at = if black > 0 and black == left_there then ready_at + dt else 0
    if (end_at > 0 and clock - end_at > 0.5) or ready_at > 12 then
        local r = count()
        if end_at > 0 and choice == 1 then -- now he eats one
            end_at = 0
            eat_start(ped)
            return r
        end
        stop(if end_at > 0 then "served" else "all burnt")
        return r
    end
    for n, p in pieces do
        if clock - p.press > 0.3 and clock - dt - p.press <= 0.3 then
            p.heat[p.side] = math.min(p.heat[p.side] + 3, FULL) -- (when the blade touches it)
            fire.flare((n - 2) * GAP, 0)
        end
        if p.turn == nil and not p.done then
            -- one after the other: each fillet starts three seconds after the one to its left
            if p.wait > 0 then
                p.wait -= dt
            else
                p.heat[p.side] = math.min(p.heat[p.side] + dt, FULL)
            end
        end
        put(p, n)
        browning(p)
    end
    arm(ped, dt)
    local food, rods = {}, {}
    for n, p in pieces do
        local x, up = (n - 2) * GAP, 0.0
        if p.turn and p.turn <= clock then
            local t = clock - p.turn
            up = if t < LIFT_S then p.carry else 0.08 + (if p.spins > 1 then 0.16 else 0)
        elseif p.turn then
            up = p.carry
        end
        local z = if p.done then -9 else GRATE + 0.022 + up
        food[n] = { x = x, y = 0, z = z, heat = p.heat[p.side], on = p.turn == nil and not p.done }
        rods[n] = { a = { x - 0.015, 0, z }, b = { x + 0.015, 0, z }, r = 0.036 }
    end
    if blade_rod then
        rods[#rods + 1] = blade_rod
    end
    FK.clock = clock
    fire.update(GRATE, ped, food, rods)
    place_knobs()
    return nil
end

local T = K.text
local function text(x: number, y: number, s: string, px: number, r: number, g: number, b: number, a: number, align: number)
    if vise.ui.draw_text_px then
        T.px(vise.ui, x + 1.5, y + 1.5, s, px, 0, 0, 0, 0.9 * a, 1, align)
        T.px(vise.ui, x, y, s, px, r, g, b, a, 1, align)
    else
        vise.ui.draw_text(x, y, s, r, g, b, a)
    end
end
-- the buttons, from the top down: what it does, PlayStation (a picture or a mark, see Draw.knob), Xbox, key
local CROSS, CIRCLE = "Patasnijak_FishBasket_cross.png", "Patasnijak_FishBasket_circle.png"
local ROWS = {
    { "turn_label", CROSS, "A", "" }, { "grill_press", "square", "X", "down" },
    { "grill_trick", "tri", "Y", "up" }, { "grill_serve", CIRCLE, "B", "Backspace" },
}
local CHOICE_ROWS = { { "grill_eat", CROSS, "A", "" }, { "grill_basket", CIRCLE, "B", "Backspace" } }
local EAT_ROWS = { { "grill_bite", "R1", "RB", "" }, { "grill_pack", CIRCLE, "B", "Backspace" } }
local AGAIN_ROWS = { { "grill_again", "R1", "RB", "" }, { "grill_pack", CIRCLE, "B", "Backspace" } }
local rows_of, rows_since = nil :: any, 0.0
local drawn_at = -9.0

function scene.draw(w: number, h: number)
    if not on or not cooking or w <= 0 or h <= 0 then
        return
    end
    drawn_at = clock
    if not meal then
        fire.draw(w, h)
    end
    local seen = math.clamp((clock - scene_start - 0.4) / 0.4, 0, 1)
    if seen <= 0 then
        return
    end
    -- Three fish at the bottom, in the order of the fillets on the grate. A fish fills from its
    -- tail to its head: lower half = the side over the fire, upper half = the side that looks up.
    local rect = vise.ui.draw_rect
    local bw, fh, gap = h * 0.32, h * 0.12, h * 0.035
    local left, base = (w - bw * 3 - gap * 2) / 2, h * 0.80
    local gauge = K.gauge() and eat_from == nil
    if gauge then
        rect(left - gap, base - h * 0.012, bw * 3 + gap * 4, fh + h * 0.052, 0.03, 0.03, 0.04, 0.5 * seen, h * 0.022)
    end
    for n, p in if gauge then pieces else {} do
        local big = n == chosen and not p.done
        local a = (if p.done then 0.4 elseif big then 1 else 0.7) * seen
        local x = left + (n - 1) * (bw + gap)
        local down = p.heat[p.side]
        -- The side over the fire stays brown: only when he turns it (or takes it off) he sees how it became.
        local hidden = not p.done and not p.out
        local other = p.heat[3 - p.side] -- the one he has turned up
        local burning = hidden and down >= BURNT
        local perfect = other >= GREEN and other < GREEN_END
        local good = not perfect and other >= GOLD and other < BURNT
        local function part(from: number, to: number, y: number, ph: number, r: number, g: number, b: number)
            if to > from then
                vise.ui.push_clip_rect(x + bw * from, y, bw * (to - from), ph)
                vise.ui.draw_image(FISH, x, base, bw, fh, r, g, b, a)
                vise.ui.pop_clip_rect()
            end
        end
        part(0, 1, base, fh, 0.36, 0.36, 0.40)
        part(GOLD / FULL, GREEN / FULL, base, fh, 0.66, 0.50, 0.14) -- good
        part(GREEN / FULL, GREEN_END / FULL, base, fh, 0.20, 0.64, 0.28) -- perfect
        part(GREEN_END / FULL, BURNT / FULL, base, fh, 0.66, 0.50, 0.14) -- good
        for half = 0, 1 do
            local v = if half == 1 then down else p.heat[3 - p.side]
            local r, g, b = 0.95, 0.60, 0.54
            if half == 1 and hidden and v > 0 then
                r, g, b = 0.58, 0.36, 0.20
            elseif v >= BURNT then
                r, g, b = 0.80, 0.17, 0.10
            elseif v >= GREEN and v < GREEN_END then
                r, g, b = 0.36, 0.92, 0.42
            elseif v >= GOLD then
                r, g, b = 1, 0.76, 0.20
            end
            part(0, v / FULL, base + half * fh / 2, fh / 2, r, g, b)
        end
        rect(x + bw * 0.17, base + fh / 2 - h * 0.0007, bw * 0.79, h * 0.0014, 0, 0, 0, 0.35 * a, 0)
        vise.ui.draw_image(EDGE, x, base, bw, fh, 1, 1, 1, (if big then 1 else 0.35) * seen)
        local r, g, b = 0.8, 0.8, 0.8
        if burning then
            r, g, b = 1, 0.35, 0.28
        elseif perfect then
            r, g, b = 0.45, 1, 0.5
        elseif good then
            r, g, b = 1, 0.82, 0.3
        end
        local dim = if big then 1 else 0.75
        local word = if burning then "grill_burning" elseif perfect then "grill_perfect" elseif good then "grill_good" elseif other >= BURNT then "grill_burnt" else "grill_raw"
        if p.done then -- off the grate: how it became
            local low_one, high_one = math.min(p.heat[1], p.heat[2]), math.max(p.heat[1], p.heat[2])
            word = if high_one >= BURNT then "grill_burnt" elseif low_one < GOLD then "grill_raw" elseif low_one >= GREEN and high_one < GREEN_END then "grill_perfect" else "grill_good"
            dim, r, g, b = 1, 0.85, 0.85, 0.85
            if word == "grill_burnt" then
                r, g, b = 1, 0.35, 0.28
            elseif word == "grill_perfect" then
                r, g, b = 0.45, 1, 0.5
            elseif word == "grill_good" then
                r, g, b = 1, 0.82, 0.3
            end
        end
        text(x + bw / 2, base + fh + h * 0.004, K.tr(word),
            h * 0.02, r * dim, g * dim, b * dim, seen, 1)
    end
    -- The buttons, the same as everywhere in the mod: right of the grate, or beside what he holds.
    local rows = if again then AGAIN_ROWS elseif eat_from then EAT_ROWS elseif choice == 0 then CHOICE_ROWS else ROWS
    if rows ~= rows_of then
        rows_of, rows_since = rows, clock
    end
    local ask = rows ~= ROWS
    local a = math.min(1, (clock - rows_since) / 0.25) * seen
    if eat_from then
        a *= knobs_seen
    end
    local size, px, step = h * 0.046 * (0.7 + 0.3 * a), h * 0.024, h * (if eat_from then 0.064 else 0.055)
    if ask then
        size *= 1 + 0.05 * math.sin((clock - rows_since) * 5)
    end
    local pad = T.pad(vise.input)
    local look = if not pad then 4 elseif T.xbox(vise.input) then 3 else 2
    local at = knobs_at
    local x = if at then at[1] * w + (if eat_from then h * 0.05 elseif ask then h * 0.06 else 0) else w * 0.72
    local y = if at then at[2] * h else h * 0.5
    local tall = step * (#rows - 1)
    x = math.clamp(x, h * 0.05, w - h * 0.38)
    y = math.clamp(y - tall / 2, h * 0.06, (if gauge then base - h * 0.06 else h * 0.94) - tall)
    for _, row in rows do
        local mark = row[look]
        if mark == "" then
            mark = T.key_label(if eat_from then K.bite_key() else K.turn_key(), T.lang or "en")
        end
        local stops = row == ROWS[4] and not scene.turned
        if row == EAT_ROWS[1] or stops then
            -- can be held: a grey ring around it, like the game's own buttons (measured); it fills with white
            local function disc(d: number, c: number)
                vise.ui.draw_rect(x - d / 2, y - d / 2, d, d, c, c, c, a, d / 2)
            end
            local full = if stops then (if scene.off_since then math.clamp((clock - scene.off_since - RING_FROM) / RING_S, 0, 1) else 0) elseif auto_at then 1 else math.clamp((held_for - RING_FROM) / RING_S, 0, 1)
            local long = if #mark > 2 then math.max(0, #mark * px * 0.6 + px - size) else 0 -- (a long key of the keyboard: a frame instead of a ring)
            if long == 0 then
                disc(size * 1.31, 0.03)
                disc(size * 1.27, 0.45)
            else
                local wd, hd = size * 1.27 + long, size * 1.13
                local left = x - size * 0.635
                vise.ui.draw_rect(left - size * 0.02, y - hd / 2 - size * 0.02, wd + size * 0.04, hd + size * 0.04, 0.03, 0.03, 0.03, a, hd * 0.32)
                vise.ui.draw_rect(left, y - hd / 2, wd, hd, 0.45, 0.45, 0.45, a, hd * 0.3)
                if full > 0 then
                    vise.ui.push_clip_rect(left, y - hd / 2, wd * full, hd)
                    vise.ui.draw_rect(left, y - hd / 2, wd, hd, 0.96, 0.96, 0.96, a, hd * 0.3)
                    vise.ui.pop_clip_rect()
                end
            end
            if long > 0 then
                -- (done)
            elseif full >= 1 then
                disc(size * 1.27, 0.96)
            elseif full > 0 then
                local r0, parts = size * 0.56, 72
                for n = 1, math.ceil(full * parts) do
                    local b0, b1 = (n - 1) / parts * 2 * math.pi, math.min((n + 0.4) / parts, full) * 2 * math.pi
                    vise.ui.draw_line(x + r0 * math.sin(b0), y - r0 * math.cos(b0), x + r0 * math.sin(b1), y - r0 * math.cos(b1), 0.96, 0.96, 0.96, a, size * 0.15)
                end
            end
        end
        local more = K.knob(mark, x, y, size, a, px)
        text(x + size * (if eat_from then 0.84 else 0.68) + more, y - px * 0.6, K.tr(if stops then "grill_serve_stop" else row[1]), px, 1, 1, 1, a, 0)
        y += step
    end
end

function scene.stop()
    stop("the mod")
end
function scene.running(): boolean
    return on
end
-- is it on the screen? (next to frame generation VISE can't draw: then the mod writes the keys at the bottom)
function scene.drawn(): boolean
    return clock - drawn_at < 1
end

return scene
end

-- ---------------------------------------------------------------------------
-- "Call a fish buyer": a little stand with its keeper, for one deal
-- ---------------------------------------------------------------------------
-- model, metres to his right, metres behind the counter, height on the table (nil = on the ground), turn (a fish, degrees)
local STAND: { { any } } = {
    { "prop_am_stall_empty_02b", 0.0, 0.0 }, -- the table, always the first
    { "prop_am_parasol_08a", 0.65, 0.78 }, -- (2 m across: needs little room)
    { "prop_am_lobster_boxes_01a", -0.95, -0.65 }, { "prop_am_lobster_boxes_02a", 0.8, -0.65 }, { "prop_am_fishing_bucket_01a", -0.95, 0.6 },
    { "prop_am_crate_plastic_02a", -0.85, 0.0, 0.90 }, { "prop_am_chopping_board_01a", 0.85, -0.05, 0.90 },
    -- two red snappers, and a yellowtail snapper on the board (a mahi-mahi and a snook do not lie flat)
    { "0x150551C453EA7AF1", -0.30, 0.0, 0.90, 12 }, { "0x150551C453EA7AF1", 0.20, 0.0, 0.90, 12 }, { "0x16F688DD327AB1AF", 0.85, -0.05, 0.92, 85 }, -- vise-validate: model-hash
}
local KEEPER, KEEPER_BACK = "s_m_x_aa_shopkeeperseafoodvendor_00", 0.74 -- so far behind the counter
local STAND_AWAY = 2.8 -- the counter from Jason, metres
type StandPart = { name: string, req: number, e: string?, person: boolean, fish: boolean, high: number?, turn: number, x: number, y: number, laid: number?, still: boolean?, tries: number, kills: number?, looks: number?, was: { [number]: { number } }?, thick: number?, done: boolean? }
function Grill.stand(K: any): any
    local call, log = K.call, K.log
    local st: any = { parts = {} :: { StandPart }, shop = nil, since = 0.0, leaves = nil :: number?, x = 0.0, y = 0.0, z = 0.0, jx = 0.0, jy = 0.0 }
    local A, B = buffer.create(16), buffer.create(16)

    local function valid(h: any): boolean
        return type(h) == "string" and #h == 16 and vise.native.handle_valid(h)
    end
    local function there(e: string?): boolean
        if e == nil then
            return false
        end
        local ok, yes = call("ENTITY::DOES_ENTITY_EXIST", "h->b", e)
        return ok and yes == true
    end
    local function look(e: string, axis: number) -- this side of it looks at the customer
        local ok, ex, ey = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
        if not ok or type(ex) ~= "number" then
            return
        end
        local dx, dy = st.look_x, st.look_y
        local base, best, best_h = math.atan2(-dx, dy), -math.huge, 0.0
        for _, h in { base, -base, base + math.pi, math.pi - base } do
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, h)
            local ok2, ox, oy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, axis, 0)
            if ok2 and type(ox) == "number" and (ox - ex) * dx + (oy - ey) * dy > best then
                best, best_h = (ox - ex) * dx + (oy - ey) * dy, h
            end
        end
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, best_h)
    end
    -- what came is taken away, what is still on its way as well
    function st.clear()
        for _, p in st.parts do
            if p.e == nil and p.req ~= 0 then
                local ok, state, e = call("VISE::_CREATE_RESULT", "u32->i32,h", p.req)
                if ok and state == 2 and valid(e) then
                    p.e = e
                end
                call("VISE::_CREATE_RELEASE", "u32->", p.req)
                p.req = 0
            end
            local e = p.e
            if e and p.fish then
                K.mark(e, true)
            end
            if e and there(e) then
                call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
                call(if p.person or p.fish then "ENTITY::DELETE_ENTITY" else "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(e))
            end
        end
        st.parts, st.leaves = {}, nil
        if st.shop then
            K.remove(st.shop)
            st.shop = nil
        end
    end
    local function ask(s: { any }, z: number)
        local b = st.base -- a place at the counter, one metre to the right, one metre on
        local x, y = b[1] + b[3] * s[2] + b[5] * s[3], b[2] + b[4] * s[2] + b[6] * s[3]
        local fish = string.sub(s[1], 1, 2) == "0x"
        local person = s[1] == KEEPER
        local ok, req
        if fish or person then
            ok, req = call("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", if fish then s[1] else vise.mm3_64(s[1]), x, y, z, 0.0)
        else
            ok, req = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", vise.mm3_64(s[1]), x, y, z, false)
        end
        if ok and type(req) == "number" and req ~= 0 then
            table.insert(st.parts, { name = s[1], req = req, e = nil, person = person, fish = fish, high = s[4], turn = s[5] or 90, x = x, y = y, tries = 0 })
        else
            log("stand: " .. s[1] .. " not accepted: " .. tostring(req))
        end
    end
    -- a place seen from Jason: so far to the right, so far on, when he looks this much to the right
    local function from(ped: string, turn: number, right: number, on: number, up: number): (number?, number, number)
        local c, s = math.cos(turn), math.sin(turn)
        local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, right * c + on * s, on * c - right * s, up)
        return if ok and type(x) == "number" then x else nil, y, z
    end
    -- Is there room for it? Firm, level ground below all of it, and no wall, car or tree in it (1 = world, 2 = cars, 16 = objects).
    -- Straight ahead first, then to the sides and behind him. Says what is wrong if there is none.
    local SOLID = 1 + 2 + 16
    local function fits(ped: string, turn: number): string? -- nil = yes
        local function line(r1: number, o1: number, r2: number, o2: number, up: number): boolean
            local x, y, z = from(ped, turn, r1, o1, up)
            local x2, y2, z2 = from(ped, turn, r2, o2, up)
            return x ~= nil and x2 ~= nil and (K.hit(x, y, z, x2, y2, z2, SOLID, ped)) == true
        end
        local A1, A2, W = STAND_AWAY - 0.9, STAND_AWAY + 1.2, 1.35
        for _, up in { -0.45, 0.5 } do -- (knee and head)
            if line(0, 0, 0, A2, up) or line(-W, A1, -W, A2, up) or line(W, A1, W, A2, up) or line(-W, A1, W, A1, up) or line(-W, A2, W, A2, up)
                or line(-W, STAND_AWAY, W, STAND_AWAY, up) or line(-W, A1, W, A2, up) or line(W, A1, -W, A2, up) then
                return "stand_no_space"
            end
        end
        if line(-0.4, STAND_AWAY + 0.78, 1.7, STAND_AWAY + 0.78, 1.15) then -- (the parasol)
            return "stand_no_space"
        end
        for _, p in { { 0, STAND_AWAY }, { -W, A1 }, { W, A1 }, { -W, A2 }, { W, A2 } } do
            local x, y, z = from(ped, turn, p[1], p[2], 0)
            if x then
                local ground, high = K.below(x, y, z + 0.3, z - 2.2, SOLID, ped)
                if not ground or type(high) ~= "number" or math.abs(high - (z - 1)) > 0.45 then
                    return "stand_no_room"
                end
            end
        end
        return nil
    end
    function st.room(ped: string): number?
        if K.indoors(ped) then
            log("stand: indoors, he does not come")
            K.say(K.tr("stand_indoors"))
            return nil
        end
        if K.on_boat(ped) then
            log("stand: on a boat, he does not come")
            K.say(K.tr("stand_no_room"))
            return nil
        end
        local x, y, z = from(ped, 0, 0, 0, 0)
        if x == nil or not K.below(x, y, z, z - 2.2, SOLID, ped) then
            log("stand: the ground can't be measured here")
            return 0
        end
        local why: string? = nil
        for _, turn in { 0, 40, -40, 80, -80, 130, -130, 180 } do
            local no = fits(ped, math.rad(turn))
            if no == nil then
                log("stand: room for it at " .. turn .. " degrees")
                return math.rad(turn)
            end
            why = why or no
        end
        log("stand: no room for it: " .. tostring(why))
        K.say(K.tr(why or "stand_no_space"))
        return nil
    end
    function st.come(ped: string): boolean
        st.clear()
        local turn = st.room(ped)
        if turn == nil then
            return false
        end
        local function at(right: number, on: number): (number?, number, number)
            return from(ped, turn, right, on, -0.95)
        end
        local x, y, z = at(0, STAND_AWAY)
        local rx, ry = at(1, STAND_AWAY)
        local ax, ay = at(0, STAND_AWAY + 1)
        if x == nil or rx == nil or ax == nil then
            return false
        end
        st.base = { x, y, rx - x, ry - y, ax - x, ay - y }
        st.x, st.y, st.z, st.look_x, st.look_y, st.since, st.table_z, st.shown, st.manned, st.spoken = x, y, z, x - ax, y - ay, K.clock(), nil, false, false, nil
        for _, s in STAND do -- (what lies on the table comes later, and so does he)
            if s[4] == nil then
                ask(s, z + 0.05)
            end
        end
        -- the button at the customer's side of the counter
        st.shop = { name = K.tr("stand_name"), kind = "sell", x = x + st.look_x * 0.5, y = y + st.look_y * 0.5, z = z + 0.95, prompt = nil, temp = true, factor = K.factor,
            quiet = true } -- (no button: he is spoken to like anybody who sells. Without that in VISE the button comes after all)
        K.add(st.shop)
        log("stand: called")
        if vise.storage.get("stand_hint") == nil then
            vise.storage.set("stand_hint", "1")
            K.say(K.tr("stand_hint"))
        end
        return true
    end
    -- a fish on the table, flat on its side. Once, and then it is not touched any more (as on the grill of 1.5):
    -- laid down again after its death it may go limp. (The game wants radians here, not degrees)
    local function lay(p: StandPart, table_: string)
        local ok, x, y = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", table_, p.x, p.y, st.table_z)
        -- it lies on its side: its back half a thickness above the wood (its height in the list + what it measures)
        if p.thick == nil then
            p.thick = 0.11
            if call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", p.name, A, B) then
                local x1, x2 = buffer.readf32(A, 0), buffer.readf32(B, 0)
                local half = math.max(-x1, x2)
                if half > 0.03 and half < 0.25 then
                    p.thick = math.clamp(half, 0.08, 0.16)
                end
                log(string.format("stand: fish x %.2f to %.2f, y %.2f to %.2f, z %.2f to %.2f: %.2f above the table", x1, x2, buffer.readf32(A, 4), buffer.readf32(B, 4), buffer.readf32(A, 8), buffer.readf32(B, 8), p.thick))
            end
        end
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", p.e, false, false)
        call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", p.e, table_, -1, if ok and type(x) == "number" then x else 0.0, if ok and type(y) == "number" then y else 0.0, (p.high :: number) + p.thick,
            0.0, math.rad(87), math.rad(p.turn), false, false, false, false, 2)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p.e, true)
        call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", p.e, 0, "0x0000000000000000", "0x0000000000000000", false, false)
    end
    -- does it lie on its side? (its right side points up or down; nil = can't be told)
    local function side_of(e: string): number?
        local ok, x0, y0, z0 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, 0, 0)
        local ok2, x1, y1, z1 = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 1, 0, 0)
        if not ok or not ok2 or type(z0) ~= "number" or type(z1) ~= "number" or (x1 - x0) ^ 2 + (y1 - y0) ^ 2 + (z1 - z0) ^ 2 < 0.5 then
            return nil
        end
        return z1 - z0
    end
    -- And its body? It goes limp as it dies and may roll onto its belly or its back, which the entity knows nothing of.
    -- Flat = its bones spread less upwards than they do to the side. nil = can't be told
    -- (and how far it has moved since the last look, metres; was = where its bones were then)
    local function flat(e: string, was: { [number]: { number } }): (boolean?, number)
        local moved = 0
        local n, miss = 0, 0
        local sx, sy, sz, xx, yy, zz, xy = 0, 0, 0, 0, 0, 0, 0
        local x0, y0, z0 = nil :: number?, 0, 0
        for i = 0, 79 do
            local ok, x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", e, i)
            if not ok or type(x) ~= "number" or (x == 0 and y == 0 and z == 0) then
                miss += 1
                if miss >= 8 then
                    break
                end
            else
                miss = 0
                if x0 == nil then
                    x0, y0, z0 = x, y, z
                end
                if was[i] then
                    moved = math.max(moved, (x - was[i][1]) ^ 2 + (y - was[i][2]) ^ 2 + (z - was[i][3]) ^ 2)
                end
                was[i] = { x, y, z }
                local a, b, c = x - (x0 :: number), y - y0, z - z0
                if a * a + b * b + c * c < 1 then
                    n += 1
                    sx, sy, sz = sx + a, sy + b, sz + c
                    xx, yy, zz, xy = xx + a * a, yy + b * b, zz + c * c, xy + a * b
                end
            end
        end
        moved = math.sqrt(moved)
        if n < 5 then
            return nil, 0
        end
        local cx, cy, cz, cxy = xx / n - (sx / n) ^ 2, yy / n - (sy / n) ^ 2, zz / n - (sz / n) ^ 2, xy / n - sx * sy / n / n
        local wide = math.max((cx + cy) / 2 - math.sqrt(((cx - cy) / 2) ^ 2 + cxy * cxy), 0) -- across its length
        if wide < 1e-6 and cz < 1e-6 then
            return nil, 0
        end
        log(string.format("stand: its body: %d bones, %.3f m up, %.3f m across, moved %.3f m", n, math.sqrt(math.max(cz, 0)), math.sqrt(wide), moved))
        return cz < wide, moved
    end
    -- it has come: put it where it belongs
    local function place(p: StandPart): boolean
        local e, now = p.e :: string, K.clock()
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, false) -- until everything is there: see show()
        if p.person then
            -- (only until he is shown. He must be able to answer: with his events blocked Jason greeted him and waited for ever)
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, true)
            call("TASK::TASK_STAND_STILL", "h,i32->", e, -1)
            look(e, 1)
            local ok, _, _, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
            log(string.format("stand: he stands there, his middle %.2f m above the ground", if ok and type(z) == "number" then z - st.table_z else -1))
        elseif p.fish then
            K.mark(e) -- (none of his catches)
            -- (see-through, not hidden: hidden, its last wriggle waits until it is shown)
            call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", e, 0, false)
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, true)
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, true)
            lay(p, st.parts[1].e)
            p.laid = now + 0.6
        elseif p.high then
            look(e, -1)
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e, p.x, p.y, st.table_z + p.high, false, false, false, 0.0)
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, true)
        else
            look(e, -1)
            call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", e, false, false)
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, true)
            local ok, _, _, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
            if p.name == STAND[1][1] then
                z = if ok and type(z) == "number" then z else st.z
                if z < st.z - 1.2 then -- (beside a jetty it would stand in the water)
                    log(string.format("stand: no ground for it, %.1f m lower", st.z - z))
                    return false
                end
                st.table_z = z
                for _, s in STAND do
                    if s[4] then
                        ask(s, z + s[4])
                    end
                end
            elseif ok and type(z) == "number" and st.table_z and math.abs(z - st.table_z) > 0.5 then
                call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e, p.x, p.y, st.table_z, false, false, false, 0.0)
            end
        end
        return true
    end
    -- how long until he can be called again (also after the game was closed), seconds
    function st.asked() -- the menu for selling is open
        st.spoken = K.clock()
    end
    function st.wait(): number
        local till = tonumber(vise.storage.get("stand_till") or "") or 0
        local left = till - K.now()
        return if left > K.again * 60 + 5 then 0 else math.max(left, 0) -- (longer than it can be: the clock or the setting was changed)
    end
    local function restock()
        vise.storage.set("stand_till", string.format("%d", K.now() + K.again * 60))
    end
    function st.wait_text(): string
        local s = math.ceil(st.wait())
        return string.format("%d:%02d", s // 60, s % 60)
    end
    function st.go(sold: boolean?) -- he goes, and his stand with him
        if sold then
            restock()
        end
        K.remove(st.shop)
        st.shop, st.leaves = nil, K.clock()
        for _, p in st.parts do
            if p.person and p.e then
                K.keeper(p.e) -- (nobody to sell to any more)
            end
        end
    end
    -- once per tick; sold = when something was sold last, left = there is more to sell, busy = a menu is open
    function st.update(sold: number, left: boolean, busy: boolean)
        if st.shop == nil and st.leaves == nil then
            return
        end
        for _, p in table.clone(st.parts) do
            if p.e == nil and p.req ~= 0 then
                local ok, state, e = call("VISE::_CREATE_RESULT", "u32->i32,h", p.req)
                if ok and state == 2 and valid(e) then
                    call("VISE::_CREATE_RELEASE", "u32->", p.req)
                    p.req, p.e = 0, e
                    if place(p) then
                        if st.shown then
                            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, true)
                            call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", e, 255, false)
                            if p.person then
                                call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, false)
                            end
                        end
                    else
                        st.clear()
                        K.say(K.tr("stand_no_room"))
                        return
                    end
                elseif ok and (state == 3 or state == 0) then
                    call("VISE::_CREATE_RELEASE", "u32->", p.req)
                    p.req = 0
                    log("stand: " .. p.name .. " did not come")
                end
            elseif p.laid and K.clock() >= p.laid and p.e and there(p.e) and there(st.parts[1].e) then
                -- it is only looked at: a crooked one goes, and a new one comes in its place
                p.laid = nil
                -- now and then one still lives: again, and it is shown only once it has been dead for a while
                local okd, dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", p.e)
                p.kills = (p.kills or 0) + 1
                if okd and dead ~= true and p.kills < 8 then
                    call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", p.e, 0, "0x0000000000000000", "0x0000000000000000", false, false)
                    p.laid = K.clock() + 0.4
                    log("stand: a fish still lives, try " .. p.kills)
                    continue
                end
                -- dead, but it still wriggles for a while: wait until it has lain still twice
                local first = p.was == nil
                p.was = p.was or {}
                local lies, moved = flat(p.e :: string, p.was :: any)
                p.looks = (p.looks or 0) + 1
                if lies ~= nil and (first or moved > 0.004) and (p.looks :: number) < 10 then
                    p.laid = K.clock() + 0.35
                    continue
                end
                local side = side_of(p.e :: string)
                local okh, _, _, fz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.e, true)
                log(string.format("stand: fish lies %.2f m above the ground, side %s, try %d", if okh and type(fz) == "number" and st.table_z then fz - st.table_z else -1,
                    if side then string.format("%.2f", side) else "?", p.tries + 1))
                if p.tries < 3 and ((side and math.abs(side) < 0.9) or lies == false) then -- (the fourth one stays as it is)
                    local e = p.e :: string
                    K.mark(e, true)
                    call("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(e))
                    p.e, p.still, p.tries, p.kills = nil, true, p.tries + 1, nil
                    p.looks, p.was = nil, nil
                    local ok, req = call("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", p.name, p.x, p.y, st.table_z + 0.9, 0.0)
                    if ok and type(req) == "number" and req ~= 0 then
                        p.req, p.still = req, nil
                    end
                else
                    p.still = true
                end
            end
        end
        local now = K.clock()
        if busy then
            st.menu_at = now
        end
        if not st.shown then
            -- all at once: when the last one is there and the fish lie still (or after a while with what has come)
            local all = #st.parts >= #STAND
            for _, p in st.parts do
                if (p.e == nil and p.req ~= 0) or (p.fish and p.e and not p.still) then
                    all = false
                end
            end
            if st.table_z and not st.manned and (all or now - st.since > 6) then
                -- he comes last: whoever sees fish die is angry with Jason
                st.manned, all = true, false
                ask({ KEEPER, -0.15, KEEPER_BACK }, st.table_z + 0.02) -- (the height of his feet)
            end
            if (all and st.manned) or now - st.since > 8.5 then
                st.shown = true
                for _, p in st.parts do
                    if p.e and there(p.e) then
                        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.e, true)
                        call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.e, 255, false)
                        if p.person then
                            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p.e, false)
                        end
                    end
                end
                st.look_again = now + 2
                log(string.format("stand: everything there after %.1f s%s", now - st.since, if all then "" else " (not all of it)"))
            end
        end
        if st.look_again and now > st.look_again then
            st.look_again = nil
            for _, p in st.parts do
                if p.fish and p.e and p.was and there(p.e) then
                    flat(p.e, p.was) -- (only told: has it moved since it was shown?)
                end
            end
        end
        if st.leaves then
            -- all of it fades away together
            local k = math.clamp(1 - (now - st.leaves) / 0.5, 0, 1)
            for _, p in st.parts do
                if p.e and there(p.e) then
                    call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.e, math.floor(255 * k), false)
                end
            end
            if k <= 0 then
                st.clear()
            end
        elseif not K.standing(st.shop) then
            log("stand: he walked away from it")
            if sold > st.since then
                restock()
            end
            st.shop = nil
            st.clear()
        elseif not left and not busy and sold <= st.since and now - st.since > 8 then
            log("stand: no fresh fish left for him")
            st.go()
        elseif not busy and (sold > st.since or st.spoken) and now - math.max(sold, st.menu_at or 0, st.spoken or 0) > 0.8 then -- (the menu is closed: done)
            log(if sold > st.since then "stand: the deal is done" else "stand: nothing sold, he goes")
            st.go(sold > st.since)
        end
    end
    return st
end

return Grill
