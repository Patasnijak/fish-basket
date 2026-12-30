--!nocheck
-- Simplified-Chinese interface for Fish Basket, drawn by VISE's official
-- sprite HUD.  The legacy draw_text_px face, stock hint and interaction
-- natives do not contain CJK glyphs even when given valid UTF-8.  ui_kit_draw
-- builds a supplemental Unicode atlas and emits game sprites, so all Chinese
-- text -- including the basket/cooler labels -- is queued for that renderer.
local CN = {}
local kit_ok, Draw = pcall(require, "ui_kit_draw")
if not kit_ok or type(Draw) ~= "table" then
    Draw = nil
end
-- Prompt registration and polling use the same native helpers as the stock
-- Button-only world icon is kept, while presses and their callbacks are
-- tracked here instead of relying on GameUI's private shared-update state.
local prompt_ok, Prompt = pcall(require, "prompt_helpers")
if not prompt_ok or type(Prompt) ~= "table" then
    Prompt = nil
end

local active, installed = false, false
local hint, list = nil, nil
local prompts = {}
local next_id, next_seq = 810000000, 0
local pending = {}
local unit = 1
local debug_done = false
local last_status = ""
local draw_error_once = false
local ready_logs = 0
-- Glyph requests are expensive: each one decodes every character and can
-- cross the Luau VM into VISE.  Ask once per distinct string, then only read
-- the lightweight readiness flag until that string is in the atlas.
local requested_text: { [string]: boolean } = {}
local ready_text: { [string]: boolean } = {}

local GOLD = { 0.96, 0.73, 0.30 }
local INK = { 0.055, 0.047, 0.040 }
local WHITE = { 0.98, 0.96, 0.92 }
-- Keep below the shared 400-sprite game limit; the menu is queued before the
-- optional basket picture so its controls never lose glyphs to the preview.
local BUDGET = 340

local function log(s: string)
    pcall(vise.log, "fish_basket_cn: " .. s)
end

local function now_ms(): number
    return vise.perf.now_ms()
end

local function face_of(weight: number?): string
    return if (weight or 0) >= 1 then "bold" else "plain"
end

-- VISE's Luau sandbox has no global utf8 module. Decode UTF-8 directly so
-- measuring, wrapping and sprite counting work in game and in the offline CLI.
local function decode_at(s: string, i: number): (number, number)
    local b = string.byte(s, i) or 0
    if b < 0x80 then
        return b, i + 1
    elseif b < 0xE0 then
        local b2 = string.byte(s, i + 1) or 0
        return bit32.bor(bit32.lshift(bit32.band(b, 0x1F), 6), bit32.band(b2, 0x3F)), i + 2
    elseif b < 0xF0 then
        local b2, b3 = string.byte(s, i + 1) or 0, string.byte(s, i + 2) or 0
        return bit32.bor(bit32.lshift(bit32.band(b, 0x0F), 12), bit32.lshift(bit32.band(b2, 0x3F), 6),
            bit32.band(b3, 0x3F)), i + 3
    else
        local b2, b3, b4 = string.byte(s, i + 1) or 0, string.byte(s, i + 2) or 0, string.byte(s, i + 3) or 0
        return bit32.bor(bit32.lshift(bit32.band(b, 0x07), 18), bit32.lshift(bit32.band(b2, 0x3F), 12),
            bit32.lshift(bit32.band(b3, 0x3F), 6), bit32.band(b4, 0x3F)), i + 4
    end
end

local function codepoints(s: string): () -> number?
    local i = 1
    return function(): number?
        if i > #s then
            return nil
        end
        local cp, nxt = decode_at(s, i)
        i = nxt
        return cp
    end
end

local function text_width(s: string, px: number, weight: number): number
    if Draw ~= nil then
        local ok, n = pcall(Draw.measure, s, math.max(1, px * unit), face_of(weight))
        if ok and type(n) == "number" and n > 0 then
            return n / unit
        end
    end
    local total = 0
    for cp in codepoints(s) do
        total += if cp < 128 then px * 0.56 elseif cp < 0x3000 then px * 0.62 else px
    end
    return total
end

