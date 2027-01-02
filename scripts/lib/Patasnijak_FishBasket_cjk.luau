--!strict
-- Fish Basket: Chinese characters. VISE's own fonts and the game's boxes only know Latin letters, so with a Chinese
-- game everything the mod shows is drawn here: every character stands on three sheets (zh_small, zh_big, and zh_bold with
-- a black edge for everything over the game; zht_... = Traditional), and only its own square of the sheet is shown.
-- A few pictures instead of a thousand: VISE has room for 1024 altogether.
-- The characters are from Noto Sans SC and Noto Sans TC (SIL Open Font License 1.1, see zh_font-license.txt).
-- The first version of this was made by MYAOAYM (https://github.com/MYAOAYM) and jermaineho (https://github.com/jermaineho), thank you!

local C: any = { version = "2.0.0", on = false, place = {} :: { [string]: string }, places = {} :: any }
local ART = "Patasnijak_FishBasket/"
local COLUMNS = 48
type Sheet = { file: string, em: number, cell: number, w: number, h: number }
type Set = { chars: string, odd: { [string]: number }, small: Sheet, big: Sheet, bold: Sheet, at: { [string]: number }? }
local SETS: { [string]: Set } = {
    zh = {
        chars = "·×–—“”…△○、。《》一丁万三上下不与专且业丛丝丢两个中临为主丽久么义之乎乖也买了争事二于互五亚些交产亮亲人什仅今仍从他付代以们件价任份仿伏休优伙会传伤伦似但位低住体何佛作你佩佳使例供侧侵便保信倍值假做停傍催像允元先光克入全公六兰共关其具兼内再写军冬冰冲况冷准减凑几凯凹出击刀分切划则刚利别刮到制刷刺刻前剑剩剪副力办功加动助励劳勾包化北区十升半华单卖占卡卧印即却卵卷厂厅压厘厚原厨去又叉及双发取受变叛口古另只叫可台右叶号司吃各合吉同名后向吕吗吞否吧听吮启吸呀呈告员周味呼命和咕咖咙咬咸咽品哈哎哪唐售商啡啤喉喜嗯嘴噜器四回因图在地场坑块坚型城域培基堂堆塔塘填士声壳处备复夏外多夜够大天太失头奇奎奖好如妈姆始娜子孔字存孵宁它守安完定宜实客室家容宽密寒对寻导寿小少尔尚尝就尼尽尾屋屏山岛岩岸州巢工左巨差己已巴市布帆师希帕带帧席帮常幕平年并幻幼序应底店度延建开异弃弄式引张弱弹当录形彩影彼往待很徒得微德心必忙快怀态急性怪总恐恢恩息恶情惊惑惠想意感慢懒戏成我或截户房所扇手才扎打扔托执批找把抓抛护报拉拍拐拖拟拢择括拿持挂指按挑挣挨捕损换据捷掉排接提插搬携摆摇摊摩撑撒擦支收改放效救数整文斑料斤断斯新方旁旋旗无日时昂昌易星是显晃晚普暂暗更曹曼曾最月有服望期木未末本机杂杆杖杜条来杯杰松板极林果枪枯架柄柏柜查标树栗样根格框案桌档桥梦梭械检棘森楚模横橱次欢止正此步武残殖每毒比气氧水求池汽沃沉沙沟没河沼沿泊法波注泰泽洁洋洛洲活派流浅浊浑浮海消涉润液淡深添清渊渔渡温港游湖湾湿溪满滩漂潜火灯灵点烂烟烤烧热焦焰然照熟爆爪爱父爷片牌牙牛牧物特状狗狮猎猪玛玩环现珀珊珍珠班理琥瑚瓦甚生用甲电画留痕白的皮盎盐盒盖盘盛目直相省看真眼着睛睡瞬知短石码破砾硬确碎磅礁示祖离种秒秤移稀程稍空突窗立站章竿笔笛第等筑简算箱篓簿米类粉糖索紧累繁红约级纪纳纸纹线组细终经结给继续绳绷绿缀缘缩缺罐网罗罪置美群翠翻耀老考者而聚肉肌肤育胃背胎胸能脚腐腔腹自至致舍舒航舵船艇色芦花苗英草莎莫莱获菜营落葛蒙蓝蕾藏藻虎虾蚤蛇蜂蜗蝇螃蟹行街补表被装裸褐褪西要见视觉角解言誓计订认让议记许论设证试话询该详语误诱说请谎谢貂负责货质贩贬购贴贵费赚走赶起趁超越跃跑距跟路跳身车转轮较辆边达迁过运近返还这进远连迟迹追退送适逆选通速逾道那部都配酒酬里重野量金鉴钓钟钩钮钱钳铰铲银锅锈错锚锤锦键锯镇长门闪闭问间闻阔队阳阵阿附际陆降限除隆随隔难雀雄集雌雷雾需震霍静靠面页项须顽顾顿颌颗题颜额飞食餐饰饵饿馆首马验骨高髻鬼魂魟鮰鯙鱼鲈鲔鲛鲜鲡鲢鲤鲨鲯鲱鲳鲶鲷鲹鲼鳃鳅鳍鳐鳔鳗鳝鸟鸣鸽鹞鹦鹰鹿黄黏黑默鼓鼠齐齿龙！（），：；？",
        odd = { ["–"] = 0.544, ["—"] = 0.908 },
        small = { file = ART .. "zh_small_05e6.png", em = 28, cell = 32, w = 1536, h = 736 },
        big = { file = ART .. "zh_big_05e6.png", em = 64, cell = 72, w = 3456, h = 1656 },
        bold = { file = ART .. "zh_bold_05e6.png", em = 30, cell = 42, w = 2016, h = 966 },
    },
    zht = {
        chars = "·×–—“”…△○、。《》「」一丁三上下不且丟並中主久之乎也了事二互五些亞交亭亮人什今仍仔他付代以件任份仿休伙但位低住佔何佛作你佩佳使來例供便保個倍們倫值偏做停側傑備傢傳傷僅像價儘優儲允元先光克入內全兩公六共其具再冬冰冷凱出刀分切划列別利刮到制刺刻則前剛剩剪副劍力功加助動勞勵包化北區十升半卡即卵卷卻厚原去又叉及取受口古另只叫可台右司吃合吉同名吐向吞否吧含吮吸吼呂告周味呼命和咕咖咬品哈員哪售商問啟啡啤喉喜單嗎嗯嘗嘴噁器嚕嚨四回因園圖在地型城域執培基堂堅報場塊塔塘填增壓壞士壯壽夏外多夜夠夢大天太失奇奈好如姆始娜媽子孔字存孵它守安完定宜客室害家容密寒實寫寬專尋對導小少尚就尺尾居屋山岩岸島川州巢工左巨差己已巴市帆希師帶常幀幕幫平年幻幼幾底店度廂廚廠廳建式引弱張強彈形彩影彼往很後得從復微德心必忙快急性怪恐恢恩息情惠惡想意愛感態慢應懶懷成我或戚截戰戲戶所手才扎打扔托扯批找把拉拋拍拐拖拜拿持指按挑捕捷掉排掙掛接提換揹損搖搧搬摩摸撐撿擇據擬擺攜攤支收改放效敏救整數文斑料斤斯新斷方於旁旅旋旗日早明星是時晃晚普暫更曼曾最會月有服望期木未末本杖杜板林果枯架柄柏查根格框案桌桶桿梅條梭械棄棕棘森楚業極槍標模樣樹橋機橫檔檢檯櫃櫥次款歐歡止正此步武死殘殼每毒比民氣氧水池沉沒沙河沼沿況泊法波注泰泳洋洲活派流浪海消涉液淡深混淺清減渡港游湊湖準溝溪溫溯滑滿漁漂潔潛潤澤濁濕濱灘灣火為烤無焦焰然煙照熟熱燒爆爛爺爾片牌牙牛牠牧物特狀狗獎獲獵王玩珀珊珍珠班現理瑚瑪瓦甚甜生產用甲留畢畫當疊痕發白的皮盃盎盛盤目直相省看真眼睛睡瞬知短石破碎確碼磅磨礁礫示禍秒秤移稀程稍種稽空突窗窟窩立站章竿笛第筆等算箱築簍簑簡簿米粉糖紀約紅紋納紙級索累細終組結給絲經綠維網緊線緣緩縮總繃繩繪繼續缺罐罪置羅美群義翻老考者而聚聞聲聽肉肌育胃背胎胸能腐腳腹膊膚臥臨自臭至致臺與舒航舵船艇艘色艾花英茵草莎菈菜華萬落葉著葛蒙蓋蕾藍藏藻蘆蘭虎處號蚊蚤蜂蝕蝦螃螢螺蟹蠅行街衝表被補裝裡裸製複褪西要見視親覺觀角解言訂計訊託記設許詢試話該詳認語誤說請論謊謝證識議護變讓象負貨販責貴貶買費貼資賞賣質賺購赤走起趁超越趕跑距跟跡路跳躍身躲車較載輕輛輪轉辦近返迷追退送逐這通連週進遊運過道達遠適遲選還邊那部都鄰酒酬里重野量金釣鈕鉗鉤銀銷鋪鋸錄錢錦錨錯錶鍋鍵鎮鏟鏽鐘鐮鑑長門閃閉開間闊關附降限陣除陸陽隆隊隔際隨雀雄集雌雙雜離難雪雷電需霍霧靈靜非靠面頁項須預頓頭顆題額顎顏類顧顯風飛食飾餌餐餓餘首馬駐驅驗驚骨體高髻鬆鬚鬼魂魔魚魟鮋鮪鮫鮮鯉鯊鯙鯛鯡鯧鯰鰓鰤鰩鰭鰱鰺鰻鰾鱔鱸鱺鴿鷹鸚鹹鹽鹿麗麼黃黏黑點鼓鼠齊齒龍龐！（）＋，／：；？",
        odd = { ["–"] = 0.544, ["—"] = 0.908 },
        small = { file = ART .. "zht_small_9881.png", em = 28, cell = 32, w = 1536, h = 736 },
        big = { file = ART .. "zht_big_9881.png", em = 64, cell = 72, w = 3456, h = 1656 },
        bold = { file = ART .. "zht_bold_9881.png", em = 30, cell = 42, w = 2016, h = 966 },
    },
}
local NONE: Set = { chars = "", odd = {}, small = nil :: any, big = nil :: any, bold = nil :: any, at = {} }
local now: Set = NONE
local AT: { [string]: number }, ODD: { [string]: number } = {}, {} -- the place of a character on the sheets; how wide, where it isn't a full square
local split: { [string]: any } = {}
local split_n = 0
-- the language now: "zh" = Simplified, "zht" = Traditional, anything else = not Chinese
function C.use(lang: string)
    C.on = C.places[lang] ~= nil
    C.place = C.places[lang] or {}
    now = SETS[lang] or NONE
    local at = now.at
    if at == nil then
        local got, n = {}, 0
        for c in string.gmatch(now.chars, "[\194-\244][\128-\191]*") do
            got[c], n = n, n + 1
        end
        now.at, at = got, got
    end
    AT, ODD = at :: any, now.odd
    table.clear(split)
    split_n = 0
end
-- not at the start of a line, not at its end
local NOT_FIRST, NOT_LAST = {} :: { [string]: boolean }, {} :: { [string]: boolean }
for c in string.gmatch("，。、：；！？）》”」』…·%", "[%z\1-\127\194-\244][\128-\191]*") do
    NOT_FIRST[c] = true
end
for c in string.gmatch("（《“「『", "[\194-\244][\128-\191]*") do
    NOT_LAST[c] = true
end

type Run = { s: string?, cells: { string }?, wide: number } -- Latin letters, or Chinese ones (wide in squares)

local function clean(s: string): string
    return C.place[s] or s
end
local function runs(s: string): { Run }
    local got = split[s]
    if got then
        return got
    end
    local out: { Run } = {}
    local plain, cells, wide = "", {} :: { string }, 0.0
    local function flush()
        if plain ~= "" then
            table.insert(out, { s = plain, cells = nil, wide = 0 })
            plain = ""
        elseif #cells > 0 then
            table.insert(out, { s = nil, cells = cells, wide = wide })
            cells, wide = {}, 0
        end
    end
    for c in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do
        if AT[c] then
            if plain ~= "" then
                flush()
            end
            table.insert(cells, c)
            wide += ODD[c] or 1
        else
            if #cells > 0 then
                flush()
            end
            plain ..= c
        end
    end
    flush()
    split_n += 1
    if split_n > 600 then -- (numbers change all the time)
        split_n = 0
        table.clear(split)
    end
    split[s] = out
    return out
end

-- Is there anything Chinese in it?
-- What the game writes itself (the name of the app on the phone, markers on the map) in Chinese only when the game is in
-- Chinese: its letters for other languages show boxes there. C.game = the game speaks Chinese (see refresh_game_settings).
C.game = false
function C.for_game(s: string, english: string): string
    return if not C.game and string.find(s, "[\227-\239]") then english else s
end
function C.has(s: string): boolean
    return string.find(clean(s), "[\194-\244]") ~= nil
end

-- em = pixels of one square, x and y = the top left corner of the first one
local function cells(ui: any, list: { string }, x: number, y: number, em: number, r: number, g: number, b: number, a: number, bold: boolean, edged: boolean?)
    local sheet = if edged then now.bold elseif em <= 36 then now.small else now.big
    local k = em / sheet.em
    local cell, w, h = sheet.cell * k, sheet.w * k, sheet.h * k
    local edge = (cell - em) / 2
    for _, c in list do
        local n = AT[c]
        local left, top = x - edge, y - edge
        ui.push_clip_rect(left, top, cell, cell)
        ui.draw_image(sheet.file, left - n % COLUMNS * cell, top - n // COLUMNS * cell, w, h, r, g, b, a)
        ui.pop_clip_rect()
        if bold then
            ui.push_clip_rect(left + em * 0.03, top, cell, cell)
            ui.draw_image(sheet.file, left + em * 0.03 - n % COLUMNS * cell, top - n // COLUMNS * cell, w, h, r, g, b, a)
            ui.pop_clip_rect()
        end
        x += em * (ODD[c] or 1)
    end
end

-- For the app: latin(s) gives the width of Latin letters, put(s, x) draws them. base = the line it stands on.
function C.wide(s: string, em: number, latin: (string) -> number): number
    local w = 0
    for _, run in runs(clean(s)) do
        w += if run.s then latin(run.s) else run.wide * em
    end
    return w
end
function C.write(ui: any, s: string, x: number, base: number, em: number, r: number, g: number, b: number, a: number, bold: boolean,
    latin: (string) -> number, put: (string, number) -> (), edged: boolean?)
    for _, run in runs(clean(s)) do
        if run.s then
            put(run.s, x)
            x += latin(run.s)
        elseif run.cells then
            cells(ui, run.cells, x, base - em * 0.86, em, r, g, b, a, bold and not edged, edged)
            x += run.wide * em
        end
    end
end

-- Breaks a text into lines: between any two characters, but Latin words and numbers stay whole
function C.lines(s: string, fits: (string) -> boolean): { string }
    local parts: { string } = {}
    local word = ""
    for c in string.gmatch(clean(s), "[%z\1-\127\194-\244][\128-\191]*") do
        if #c > 1 or c == " " then
            if word ~= "" then
                table.insert(parts, word)
                word = ""
            end
            table.insert(parts, c)
        else
            word ..= c
        end
    end
    if word ~= "" then
        table.insert(parts, word)
    end
    local out: { string }, row = {}, ""
    local last = ""
    for _, p in parts do
        if row ~= "" and not NOT_FIRST[p] and not fits(row .. p) then
            local carry = ""
            if NOT_LAST[last] then
                row, carry = string.sub(row, 1, #row - #last), last
            end
            table.insert(out, row)
            row = carry .. (if p == " " then "" else p)
        else
            row ..= p
        end
        last = p
    end
    if row ~= "" or #out == 0 then
        table.insert(out, row)
    end
    return out
end

local EDGE = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
-- The same as VISE's draw_text_px and measure_text_px, for every language
local function latin_px(ui: any, s: string, px: number, weight: number): number
    local n = ui.measure_text_px and ui.measure_text_px(s, px, weight)
    return if type(n) == "number" and n > 0 then n else #s * px * 0.54
end
function C.measure_px(ui: any, s: string, px: number, weight: number): number
    if not C.on or not C.has(s) then
        return latin_px(ui, s, px, weight)
    end
    return C.wide(s, px * 0.86, function(t: string): number
        return latin_px(ui, t, px, weight)
    end)
end
function C.text_px(ui: any, x: number, y: number, s: string, px: number, r: number, g: number, b: number, a: number, weight: number, align: number)
    if not C.on or not C.has(s) then
        ui.draw_text_px(x, y, s, px, r, g, b, a, weight, align)
        return
    end
    if align ~= 0 then
        x -= C.measure_px(ui, s, px, weight) * (if align == 1 then 0.5 else 1)
    end
    -- light letters over the game: heavy with a black edge, like the game's own. Dark ones stand on something light.
    local edged = r + g + b > 1.2
    C.write(ui, s, x, y + px * 0.86, px * 0.86, r, g, b, a, weight >= 1, function(t: string): number
        return latin_px(ui, t, px, weight)
    end, function(t: string, at: number)
        if edged then
            local o = math.max(1, px * 0.06)
            for _, d in EDGE do
                ui.draw_text_px(at + d[1] * o, y + d[2] * o, t, px, 0, 0, 0, a * 0.8, weight, 0)
            end
        end
        ui.draw_text_px(at, y, t, px, r, g, b, a, weight, 0)
    end, edged)
end

-- ---------------------------------------------------------------------------------------------
-- What the game shows in its own boxes in other languages: messages, menus, the words at a button
-- ---------------------------------------------------------------------------------------------
local call = nil :: any
local clock, drawn_at = 0.0, -9.0
local note: { id: number, title: string, body: string, till: number, from: number }? = nil
local sub: { id: number, text: string, till: number }? = nil
local ids = 910000000
local menu: { rows: { any }, title: string?, body: string? }? = nil
C.row = 1 -- the highlighted row of the menu
C.head = nil :: any -- title and text of the menu that opens next
type Words = { text: string, x: number, y: number, z: number, entity: string?, alive: boolean }
local words: { Words } = {}
local near: string? = nil

-- Does VISE draw at all? Not with frame generation: then the mod speaks English
function C.seen(): boolean
    return clock - drawn_at < 3
end
-- ... and is it Chinese right now
function C.ready(): boolean
    return C.on and clock - drawn_at < 1
end
function C.close(id: number): boolean
    if note and note.id == id then
        note = nil
        return true
    end
    return id > 910000000
end
function C.subtitle(text: string, ms: number): number
    ids += 1
    sub = { id = ids, text = text, till = clock + ms / 1000 }
    return ids
end
function C.clear_subtitle(id: number)
    if sub and sub.id == id then
        sub = nil
    end
end

local BUTTONS = string.split("PHONE CELLPHONE_CANCEL HUD_SPECIAL SPECIAL_ABILITY JUMP SPRINT ENTER VEH_EXIT ATTACK AIM MELEE_ATTACK_LIGHT "
    .. "MELEE_ATTACK_HEAVY RELOAD OPEN_WHEEL_MENU CONTEXT CONTEXT_A CONTEXT_B CONTEXT_X CONTEXT_Y COVER MOVE_LR MOVE_UD DUCK DIVE "
    .. "SELECT_WEAPON SELECT_NEXT_WEAPON SELECT_PREV_WEAPON DRAW_WEAPON ATTACK2 MELEE_ATTACK CHARACTER_WHEEL CONTEXT_SECONDARY NEXT_CAMERA", " ")

-- The game's helpers with the same names; without Chinese they go on to the real ones
function C.install(game: any, vise: any): any
    call = function(name: string, sig: string, ...: any): (boolean, ...any)
        return pcall(vise.native.call, name, sig, ...)
    end
    local muted = {}
    for i, name in BUTTONS do
        muted[i] = vise.joaat("INPUT_" .. name)
    end
    local own: any = setmetatable({}, { __index = game })
    own.blip = function(opts: any): any
        if type(opts) == "table" and type(opts.text) == "string" then
            opts.text = C.for_game(opts.text, "Fish Basket")
        end
        return game.blip(opts)
    end
    own.hint = function(title: string, body: string, seconds: number?): (any, string?)
        if not C.ready() then
            return game.hint(title, body, seconds)
        end
        ids += 1
        note = { id = ids, title = title, body = body, till = clock + (seconds or 6), from = clock }
        return ids, nil
    end
    local function keep(handle: any, err: string?, w: Words): (any, string?)
        if handle == nil then
            return nil, err
        end
        table.insert(words, w)
        return {
            remove = function(_self: any): (any, any)
                w.alive = false
                return handle:remove()
            end,
            exists = function(_self: any): boolean
                return handle:exists()
            end,
            set_text = function(_self: any, text: string): (any, any)
                w.text = text
                return true, nil
            end,
        }, err
    end
    own.prompt_at = function(x: number, y: number, z: number, text: string, on_press: any): (any, string?)
        if not C.ready() then
            return game.prompt_at(x, y, z, text, on_press)
        end
        local handle, err = game.prompt_at(x, y, z, "", on_press)
        return keep(handle, err, { text = text, x = x, y = y, z = z, entity = nil, alive = true })
    end
    own.prompt_on = function(entity: string, text: string, offset: any, on_press: any): (any, string?)
        if not C.ready() then
            return game.prompt_on(entity, text, offset, on_press)
        end
        local handle, err = game.prompt_on(entity, "", offset, on_press)
        return keep(handle, err, { text = text, x = 0, y = 0, z = 0, entity = entity, alive = true })
    end
    own.is_menu_open = function(): boolean
        return menu ~= nil or game.is_menu_open()
    end
    own.close_menu = function()
        if menu then
            menu = nil
        else
            game.close_menu()
        end
    end
    own.close_all = function()
        menu, note, sub = nil, nil, nil
        table.clear(words)
        game.close_all()
    end
    -- every tick
    C.tick = function(dt: number)
        clock += dt
        if note and clock > note.till then
            note = nil
        end
        if sub and clock > sub.till then
            sub = nil
        end
        if menu then -- (the game's own list does the same: nothing else hears the buttons)
            for _, control in muted do
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, true)
            end
        end
        near = nil
        if #words == 0 then
            return
        end
        for i = #words, 1, -1 do
            if not words[i].alive then
                table.remove(words, i)
            end
        end
        local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
        local got, px, py, pz = false, 0, 0, 0
        if ok then
            got, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        end
        if not got or type(px) ~= "number" then
            return
        end
        local best = 3.2
        for _, w in words do
            local x, y, z = w.x, w.y, w.z
            if w.entity then
                local found, ex, ey, ez = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", w.entity, true)
                if found and type(ex) == "number" then
                    x, y, z = ex, ey, ez
                else
                    x = math.huge
                end
            end
            local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
            if d < best then
                best, near = d, w.text
            end
        end
    end
    return own
end

-- The game's list of rows
function C.list(real: any): any
    return setmetatable({
        open = function(rows: { any }): (boolean, string?)
            if not C.ready() then
                return real.open(rows)
            end
            menu, C.row = { rows = rows, title = C.head and C.head.title, body = C.head and C.head.body }, 1
            return true, nil
        end,
        is_open = function(): boolean
            return menu ~= nil or real.is_open()
        end,
        is_enabled = function(i: number): boolean
            if menu then
                local row = menu.rows[i]
                return not (type(row) == "table" and row.enabled == false)
            end
            return real.is_enabled(i)
        end,
        ours = function(): boolean
            return menu ~= nil
        end,
    }, { __index = real })
end

local LIGHT, GOLD, DARK = { 1, 0.95, 0.84 }, { 1, 0.80, 0.36 }, { 0.13, 0.08, 0.04 }
-- every picture
function C.draw(ui: any, stopped: boolean)
    local w, h = ui.viewport_size()
    if type(w) ~= "number" or w <= 0 or h <= 0 then
        return
    end
    drawn_at = clock
    if not C.on or stopped then
        return
    end
    local function put(x: number, y: number, s: string, px: number, c: { number }, a: number, weight: number, align: number)
        C.text_px(ui, x, y, s, px, c[1], c[2], c[3], a, weight, align)
    end
    local function broken(s: string, px: number, weight: number, wide: number): { string }
        return C.lines(s, function(t: string): boolean
            return C.measure_px(ui, t, px, weight) <= wide
        end)
    end
    local function board(x: number, y: number, bw: number, bh: number, a: number)
        ui.draw_rect(x, y, bw, bh, 0.07, 0.05, 0.04, 0.88 * a, h * 0.012)
        ui.draw_rect_outline(x, y, bw, bh, 0.72, 0.50, 0.26, 0.9 * a, h * 0.012, math.max(1, h * 0.0018))
    end
    if menu then
        local m = menu :: any
        local px, tp, bp = h * 0.024, h * 0.026, h * 0.019
        local bw = h * 0.46
        for _, row in m.rows do
            bw = math.max(bw, C.measure_px(ui, tostring(if type(row) == "table" then row.text else row), px, 1) + h * 0.07)
        end
        local title = if m.title and m.title ~= "" then broken(m.title, tp, 1, bw - h * 0.05) else {}
        local body = if m.body and m.body ~= "" then broken(m.body, bp, 0, bw - h * 0.05) else {}
        local shown = math.min(#m.rows, 8)
        local first = math.clamp(C.row - shown // 2, 1, #m.rows - shown + 1)
        local rh = px * 1.75
        local bh = h * 0.028 + #title * tp * 1.35 + #body * bp * 1.4 + shown * rh + (if #m.rows > shown then bp * 1.5 else 0)
        local x, y = (w - bw) / 2, h * 0.60 - bh / 2
        board(x, y, bw, bh, 1)
        y += h * 0.012
        for _, s in title do
            put(x + bw / 2, y, s, tp, GOLD, 1, 1, 1)
            y += tp * 1.35
        end
        for _, s in body do
            put(x + bw / 2, y, s, bp, LIGHT, 0.85, 0, 1)
            y += bp * 1.4
        end
        for i = first, first + shown - 1 do
            local row = m.rows[i]
            local s = tostring(if type(row) == "table" then row.text else row)
            local can = not (type(row) == "table" and row.enabled == false)
            if i == C.row then
                ui.draw_rect(x + h * 0.01, y, bw - h * 0.02, rh * 0.94, GOLD[1], GOLD[2], GOLD[3], if can then 0.95 else 0.45, h * 0.006)
            end
            put(x + bw / 2, y + px * 0.33, s, px, if i == C.row then DARK elseif can then LIGHT else { 0.6, 0.57, 0.5 }, 1, 1, 1)
            y += rh
        end
        if #m.rows > shown then
            put(x + bw / 2, y + bp * 0.2, string.format("%d / %d", C.row, #m.rows), bp, LIGHT, 0.7, 0, 1)
        end
    elseif near then
        local px = h * 0.022
        local bw = C.measure_px(ui, near, px, 1) + px * 2
        ui.draw_rect((w - bw) / 2, h * 0.80, bw, px * 1.9, 0.07, 0.05, 0.04, 0.82, px * 0.95)
        put(w / 2, h * 0.80 + px * 0.42, near, px, LIGHT, 1, 1, 1)
    end
    if note then
        local n = note :: any
        local a = math.clamp(math.min((clock - n.from) / 0.15, (n.till - clock) / 0.25), 0, 1)
        local tp, bp, bw = h * 0.025, h * 0.021, h * 0.62
        local title, body = broken(n.title, tp, 1, bw - h * 0.05), if n.body ~= "" then broken(n.body, bp, 0, bw - h * 0.05) else {}
        local x, y = (w - bw) / 2, h * 0.075
        board(x, y, bw, h * 0.03 + #title * tp * 1.35 + #body * bp * 1.42, a)
        y += h * 0.014
        for _, s in title do
            put(x + h * 0.025, y, s, tp, GOLD, a, 1, 0)
            y += tp * 1.35
        end
        for _, s in body do
            put(x + h * 0.025, y, s, bp, LIGHT, a, 0, 0)
            y += bp * 1.42
        end
    end
    if sub then
        local px = h * 0.023
        local rows = broken((sub :: any).text, px, 0, w * 0.5)
        local y = h * 0.90 - #rows * px * 1.4
        for _, s in rows do
            put(w / 2 + px * 0.07, y + px * 0.07, s, px, { 0, 0, 0 }, 0.9, 0, 1)
            put(w / 2, y, s, px, { 1, 1, 1 }, 1, 0, 1)
            y += px * 1.4
        end
    end
end

return C