local function wrap(text: string, px: number, weight: number, maxw: number): { string }
    local lines = {}
    for para in string.gmatch(text .. "\n", "([^\n]*)\n") do
        if para == "" then
            lines[#lines + 1] = ""
        else
            local cur = ""
            local at = 1
            while at <= #para do
                local cp, nxt = decode_at(para, at)
                local ch = string.sub(para, at, nxt - 1)
                if cur ~= "" and text_width(cur .. ch, px, weight) > maxw then
                    lines[#lines + 1] = cur
                    cur = ch
                else
                    cur ..= ch
                end
                at = nxt
            end
            lines[#lines + 1] = cur
        end
    end
    if #lines == 0 then
        lines[1] = ""
    end
    return lines
end

-- All coordinates in the queue are viewport pixels, like draw_text_px and
-- draw_rect.  emit() converts them to ui_kit_draw's 1080-unit coordinate space.
local function queue_text(s: string, x: number, y: number, px: number, weight: number,
    r: number, g: number, b: number, a: number, align: number)
    if Draw == nil or type(s) ~= "string" or s == "" or a <= 0 then
        return
    end
    pending[#pending + 1] = { kind = "text", s = s, x = x, y = y, px = px, weight = weight,
        r = r, g = g, b = b, a = a, align = align }
end

local function queue_rect(x: number, y: number, w: number, h: number, r: number, g: number, b: number,
    a: number, radius: number?, plain: boolean?)
    if Draw == nil or w <= 0 or h <= 0 or a <= 0 then
        return
    end
    pending[#pending + 1] = { kind = "rect", x = x, y = y, w = w, h = h, r = r, g = g, b = b, a = a,
        radius = radius or 0, plain = plain == true }
end

-- For the stock draw_text_px calls in the fishing panel and its button labels.
-- ASCII and button glyphs remain on the legacy face; Chinese main text goes
-- to the sprite atlas, while its all-black shadow copy is omitted.
local function has_wide(s: string): boolean
    for i = 1, #s do
        if string.byte(s, i) >= 128 then
            return true
        end
    end
    return false
end

function CN.text_px(x: number, y: number, s: string, px: number, r: number, g: number, b: number,
    a: number, weight: number?, align: number?)
    if not active or Draw == nil or type(s) ~= "string" then
        return
    end
    if not has_wide(s) then
        if vise.ui.draw_text_px ~= nil then
            vise.ui.draw_text_px(x, y, s, px, r, g, b, a, weight or 0, align or 0)
        end
        return
    end
    if (r or 1) <= 0.001 and (g or 1) <= 0.001 and (b or 1) <= 0.001 then
        return -- the stock code's black drop shadow
    end
    queue_text(s, x, y, px, weight or 0, r, g, b, a, align or 0)
end

function CN.rect_plain(x: number, y: number, w: number, h: number, r: number, g: number, b: number,
    a: number, radius: number?)
    if active then
        queue_rect(x, y, w, h, r, g, b, a, radius, true)
    end
end

function CN.measure_px(s: string, px: number, weight: number?): number
    return text_width(s, px, weight or 0)
end

-- Fish Basket 1.8's phone apps draw their own pages through the legacy overlay
-- from an on_hud callback.  Game sprites (even order 4) sit underneath the
-- phone's own surface, so the phone needs the same overlay renderer as its
-- book art.  That font has no CJK glyphs: Chinese is drawn from alpha PNGs and
-- ASCII stays on the native font, both in the same overlay frame.
local PHONE_BASE = 96
local PHONE_ART = "Patasnijak_FishBasket/cn_glyphs/"
local phone_glyphs: any = nil
local phone_checked = false
local phone_failed = {}

local function phone_font()
    if not phone_checked then
        phone_checked = true
        local ok, module = pcall(require, "Patasnijak_FishBasket_phone_glyphs")
        if ok and type(module) == "table" then
            phone_glyphs = module
        end
    end
    return phone_glyphs
end

local function phone_overlay(): any
    return if type(vise) == "table" and type(vise.ui) == "table" then vise.ui else nil
end

local function plain_ascii(s: string): boolean
    for i = 1, #s do
        local b = string.byte(s, i)
        if b < 32 or b >= 127 then
            return false
        end
    end
    return true
end

local function ascii_width(run: string, px: number, weight: number): number
    local ui = phone_overlay()
    if ui ~= nil and type(ui.measure_text_px) == "function" then
        local ok, w = pcall(ui.measure_text_px, run, px, weight)
        if ok and type(w) == "number" and w > 0 then
            return w
        end
    end
    return #run * px * 0.56
end

-- Widths are viewport pixels, matching the tiny font sizes Book passes in.
-- The bitmap manifest was measured at 96 px; ASCII runs keep the game's own
-- baked width so mixed lines and right/centre alignment share one baseline.
function CN.phone_measure(s: string, px: number, weight: number?): number
    px = math.max(1, px)
    local w = weight or 0
    if type(s) ~= "string" or s == "" then
        return 0
    end
    if plain_ascii(s) then
        return ascii_width(s, px, w)
    end
    local glyphs = phone_font()
    local total, run, run_at, i = 0, nil, nil, 1
    local function flush(stop: number)
        if run ~= nil then
            total += ascii_width(string.sub(s, run_at, stop - 1), px, w)
            run, run_at = nil, nil
        end
    end
    while i <= #s do
        local cp, nxt = decode_at(s, i)
        if cp >= 32 and cp < 127 then
            if run == nil then
                run, run_at = true, i
            end
        else
            flush(i)
            local g = if glyphs ~= nil then glyphs[cp] else nil
            total += (if g ~= nil then g.a else px) * px / PHONE_BASE
        end
        i = nxt
    end
    flush(i)
    return total
end

function CN.phone_text(x: number, y: number, s: string, px: number, r: number, g: number, b: number,
    a: number, weight: number?, align: number?)
    if not active or type(s) ~= "string" or s == "" or a <= 0 then
        return
    end
    local w = weight or 0
    local ui = phone_overlay()
    if ui == nil or type(ui.draw_image) ~= "function" then
        return
    end
    px = math.max(1, px)
    if plain_ascii(s) then
        if type(ui.draw_text_px) == "function" then
            ui.draw_text_px(x, y, s, px, r, g, b, a, w, align or 0)
        end
        return
    end
    local glyphs = phone_font()
    if glyphs == nil then
        if not phone_failed.manifest then
            phone_failed.manifest = true
            log("phone Chinese glyph manifest unavailable")
        end
        return
    end
    local start = x
    if align == 1 or align == 2 then
        start -= CN.phone_measure(s, px, w) * (if align == 2 then 1 else 0.5)
    end
    local cursor, run, run_at, i = start, nil, nil, 1
    local scale = px / PHONE_BASE
    local function flush(stop: number)
        if run ~= nil then
            local text = string.sub(s, run_at, stop - 1)
            if type(ui.draw_text_px) == "function" then
                ui.draw_text_px(cursor, y, text, px, r, g, b, a, w, 0)
            end
            cursor += ascii_width(text, px, w)
            run, run_at = nil, nil
        end
    end
    while i <= #s do
        local cp, nxt = decode_at(s, i)
        local glyph = if cp >= 32 and cp < 127 then nil else glyphs[cp]
        if cp >= 32 and cp < 127 then
            if run == nil then
                run, run_at = true, i
            end
        else
            flush(i)
            if glyph ~= nil then
                local gx = cursor + glyph.x * scale
                local gy = y + glyph.y * scale
                local gw, gh = glyph.w * scale, glyph.h * scale
                local path = PHONE_ART .. string.format("%x", cp) .. ".png"
                local ok, shown = pcall(ui.draw_image, path, gx, gy, gw, gh, r, g, b, a)
                if (not ok or shown == false) and not phone_failed[cp] then
                    phone_failed[cp] = true
                    log(string.format("phone glyph draw failed U+%04X: %s", cp, tostring(shown)))
                end
                if w >= 1 and ok and shown ~= false then
                    -- Regular YaHei drawn twice with a subpixel offset gives
                    -- the phone's bold style without a second texture set.
                    pcall(ui.draw_image, path, gx + math.max(0.45, px * 0.018), gy,
                        gw, gh, r, g, b, a)
                end
                cursor += glyph.a * scale
            else
                if not phone_failed[cp] then
                    phone_failed[cp] = true
                    log(string.format("phone glyph missing U+%04X", cp))
                end
                if type(ui.draw_text_px) == "function" then
                    ui.draw_text_px(cursor, y, "?", px, r, g, b, a, w, 0)
                end
                cursor += px * 0.56
            end
        end
        i = nxt
    end
    flush(i)
end

local function emit()
    if #pending == 0 then
        return
    end
    local ops = pending
    pending = {}
    if not active or Draw == nil then
        return
    end
    local queued, drawn, drawn_r, drawn_t, skipped, used = #ops, 0, 0, 0, 0, 0
    local ok, err = pcall(function()
        Draw.begin_frame()
        for _, op in ipairs(ops) do
            if op.kind == "rect" then
                local rad = math.max(0, op.radius or 0) * unit
                local round = not op.plain and rad > 1.5 and op.w * unit > rad * 2 and op.h * unit > rad * 2
                local cost = if round then 7 else 1
                if used + cost > BUDGET then
                    skipped += 1
                elseif round then
                    Draw.round_rect(op.x * unit, op.y * unit, op.w * unit, op.h * unit, rad,
                        { op.r * 255, op.g * 255, op.b * 255, op.a })
                    used += cost; drawn += 1; drawn_r += 1
                else
                    Draw.rect(op.x * unit, op.y * unit, op.w * unit, op.h * unit,
                        { op.r * 255, op.g * 255, op.b * 255, op.a })
                    used += cost; drawn += 1; drawn_r += 1
                end
            else
                local ready = ready_text[op.s] == true
                if not ready then
                    if not requested_text[op.s] then
                        requested_text[op.s] = true
                        if Draw.need_text == nil then
                            ready = true
                        else
                            ready = Draw.need_text(op.s) == true
                        end
                    elseif Draw.text_ready ~= nil then
                        ready = Draw.text_ready(op.s) == true
                    else
                        ready = true
                    end
                    if ready then
                        ready_text[op.s] = true
                    end
                end
                local cost = 0
                for cp in codepoints(op.s) do
                    if cp ~= 32 and cp ~= 160 then
                        cost += 1
                    end
                end
                if not ready then
                    skipped += 1
                elseif used + cost > BUDGET then
                    skipped += 1
                else
                    local align = if op.align == 1 then "center" elseif op.align == 2 then "right" else "left"
                    Draw.text(op.s, op.x * unit, op.y * unit, { size = op.px * unit, face = face_of(op.weight),
                        color = { op.r * 255, op.g * 255, op.b * 255, op.a }, align = align })
                    used += cost; drawn += 1; drawn_t += 1
                end
            end
        end
    end)
    if not ok then
        if not draw_error_once then
            draw_error_once = true
            log("sprite draw error: " .. tostring(err))
        end
    end
    pcall(Draw.end_frame)
    if not ok then
        return
    end
    local ready_now = Draw.text_ready == nil or Draw.text_ready() == true
    local status = string.format("%d/%d/%d/%s", drawn, queued, used, tostring(ready_now))
    if status ~= last_status and (not debug_done or drawn_t > 0 or skipped > 0) then
        last_status = status
        if debug_done then ready_logs += 1 end
        if not debug_done or drawn_t > 0 or ready_logs <= 12 then
            log(string.format("sprite HUD queued=%d drawn=%d (rects=%d texts=%d) skipped=%d cost=%d atlas_ready=%s",
                queued, drawn, drawn_r, drawn_t, skipped, used, tostring(ready_now)))
        end
    end
    if drawn_t > 0 then
        debug_done = true
    end
end

local function label(x: number, y: number, s: string, px: number, weight: number, c: { number }, a: number, centered: boolean?)
    queue_text(s, x, y, px, weight, c[1], c[2], c[3], a, if centered then 1 else 0)
end

local function panel(x: number, y: number, w: number, h: number, radius: number, a: number, accent: boolean?)
    queue_rect(x + radius * 0.16, y + radius * 0.34, w, h, 0, 0, 0, 0.36 * a, radius, true)
    queue_rect(x, y, w, h, INK[1], INK[2], INK[3], 0.94 * a, radius, false)
    if accent then
        local bar = math.max(5, h * 0.008)
        queue_rect(x, y + radius * 0.38, bar, h - radius * 0.76, GOLD[1], GOLD[2], GOLD[3], a, bar * 0.5, true)
    end
end

local function draw_hint(item: any, w: number, h: number)
    local a = math.min(1, item.age / 0.14)
    local tp, bp = h * 0.031, h * 0.0255
    local bw = math.min(w * 0.64, h * 1.62)
    local pad = math.max(22, h * 0.029)
    local x = (w - bw) * 0.5
    local y = h * 0.082
    local maxw = bw - pad * 2 - h * 0.012
    local title = wrap(item.title, tp, 2, maxw)
    local body = if item.body ~= "" then wrap(item.body, bp, 0, maxw) else {}
    local title_h = #title * tp * 1.28
    local body_h = if #body > 0 then h * 0.012 + #body * bp * 1.34 else 0
    local bh = pad * 1.55 + title_h + body_h
    local radius = h * 0.014
    panel(x, y, bw, bh, radius, a, true)
    local ty = y + pad * 0.72
    for _, s in title do
        label(x + pad + h * 0.008, ty, s, tp, 2, GOLD, a)
        ty += tp * 1.28
    end
    ty += h * 0.012
    for _, s in body do
        label(x + pad + h * 0.008, ty, s, bp, 0, WHITE, a)
        ty += bp * 1.34
    end
end

local function draw_menu(opts: any, row: number, w: number, h: number)
    local rows = opts.options or {}
    local n = #rows
    if n == 0 then
        return
    end
    local tp, bp, rp = h * 0.032, h * 0.025, h * 0.027
    local bw = math.min(w * 0.47, h * 1.40)
    local pad = math.max(24, h * 0.029)
    local x = w * 0.045
    local y = h * 0.135
    local maxw = bw - pad * 2 - h * 0.012
    local title = wrap(tostring(opts.title or ""), tp, 2, maxw)
    local body = if opts.body and opts.body ~= "" then wrap(tostring(opts.body), bp, 0, maxw) else {}
    local row_h = rp * 1.82
    local room = math.max(row_h * 4, h * 0.84 - (pad * 2.4 + #title * tp * 1.28 + #body * bp * 1.34 + h * 0.08))
    local max_rows = math.max(4, math.min(14, math.floor(room / row_h)))
    local shown = math.min(n, max_rows)
    local first = math.max(1, math.min(row - math.floor(shown / 2), n - shown + 1))
    local head_h = pad * 1.65 + #title * tp * 1.28 + (if #body > 0 then h * 0.012 + #body * bp * 1.34 else 0)
    local foot_h = h * 0.061
    local bh = head_h + shown * row_h + foot_h + pad * 0.45
    local radius = h * 0.016
    panel(x, y, bw, bh, radius, 1, false)
    queue_rect(x + radius, y, bw - radius * 2, math.max(3, h * 0.0022), GOLD[1], GOLD[2], GOLD[3], 0.92, 0, true)
    local ty = y + pad * 0.82
    for _, s in title do
        label(x + pad, ty, s, tp, 2, GOLD, 1)
        ty += tp * 1.28
    end
    if #body > 0 then
        ty += h * 0.012
        for _, s in body do
            label(x + pad, ty, s, bp, 0, WHITE, 1)
            ty += bp * 1.34
        end
    end
    ty += pad * 0.33
    queue_rect(x + pad, ty, bw - pad * 2, math.max(1.5, h * 0.0014), GOLD[1], GOLD[2], GOLD[3], 0.32, 0, true)
    ty += pad * 0.38
    for j = 1, shown do
        local idx = first + j - 1
        local item = rows[idx]
        local text = if type(item) == "table" then tostring(item.text or "") else tostring(item)
        local enabled = not (type(item) == "table" and item.enabled == false)
        local selected = idx == row
        if selected then
            local inset = pad * 0.38
            queue_rect(x + inset, ty + row_h * 0.055, bw - inset * 2, row_h * 0.89,
                GOLD[1], GOLD[2], GOLD[3], 0.96, 0, true)
            label(x + pad, ty + row_h * 0.17, text, rp, 2, { 0.085, 0.069, 0.045 }, 1)
        else
            local c = if enabled then WHITE else { 0.56, 0.54, 0.49 }
            label(x + pad, ty + row_h * 0.17, text, rp, if enabled then 1 else 0, c, if enabled then 1 else 0.62)
        end
        ty += row_h
    end
    local foot = if n > shown
        then string.format("%d / %d     ↑ ↓ 选择 · Enter 确认 · Esc 返回", row, n)
        else "↑ ↓ 选择 · Enter 确认 · Esc 返回"
    queue_rect(x + pad, ty + h * 0.006, bw - pad * 2, math.max(1, h * 0.0011), GOLD[1], GOLD[2], GOLD[3], 0.20, 0, true)
    label(x + bw * 0.5, ty + h * 0.017, foot, h * 0.0195, 0, { 0.79, 0.76, 0.69 }, 0.92, true)
end

local function draw_prompts(w: number, h: number)
    local entries = {}
    for _, p in pairs(prompts) do
        if p.alive then
            entries[#entries + 1] = p
        end
    end
    if #entries == 0 then
        return
    end
    table.sort(entries, function(a, b): boolean
        return a.seq < b.seq
    end)
    local live = {}
    for _, p in entries do
        live[#live + 1] = p.label
    end
    if #live > 3 then
        live = { live[1], live[2], live[3] }
    end
    local px = h * 0.0255
    local lh = px * 1.58
    local y = h * 0.795 - (#live - 1) * lh
    for _, text in live do
        local s = "互动 · " .. text
        local tw = text_width(s, px, 1)
        local bw = math.min(w * 0.8, tw + px * 2.0)
        local x = (w - bw) * 0.5
        queue_rect(x, y, bw, lh, INK[1], INK[2], INK[3], 0.86, lh * 0.5, true)
        queue_rect(x + px * 0.55, y + lh * 0.37, px * 0.34, px * 0.34, GOLD[1], GOLD[2], GOLD[3], 0.98, 0, true)
        label(w * 0.5, y + (lh - px) * 0.32, s, px, 1, WHITE, 1, true)
        y += lh
    end
end

local function on_hud()
    if not active or Draw == nil then
        return
    end
    local ui = vise.ui
    if not ui or not ui.viewport_size then
        return
    end
    local w, h = ui.viewport_size()
    if type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then
        return
    end
    unit = 1080 / h
    -- on_hud is a complete repaint, and VISE can dispatch it more often than
    -- on_tick (or more than once for a presented frame).  Replace this
    -- frame's snapshot instead of appending another copy of the whole UI.
    -- Our callback was registered before Fish Basket's stock HUD callbacks,
    -- so their CN.text_px / CN.rect_plain operations still append after this.
    table.clear(pending)
    if list ~= nil then
        draw_menu(list.opts, list.row, w, h)
        return
    end
    local now = now_ms()
    if hint ~= nil and now >= hint.expires then
        hint = nil
    end
    if hint ~= nil then
        hint.age += math.min(0.1, math.max(0, now - hint.seen) / 1000)
        hint.seen = now
        draw_hint(hint, w, h)
    end
    draw_prompts(w, h)
end

-- VISE 1.2 has no vise.ui.on_draw callback. The official kit (and other
-- installed apps using it) emit game sprites from a regular tick handler.
local poll_prompts: () -> ()
local function on_tick()
    if active then
        poll_prompts()
        emit()
    end
end

function CN.set_active(on: boolean)
    if active == on then
        return
    end
    active = on
    if Prompt ~= nil then
        for _, entry in pairs(prompts) do
            if entry.alive and entry.id ~= nil then
                pcall(Prompt.remove, entry.id)
            end
        end
    end
    hint, list, prompts = nil, nil, {}
    table.clear(pending)
    table.clear(requested_text)
    table.clear(ready_text)
    debug_done, last_status, ready_logs = false, "", 0
    log("set_active(" .. tostring(on) .. ") renderer=" .. tostring(if Draw ~= nil then "ui_kit_draw sprites" else "unavailable"))
    if on and Draw == nil then
        log("ui_kit_draw missing: " .. tostring(if kit_ok then "not a table" else Draw))
    end
end

function CN.active(): boolean
    return active
end

function CN.hint(title: string, body: string, seconds: number?): (number, string?)
    next_id += 1
    local secs = if type(seconds) == "number" then math.clamp(seconds, 0, 60) else 6
    local now = now_ms()
    hint = { id = next_id, title = title, body = body, expires = if secs <= 0 then math.huge else now + secs * 1000,
        seen = now, age = 0.15 }
    return next_id, nil
end

function CN.close_hint(id: number?)
    if hint ~= nil and (id == nil or hint.id == id) then
        hint = nil
        return true
    end
    return false
end

function CN.open_list(opts: any): (boolean, string?)
    list = { opts = opts, row = 1 }
    hint = nil
    return true, nil
end

function CN.close_list()
    list = nil
end

function CN.set_list_row(row: number)
    if list ~= nil then
        list.row = row
    end
end

function CN.is_list_open(): boolean
    return list ~= nil
end

local function wrapped_prompt(id: number?, err: string?, words: string, on_press: any): (any, string?)
    if id == nil then
        log("prompt registration failed: " .. tostring(words) .. " error=" .. tostring(err))
        return nil, err
    end
    next_id += 1
    local key = next_id
    next_seq += 1
    local entry: any = { alive = true, label = words, id = id, seq = next_seq, on_press = on_press, held = false }
    local proxy = {}
    entry.proxy = proxy
    prompts[key] = entry
    log("prompt registered: " .. tostring(words) .. " id=" .. tostring(id))
    function proxy.exists(_self: any): boolean
        -- This prompt's lifecycle is owned here.  Prompt.exists() probes the
        -- interaction id with PLAYER::IS_PLAYER_CONTROL_ON (a player-index
        -- native), which is not an interaction-validity test and reports
        -- false for live prompts.  Using it made the shop re-register a new
        -- prompt every tick while the old ones stayed alive.
        return entry.alive
    end
    function proxy.remove(_self: any): (boolean, string?)
        if not entry.alive then
            return true, nil
        end
        local ok, why = pcall(vise.native.call, "PLAYER::_UNREGISTER_STANDALONE_INTERACTION", "i32->", entry.id)
        if ok then
            entry.alive = false
            prompts[key] = nil
            log("prompt removed: " .. tostring(entry.label) .. " id=" .. tostring(entry.id))
            return true, nil
        end
        return false, tostring(why)
    end
    function proxy.set_text(_self: any, text: string): (boolean, string?)
        entry.label = text
        return Prompt.set_text(entry.id, "")
    end
    return proxy, err
end

-- Poll native completion from our own tick handler. This is deliberately
-- independent of GameUI.update(): the stock module keeps an `updating` latch,
-- and a prior failed callback can leave it set in the shared module instance
-- until the game is restarted. Prompt.pressed() itself is the stock native
-- edge detector and must be called every tick for each live interaction.
poll_prompts = function()
    if not active or Prompt == nil then
        return
    end
    local keys = {}
    for key, entry in pairs(prompts) do
        if entry.alive then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    -- Keyboard/controller fallback for the game's own completion flag.  Only
    -- act when there is exactly one live prompt and no menu is open, so one
    -- press can never fire several actions at once.  The native completion
    -- path also stays active.
    local key_pressed, pad_pressed = false, false
    if #keys == 1 and list == nil and type(vise.input) == "table" then
        if type(vise.input.just_pressed) == "function" then
            local ok_key, down = pcall(vise.input.just_pressed, "F")
            key_pressed = ok_key and down == true
        end
        if type(vise.input.pad_just_pressed) == "function" then
            -- The prompt's controller glyph is Triangle (PlayStation) / Y
            -- (Xbox), the same position as VISE mnk's F -> Y mapping.
            local ok_pad, down = pcall(vise.input.pad_just_pressed, "Y")
            pad_pressed = ok_pad and down == true
        end
    end
    for _, key in ipairs(keys) do
        local entry = prompts[key]
        if entry ~= nil and entry.alive then
            -- Read the raw completion edge ourselves.  Prompt.pressed() is
            -- fine, but keeping the whole path independent of prompt_helpers'
            -- lifetime checks avoids the false-exists churn above.
            local ok, completed = pcall(vise.native.call, "PLAYER::_GET_HAS_INTERACTION_BEEN_COMPLETED", "i32->b", entry.id)
            if not ok then
                entry.alive = false
                prompts[key] = nil
                log("prompt poll failed: " .. tostring(entry.label) .. " id=" .. tostring(entry.id) .. " error=" .. tostring(completed))
            else
                local held = completed == true
                local native_press = held and not entry.held
                local pressed = native_press or key_pressed or pad_pressed
                entry.held = held
                if entry.last_completed ~= held then
                    entry.last_completed = held
                    log("prompt completion " .. tostring(held) .. ": " .. tostring(entry.label) .. " id=" .. tostring(entry.id))
                end
                if pressed then
                    local source = if native_press then "native" elseif key_pressed then "keyboard" else "controller"
                    log("prompt pressed: " .. tostring(entry.label) .. " via " .. source)
                    if entry.on_press ~= nil then
                        local called, why = pcall(entry.on_press, entry.proxy)
                        if not called then
                            log("prompt callback error: " .. tostring(why))
                        end
                    end
                end
            end
        end
    end
end

-- Replace only the raw-text helpers on our private GameUI copy. The stock
-- button-only world prompts remain registered so their controller icons work.
function CN.install(ui: any)
    if installed then
        return
    end
    installed = true
    local native_hint = ui.hint
    local native_is_menu_open = ui.is_menu_open
    local native_prompt_at = ui.prompt_at
    local native_prompt_on = ui.prompt_on
    ui.hint = function(title: string, body: string, seconds: number?)
        if active then
            return CN.hint(title, body, seconds)
        end
        return native_hint(title, body, seconds)
    end
    ui.is_menu_open = function(): boolean
        return CN.is_list_open() or native_is_menu_open() == true
    end
    ui.prompt_at = function(x: number, y: number, z: number, text: string, on_press: any)
        if not active then
            return native_prompt_at(x, y, z, text, on_press)
        end
        if Prompt == nil then
            return native_prompt_at(x, y, z, text, on_press)
        end
        local id, err = Prompt.at(x, y, z, "")
        return wrapped_prompt(id, err, text, on_press)
    end
    ui.prompt_on = function(entity: string, text: string, offset: any, on_press: any)
        if not active then
            return native_prompt_on(entity, text, offset, on_press)
        end
        if Prompt == nil then
            return native_prompt_on(entity, text, offset, on_press)
        end
        local ox, oy, oz = 0, 0, 0
        if type(offset) == "table" then
            ox, oy, oz = offset.x or 0, offset.y or 0, offset.z or 0
        end
        local id, err = Prompt.on(entity, "", ox, oy, oz)
        return wrapped_prompt(id, err, text, on_press)
    end
end

function CN.close_all()
    local entries = {}
    for _, entry in pairs(prompts) do
        if entry.alive and entry.proxy ~= nil then
            entries[#entries + 1] = entry
        end
    end
    for _, entry in ipairs(entries) do
        pcall(entry.proxy.remove, entry.proxy)
    end
    hint, list, prompts = nil, nil, {}
    table.clear(pending)
end

if type(vise) == "table" and type(vise.ui) == "table" then
    if type(vise.ui.on_hud) == "function" then
        local ok, err = pcall(vise.ui.on_hud, on_hud)
        log("register HUD=" .. tostring(ok) .. " error=" .. tostring(err))
    end
    if type(vise.on_tick) == "function" then
        local ok, err = pcall(vise.on_tick, on_tick)
        log("register sprite tick=" .. tostring(ok) .. " error=" .. tostring(err)
            .. " backend=" .. tostring(Draw ~= nil and Draw.GAME ~= nil))
    else
        log("on_tick unavailable; Chinese sprites cannot be rendered")
    end
end

return CN
