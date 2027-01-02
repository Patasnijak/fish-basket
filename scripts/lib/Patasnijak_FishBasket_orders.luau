--!strict
-- Fish Basket: fish orders, the second app on Jason's phone. Belongs into scripts/lib (the installer
-- puts it there); Patasnijak_FishBasket.luau does not run without it.
-- Buyers pin their orders to a board. Accept up to three, bring the fish to the buyer before the
-- time (played, not real) is up, and he pays much more than for a normal sale. They only order
-- fish you have already caught once, so every order can be done.

type Item = { key: string, want: number }
type Order = {
    from: string, kind: string, items: { Item }, pay: number, left: number, taken: boolean, text: number,
    fresh: number?, grams: number?, spear: boolean?, night: boolean?, at: number?,
}

local Orders: any = {}

-- must be the version of the script: a file left over from an older version is noticed
Orders.version = "2.0.0"

local SET = {
    taken = 3,          -- so many at once
    offers = 3,         -- so many more hang on the board
    species = 3,        -- fewer different fish caught than this: easy ones are ordered too (EASY)
    new_every = 240,    -- seconds until a new one takes the place of one that is gone
    offer_for = 5400,   -- seconds an order waits to be accepted
    refresh = 180,      -- seconds until he can ask for new notes again
    notes = "all",      -- the small notes at the left of the screen: "all" accepted orders, or only the "ready" ones
    knock = 0.5,        -- how loud the stamp is, 0 = silent
}

-- For somebody who has hardly fished yet: common fish, and the water they live in
local EASY = { mackerel = "salt", snapper_y = "salt", spade = "salt", catfish = "fresh", bluegill = "fresh", bass_lm = "fresh" }

-- How often each kind comes, how much more it pays, and the seconds you have for it
local KIND: { [string]: { chance: number, pay: number, time: number } } = {
    plain = { chance = 5, pay = 1.0, time = 7200 },
    fresh = { chance = 2, pay = 1.25, time = 5400 },
    big = { chance = 2, pay = 1.5, time = 9000 },
    spear = { chance = 1.5, pay = 1.3, time = 9000 },
    night = { chance = 1.5, pay = 1.4, time = 9000 },
    bulk = { chance = 0, pay = 1.5, time = 14400 }, -- only after a full stamp card: many fish
}
-- ... and how many times the normal price: common, uncommon, rare, legendary fish
local RARE_PAY = { 1.1, 1.3, 2.2, 3.0 }
local WAY_PAY, FAR_PAY, WAY_MAX = 12, 30, 300 -- for the way to the buyer: dollars per km, per km beyond NEAR, at most
-- The board is mixed: always somebody close by, and one from far away who pays for the way. Nobody
-- has to take the far one, and it costs nothing to leave it.
local NEAR = 5000 -- metres; closer than this is close by (at least the three closest are)
-- Regular customers: after so many orders he gives a star, and each star is worth more pay
local STARS, STAR_PAY = { 3, 8, 15 }, 0.05
-- Our stamp card: ten stamps, and the delivery after them (the red field) is cheaper for him. Counted with the deliveries.
local CARD, CARD_OFF = 11, 0.10
local HISTORY = 10 -- so many deliveries are kept in the order book
local KINDS = { "plain", "fresh", "big", "spear", "night" }

local SAY: { [string]: { [string]: { string } } } = {
    bulk = {
        en = { "Your card is full, and so are my tables. Bring me plenty!", "You never let me down. This is a big one, and I pay for it.", "Big party, and there is only one person I'd ask." },
        de = { "Deine Karte ist voll, und mein Laden auch. Bring mir viel!", "Auf dich ist Verlass. Das hier ist gross, und ich zahle gut.", "Grosses Fest, und da frage ich nur einen." },
        es = { "Tu tarjeta está llena y mi local también. ¡Trae mucho!", "Nunca me fallas. Esto es grande, y lo pago bien.", "Gran fiesta, y solo hay una persona a quien preguntar." },
    },
    plain = {
        en = { "Full house tonight. I need fish, and I need it soon!", "My supplier let me down. Can you help me out?", "Regulars keep asking for this. Bring me some, please.", "Nothing special, just good fish. I pay well." },
        de = { "Heute Abend ist volles Haus. Ich brauche Fisch, und zwar bald!", "Mein Lieferant lässt mich hängen. Kannst du aushelfen?", "Meine Stammgäste fragen ständig danach. Bring mir welche.", "Nichts Besonderes, einfach guter Fisch. Ich zahle gut." },
        es = { "Esta noche está todo lleno. ¡Necesito pescado, y pronto!", "Mi proveedor me ha fallado. ¿Me echas una mano?", "Mis clientes no paran de pedirlo. Tráeme alguno.", "Nada especial, solo buen pescado. Pago bien." },
    },
    fresh = {
        en = { "It ends up as sushi. So really fresh, no old stuff!", "My cook only takes fish that was swimming a moment ago.", "Straight from the water to my counter, please." },
        de = { "Daraus wird Sushi. Also ganz frisch, nichts Altes!", "Mein Koch nimmt nur Fisch, der eben noch geschwommen ist.", "Bitte direkt vom Wasser auf meine Theke." },
        es = { "Es para sushi. ¡Así que muy fresco, nada viejo!", "Mi cocinero solo acepta pescado que nadaba hace un momento.", "Del agua a mi mostrador, por favor." },
    },
    big = {
        en = { "A big party, one big fish. Small ones can stay in the water.", "I want a fish people take pictures of!", "It has to fill the whole plate. Bring me a heavy one." },
        de = { "Grosse Feier, grosser Fisch. Kleine können im Wasser bleiben.", "Ich will einen Fisch, von dem die Leute Fotos machen!", "Er muss die ganze Platte füllen. Bring mir einen schweren." },
        es = { "Gran fiesta, gran pez. Los pequeños pueden quedarse en el agua.", "¡Quiero un pez al que la gente le haga fotos!", "Tiene que llenar toda la bandeja. Tráeme uno pesado." },
    },
    spear = {
        en = { "A guest swears speared fish tastes better. Show him!", "No hook marks, please. Get your diving gear.", "Hunted under water, that's what I want on the menu." },
        de = { "Ein Gast schwört, harpunierter Fisch schmecke besser. Zeig es ihm!", "Bitte keine Hakenspuren. Hol deine Tauchausrüstung.", "Unter Wasser gejagt, so will ich es auf der Karte." },
        es = { "Un cliente jura que el pescado arponeado sabe mejor. ¡Demuéstraselo!", "Sin marcas de anzuelo, por favor. Saca tu equipo de buceo.", "Cazado bajo el agua, así lo quiero en la carta." },
    },
    night = {
        en = { "The best ones bite when everybody sleeps.", "Night shift! I only want what you catch in the dark.", "My grandfather only fished at night. He knew why." },
        de = { "Die besten beissen, wenn alle schlafen.", "Nachtschicht! Ich will nur, was du im Dunkeln fängst.", "Mein Grossvater fischte nur nachts. Er wusste, warum." },
        es = { "Los mejores pican cuando todos duermen.", "¡Turno de noche! Solo quiero lo que captures a oscuras.", "Mi abuelo solo pescaba de noche. Sabía por qué." },
    },
}

-- Warehouses talk about trucks and crates, not about pans and guests (as many lines as in SAY)
local TRADE = { ["Paul Fisher & Sons"] = true, ["Peterson Fisheries"] = true, ["Fish Bits Seafood Processing"] = true, ["Kingfishers Dock"] = true }
local SAY_TRADE: { [string]: { [string]: { string } } } = {
    plain = {
        en = { "The truck leaves tonight and a crate is still empty.", "One of our boats stayed in port. Can you help out?", "The markets keep asking for this. Bring us some, please.", "Weighed, paid, done. We take what you bring." },
        de = { "Heute Abend fährt der Laster, und eine Kiste ist noch leer.", "Eines unserer Boote blieb im Hafen. Kannst du aushelfen?", "Die Märkte fragen ständig danach. Bring uns welche.", "Gewogen, bezahlt, fertig. Wir nehmen, was du bringst." },
        es = { "El camión sale esta noche y queda una caja vacía.", "Uno de nuestros barcos se quedó en puerto. ¿Nos ayudas?", "Los mercados no paran de pedirlo. Tráenos alguno.", "Pesado, pagado y listo. Aceptamos lo que traigas." },
    },
    fresh = {
        en = { "It goes straight on ice. Only the freshest will do.", "This one flies out tonight. Fresh, or not at all.", "The inspector is coming. Bring it straight from the water." },
        de = { "Er kommt direkt aufs Eis. Nur der frischeste ist gut genug.", "Der fliegt heute Nacht noch weg. Frisch oder gar nicht.", "Der Prüfer kommt. Bring ihn direkt vom Wasser." },
        es = { "Va directo al hielo. Solo vale el más fresco.", "Este sale en avión esta noche. Fresco o nada.", "Viene el inspector. Tráelo recién sacado del agua." },
    },
    big = {
        en = { "A customer wants one huge fish. Our scales can take it.", "Small ones we have plenty of. Bring us a heavy one!", "We need a big one for the hook by the gate." },
        de = { "Ein Kunde will einen riesigen Fisch. Unsere Waage hält das aus.", "Kleine haben wir genug. Bring uns einen schweren!", "Wir brauchen einen grossen für den Haken am Tor." },
        es = { "Un cliente quiere un pez enorme. Nuestra báscula aguanta.", "Pequeños tenemos de sobra. ¡Tráenos uno pesado!", "Necesitamos uno grande para el gancho de la entrada." },
    },
    spear = {
        en = { "Speared fish sells for more. We need some.", "No torn mouths, please. Get your diving gear.", "The nets don't reach that deep. You do." },
        de = { "Harpunierter Fisch verkauft sich teurer. Wir brauchen welchen.", "Bitte keine zerrissenen Mäuler. Hol deine Tauchausrüstung.", "So tief kommen die Netze nicht. Du schon." },
        es = { "El pescado arponeado se vende más caro. Necesitamos.", "Sin bocas rotas, por favor. Saca tu equipo de buceo.", "Las redes no llegan tan hondo. Tú sí." },
    },
    night = {
        en = { "The night shift is on, but the crates are empty.", "Our boats only go out by day. The good ones bite at night.", "Bring us what bites in the dark. The gate stays open." },
        de = { "Die Nachtschicht läuft, aber die Kisten sind leer.", "Unsere Boote fahren nur am Tag. Die guten beissen nachts.", "Bring uns, was im Dunkeln beisst. Das Tor bleibt offen." },
        es = { "El turno de noche está listo, pero las cajas están vacías.", "Nuestros barcos solo salen de día. Los buenos pican de noche.", "Tráenos lo que pica a oscuras. La puerta queda abierta." },
    },
}
local THANKS_TRADE: { [string]: { string } } = {
    en = { "Just in time, the truck is about to leave!", "Good fish. Straight onto the ice with it!", "The scales don't lie. Fine catch!" },
    de = { "Gerade rechtzeitig, der Laster fährt gleich los!", "Guter Fisch. Sofort damit aufs Eis!", "Die Waage lügt nicht. Schöner Fang!" },
    es = { "¡Justo a tiempo, el camión está a punto de salir!", "Buen pescado. ¡Directo al hielo!", "La báscula no miente. ¡Buena captura!" },
}
-- Shops have shelves and customers, no pans and no guests (as many lines as in SAY)
local SHOP = { ["Jim's Mini Mart"] = true, ["Poppers Convenience Store"] = true, ["Ramon's Groceries"] = true }
local SAY_SHOP: { [string]: { [string]: { string } } } = {
    plain = {
        en = { "The fish shelf is empty, and the weekend is coming.", "The delivery didn't come. Can you help me out?", "Everybody asks for fresh fish, and all I have is tins.", "I put it next to the beer. It sells like crazy!" },
        de = { "Das Fischregal ist leer, und das Wochenende kommt.", "Die Lieferung kam nicht. Kannst du aushelfen?", "Alle fragen nach frischem Fisch, und ich habe nur Dosen.", "Ich lege ihn neben das Bier. Der geht weg wie nichts!" },
        es = { "El estante del pescado está vacío y llega el fin de semana.", "El reparto no ha llegado. ¿Me echas una mano?", "Todos piden pescado fresco y yo solo tengo latas.", "Lo pongo junto a la cerveza. ¡Se vende solo!" },
    },
    fresh = {
        en = { "My customers smell first and buy later. So, fresh please!", "The sign says \"caught today\". Make it true, please.", "Straight from the water into my display, please." },
        de = { "Meine Kunden riechen zuerst und kaufen dann. Also bitte frisch!", "Auf dem Schild steht «heute gefangen». Sorg bitte dafür, dass es stimmt.", "Bitte direkt vom Wasser in meine Auslage." },
        es = { "Mis clientes primero huelen y luego compran. ¡Así que fresco!", "El cartel dice «pescado hoy». Haz que sea verdad.", "Del agua a mi vitrina, por favor." },
    },
    big = {
        en = { "I want a big one in the window. People stop for that.", "It has to look good on the ice. Bring me a heavy one.", "The shop down the road has a big one. Mine must be bigger!" },
        de = { "Ich will einen grossen im Schaufenster. Da bleiben die Leute stehen.", "Er muss auf dem Eis etwas hermachen. Bring mir einen schweren.", "Der Laden weiter unten hat einen grossen. Meiner muss grösser sein!" },
        es = { "Quiero uno grande en el escaparate. La gente se para a mirar.", "Tiene que lucir sobre el hielo. Tráeme uno pesado.", "La tienda de abajo tiene uno grande. ¡El mío tiene que ser mayor!" },
    },
    spear = {
        en = { "My sign says \"speared by hand\". Now I need the fish.", "No hook marks, please. In the display, looks are everything.", "With the harpoon! No supermarket has that." },
        de = { "Auf meinem Schild steht «von Hand harpuniert». Jetzt brauche ich den Fisch.", "Bitte keine Hakenspuren. In der Auslage zählt das Aussehen.", "Mit der Harpune! Das hat kein Supermarkt." },
        es = { "Mi cartel dice «arponeado a mano». Ahora necesito el pescado.", "Sin marcas de anzuelo, por favor. En la vitrina cuenta el aspecto.", "¡Con arpón! Eso no lo tiene ningún supermercado." },
    },
    night = {
        en = { "I'm open late, and the good ones bite late.", "The night customers are the hungriest. Catch it in the dark!", "My first customers come at dawn. Have it caught by then." },
        de = { "Ich habe spät offen, und die guten beissen spät.", "Die Nachtkunden haben am meisten Hunger. Fang ihn im Dunkeln!", "Meine ersten Kunden kommen im Morgengrauen. Bis dann muss er gefangen sein." },
        es = { "Abro hasta tarde, y los buenos pican tarde.", "Los clientes de noche son los más hambrientos. ¡Píllalo a oscuras!", "Mis primeros clientes llegan al amanecer. Que esté pescado para entonces." },
    },
}
local THANKS_SHOP: { [string]: { string } } = {
    en = { "Perfect. It goes straight into the display!", "I'm going to need a bigger fridge!", "Sold by tonight, I promise you." },
    de = { "Perfekt. Der kommt gleich in die Auslage!", "Ich brauche wohl einen grösseren Kühlschrank!", "Bis heute Abend ist der verkauft, versprochen." },
    es = { "Perfecto. ¡Directo a la vitrina!", "¡Voy a necesitar una nevera más grande!", "Vendido antes de esta noche, te lo prometo." },
}
-- Stands and trucks have no house that could be full: this instead of the first line of SAY.plain
-- Every customer has a sign (sign_*.png) and an emblem for his stamp card (brand_*.png): the same in every language
local BRAND: { [string]: string } = {
    ["Peterson Fisheries"] = "peterson", ["Fish Bits Seafood Processing"] = "fishbits", ["Paul Fisher & Sons"] = "paul", ["Shrimp & Save"] = "shrimp",
    ["Cash's Crawfish"] = "cash", ["Chumbox Seafood"] = "chumbox", ["Ramon's Groceries"] = "ramon", ["Valentín's Cuban Cuisine"] = "valentin",
    ["Grassrivers Cafe & Deli"] = "grass", ["Mariana's Caféteria"] = "mariana", ["La Medusa"] = "medusa", ["The Rusty Anchor"] = "anchor",
    ["The Cheeky Mutineer"] = "mutineer", ["Tiki Touchdown"] = "tiki", ["Skeeter's"] = "skeeter", ["LaDonna's Soul Food"] = "ladonna",
    ["Paradise RV Park Bar"] = "paradise", ["Nate's Bar"] = "nate", ["Jim's Mini Mart"] = "jim", ["Poppers Convenience Store"] = "poppers",
    ["Chang Thai & Sushi"] = "chang", ["Calypso's Crab House"] = "calypso", ["Craw Mama!"] = "mama", ["Claws N' All"] = "claws",
    ["Sugar Hook'd"] = "sugar", ["Tasty Temaki Tequesta"] = "temaki", ["Tasty Temaki Ocean Beach"] = "temaki", ["Tasty Temaki Waning Sands"] = "temaki",
}
local STAND = { ["Cash's Crawfish"] = true, ["Chumbox Seafood"] = true, ["LaDonna's Soul Food"] = true, ["Claws N' All"] = true, ["Sugar Hook'd"] = true }
local QUEUE: { [string]: string } = {
    en = "The queue goes round the corner. I need fish, and I need it soon!",
    de = "Die Schlange geht um die Ecke. Ich brauche Fisch, und zwar bald!",
    es = "La cola da la vuelta a la esquina. ¡Necesito pescado, y pronto!",
}
local function words_of(from: string, kind: string, lang: string): { string }
    local all = (if TRADE[from] then SAY_TRADE elseif SHOP[from] then SAY_SHOP else SAY)[kind] or (if kind == "bulk" then SAY.bulk else SAY.plain)
    local words = all[lang] or all.en
    if STAND[from] and all == SAY.plain then
        words = table.clone(words)
        words[1] = QUEUE[lang] or QUEUE.en
    end
    return words
end

-- What the buyer says when he gets it (on the receipt)
local THANKS: { [string]: { [string]: { string } } } = {
    plain = {
        en = { "Just in time, the pan is already hot!", "You saved my evening. Thank you!", "My regulars will love you for this." },
        de = { "Gerade rechtzeitig, die Pfanne ist schon heiss!", "Du hast mir den Abend gerettet. Danke!", "Meine Stammgäste werden dich dafür lieben." },
        es = { "¡Justo a tiempo, la sartén ya está caliente!", "Me has salvado la noche. ¡Gracias!", "Mis clientes te van a adorar por esto." },
    },
    fresh = {
        en = { "It still smells of the sea. Perfect!", "That fresh? You must have been flying!" },
        de = { "Der riecht noch nach Meer. Perfekt!", "So frisch? Du bist wohl geflogen!" },
        es = { "Todavía huele a mar. ¡Perfecto!", "¿Tan fresco? ¡Has venido volando!" },
    },
    big = {
        en = { "What a beast! It hardly fits on the table.", "Everybody will want a picture of this one!" },
        de = { "Was für ein Brocken! Der passt kaum auf den Tisch.", "Von dem will jeder ein Foto machen!" },
        es = { "¡Menuda bestia! Casi no cabe en la mesa.", "¡Todos querrán una foto con este!" },
    },
    spear = {
        en = { "No hook marks at all. Beautiful work!", "Hunted by hand. You can taste that!" },
        de = { "Keine einzige Hakenspur. Schöne Arbeit!", "Von Hand gejagt. Das schmeckt man!" },
        es = { "Ni una marca de anzuelo. ¡Buen trabajo!", "Cazado a mano. ¡Eso se nota!" },
    },
    night = {
        en = { "While others sleep, you deliver. Respect!", "Grandfather was right about the night." },
        de = { "Andere schlafen, du lieferst. Respekt!", "Grossvater hatte recht mit der Nacht." },
        es = { "Otros duermen y tú entregas. ¡Respeto!", "El abuelo tenía razón con la noche." },
    },
}

local DAYS: { [string]: { string } } = {
    en = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" },
    de = { "Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag" },
    es = { "Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado" },
}

local STR: { [string]: { [string]: string } } = {
    fresh_notes = { en = "New notes", de = "Neue Zettel", es = "Nuevas notas" },
    fresh_soon = { en = "New notes in %d min", de = "Neue Zettel in %d Min.", es = "Nuevas notas en %d min" },
    more = { en = "Details", de = "Details", es = "Detalles" },
    wish = { en = "The order", de = "Der Auftrag", es = "El pedido" },
    when = { en = "%s, %02d:%02d", de = "%s, %02d:%02d Uhr", es = "%s, %02d:%02d" },
    delivered_on = { en = "Delivered: %s", de = "Geliefert: %s", es = "Entregado: %s" },
    number = { en = "Delivery no. %d", de = "Lieferung Nr. %d", es = "Entrega n.º %d" },
    s_orders = { en = "Orders: %d, fish: %d", de = "Aufträge: %d, Fische: %d", es = "Pedidos: %d, peces: %d" },
    s_earned = { en = "Earned here: $%d", de = "Hier verdient: $%d", es = "Ganado aquí: $%d" },
    s_none = { en = "You haven't delivered anything here yet.", de = "Hierhin hast du noch nichts geliefert.", es = "Aún no has entregado nada aquí." },
    s_last = { en = "Last here", de = "Zuletzt hier", es = "Últimas aquí" },
    s_pay = { en = "Pays you %d%% more", de = "Zahlt dir %d %% mehr", es = "Te paga un %d %% más" },
    n_ready = { en = "Ready to deliver: %d", de = "Bereit zum Abliefern: %d", es = "Listos para entregar: %d" },
    n_taken = { en = "%d of %d orders accepted", de = "%d von %d Aufträgen angenommen", es = "%d de %d pedidos aceptados" },
    n_notes = { en = "Notes on the board: %d", de = "Zettel an der Pinnwand: %d", es = "Notas en el tablón: %d" },
    r_next = { en = "%d more for the next star", de = "Noch %d bis zum nächsten Stern", es = "%d más para la próxima estrella" },
    r_star = { en = "New star: +%d%% pay!", de = "Neuer Stern: +%d %% Lohn!", es = "¡Nueva estrella: +%d %%!" },
    card_full = { en = "Card full! Now he has a big order for you", de = "Karte voll! Jetzt hat er einen Grossauftrag", es = "¡Tarjeta llena! Ahora tiene un gran pedido" },
    c_bulk = { en = "Big order: 50% more pay", de = "Grossauftrag: 50 % mehr Lohn", es = "Gran pedido: un 50 % más" },
    bulk_new = { en = "%s has a big order for you. It pays 50%% more!", de = "%s hat einen Grossauftrag für dich: 50 %% mehr Lohn!", es = "%s tiene un gran pedido para ti: ¡paga un 50 %% más!" },
    card_due = { en = "Card full: %d%% off", de = "Karte voll: %d %% Rabatt", es = "Tarjeta llena: -%d %%" },
    card_hint = { en = "Every %dth delivery: %d%% off, then a big order", de = "Jede %d. Lieferung: %d %% Rabatt, dann Grossauftrag", es = "Cada %d entregas: %d %% menos y un gran pedido" },
    r_all = { en = "Your best customer", de = "Dein bester Kunde", es = "Tu mejor cliente" },
    app = { en = "Fish Orders", de = "Fischaufträge", es = "Pedidos" },
    accepted = { en = "%d of %d accepted", de = "%d von %d angenommen", es = "%d de %d aceptados" },
    accept = { en = "Accept", de = "Annehmen", es = "Aceptar" },
    give_back = { en = "Give back", de = "Zurückgeben", es = "Devolver" },
    back = { en = "Back", de = "Zurück", es = "Volver" },
    open = { en = "Open", de = "Öffnen", es = "Abrir" },
    you = { en = "You", de = "Du", es = "Tú" },
    buyer = { en = "Deliver here", de = "Hierhin liefern", es = "Entregar aquí" },
    spot = { en = "Last caught here", de = "Hier zuletzt gefangen", es = "Capturado aquí" },
    km = { en = "%s away", de = "%s entfernt", es = "a %s" },
    delivered = { en = "Delivered", de = "Geliefert", es = "Entregado" },
    limit = { en = "You already have %d orders", de = "Du hast schon %d Aufträge", es = "Ya tienes %d pedidos" },
    c_fresh = { en = "At least %d%% fresh", de = "Mindestens %d %% frisch", es = "Al menos %d %% fresco" },
    c_big = { en = "At least %s", de = "Mindestens %s", es = "Al menos %s" },
    c_spear = { en = "Only with the harpoon", de = "Nur mit der Harpune", es = "Solo con arpón" },
    c_night = { en = "Caught from 22:00 to 5:00", de = "Gefangen von 22 bis 5 Uhr", es = "Capturado de 22:00 a 5:00" },
    watch_auto = { en = "Watch: night orders", de = "Uhr: Nachtaufträge", es = "Reloj: pedido nocturno" },
    watch_always = { en = "Watch: always", de = "Uhr: immer", es = "Reloj: siempre" },
    watch_off = { en = "Watch: off", de = "Uhr: aus", es = "Reloj: no" },
    real = { en = "Real time", de = "Echte Zeit", es = "Hora real" },
    in_game = { en = "Game time", de = "Spielzeit", es = "Hora del juego" },
    now = { en = "Now %s", de = "Jetzt %s", es = "Ahora %s" },
    from_short = { en = "from 22:00", de = "ab 22 Uhr", es = "desde 22:00" },
    from_night = { en = "time starts at 22:00", de = "Zeit läuft ab 22 Uhr", es = "cuenta desde las 22:00" },
    hours = { en = "%d h %d min", de = "%d Std. %d Min.", es = "%d h %d min" },
    minutes = { en = "%d min", de = "%d Min.", es = "%d min" },
    how_first = { en = "Pick a note, open it and accept the order", de = "Wähle einen Zettel, öffne ihn und nimm den Auftrag an", es = "Elige una nota, ábrela y acepta el pedido" },
    how = { en = "All there? Take it to the buyer and choose \"Deliver order\"", de = "Alles da? Bring es zum Händler und wähle «Auftrag liefern»",
        es = "¿Lo tienes todo? Llévalo al comprador y elige \"Entregar pedido\"" },
    in_salt = { en = "%s: in the sea, off piers and beaches", de = "%s: im Meer, an Stegen und Stränden", es = "%s: en el mar, muelles y playas" },
    in_fresh = { en = "%s: in lakes, ponds and rivers", de = "%s: in Seen, Teichen und Flüssen", es = "%s: en lagos, estanques y ríos" },
    none = { en = "All quiet", de = "Alles ruhig", es = "Todo tranquilo" },
    none_more = { en = "Nobody needs fish right now. Have a look again in a few minutes.",
        de = "Gerade braucht niemand Fisch. Schau in ein paar Minuten wieder vorbei.",
        es = "Ahora nadie necesita pescado. Vuelve a mirar en unos minutos." },
    board = { en = "Board", de = "Pinnwand", es = "Tablón" },
    book = { en = "Order book", de = "Auftragsbuch", es = "Libro de pedidos" },
    map = { en = "Map", de = "Karte", es = "Mapa" },
    help = { en = "Help", de = "Hilfe", es = "Ayuda" },
    h_key = { en = "interact", de = "Interagieren", es = "interactuar" },
    h_rmb = { en = "Right mouse", de = "Maus rechts", es = "Ratón dcho." },
    buyers = { en = "Fish buyers", de = "Fischhändler", es = "Compradores" },
    caught = { en = "Where you last caught them", de = "Wo du sie zuletzt gefangen hast", es = "Dónde los capturaste" },
    no_spots = { en = "Catch a fish, and its place appears here.", de = "Fang einen Fisch, dann erscheint hier seine Stelle.", es = "Captura un pez y su lugar aparecerá aquí." },
    zoom = { en = "Zoom in", de = "Vergrössern", es = "Ampliar" },
    whole = { en = "Whole map", de = "Ganze Karte", es = "Mapa entero" },
    way = { en = "Navigation", de = "Navi", es = "Navegación" },
    way_off = { en = "Navigation off", de = "Navi aus", es = "Quitar navegación" },
    way_set = { en = "Navigation: %s", de = "Navi: %s", es = "Navegación: %s" },
    look = { en = "Right stick: look around", de = "Rechter Stick: umschauen", es = "Stick derecho: mirar" },
    look_keys = { en = "I J K L: look around", de = "I J K L: umschauen", es = "I J K L: mirar" },
    waits = { en = "Waiting for your order: $%d", de = "Wartet auf deinen Auftrag: $%d", es = "Espera tu pedido: $%d" },
    offers = { en = "Has an order on the board: $%d", de = "Hat einen Auftrag an der Pinnwand: $%d", es = "Tiene un pedido en el tablón: $%d" },
    record = { en = "Record: %s", de = "Rekord: %s", es = "Récord: %s" },
    earned = { en = "Earned with orders", de = "Mit Aufträgen verdient", es = "Ganado con pedidos" },
    n_orders = { en = "%d delivered", de = "%d geliefert", es = "%d entregados" },
    n_fish = { en = "%d fish", de = "%d Fische", es = "%d peces" },
    best = { en = "Best one: $%d from %s", de = "Bester: $%d von %s", es = "El mejor: $%d de %s" },
    all_sales = { en = "All fish sales together: $%d", de = "Alle Fischverkäufe zusammen: $%d", es = "Todas las ventas de pescado: $%d" },
    customers = { en = "Your customers", de = "Deine Kunden", es = "Tus clientes" },
    stars = { en = "Stars after %d, %d and %d orders. Each star: +%d%% pay", de = "Sterne nach %d, %d und %d Aufträgen. Jeder Stern: +%d %% Lohn",
        es = "Estrellas con %d, %d y %d pedidos. Cada una: +%d %% de pago" },
    last = { en = "Last deliveries", de = "Letzte Lieferungen", es = "Últimas entregas" },
    no_last = { en = "Nothing delivered yet. Your first order will be written down here.", de = "Noch nichts geliefert. Dein erster Auftrag wird hier eingetragen.",
        es = "Aún no has entregado nada. Tu primer pedido se anotará aquí." },
    star = { en = "%s gives you a star: +%d%% pay from now on", de = "%s gibt dir einen Stern: ab jetzt +%d %% Lohn", es = "%s te da una estrella: +%d %% de pago desde ahora" },
    new = { en = "New fish orders on your phone", de = "Neue Fischaufträge auf deinem Handy", es = "Nuevos pedidos de pescado en tu teléfono" },
    late = { en = "Too late: %s no longer needs the fish", de = "Zu spät: %s braucht den Fisch nicht mehr", es = "Demasiado tarde: %s ya no necesita el pescado" },
    ready = { en = "Order complete: take it to %s", de = "Auftrag komplett: bring ihn zu %s", es = "Pedido completo: llévalo a %s" },
}

-- K is what the script lends: K.species, K.by_key, K.name(species), K.kg(grams), K.lang(), K.log,
-- K.notes() (the fish book), K.price(fish), K.left(fish) (freshness), K.raw(fish), K.fresh_on,
-- K.basket(), K.cooler_fish(), K.buyers (names), K.places[buyer] (x, y), K.pos() (his place), K.in_car(), K.unit(), K.save(), K.earned() (all sales), K.go(x, y, buyer) (navigation there), K.going(x, y), K.stay() (navigation off), K.later(text) (a line at the bottom, soon).
-- D draws: see the end of Patasnijak_FishBasket_book.luau.
function Orders.start(K: any, D: any): any
for lang, words in K.cn or {} do -- Chinese
    local zh = words.orders
    for id, entry in STR do
        entry[lang] = zh.strings[id]
    end
    for list, w in { [SAY] = zh.say, [SAY_TRADE] = zh.trade, [SAY_SHOP] = zh.shop, [THANKS] = zh.thanks } :: any do
        for kind, entry in list do
            entry[lang] = w[kind]
        end
    end
    for list, w in { [THANKS_TRADE] = zh.thanks_trade, [DAYS] = zh.days, [THANKS_SHOP] = zh.thanks_shop, [QUEUE] = zh.queue } :: any do
        list[lang] = w
    end
end
local app: any = { icon = "order_icon", id = "patasnijak_fish_orders" }
local list: { Order } = {}
local clock, wait, unsaved = 0.0, 5.0, 0.0
local sel = 1
local sel_at, limit_at = -9.0, -9.0
local details = false
local me: any = nil -- where he is, looked up once a second
local me_wait, goal_now, riding = 0.0, nil :: any, false
local show_until = -9.0 -- the small note at the side, after a catch
local receipt: any = nil -- what was just delivered
local CARD_STAMP = 3.7 -- ... and the one on the stamp card
local STAMP = 1.3 -- seconds until the stamp hits it
-- how long ago, by the computer's own clock: every picture gets a new step (the script itself runs less often)
local function age(r: any): number
    local now = K.vise.perf.now_ms()
    r.ms = r.ms or now - (clock - r.at) * 1000
    return (now - r.ms) / 1000
end
pcall(function() math.randomseed(math.floor(K.vise.perf.now_ms() * 1000) % 2147483647) end) -- not the same board every time
local real, real_time = false, "" -- the watch of the app shows the computer's time (Square); never the one beside the notes
local game_time, dark = "", false -- the game's clock ("21:14"), and whether it is 22:00 to 5:00
-- The watch outside the app: with an open night order, always, or never (Triangle on the first page of the app)
local WATCH_WHEN, STORAGE_WATCH = { "auto", "always", "off" }, "fish_basket_watch"
local watch_when = 1
do
    local got, kept = pcall(K.vise.storage.get, STORAGE_WATCH)
    watch_when = if got then table.find(WATCH_WHEN, tostring(kept)) or 1 else 1
end
local wanted_until = -9.0 -- the police is after him: his stars need the corner where the watch is
local night_open = false -- an accepted night order still misses fish
local starting = true -- the board fills up for the first time
local ready_told: { [Order]: boolean } = {}
-- The order book: per buyer orders, dollars and fish, the best order, and the last deliveries (newest first)
type Customer = { n: number, sum: number, fish: number }
type Done = { from: string, kind: string, pay: number, items: { Item }, grams: { number }?, day: number?, hour: number?, min: number?, text: number? }
local customers: { [string]: Customer } = {}
local best: { pay: number, from: string }? = nil
local history: { Done } = {}
-- In the order book: 1 = his customers, 2 = the last deliveries; the line, and whether it is opened
local shelf = { side = 2, line = 1, open = false, at = -9.0, names = {} :: { string } }
local refreshed_at = -math.huge
local PAGES = { "board", "book", "map" }
local page_now, turned_at, turned = 1, -9.0, 1
-- The map page: the chosen place, zoomed in or not, and the middle of the picture (in units of the map)
type Spot = { id: string, x: number, y: number, name: string, key: string?, buyer: string?, gx: number, gy: number, row: number, dx: number, dy: number }
local spots: { Spot } = {}
local spot_id, zoomed, input_at, way_at, way_name = "", false, 0.0, -9.0, ""
local cam_x, cam_y, cam_s, cam_at = 650.0, 777.0, 0.0, 0.0
local free: { x: number, y: number }? = nil -- moved by hand

local function stars(buyer: string): number
    local c, k = customers[buyer], 0
    for i, n in STARS do
        k = if c and c.n >= n then i else k
    end
    return k
end

local function say(id: string, ...: any): string
    local text = STR[id][K.lang()] or STR[id].en
    if K.cjk and K.cjk.on then -- (names of places have their own translation)
        local args = { ... }
        for i, v in args do
            args[i] = K.cjk.place[v] or v
        end
        return if #args > 0 then string.format(text, table.unpack(args)) else text
    end
    return if select("#", ...) > 0 then string.format(text, ...) else text
end

local function known(): { any }
    local out = {}
    local notes = K.notes()
    for _, s in K.species do
        if notes[s.key] then
            table.insert(out, s)
        end
    end
    return out
end

local function count(taken: boolean): number
    local n = 0
    for _, o in list do
        n += if o.taken == taken then 1 else 0
    end
    return n
end

-- Is this fish good enough for the order?
local function fits(o: Order, f: any): boolean
    return K.raw(f)
        and (o.fresh == nil or K.left(f) >= o.fresh)
        and (o.grams == nil or f.grams >= o.grams)
        and (not o.spear or f.how == "h")
        and (not o.night or f.night == true)
end

-- The fish for it out of these lists, the cheapest first; the second value says if all are there
local function pick(o: Order, from: { { any } }): ({ any }, boolean, { number })
    local out, all, have = {}, true, {}
    for i, item in o.items do
        local good = {}
        for _, fish in from do
            for _, f in fish do
                if f.key == item.key and fits(o, f) then
                    table.insert(good, f)
                end
            end
        end
        table.sort(good, function(a, b)
            return K.price(a) < K.price(b)
        end)
        have[i] = #good
        all = all and #good >= item.want
        for n = 1, math.min(item.want, #good) do
            table.insert(out, good[n])
        end
    end
    return out, all, have
end

local function round_to(v: number, step: number): number
    return math.max(math.floor(v / step + 0.5), 1) * step
end

-- One new order, only with fish he has caught before. nil = nothing found this time.
local function invent(avoid: { [string]: boolean }?): Order?
    local fish = known()
    local notes = K.notes()
    local beginner = #fish < SET.species
    if beginner then
        for key in EASY do
            if notes[key] == nil and K.by_key[key] then
                table.insert(fish, K.by_key[key])
            end
        end
    end
    local total = 0
    for _, k in KINDS do
        total += KIND[k].chance
    end
    local roll, kind = math.random() * total, "plain"
    for _, k in KINDS do
        roll -= KIND[k].chance
        if roll < 0 then
            kind = k
            break
        end
    end
    if beginner or (kind == "fresh" and not K.fresh_on) then
        kind = "plain"
    end
    if kind == "spear" then -- only what he has already speared once
        local speared = {}
        for _, s in fish do
            if notes[s.key].spear then
                table.insert(speared, s)
            end
        end
        if #speared == 0 then
            kind = "plain"
        else
            fish = speared
        end
    end
    -- not twice the same fish on the board
    local used: { [string]: boolean }, busy: { [string]: number } = {}, {}
    for name in avoid or {} do
        busy[name] = 1
    end
    for _, o in list do
        busy[o.from] = (busy[o.from] or 0) + 1
        for _, item in o.items do
            used[item.key] = true
        end
    end
    local free = {}
    for _, s in fish do
        if not used[s.key] then
            table.insert(free, s)
        end
    end
    if #free == 0 then
        return nil
    end
    -- who is close by, and what is missing on the board
    local me = K.pos()
    local close: { [string]: boolean } = {}
    local order: { { name: string, d: number } } = {}
    for _, name in K.buyers do
        local to = K.places[name]
        table.insert(order, { name = name, d = if me and to then math.sqrt((me.x - to.x) ^ 2 + (me.y - to.y) ^ 2) else 0 })
    end
    table.sort(order, function(a, b)
        return a.d < b.d
    end)
    for i, b in order do
        close[b.name] = i <= 3 or b.d < NEAR
    end
    local near_n, far_n = 0, 0
    for _, o in list do
        if not o.taken then
            if close[o.from] then
                near_n += 1
            else
                far_n += 1
            end
        end
    end
    local want_near = beginner or near_n == 0 or far_n > 0
    local buyers, others = {}, {}
    for _, b in order do
        if not busy[b.name] then
            table.insert(if close[b.name] == want_near then buyers else others, b.name)
        end
    end
    if #buyers == 0 and not (beginner and #others > 0 and near_n > 0) then
        buyers = others
    end
    if #buyers == 0 then
        return nil
    end
    local o: Order = { from = buyers[math.random(#buyers)], kind = kind, items = {}, pay = 0, left = SET.offer_for, taken = false,
        text = math.random(#SAY[kind].en) }
    local kinds = if (kind == "plain" or kind == "fresh") and #free > 1 and math.random() < 0.45 then 2 else 1
    local worth = 0
    for _ = 1, kinds do
        local s = table.remove(free, math.random(#free)) :: any
        local most = if kind == "big" or s.rarity == 4 or notes[s.key] == nil then 1 elseif kind == "plain" and s.rarity == 1 then 3 else 2
        local want = if most == 1 then 1 else math.random(if kinds == 1 and most == 3 then 2 else 1, most)
        local grams = (s.min + (s.max - s.min) * 0.35) * 1000 -- what such a fish weighs, more or less
        if kind == "big" then
            -- heavy, but no heavier than what he has caught already
            local best = notes[s.key].best
            grams = math.max(best * (0.7 + 0.25 * math.random()), s.min * 1000)
            grams = math.min(round_to(grams, if grams >= 20000 then 5000 elseif grams >= 5000 then 1000 elseif grams >= 1000 then 100 else 10), best)
            o.grams = grams
        end
        worth += K.price({ key = s.key, grams = grams }) * want * RARE_PAY[s.rarity]
        table.insert(o.items, { key = s.key, want = want })
    end
    if kind == "fresh" then
        o.fresh = if math.random() < 0.5 then 95 else 90
    end
    o.spear = kind == "spear" or nil
    o.night = kind == "night" or nil
    local way = 0
    local to = K.places[o.from]
    if me and to then
        local d = math.sqrt((me.x - to.x) ^ 2 + (me.y - to.y) ^ 2)
        way = math.min((math.min(d, NEAR) * WAY_PAY + math.max(d - NEAR, 0) * FAR_PAY) / 1000, WAY_MAX)
    end
    o.pay = round_to((worth * KIND[kind].pay + 15 + way) * (1 + STAR_PAY * stars(o.from)), 5)
    return o
end

-- Has he all ten stamps, so that the next delivery is the cheaper one? Then his notes cost less (o.full = the price without that)
local function card_due(buyer: string): boolean
    local c = customers[buyer]
    return c ~= nil and c.n % CARD == CARD - 1
end
local function card_prices()
    for _, v in list do
        local o = v :: any
        local due = card_due(o.from)
        if due and not o.full then
            o.full = o.pay
            o.pay = round_to(o.full * (1 - CARD_OFF), 5)
        elseif not due and o.full then
            o.pay, o.full = o.full, nil
        end
    end
end

-- The thanks for a full card: many fish of one or two kinds he knows, none too rare, with a lot of time and good pay
local function big_order(from: string): Order?
    local notes, good, any = K.notes(), {}, {}
    for _, s in known() do
        if notes[s.key] then
            table.insert(if s.rarity <= 2 then good else any, s)
        end
    end
    local o: Order = { from = from, kind = "bulk", items = {}, pay = 0, left = KIND.bulk.time, taken = false, text = math.random(#SAY.bulk.en) }
    local worth = 0
    if #good == 0 then
        good = any
    end
    if #good == 0 then
        return nil
    end
    for i, want in if #good > 1 then { 3, 2 } else { 4 } do
        local s = table.remove(good, math.random(#good)) :: any
        worth += K.price({ key = s.key, grams = (s.min + (s.max - s.min) * 0.35) * 1000 }) * want * RARE_PAY[s.rarity]
        table.insert(o.items, { key = s.key, want = want })
    end
    local way, me, to = 0, K.pos(), K.places[from]
    if me and to then
        local d = math.sqrt((me.x - to.x) ^ 2 + (me.y - to.y) ^ 2)
        way = math.min((math.min(d, NEAR) * WAY_PAY + math.max(d - NEAR, 0) * FAR_PAY) / 1000, WAY_MAX)
    end
    o.pay = round_to((worth * KIND.bulk.pay + 15 + way) * (1 + STAR_PAY * stars(from)), 5)
    return o
end

local function at_hand(): { { any } }
    return { K.basket(), K.cooler_fish() }
end

-- New notes for the ones he doesn't want; accepted orders stay. Now and then only.
local function refresh_left(): number
    return math.max((if K.quick then 3 else SET.refresh) - (clock - refreshed_at), 0)
end
local function refresh()
    if refresh_left() > 0 then
        return
    end
    local old: { [string]: boolean }, n = {}, 0
    for i = #list, 1, -1 do
        if not list[i].taken and list[i].kind ~= "bulk" then
            old[list[i].from] = true
            table.remove(list, i)
            n += 1
        end
    end
    local made = 0
    for _ = 1, SET.offers - count(false) do -- (a big order stays)
        -- (somebody else than before; with few fish known only the nearest ask, so they may come again)
        local o = (if #known() >= SET.species then invent(old) else nil) or invent()
        if o then
            table.insert(list, o)
            made += 1
        end
    end
    refreshed_at, sel, sel_at = clock, 1, clock
    wait = math.max(wait, 60)
    K.log(string.format("orders: board changed, %d notes gone, %d new", n, made))
    K.save()
end

-- ---------------------------------------------------------------------------
-- For the script
-- ---------------------------------------------------------------------------

function app.reset()
    list, ready_told, sel, wait, starting = {}, {}, 1, 5, true
    app.loaded = true
    goal_now, receipt, details = nil, nil, false
    customers, best, history = {}, nil, {}
    shelf.side, shelf.line, shelf.open, refreshed_at = 2, 1, false, -math.huge
end

-- "$buyer|kind|pay|seconds|taken|text|freshness|grams|fish.number+fish.number"
function app.encode(parts: { string })
    for _, o in list do
        local items = {}
        for _, item in o.items do
            table.insert(items, item.key .. "." .. item.want)
        end
        table.insert(parts, string.format("$%s|%s|%d|%d|%d|%d|%d|%d|%s", o.from, o.kind, (o :: any).full or o.pay, math.max(o.left, 0), if o.taken then 1 else 0,
            o.text, o.fresh or 0, o.grams or 0, table.concat(items, "+")))
    end
    -- the order book: "*b|buyer|orders|dollars|fish", "*s|dollars|buyer" (the best),
    -- "*h|buyer|kind|pay|fish.number+...|grams.grams|weekday.hour.minute.text" (the last two since the details)
    for name, c in customers do
        table.insert(parts, string.format("*b|%s|%d|%d|%d", name, c.n, c.sum, c.fish))
    end
    if best then
        table.insert(parts, string.format("*s|%d|%s", best.pay, best.from))
    end
    local size = 0
    for _, part in parts do
        size += #part + 1
    end
    for _, h in history do
        local items = {}
        for _, item in h.items do
            table.insert(items, item.key .. "." .. item.want)
        end
        local row = string.format("*h|%s|%s|%d|%s", h.from, h.kind, h.pay, table.concat(items, "+"))
        if h.grams and h.day then
            local g = {}
            for _, v in h.grams do
                table.insert(g, string.format("%.0f", v))
            end
            row ..= string.format("|%s|%d.%d.%d.%d", table.concat(g, "."), h.day, h.hour or 0, h.min or 0, h.text or 1)
        end
        size += #row + 1
        if size > 3900 then
            break -- the story save holds 4096 bytes: the oldest deliveries go first
        end
        table.insert(parts, row)
    end
end

local function decode_items(text: string): { Item }
    local out: { Item } = {}
    for _, one in string.split(text, "+") do
        local key, want = string.match(one, "^([%w_]+)%.(%d+)$")
        if key and K.by_key[key] then
            table.insert(out, { key = key, want = tonumber(want) :: number })
        end
    end
    return out
end

local function decode_book(field: string)
    local p = string.split(field, "|")
    if p[1] == "*b" and #p >= 5 then
        local n, sum, fish = tonumber(p[3]), tonumber(p[4]), tonumber(p[5])
        if n and sum and fish then
            customers[p[2]] = { n = n, sum = sum, fish = fish }
        end
    elseif p[1] == "*s" and #p >= 3 and tonumber(p[2]) then
        best = { pay = tonumber(p[2]) :: number, from = p[3] }
    elseif p[1] == "*h" and #p >= 5 and tonumber(p[4]) then
        local h: Done = { from = p[2], kind = p[3], pay = tonumber(p[4]) :: number, items = decode_items(p[5]) }
        local day, hour, min, text = string.match(p[7] or "", "^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
        if day then
            h.grams, h.day, h.hour, h.min, h.text = {}, tonumber(day), tonumber(hour), tonumber(min), tonumber(text)
            for v in string.gmatch(p[6], "%d+") do
                table.insert(h.grams :: { number }, tonumber(v) :: number)
            end
        end
        table.insert(history, h)
    end
end

function app.decode(field: string): boolean
    if string.sub(field, 1, 1) == "*" then
        decode_book(field)
        return true
    elseif string.sub(field, 1, 1) ~= "$" then
        return false
    end
    local p = string.split(string.sub(field, 2), "|")
    local kind, pay, left = p[2], tonumber(p[3]), tonumber(p[4])
    if #p < 9 or KIND[kind] == nil or pay == nil or left == nil or table.find(K.buyers, p[1]) == nil then
        return true
    end
    local o: Order = { from = p[1], kind = kind, items = {}, pay = pay, left = left, taken = p[5] == "1", text = tonumber(p[6]) or 1,
        fresh = if p[7] ~= "0" then tonumber(p[7]) else nil, grams = if p[8] ~= "0" then tonumber(p[8]) else nil,
        spear = kind == "spear" or nil, night = kind == "night" or nil }
    o.items = decode_items(p[9])
    if #o.items > 0 then
        table.insert(list, o)
        ready_told[o] = true -- not told again after loading
        starting = false
    end
    return true
end

-- Nothing of that while the game loads (its clock stands still then) or shows a film. Natives only answer in the tick.
local strips: { any } = {}
local calm, calm_wait = false, 0.0
local loaded_at, minute = 0.0, nil :: any
local function yes(name: string): boolean
    local ok, v = K.call(name, "->b")
    return ok and v == true
end
local function read_clock()
    local got, now = pcall(function() return K.vise.time.date("%H:%M") end)
    real_time = if got and type(now) == "string" and string.match(now, "^%d%d:%d%d$") then string.gsub(now, "^0", "") else ""
    local ok, h = K.call("CLOCK::GET_CLOCK_HOURS", "->i32")
    local ok2, m = K.call("CLOCK::GET_CLOCK_MINUTES", "->i32")
    if ok and ok2 and type(h) == "number" and type(m) == "number" then
        game_time, dark = string.format("%d:%02d", h, m), h >= 22 or h < 5
    end
end
local function find_strips()
    strips, night_open = {}, false
    for _, o in list do
        if o.taken then
            local _, all, have = pick(o, at_hand())
            night_open = night_open or (o.night == true and not all)
            if K.notes_mode() == "all" or all or (clock < show_until and app.about == o) or (riding and goal_now and goal_now.order == o) then
                table.insert(strips, { o = o, all = all, have = have })
            end
        end
    end
    table.sort(strips, function(a, b) -- complete ones first, the most urgent on top
        return if a.all ~= b.all then a.all else a.o.left < b.o.left
    end)
end

-- An accepted night order: its time starts with the first night, not by day when he can't catch anything for it
local function not_yet(o: Order): boolean
    return o.taken and o.night == true and not dark and o.left >= KIND.night.time
end

function app.tick(dt: number)
    clock += dt
    if clock >= calm_wait then
        calm_wait = clock + 0.3
        if app.loaded then
            app.loaded, loaded_at, minute = nil, clock, nil
        end
        if loaded_at then
            local ok, m = K.call("CLOCK::GET_CLOCK_MINUTES", "->i32")
            if yes("DLC::GET_IS_LOADING_SCREEN_ACTIVE") or not ok or minute == nil then
                minute = if ok then m else nil
            elseif m ~= minute or clock - loaded_at > 60 then
                loaded_at = nil :: any
            end
        end
        calm = loaded_at == nil and not yes("ANIMSCENE::_IS_CUTSCENE_PLAYING") and not yes("CAMERA::IS_SCREEN_FADED_OUT")
        read_clock()
        find_strips()
        local ok, ped = K.call("PLAYER::PLAYER_PED_ID", "->h")
        if ok and type(ped) == "string" and K.vise.native.handle_valid(ped) then
            local got, stars_now = K.call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
            if got and type(stars_now) == "number" and stars_now > 0 then
                wanted_until = clock + 12 -- (they stay and fade for a while afterwards)
            end
        end
    end
    local r = receipt
    local card_hit = r and r.knocked and not r.knocked_card and age(r) >= CARD_STAMP - 0.03
    if r and (card_hit or (not r.knocked and age(r) >= STAMP - 0.03)) then
        r.knocked, r.knocked_card = true, card_hit or nil
        if SET.knock > 0 then
            pcall(function()
                K.vise.audio.play_at("Patasnijak_FishBasket/stamp.wav", 0, 0, 0, { volume = SET.knock })
            end)
        end
    end
    card_prices()
    wait -= dt
    me_wait -= dt
    if me_wait <= 0 then
        me_wait = 1
        me, riding = K.pos(), K.in_car()
        goal_now = app.goal()
    end
    unsaved += dt
    local gone = false
    for i = #list, 1, -1 do
        local o = list[i]
        if not not_yet(o) then
            o.left -= dt
        end
        if o.left <= 0 then
            table.remove(list, i)
            gone = true
            K.log(string.format("orders: %s ran out (%s)", o.from, if o.taken then "accepted" else "offer"))
            if o.taken then
                K.later(say("late", o.from))
            end
        end
    end
    if wait <= 0 then
        wait = 20
        if count(false) < SET.offers then
            local o = invent()
            if o then
                table.insert(list, o)
                gone = true
                K.log(string.format("orders: new from %s (%s), $%d", o.from, o.kind, o.pay))
            end
            if starting and o and count(false) < SET.offers then
                wait = 0.5 -- the first ones come together, later ones one by one
            else
                if starting and count(false) > 0 then
                    K.later(say("new"))
                end
                starting = false
                wait = if o then SET.new_every else 30
            end
        end
    end
    if gone or (unsaved > 60 and count(true) > 0) then
        unsaved = 0
        K.save()
    end
end

-- Something went into the basket or the cooler: is an order complete now?
function app.look(key: string?)
    for _, o in list do
        for _, item in o.items do
            if o.taken and item.key == key then
                show_until, me_wait = clock + 7, 0
                app.about = o
            end
        end
        if o.taken and not ready_told[o] then
            local _, all = pick(o, at_hand())
            if all then
                ready_told[o] = true
                K.later(say("ready", o.from))
            end
        end
    end
end

-- The accepted order of this buyer (a complete one first), the fish for it out of these lists,
-- whether all are there, and a line about it
function app.at(buyer: string, from: { { any } }): (Order?, { any }, boolean, string)
    for _, o in list do
        if o.taken and o.from == buyer then
            local fish, all, have = pick(o, from)
            local bits = {}
            for i, item in o.items do
                table.insert(bits, string.format("%d/%d %s", math.min(have[i], item.want), item.want, K.name(K.by_key[item.key])))
            end
            return o, fish, all, table.concat(bits, ", ") .. " · $" .. o.pay
        end
    end
    return nil, {}, false, ""
end

-- (always the same words for the same delivery)
local function thanks_of(o: any): string
    local all = if TRADE[o.from] then THANKS_TRADE elseif SHOP[o.from] then THANKS_SHOP else THANKS[o.kind] or THANKS.plain
    local words = all[K.lang()] or all.en
    return "\"" .. words[(o.pay // 5) % #words + 1] .. "\""
end

function app.done(o: Order, fish: { any })
    local rows: { any }, by = {}, {} :: { [string]: any }
    for _, f in fish do
        local row = by[f.key]
        if row == nil then
            row = { key = f.key, n = 0, grams = 0 }
            by[f.key] = row
            table.insert(rows, row)
        end
        row.n += 1
        row.grams += f.grams
    end
    -- written into the order book
    local before = stars(o.from)
    local c = customers[o.from] or { n = 0, sum = 0, fish = 0 }
    customers[o.from] = c
    c.n += 1
    c.sum += o.pay
    c.fish += #fish
    if best == nil or o.pay > best.pay then
        best = { pay = o.pay, from = o.from }
    end
    local function now(name: string): number?
        local ok, v = K.call(name, "->i32")
        return if ok and type(v) == "number" then v else nil
    end
    local grams = {}
    for i, item in o.items do
        grams[i] = if by[item.key] then by[item.key].grams else 0
    end
    table.insert(history, 1, { from = o.from, kind = o.kind, pay = o.pay, items = o.items, grams = grams, text = o.text,
        day = (now("CLOCK::GET_CLOCK_DAY_OF_WEEK") or 0) % 7, hour = now("CLOCK::GET_CLOCK_HOURS") or 0, min = now("CLOCK::GET_CLOCK_MINUTES") or 0 })
    while #history > HISTORY do
        table.remove(history)
    end
    receipt = { from = o.from, pay = o.pay, rows = rows, at = clock, stars = stars(o.from), new = stars(o.from) > before, n = c.n, card = true,
        thanks = thanks_of(o) }
    if stars(o.from) > before then
        K.later(say("star", o.from, math.floor(stars(o.from) * STAR_PAY * 100 + 0.5)))
        K.log(string.format("orders: star %d from %s", stars(o.from), o.from))
    end
    if c.n % CARD == 0 then
        local b = big_order(o.from)
        if b then
            if count(false) >= SET.offers then
                for n = 1, #list do
                    if not list[n].taken and list[n].kind ~= "bulk" then
                        table.remove(list, n)
                        break
                    end
                end
            end
            table.insert(list, b)
            K.later(say("bulk_new", o.from))
            K.log(string.format("orders: card full, big order from %s, $%d", o.from, b.pay))
        end
    end
    me_wait = 0
    local i = table.find(list, o)
    if i then
        table.remove(list, i)
    end
    card_prices()
    wait = math.max(wait, 30)
    K.log(string.format("orders: delivered to %s (%s), $%d", o.from, o.kind, o.pay))
end

-- Where to go next, for the car's navigation: with a complete order to its buyer, else to the
-- place where he last caught a fish that is still missing (the order accepted last comes first)
function app.goal(): any
    local best: any, rank = nil, -math.huge
    local lost: any = nil -- a fish whose place isn't known (caught before the fish book kept places)
    for _, o in list do
        if o.taken then
            local _, all, have = pick(o, at_hand())
            if all then
                local v = 1e9 - o.left
                if v > rank then
                    best, rank = { buyer = o.from, id = "b:" .. o.from, order = o }, v
                end
            elseif (o.at or 0) > rank then
                for i, item in o.items do
                    local n = K.notes()[item.key]
                    if have[i] < item.want and n and n.x and n.y then
                        best, rank = { x = n.x, y = n.y, fish = item.key, id = string.format("f:%s:%s", o.from, item.key), order = o }, o.at or 0
                        break
                    elseif have[i] < item.want and not lost then
                        lost = { fish = item.key, water = if EASY[item.key] then say("in_" .. EASY[item.key], K.name(K.by_key[item.key])) else nil, id = string.format("u:%s:%s", o.from, item.key), order = o }
                    end
                end
            end
        end
    end
    return best or lost
end

-- For the start page: how many are ready to deliver, and a line about the board
function app.news(): { ready: number, text: string }
    local ready, taken = 0, 0
    for _, o in list do
        if o.taken then
            taken += 1
            local _, all = pick(o, at_hand())
            ready += if all then 1 else 0
        end
    end
    return { ready = ready, text = if ready > 0 then say("n_ready", ready) elseif taken > 0 then say("n_taken", taken, SET.taken) else say("n_notes", #list) }
end

-- Does this buyer wait for an accepted order, and are all the fish for one of them at hand?
function app.wants(buyer: string): (boolean, boolean)
    local waits = false
    for _, o in list do
        if o.taken and o.from == buyer then
            waits = true
            local _, all = pick(o, at_hand())
            if all then
                return true, true
            end
        end
    end
    return waits, false
end

-- ---------------------------------------------------------------------------
-- The board
-- ---------------------------------------------------------------------------

function app.label(): string
    return say("app")
end

function app.opened()
    -- accepted ones first, then by time
    table.sort(list, function(a, b)
        if a.taken ~= b.taken then
            return a.taken
        end
        return a.left < b.left
    end)
    sel, sel_at, details, me_wait, page_now, zoomed, free = 1, clock, false, 0, 1, false, nil
    shelf.side, shelf.line, shelf.open = 2, 1, false
end

-- Circle on an opened note: back to the board (true = done)
function app.back(): boolean
    local was = details or zoomed or shelf.open
    details, zoomed, free, shelf.open = false, false, nil, false
    return was
end

-- All places on the map: the buyers, and where each fish was last caught
local BUYER_ROW = math.clamp(290 // math.max(math.ceil((#K.buyers + 2) / 3), 1), 18, 28) -- (three columns; the fish below need the rest)
local FISH_COLS, FISH_W, FISH_H = 10, 73, 41 -- (more than three rows of fish: smaller ones)
local function cell(i: number): (number, number) -- (the last column starts two rows further down: there hangs the watch)
    local c = if i <= 2 then i - 1 elseif i <= 4 then i else i + 1
    return c % 3, c // 3
end
local function find_spots()
    spots = {}
    for i, name in K.buyers do
        local at = K.places[name]
        if at then
            local col, line = cell(i)
            table.insert(spots, { id = name, x = at.x, y = at.y, name = name, buyer = name, gx = col * 246, gy = line * BUYER_ROW, row = line, dx = 0, dy = 0 })
        end
    end
    local notes, n = K.notes(), 0
    local first = math.ceil((#K.buyers + 2) / 3)
    for _, s in K.species do
        local note = notes[s.key]
        n += if note and note.x and note.y then 1 else 0
    end
    FISH_COLS, FISH_W, FISH_H = if n > 30 then 13 else 10, if n > 30 then 56 else 73, if n > 30 then 34 else 41
    n = 0
    for _, s in K.species do
        local note = notes[s.key]
        if note and note.x and note.y then
            -- many at one place: fanned out around it
            local k = 0
            for _, other in spots do
                if other.key and (other.x - note.x) ^ 2 + (other.y - note.y) ^ 2 < 160 * 160 then
                    k += 1
                end
            end
            table.insert(spots, { id = s.key, x = note.x, y = note.y, name = K.name(s), key = s.key, gx = n % FISH_COLS * FISH_W, gy = n // FISH_COLS * FISH_H, row = first + n // FISH_COLS,
                dx = math.sqrt(k) * math.cos(k * 2.4), dy = math.sqrt(k) * math.sin(k * 2.4) })
            n += 1
        end
    end
end

local function spot(): (Spot?, number)
    for i, p in spots do
        if p.id == spot_id then
            return p, i
        end
    end
    return spots[1], 1
end

-- The way to a buyer on or off (the map page and the order book)
local function way_to(x: number, y: number, buyer: string?, name: string)
    if K.going(x, y) then
        K.stay()
        way_at, way_name = clock, ""
        K.log("map: navigation off")
    elseif K.go(x, y, buyer) then
        way_at, way_name = clock, name
        K.log("map: navigation to " .. name)
    end
end

local function map_input(hit: any, typed: any)
    local dt = math.clamp(clock - input_at, 0, 0.1)
    input_at = clock
    local p = spot()
    if not p then
        return
    end
    if hit("A") or typed("ENTER") then
        zoomed, free = not zoomed, nil
        return
    elseif hit("Y") or typed("X") then
        way_to(p.x, p.y, p.buyer, p.name)
        return
    end
    local dx = (if hit("DPAD_RIGHT") or typed("RIGHT") then 1 else 0) - (if hit("DPAD_LEFT") or typed("LEFT") then 1 else 0)
    local dy = (if hit("DPAD_DOWN") or typed("DOWN") then 1 else 0) - (if hit("DPAD_UP") or typed("UP") then 1 else 0)
    if dx ~= 0 or dy ~= 0 then
        local to: Spot?, near = nil, math.huge
        for _, q in spots do
            if q ~= p then
                local along, aside
                if zoomed then -- the next one on the map in that direction
                    local ex, ey = (q.x - p.x) / 12 + (q.dx - p.dx) * 26, (p.y - q.y) / 12 + (q.dy - p.dy) * 26
                    along, aside = ex * dx + ey * dy, math.abs(ex * dy) + math.abs(ey * dx)
                    if along > 1 and aside <= along * 1.2 and along + aside * 2 < near then
                        to, near = q, along + aside * 2
                    end
                elseif dy ~= 0 then -- the list beside it: one row up or down
                    if q.row == p.row + dy and math.abs(q.gx - p.gx) < near then
                        to, near = q, math.abs(q.gx - p.gx)
                    end
                elseif q.row == p.row and (q.gx - p.gx) * dx > 0 and (q.gx - p.gx) * dx < near then
                    to, near = q, (q.gx - p.gx) * dx
                end
            end
        end
        if to then
            spot_id, sel_at, free = to.id, clock, nil
        end
        return
    end
    if zoomed then
        local down = K.vise.input.is_down
        local x, y = K.vise.input.pad_axis("RX") or 0, K.vise.input.pad_axis("RY") or 0
        if math.abs(x) + math.abs(y) < 0.2 then
            x = (if down(0x4C) then 1 else 0) - (if down(0x4A) then 1 else 0)
            y = (if down(0x49) then 1 else 0) - (if down(0x4B) then 1 else 0)
        end
        if x ~= 0 or y ~= 0 then
            local from = free or { x = cam_x, y = cam_y }
            free = { x = math.clamp(from.x + x * 620 * dt, 40, 1260), y = math.clamp(from.y - y * 620 * dt, 40, 1515) }
        end
    end
end

-- The seven best customers (the ones without an order yet last)
local function find_names()
    local names = {}
    for _, name in K.buyers do
        table.insert(names, name)
    end
    for name in customers do
        if table.find(names, name) == nil then
            table.insert(names, name)
        end
    end
    table.sort(names, function(a, b)
        local x, y = customers[a], customers[b]
        local sx, sy = if x then x.sum else 0, if y then y.sum else 0
        return if sx ~= sy then sx > sy else a < b
    end)
    while #names > 7 do
        table.remove(names)
    end
    shelf.names = names
end

local function book_input(hit: any, typed: any)
    local rows = if shelf.side == 1 then #shelf.names else #history
    shelf.line = math.clamp(shelf.line, 1, math.max(rows, 1))
    local dx = (if hit("DPAD_RIGHT") or typed("RIGHT") then 1 else 0) - (if hit("DPAD_LEFT") or typed("LEFT") then 1 else 0)
    local dy = (if hit("DPAD_DOWN") or typed("DOWN") then 1 else 0) - (if hit("DPAD_UP") or typed("UP") then 1 else 0)
    if dx ~= 0 and not shelf.open then
        local side = if dx < 0 or #history == 0 then 1 else 2
        if side ~= shelf.side then
            shelf.side, shelf.at = side, clock
            shelf.line = math.clamp(shelf.line, 1, math.max(if side == 1 then #shelf.names else #history, 1))
        end
    elseif dy ~= 0 then -- (also with a page open: the one before or after it)
        local to = math.clamp(shelf.line + dy, 1, math.max(rows, 1))
        if to ~= shelf.line then
            shelf.line, shelf.at = to, clock
        end
    elseif (hit("A") or typed("ENTER")) and rows > 0 and not shelf.open then
        shelf.open, shelf.at = true, clock
    elseif shelf.open and (hit("Y") or typed("X")) then
        local name = if shelf.side == 1 then shelf.names[shelf.line] else history[shelf.line].from
        local to = K.places[name]
        if to then
            way_to(to.x, to.y, name, name)
        end
    end
end

function app.input(hit: any, typed: any)
    sel = math.clamp(sel, 1, math.max(#list, 1))
    -- L1 / R1: the board and the order book
    local left, right = hit("L1") or typed("Q"), hit("R1") or typed("E")
    if (left or right) and not details and not shelf.open then
        turned_at, turned = clock, if right then 1 else -1
        page_now = (page_now - 1 + turned) % #PAGES + 1
        zoomed, free, cam_s = false, nil, 0
        if PAGES[page_now] == "map" then
            find_spots()
        elseif PAGES[page_now] == "book" then
            find_names()
            shelf.side, shelf.line = if #history > 0 then 2 else 1, 1
        end
        return
    end
    if page_now ~= 1 then
        if PAGES[page_now] == "map" then
            map_input(hit, typed)
        elseif PAGES[page_now] == "book" then
            book_input(hit, typed)
        end
        return
    end
    if not details and (hit("Y") or typed("X")) then
        refresh()
        return
    end
    local dx = (if hit("DPAD_RIGHT") or typed("RIGHT") then 1 else 0) - (if hit("DPAD_LEFT") or typed("LEFT") then 1 else 0)
    local dy = (if hit("DPAD_DOWN") or typed("DOWN") then 1 else 0) - (if hit("DPAD_UP") or typed("UP") then 1 else 0)
    if dx ~= 0 or dy ~= 0 then
        local to = math.clamp(sel + dx, 1, math.max(#list, 1))
        local cols = math.max(3, math.ceil(#list / 2))
        if dy > 0 and sel <= cols and #list > cols then
            to = math.min(sel + cols, #list)
        elseif dy < 0 and sel > cols then
            to = sel - cols
        end
        if to ~= sel then
            sel, sel_at = to, clock
        end
        return
    end
    local o = list[sel]
    if not o then
        return
    end
    local yes = hit("A") or typed("ENTER")
    if not details then
        if yes then
            details, sel_at = true, clock
        end
        return
    end
    if not o.taken and yes then
        if count(true) >= SET.taken then
            limit_at = clock
            return
        end
        o.taken, o.left, o.at = true, KIND[o.kind].time, clock
        sel_at = clock
        local _, all = pick(o, at_hand())
        ready_told[o] = all or nil
        K.log(string.format("orders: accepted from %s (%s), $%d", o.from, o.kind, o.pay))
        K.save()
    elseif o.taken and (hit("Y") or typed("X")) then
        if o.kind == "bulk" then -- (back on the board: he waits for it)
            o.taken = false
        else
            table.remove(list, sel)
        end
        details = false
        K.log("orders: given back to " .. o.from)
        K.save()
    end
end

-- what else the buyer asks for
local function rule_of(o: Order): string?
    return if o.fresh then say("c_fresh", o.fresh) elseif o.grams then say("c_big", K.kg(o.grams))
        elseif o.kind == "bulk" then say("c_bulk") elseif o.spear then say("c_spear") elseif o.night then say("c_night") else nil
end

local function time_text(seconds: number): string
    local min = math.max(math.ceil(seconds / 60), 1)
    return if min >= 60 and min % 60 == 0 then (min // 60) .. " h" elseif min >= 60 then say("hours", min // 60, min % 60) else say("minutes", min)
end

local function far_text(to: any): string?
    if me == nil or to == nil then
        return nil
    end
    local d = math.sqrt((me.x - to.x) ^ 2 + (me.y - to.y) ^ 2)
    local s = if K.unit() == "lb" then string.format("%.1f mi", d / 1609) else string.format("%.1f km", d / 1000)
    if K.cjk and K.cjk.on then
        s = string.gsub(string.gsub(s, " mi", " 英里"), " km", " 公里")
    end
    return say("km", if K.lang() == "de" or K.lang() == "es" then (string.gsub(s, "%.", ",")) else s)
end

local AMBER = { 0.93, 0.66, 0.17 }
local INK, FADED, RED, GREEN, LIGHT = D.INK, D.FADED, D.RED, { 0.17, 0.35, 0.20 }, { 1, 0.95, 0.84 }

-- a dark label on the board
local function plate(x: number, y: number, s: string, size: number, align: number)
    local w = D.width(s, size, D.TYPE) + 30
    local left = if align == 2 then x - w elseif align == 1 then x - w / 2 else x
    if y > 790 then -- beside the buttons at the bottom: like theirs
        D.box(left, y - 24, w, 48, 0.13, 0.07, 0.03, 0.62, 10)
    else
        D.box(left, y - 20, w, 40, 0, 0, 0, 0.5, 8)
    end
    D.text(left + 15, y + size * 0.3, s, size, D.TYPE, LIGHT, 1)
end

-- A pocket watch with the game's time (x y = the middle of its face, r = how big). Its window shows the sky: sun,
-- sunset or moon; green figures = 22:00 to 5:00, the night the buyers ask for
local function draw_watch(x: number, y: number, r: number, shown: string, blue: boolean)
    local k = r / 121 -- (the picture: 300 x 330, the face at 150 185, 121 to its edge)
    local h, m = string.match(shown, "(%d+):(%d+)")
    local hour = tonumber(h) or 0
    D.image("watch_" .. (if hour >= 20 or hour < 5 then "night" elseif hour >= 18 or hour < 7 then "dusk" else "day"), x - 150 * k, y - 185 * k, 300 * k, 330 * k, 1, 1, 1, 1)
    D.box(x - 48 * k, y + 13 * k, 96 * k, 38 * k, 0.60, 0.42, 0.12, 1, 6 * k)
    D.box(x - 46 * k, y + 15 * k, 92 * k, 34 * k, 0.985, 0.955, 0.86, 1, 5 * k)
    local minutes = hour * 60 + (tonumber(m) or 0)
    for _, hand in { { minutes / 720, 52, 6.5 }, { minutes / 60, 84, 4 } } do
        local a = hand[1] * 2 * math.pi
        local dx, dy = math.sin(a) * k, -math.cos(a) * k
        D.line(x - dx * 16 + 2 * k, y - dy * 16 + 3 * k, x + dx * hand[2] + 2 * k, y + dy * hand[2] + 3 * k, { 0.72, 0.64, 0.48 }, hand[3] * k)
        D.line(x - dx * 16, y - dy * 16, x + dx * hand[2], y + dy * hand[2], { 0.10, 0.13, 0.24 }, hand[3] * k)
    end
    D.dot(x, y, 8 * k, { 0.45, 0.30, 0.08 }, 1)
    D.dot(x, y, 6 * k, { 0.90, 0.72, 0.32 }, 1)
    D.text(x, y + 42 * k, shown, 30 * k, D.TYPE, if blue then { 0.12, 0.30, 0.60 } elseif dark then GREEN else INK, 1, 1)
end
-- Square: the real time on it, and back. `bx` = where that button stands at the bottom of the page
function app.turn_watch(back: boolean?)
    if back then
        real = false
    elseif real_time ~= "" and app.board_option.now() == 1 then
        real = not real
        K.log("watch: " .. (if real then "real time" else "game time"))
    end
end
function app.next_watch()
    watch_when = watch_when % #WATCH_WHEN + 1
    pcall(K.vise.storage.set, STORAGE_WATCH, WATCH_WHEN[watch_when])
    K.log("watch: " .. WATCH_WHEN[watch_when])
end
app.watch_option = { id = "watch", values = WATCH_WHEN, now = function(): number
    return watch_when
end, set = function(n: number)
    watch_when = n
    pcall(K.vise.storage.set, STORAGE_WATCH, WATCH_WHEN[n])
end }
local hung = 1 -- 2 = no watch on the boards of the app
do
    local got, kept = pcall(K.vise.storage.get, "fish_basket_board")
    hung = if got and kept == "off" then 2 else 1
end
app.board_option = { id = "board", values = { "on", "off" }, now = function(): number
    return hung
end, set = function(n: number)
    hung, real = n, false
    pcall(K.vise.storage.set, "fish_basket_board", if n == 2 then "off" else "on")
end }
function app.watch_label(): string
    return say("watch_" .. WATCH_WHEN[watch_when])
end
function app.draw_watch(bx: number)
    if game_time ~= "" and hung == 1 then
        local x, y, r = 1355, 114, 120
        local k = r / 121
        D.image("watch_links", x - 320 * k, y - 185 * k, 340 * k, 250 * k, 1, 1, 1, 1)
        draw_watch(x, y, r, if real then real_time else game_time, real)
        if real_time ~= "" then
            D.button(bx, 802, "X", say(if real then "in_game" else "real"), LIGHT)
        end
    end
end

local function draw_stars(x: number, y: number, n: number, size: number)
    for i = 1, #STARS do
        D.image(if i <= n then "order_star" else "order_star_off", x + (i - 1) * (size + 3), y, size, size, 1, 1, 1, 1)
    end
end

-- his sign, a picture with his name on it (424 x 136 with its shadow)
local function sign_of(name: string): string?
    local file = BRAND[name]
    if file == "temaki" then -- (three shops of the same name)
        file = if string.find(name, "Ocean") then "temaki_o" elseif string.find(name, "Waning") then "temaki_w" else "temaki_t"
    end
    return if file then "sign_" .. file else nil
end
-- the pin of a note once more, in front of his sign; x, y = the note
local PIN_X, PIN_Y, PIN_BIG = { 259, 262, 263 }, { 0, 0, 1 }, { -1, 1, 3 } -- where it is in the pictures (594 wide), a bit off in the big ones
local function pin_head(pin: number, x: number, y: number, big: boolean)
    D.image("order_pin_" .. pin, x - 20 + (PIN_X[pin] + (if big then PIN_BIG[pin] else 0)) * 440 / 594, y - 20 + PIN_Y[pin] * 440 / 594, 72 * 440 / 594, 72 * 440 / 594, 1, 1, 1, 1)
end
local function sign(name: string, x: number, y: number, w: number): boolean
    local file = sign_of(name)
    if file then
        D.image(file, x, y, w, w * 136 / 424, 1, 1, 1, 1)
    end
    return file ~= nil
end

-- the price; with a full card the old one stands above it, crossed out
local function draw_price(o: any, x: number, y: number, size: number)
    D.text(x, y, "$" .. o.pay, size, D.HAND, GREEN, 1)
    if o.full then
        local old, over = "$" .. o.full, y - size * 0.86 -- (in a line above it)
        local w = D.width(old, size * 0.44, D.HAND)
        D.text(x + 2, over, old, size * 0.44, D.HAND, FADED, 1)
        D.box(x - 1, over - size * 0.15, w + 6, 2.6, RED[1], RED[2], RED[3], 1, 1)
        D.text(x + w + 14, over, string.format("-%d%%", CARD_OFF * 100), size * 0.44, D.HAND, RED, 1)
    end
end

-- In which order the fields of a card are stamped: any free one can be next. Always the same order for the same card of
-- the same customer, so what is stamped stays where it is; the red field is always the last.
local function card_dice(name: string, round: number): number
    local v = round * 97 + 7
    for i = 1, #name do
        v = (v * 31 + string.byte(name, i)) % 10007
    end
    return v
end
local function card_fields(name: string, round: number): { number }
    local fields, dice = {}, card_dice(name, round)
    for n = 1, CARD do
        fields[n] = n
    end
    for n = CARD - 1, 2, -1 do
        dice = (dice * 73 + 41) % 10007
        local other = dice // 7 % n + 1
        fields[n], fields[other] = fields[other], fields[n]
    end
    return fields
end
-- where exactly the stamp lands in a field: nobody stamps exactly in the middle
local function card_spot(name: string, round: number, field: number): (number, number, number)
    local dice = (card_dice(name, round) * 7 + field * 389) % 10007
    if field == CARD then
        return 389, 94, 1
    end
    return 139 + (field - 1) % 5 * 48 + dice % 7 - 3, 60 + (field - 1) // 5 * 67 + dice // 7 % 7 - 3, dice // 49 % 6 + 1
end

-- His card number "round" with n stamps on it
local function draw_card(name: string, round: number, n: number, bx: number, by: number, k: number, a: number)
    D.image("card_blank_2", bx, by, 440 * k, 190 * k, 1, 1, 1, a)
    if BRAND[name] then
        D.image("brand_" .. BRAND[name], bx + 24 * k, by + 56 * k, 76 * k, 76 * k, 1, 1, 1, a)
    end
    local fields = card_fields(name, round)
    for i = 1, n do
        local field = fields[i]
        local x, y, print = card_spot(name, round, field)
        local size = if field == CARD then 69 else 53
        D.image(if field == CARD then "card_fish_full" else "card_fish_" .. print, bx + (x - size / 2) * k, by + (y - size / 2) * k, size * k, size * k, 1, 1, 1, a)
    end
end

-- The round stamp that comes down on it at CARD_STAMP seconds, like the one on the receipt
local function draw_card_tool(name: string, round: number, n: number, since: number, by: number, a: number)
    local after = since - CARD_STAMP
    if after < -0.75 or after > 1 then
        return
    end
    local function soft(p: number): number
        p = math.clamp(p, 0, 1)
        return p * p * (3 - 2 * p)
    end
    local field = card_fields(name, round)[n]
    local x, y = card_spot(name, round, field)
    local come, fall = soft((after + 0.75) / 0.6), math.clamp((after + 0.13) / 0.13, 0, 1) ^ 2
    local lift, leave = soft((after - 0.22) / 0.35), soft((after - 0.35) / 0.65)
    local up = if after < 0 then (40 + 80 * (1 - come)) * (1 - fall) else 34 * lift + 80 * leave
    local side = 120 * (1 - come) + 140 * leave
    local w = (if field == CARD then 124 else 96) * (1 + 0.16 * math.min(up / 80, 1.5))
    local there = math.min(come * 3, 1) * math.clamp((1 - leave) * 2, 0, 1)
    D.image("card_shadow", x - 55 + side * 0.8 + up * 0.3, by + y - 42 + up * 0.35, 112, 90, 1, 1, 1, a * there * 0.6 * (1 - math.clamp(up / 140, 0, 1)))
    D.image(if field == CARD then "card_tool_gold" else "card_tool_blue", x - w / 2 + side, by + y - up - 262 / 360 * w, w, w, 1, 1, 1, a * there)
end

local function draw_note(o: Order, x: number, y: number, on: boolean, pin: number)
    D.image((if o.kind == "bulk" then "order_gold_note_" else "order_note_") .. pin, x - 20, y - 20, 440, 620, 1, 1, 1, 1)
    local left, right = x + 30, x + 370
    local low = if sign(o.from, if hung == 1 and y < 200 and x > 900 then x + 8 else x + 38, y + 12, if hung == 1 and y < 200 and x > 900 then 284 else 324) then 14 else 0
    if low > 0 then
        pin_head(pin, x, y, true)
    end
    if low == 0 then
        D.text(left, y + 78, o.from, D.fit(o.from, 44, D.HAND, 282), D.HAND, INK, 1)
    end
    local texts = words_of(o.from, o.kind, K.lang())
    for i, row in D.lines(texts[math.clamp(o.text, 1, #texts)], 22, D.NOTE, 310) do
        D.text(left, y + 84 + low + i * 29, row, 22, D.NOTE, INK, 1)
    end
    local _, all, have = pick(o, at_hand())
    local yy = y + 214
    for i, item in o.items do
        local s = K.by_key[item.key]
        local name = K.name(s)
        D.image(item.key, left - 4, yy, 92, 46, 1, 1, 1, 1)
        D.text(left + 98, yy + 31, name, D.fit(name, 22, D.NOTE, 188), D.NOTE, INK, 1)
        local enough = have[i] >= item.want
        D.text(right, yy + 33, string.format("%d/%d", math.min(have[i], item.want), item.want), 30, D.HAND, if enough then GREEN else INK, 1, 2)
        yy += 56
    end
    local rule = rule_of(o)
    if rule then
        D.text(left, yy + 24, rule, D.fit(rule, 19, D.TYPE, 340), D.TYPE, RED, 1)
        if o.night and game_time ~= "" then
            local now = say("now", game_time) .. (if not dark and (not o.taken or not_yet(o)) then " · " .. say("from_night") else "")
            D.text(left, yy + 49, now, D.fit(now, 19, D.TYPE, 340), D.TYPE, if dark then GREEN else FADED, 1)
        end
    end
    if not o.taken and stars(o.from) > 0 then
        draw_stars(right - 84, y + 379, stars(o.from), 25)
    end
    local far = if (o :: any).full then say("card_due", CARD_OFF * 100) else far_text(K.places[o.from])
    if far then
        D.text(left, y + (if (o :: any).full then 388 else 398), far, D.fit(far, 18, D.TYPE, if o.taken then 175 else 240), D.TYPE, if (o :: any).full then RED else FADED, 1)
    end
    draw_price(o, left, y + 466, 58)
    D.text(right, y + 462, time_text(if o.taken then o.left else KIND[o.kind].time), 18, D.TYPE, if o.taken and o.left < 900 then RED else FADED, 1, 2)
    D.box(left, y + 484, 340, 1.6, FADED[1], FADED[2], FADED[3], 0.5, 0)
    if o.kind == "bulk" then
        D.image("card_bulk", x + 280, y + 470, 112, 112, 1, 1, 1, 1)
    end
    if o.taken then
        D.image(string.format("order_stamp_%s_%s", K.lang(), if all then "ready" else "taken"), x + 172, y + 362, 220, 90, 1, 1, 1, 1)
        if on then
            D.button(left, y + 520, "Y", say("give_back"), FADED)
        end
    elseif on then
        if clock - limit_at < 2.5 then
            local s = say("limit", SET.taken)
            D.text(left, y + 528, s, D.fit(s, 24, D.BOLD, 340), D.BOLD, RED, 1)
        else
            D.button(left, y + 520, "A", say("accept"), INK)
        end
    end
end

-- The two pages of the app, with the buttons that change between them
local tabs_end = 0.0 -- where the row of tabs ends
-- (names, which one is open, which way and when it was turned; returns where the row ends)
function app.draw_tabs(names: { string }, now: number, way: number, way_at: number): number
    local x = 112
    x += D.side(x + 22, 118, -1, LIGHT, if way < 0 then way_at else -9) + 14
    for i, s in names do
        local on = now == i
        local w = D.width(s, 19, D.TYPE) + 34
        if on then
            D.box(x, 98, w, 40, 0.97, 0.93, 0.84, 1, 8)
        else
            D.box(x, 98, w, 40, 0, 0, 0, 0.5, 8)
        end
        D.text(x + 17, 124, s, 19, D.TYPE, if on then INK else LIGHT, 1)
        x += w + 8
    end
    D.side(x + 24, 118, 1, LIGHT, if way > 0 then way_at else -9)
    return x + 48
end
local function draw_tabs()
    local names = {}
    for i, id in PAGES do
        names[i] = say(id)
    end
    tabs_end = app.draw_tabs(names, page_now, turned, turned_at)
end

-- The order book: what he earned, his customers, and the last deliveries
local function draw_book()
    D.image("order_ledger", 64, 134, 1372, 656, 1, 1, 1, 1)
    local orders, sum, fish = 0, 0, 0
    if #shelf.names == 0 then
        find_names()
    end
    local names = shelf.names
    for _, c in customers do
        orders += c.n
        sum += c.sum
        fish += c.fish
    end
    -- left page
    local L, R = 122, 712
    D.text(L, 204, say("earned"), D.fit(say("earned"), 42, D.HAND, 590), D.HAND, INK, 1)
    local money = "$" .. sum
    local size = D.fit(money, 92, D.HAND, 350)
    D.text(L, 280, money, size, D.HAND, GREEN, 1)
    D.text(R, 248, say("n_orders", orders), 21, D.TYPE, INK, 1, 2)
    D.text(R, 278, say("n_fish", fish), 21, D.TYPE, INK, 1, 2)
    local top = best
    if top then
        local s = say("best", top.pay, top.from)
        D.text(L, 322, s, D.fit(s, 23, D.NOTE, 590), D.NOTE, INK, 1)
    end
    D.text(L, 350, say("all_sales", K.earned()), 17, D.TYPE, FADED, 1)
    D.box(L, 364, R - L, 1.6, FADED[1], FADED[2], FADED[3], 0.5, 0)
    D.text(L, 406, say("customers"), 40, D.HAND, INK, 1)
    local step = math.min(48, 320 / #names)
    for i, name in names do
        local c, y = customers[name], 406 + i * step
        local k = stars(name)
        local n = if c then c.n else 0
        if shelf.side == 1 and shelf.line == i then
            D.box(L - 12, y - 30, R - L + 24, 42, AMBER[1], AMBER[2], AMBER[3], 0.4, 7)
        end
        D.text(L, y, name, D.fit(name, 22, D.NOTE, 262), D.NOTE, if n > 0 then INK else FADED, if n > 0 then 1 else 0.75)
        draw_stars(L + 276, y - 22, k, 26)
        -- how far it is to the next star
        local next_star = STARS[k + 1]
        if next_star then
            local from = if k > 0 then STARS[k] else 0
            D.box(L + 374, y - 13, 70, 9, INK[1], INK[2], INK[3], 0.16, 4.5)
            if n > from then
                D.box(L + 374, y - 13, 70 * (n - from) / (next_star - from), 9, 0.80, 0.55, 0.14, 1, 4.5)
            end
            D.text(L + 452, y - 2, n .. "/" .. next_star, 16, D.TYPE, FADED, 1)
        else
            D.text(L + 374, y - 2, say("n_orders", n), D.fit(say("n_orders", n), 16, D.TYPE, 118), D.TYPE, FADED, 1)
        end
        if c then
            D.text(R, y, "$" .. c.sum, 28, D.HAND, GREEN, 1, 2)
        end
    end
    local hint = say("stars", STARS[1], STARS[2], STARS[3], math.floor(STAR_PAY * 100 + 0.5))
    D.text(L, 758, hint, D.fit(hint, 16, D.TYPE, 590), D.TYPE, FADED, 1)
    -- right page
    L, R = 790, 1378
    D.text(L, 204, say("last"), 42, D.HAND, INK, 1)
    if #history == 0 then
        for i, row in D.lines(say("no_last"), 25, D.NOTE, 530) do
            D.text(L + 40, 208 + i * 53, row, 25, D.NOTE, FADED, 1)
        end
    end
    for i, h in history do
        local y = 220 + i * 53 -- the ruled lines of the picture
        if shelf.side == 2 and shelf.line == i then
            D.box(L - 10, y - 46, R - L + 20, 44, AMBER[1], AMBER[2], AMBER[3], 0.4, 7)
        end
        D.text(L, y - 14, tostring(orders - i + 1), 17, D.TYPE, FADED, 1)
        local x = L + 40
        for _, item in h.items do
            D.image(item.key, x, y - 40, 68, 34, 1, 1, 1, 1)
            x += 70
            if item.want > 1 then
                D.text(x, y - 13, item.want .. "x", 22, D.HAND, INK, 1)
                x += 26
            end
        end
        local tx = L + 240
        D.text(tx, y - 13, h.from, D.fit(h.from, 21, D.NOTE, 245), D.NOTE, INK, 1)
        D.text(R, y - 11, "+$" .. h.pay, 31, D.HAND, GREEN, 1, 2)
    end
end

local function draw_message(title: string, body: string)
    D.image("order_note_1", 530, 130, 440, 620, 1, 1, 1, 1)
    D.text(580, 236, title, D.fit(title, 48, D.HAND, 340), D.HAND, INK, 1)
    for i, row in D.lines(body, 25, D.NOTE, 340) do
        D.text(580, 256 + i * 36, row, 25, D.NOTE, INK, 1)
    end
end

-- A note on the board: only who, what and how much. Everything else when it is opened.
local function draw_small(o: Order, x: number, y: number, on: boolean, pin: number, more: number) -- (more: so much longer)
    if on then
        D.box(x - 9, y - 9, 418, 308 + more, 1, 0.83, 0.36, 0.35, 12)
        D.box(x - 5, y - 5, 410, 300 + more, 1, 0.83, 0.36, 1, 6)
    end
    local seal = if o.kind == "bulk" then 24 else 0
    D.image((if seal > 0 then "order_gold_" else "order_") .. (if more > 0 then "tall_" else "small_") .. pin, x - 20, y - 20, 440, 340 + more, 1, 1, 1, 1)
    if sign(o.from, if hung == 1 and y < 200 and x > 900 then x + 6 + seal * 0.7 else x + 24 + seal, y + 8, (if hung == 1 and y < 200 and x > 900 then 290 else 352) - seal) then
        pin_head(pin, x, y, false)
    else
        D.text(x + 26 + seal * 0.3, y + 68, o.from, D.fit(o.from, 42, D.HAND, (if hung == 1 and y < 200 and x > 900 then 256 else 348) - seal), D.HAND, INK, 1)
    end -- (beside the watch)
    local _, all, have = pick(o, at_hand())
    local n = #o.items
    local w = if n == 1 then (if more > 0 then 240 else 200) else 136
    local mid = y + (if more > 0 then 196 else 160) -- the middle of the fish
    for i, item in o.items do
        local s = if o.taken then string.format("%d/%d", math.min(have[i], item.want), item.want) else item.want .. "x"
        local size = if n == 1 then 40 else 28
        -- (one alone stands in the middle, together with its number)
        local ix = if n == 1 then x + 200 - (w + 8 + D.width(s, size, D.HAND)) / 2 else x + 22 + (i - 1) * (if seal > 0 then 175 else 184) -- (inside the frame)
        D.image(item.key, ix, mid - w / 4, w, w / 2, 1, 1, 1, 1)
        D.text(ix + w + (if n == 1 then 8 else 2), mid + (if n == 1 then 13 else 9), s, size, D.HAND, if o.taken and have[i] >= item.want then GREEN else INK, 1)
    end
    draw_price(o, x + 26, y + more + (if (o :: any).full then 264 else 256), 56)
    if o.taken then
        local stamp = string.format("order_stamp_%s_%s", K.lang(), if all then "ready" else "taken")
        if seal == 0 then
            D.image(stamp, x + 172, y + more + 186, 220, 90, 1, 1, 1, 1)
        elseif more > 0 then -- (beside the seal)
            D.image(stamp, x + 56, y + 226, 181, 74, 1, 1, 1, 1)
        else
            D.image(stamp, x + 136, y + 204, 156, 64, 1, 1, 1, 1)
        end
    end
    if seal > 0 then
        if more > 0 then
            D.image("card_bulk", x + 260, y + 232, 146, 146, 1, 1, 1, 1)
        else -- (two rows: the note is lower)
            D.image("card_bulk", x + 294, y + 186, 112, 112, 1, 1, 1, 1)
        end
    end
end

-- order_map.png is 1300 x 1555 with its paper 40 inside; it shows x -10540..4100, y 9800..-7900 (12 m each).
-- Drawn as big as possible, with him, the buyer and the fishing places on it.
local VIEW_X, VIEW_Y, VIEW_W, VIEW_H = 96, 106, 800, 676
local map_x, map_y, map_s = 0.0, 0.0, 1.0

local function on_paper(x: number, y: number): (number, number)
    return 40 + (math.clamp(x, -10400, 3960) + 10540) / 12, 40 + (9800 - math.clamp(y, -7760, 9660)) / 12
end

local function on_map(x: number, y: number): (number, number)
    local mx, my = on_paper(x, y)
    return map_x + mx * map_s, map_y + my * map_s
end

local function draw_map(o: Order)
    local points = {}
    local function add(p: any)
        if p and p.x and p.y then
            local x, y = on_paper(p.x, p.y)
            table.insert(points, { x, y })
        end
    end
    add(me)
    add(K.places[o.from])
    for _, item in o.items do
        add(K.notes()[item.key])
    end
    local x1, x2, y1, y2 = math.huge, -math.huge, math.huge, -math.huge
    for _, p in points do
        x1, x2, y1, y2 = math.min(x1, p[1]), math.max(x2, p[1]), math.min(y1, p[2]), math.max(y2, p[2])
    end
    map_s = math.clamp(math.min((VIEW_W - 180) / math.max(x2 - x1, 1), (VIEW_H - 160) / math.max(y2 - y1, 1)), VIEW_W / 1216, 2.4)
    -- the middle of all, but never past the edge of the paper
    map_x = math.clamp(VIEW_X + VIEW_W / 2 - (x1 + x2) / 2 * map_s, VIEW_X + VIEW_W - 1258 * map_s, VIEW_X - 42 * map_s)
    map_y = math.clamp(VIEW_Y + VIEW_H / 2 - (y1 + y2) / 2 * map_s, VIEW_Y + VIEW_H - 1513 * map_s, VIEW_Y - 42 * map_s)
    D.box(VIEW_X - 2, VIEW_Y + 6, VIEW_W + 12, VIEW_H + 8, 0, 0, 0, 0.4, 4)
    D.box(VIEW_X - 8, VIEW_Y - 8, VIEW_W + 16, VIEW_H + 16, 0.95, 0.90, 0.78, 1, 0)
    D.clip(VIEW_X, VIEW_Y, VIEW_W, VIEW_H)
    D.image("order_map", map_x, map_y, 1300 * map_s, 1555 * map_s, 1, 1, 1, 1)
    local notes = K.notes()
    -- where the missing fish were caught
    for _, item in o.items do
        local n = notes[item.key]
        if n and n.x and n.y then
            local x, y = on_map(n.x, n.y)
            D.dot(x, y, 24, { 0.97, 0.93, 0.84 }, 0.95)
            D.ring(x, y, 24, INK, 0.8)
            D.image(item.key, x - 21, y - 10.5, 42, 21, 1, 1, 1, 1)
        end
    end
    local to = K.places[o.from]
    if to then
        local x, y = on_map(to.x, to.y)
        D.cross(x, y, 17, RED, 7)
        local w = D.width(o.from, 32, D.HAND)
        local tx = if x + 30 + w > VIEW_X + VIEW_W - 8 then x - 30 - w else x + 30
        D.box(tx - 8, y - 22, w + 16, 40, 0.97, 0.93, 0.84, 0.85, 6)
        D.text(tx, y + 9, o.from, 32, D.HAND, RED, 1)
    end
    if me then
        local x, y = on_map(me.x, me.y)
        local pulse = 1 + 0.12 * math.sin(clock * 5)
        D.dot(x, y, 11 * pulse, { 1, 1, 1 }, 1)
        D.dot(x, y, 8 * pulse, { 0.18, 0.42, 0.75 }, 1)
    end
    D.unclip()
    -- the order beside it, and what the signs mean
    draw_note(o, 930, 96, true, (sel - 1) % 3 + 1)
    D.box(930, 670, 330, 98, 0, 0, 0, 0.45, 10)
    local who = say("buyer") .. (if K.cjk and K.cjk.on then "：" .. (K.cjk.place[o.from] or o.from) else ": " .. o.from)
    D.cross(954, 690, 9, { 0.95, 0.42, 0.32 }, 4)
    D.text(976, 697, who, D.fit(who, 19, D.TYPE, 276), D.TYPE, LIGHT, 1)
    D.dot(954, 718, 9, { 1, 1, 1 }, 1)
    D.dot(954, 718, 6.5, { 0.25, 0.5, 0.85 }, 1)
    D.text(976, 725, say("you"), 19, D.TYPE, LIGHT, 1)
    local s = say("spot")
    for _, item in o.items do
        local n = K.notes()[item.key]
        if EASY[item.key] and not (n and n.x) then -- never caught: which water it lives in
            s = say("in_" .. EASY[item.key], K.name(K.by_key[item.key]))
        end
    end
    D.ring(954, 746, 10, LIGHT, 1)
    D.text(976, 753, s, D.fit(s, 19, D.TYPE, 276), D.TYPE, LIGHT, 1)
end

-- The map page: the whole of Leonida with a list beside it, or zoomed in over the whole board
local function draw_places()
    local p, chosen = spot()
    local dt = math.clamp(clock - cam_at, 0, 0.1)
    cam_at = clock
    local vx, vy, vw, vh = 84, 148, 520, 618
    if zoomed then
        vx, vw = 84, 1332
    end
    -- where the picture is going, softly
    local ts, tx, ty = 0.4225, 650, 777.5 -- all of it
    if zoomed and p then
        local px, py = on_paper(p.x, p.y)
        ts, tx, ty = 1.5, px, py
        if free then
            tx, ty = free.x, free.y
        end
        tx = math.clamp(tx, 42 + vw / 2 / ts, 1258 - vw / 2 / ts)
        ty = math.clamp(ty, 42 + vh / 2 / ts, 1513 - vh / 2 / ts)
        if free then
            free.x, free.y = tx, ty -- (no further than the edge)
        end
    end
    local k = if cam_s <= 0 then 1 else 1 - math.exp(-dt * 11)
    cam_x += (tx - cam_x) * k
    cam_y += (ty - cam_y) * k
    cam_s += (ts - cam_s) * k
    map_s = cam_s
    map_x, map_y = vx + vw / 2 - cam_x * map_s, vy + vh / 2 - cam_y * map_s
    D.box(vx - 8, vy - 8, vw + 16, vh + 16, 0.95, 0.90, 0.78, 1, 0)
    D.clip(vx, vy, vw, vh)
    D.box(vx, vy, vw, vh, 0.52, 0.69, 0.70, 1, 0)
    D.image("order_map", map_x, map_y, 1300 * map_s, 1555 * map_s, 1, 1, 1, 1)
    local close = math.clamp((map_s - 0.6) / 0.6, 0, 1) -- 0 = the whole map, 1 = close
    local signs: { { number } } = {} -- the names drawn so far: none may cover another one
    for pass = 1, 3 do -- fish, buyers, and the chosen one on top
        for i, q in spots do
            local on = i == chosen
            if (if on then 3 elseif q.key then 1 else 2) == pass then
                local x, y = on_map(q.x, q.y)
                local fan = 6 + 33 * close
                x += q.dx * fan
                y += q.dy * fan
                local r = if q.key then 5 + 17 * close else 9 + 5 * close
                if on then
                    local beat = r + 6 + 2 * math.sin(clock * 5)
                    D.dot(x, y, beat, AMBER, 0.9)
                    D.ring(x, y, beat, INK, 0.9)
                    r = math.max(r, 8)
                end
                D.dot(x, y, r, if q.key or app.wants(q.buyer :: string) then { 0.97, 0.93, 0.84 } else GREEN, 1)
                D.ring(x, y, r, INK, 0.85)
                if q.key and close > 0.5 then
                    D.image(q.key, x - 19, y - 9.5, 38, 19, 1, 1, 1, 1)
                elseif q.buyer then
                    if app.wants(q.buyer) then
                        D.cross(x, y, r * 0.55, RED, 4)
                    else
                        D.text(x, y + r * 0.62, "$", r * 1.7, D.HAND, LIGHT, 1, 1)
                    end
                    if close > 0.5 and not on then
                        local w = D.width(q.name, 24, D.HAND)
                        for _, bx in { x + r + 6, x - r - 20 - w } do -- right of the point, else left of it, else none
                            local free_here = true
                            for _, b in signs do
                                if bx < b[2] and bx + w + 14 > b[1] and math.abs(y - b[3]) < 30 then
                                    free_here = false
                                end
                            end
                            if free_here then
                                table.insert(signs, { bx, bx + w + 14, y })
                                D.box(bx, y - 16, w + 14, 30, 0.97, 0.93, 0.84, 0.8, 5)
                                D.text(bx + 7, y + 7, q.name, 24, D.HAND, INK, 1)
                                break
                            end
                        end
                    end
                end
            end
        end
    end
    if me then
        local x, y = on_map(me.x, me.y)
        local beat = 1 + 0.12 * math.sin(clock * 5)
        D.dot(x, y, 10 * beat, { 1, 1, 1 }, 1)
        D.dot(x, y, 7 * beat, { 0.18, 0.42, 0.75 }, 1)
    end
    D.unclip()
    if not p then
        return
    end
    -- what there is to say about the chosen place
    local facts = {}
    local far = far_text(p)
    if far then
        table.insert(facts, far)
    end
    if p.key then
        table.insert(facts, say("record", K.kg(K.notes()[p.key].best)))
    else
        for _, o in list do
            if o.from == p.buyer then
                table.insert(facts, say(if o.taken then "waits" else "offers", o.pay))
                break
            end
        end
    end
    local told = clock - way_at < 3
    if zoomed then
        local line = table.concat(facts, "   ")
        local w = math.max(D.width(p.name, 40, D.HAND), D.width(line, 18, D.TYPE)) + 44
        D.box(vx + 18, vy + 16, w, 88, 0.97, 0.93, 0.84, 0.95, 8)
        D.text(vx + 40, vy + 58, p.name, 40, D.HAND, INK, 1)
        D.text(vx + 40, vy + 88, line, 18, D.TYPE, FADED, 1)
        local x = D.button(116, 802, "A", say("whole"), LIGHT)
        x = D.button(x + 34, 802, "Y", say(if K.going(p.x, p.y) then "way_off" else "way"), LIGHT)
        plate(x + 24, 802, if told then (if way_name == "" then say("way_off") else say("way_set", way_name)) else say(if K.pad() then "look" else "look_keys"), 17, 0)
        return
    end
    -- the list beside the map
    D.image("order_sheet", 610, 128, 820, 676, 1, 1, 1, 1)
    local L = 656
    D.text(L, 182, say("buyers"), 36, D.HAND, INK, 1)
    local fish_y = 196 + math.ceil((#K.buyers + 2) / 3) * BUYER_ROW + 50
    D.text(L, fish_y, say("caught"), 36, D.HAND, INK, 1)
    if #spots == #K.buyers then
        D.text(L, fish_y + 44, say("no_spots"), D.fit(say("no_spots"), 22, D.NOTE, 720), D.NOTE, FADED, 1)
    end
    for i, q in spots do
        local on = i == chosen
        if q.buyer then
            local x, y = L + q.gx - 6, 196 + q.gy
            if on then
                D.box(x, y, 242, BUYER_ROW - 1, AMBER[1], AMBER[2], AMBER[3], 0.45, 6)
            end
            if app.wants(q.buyer) then
                D.cross(x + 20, y + 15, 7, RED, 5)
            else
                D.dot(x + 20, y + 15, 10, GREEN, 1)
                D.text(x + 20, y + 21, "$", 18, D.HAND, LIGHT, 1, 1)
            end
            local n = stars(q.buyer) -- (only the earned ones here, all three below)
            D.text(x + 36, y + 22, q.name, D.fit(q.name, 21, D.NOTE, 202 - n * 17), D.NOTE, INK, 1)
            for k = 1, n do
                D.image("order_star", x + 240 - k * 17, y + 6, 16, 16, 1, 1, 1, 1)
            end
        else
            local x, y = L + q.gx - 6, fish_y + 10 + q.gy
            if on then
                D.box(x, y, FISH_W - 1, FISH_H - 1, AMBER[1], AMBER[2], AMBER[3], 0.55, 6)
            end
            D.image(q.key :: string, x + 3, y + 4, FISH_W - 7, (FISH_W - 7) / 2, 1, 1, 1, 1)
        end
    end
    D.box(L, 684, 728, 1.6, FADED[1], FADED[2], FADED[3], 0.5, 0)
    D.text(L, 724, p.name, D.fit(p.name, 42, D.HAND, if p.buyer then 610 else 728), D.HAND, INK, 1)
    if p.buyer then
        draw_stars(L + 636, 696, stars(p.buyer), 28)
    end
    local line = table.concat(facts, "   ")
    D.text(L, 755, line, D.fit(line, 19, D.TYPE, 728), D.TYPE, FADED, 1)
    local x = D.button(116, 802, "A", say("zoom"), LIGHT)
    x = D.button(x + 34, 802, "Y", say(if K.going(p.x, p.y) then "way_off" else "way"), LIGHT)
    if told then
        plate(x + 24, 802, (if way_name == "" then say("way_off") else say("way_set", way_name)), 17, 0)
    end
end

app.help_name = function(): string
    return say("help")
end
local subject, subject_at = 1, -9.0
local HELP_KEYS = { L = true, R = true, U = true, D = true }
function app.help_input(hit: any, typed: any)
    local way = (if hit("DPAD_DOWN") or typed("DOWN") then 1 else 0) - (if hit("DPAD_UP") or typed("UP") then 1 else 0)
    if way ~= 0 then
        subject, subject_at = (subject - 1 + way) % #K.help + 1, clock
    end
end
-- one of the buttons a row begins with
local function help_key(x: number, y: number, k: string, kind: string): number
    if string.sub(k, 1, 1) == "*" then
        return D.cap(x, y, K.keys.label(K.keys.get(string.sub(k, 2))), INK)
    elseif kind == "keys" then
        return D.cap(x, y, if string.sub(k, 1, 1) == "=" then K.keys.label(string.sub(k, 2)) elseif k == "interact" then say("h_key") elseif k == "rmb" then say("h_rmb") else k, INK)
    elseif HELP_KEYS[k] then
        return D.dpad(x, y, k, INK)
    elseif #k == 1 then
        return D.button(x, y, k, "", INK) - x - 10
    elseif kind == "xbox" then
        k = if k == "L1" then "LB" elseif k == "R1" then "RB" elseif k == "L2" then "LT" elseif k == "L3" then "LS" else "RS"
    end
    return D.cap(x, y, k, INK)
end
-- (shown in the settings: it is about the whole mod.) The subjects on the left, what there is to say on the right
function app.draw_help()
    local kind, lang = D.kind(), K.lang()
    D.image("order_sheet", 81, 128, 372, 676, 1, 1, 1, 1)
    D.image("order_sheet", 452, 128, 988, 676, 1, 1, 1, 1)
    -- (thirteen subjects at a time, a small arrow where there are more)
    local first = math.clamp(subject - 7, 0, math.max(0, #K.help - 13))
    for k = 0, 4 do
        if first > 0 then
            D.box(264 - k * 3, 151 + k * 1.8, 6 * k + 3, 2.2, FADED[1], FADED[2], FADED[3], 1, 0)
        end
        if first + 13 < #K.help then
            D.box(264 - k * 3, 761 - k * 1.8, 6 * k + 3, 2.2, FADED[1], FADED[2], FADED[3], 1, 0)
        end
    end
    for i = first + 1, math.min(first + 13, #K.help) do
        local s = K.help[i]
        local y, on, name = 150 + (i - first) * 45, i == subject, s[lang] or s.en
        if on then
            D.box(101, y - 30, 332, 42, AMBER[1], AMBER[2], AMBER[3], 0.55 * math.clamp((clock - subject_at) / 0.12, 0.2, 1), 6)
        end
        local big = if on then 47 else 42
        D.image("help_" .. s.pic, 133 - big / 2, y - 9 - big / 2, big, big, 1, 1, 1, if on then 1 else 0.88)
        D.text(167, y, name, D.fit(name, 25, D.NOTE, 258), D.NOTE, if on then INK else FADED, 1)
    end
    local s = K.help[subject]
    local L, y = 494, 194
    D.image("help_" .. s.pic, L - 12, 141, 84, 84, 1, 1, 1, 1)
    D.text(L + 86, y + 3, s[lang] or s.en, 44, D.HAND, GREEN, 1)
    D.text(1402, y - 8, subject .. " / " .. #K.help, 20, D.TYPE, FADED, 1, 2)
    y += 16
    local column = if kind == "keys" then 0 else 122 -- as wide as the widest buttons of this page
    if kind == "keys" then
        for _, r in s.rows do
            local w = 0
            for i, k in r.key or {} do
                local label = if string.sub(k, 1, 1) == "*" then K.keys.label(K.keys.get(string.sub(k, 2))) elseif string.sub(k, 1, 1) == "=" then K.keys.label(string.sub(k, 2)) elseif k == "interact" then say("h_key") elseif k == "rmb" then say("h_rmb") else k
                w += math.max(D.width(label, 17, D.TYPE) + 18, 34) + (if i > 1 then 22 else 0)
            end
            column = math.max(column, w + 18)
        end
    end
    -- first the lines of all rows, so that it is known how much room there is
    local shown: { any }, high = {}, 0
    for _, r in s.rows do
        local keys: { string }? = if kind == "keys" then r.key else r.pad
        if keys or not (r.key or r.pad) then
            local x = L + (if keys then column else 28)
            local list = D.lines(r[lang] or r.en, 25, D.NOTE, 1402 - x)
            table.insert(shown, { keys = keys, either = r.either, x = x, list = list })
            high += 51 + 32 * (#list - 1)
        end
    end
    local near = math.clamp(536 / math.max(high, 1), 0.8, 1)
    for _, r in shown do
        y += 51 * near
        if r.keys then
            local kx = L
            for i, k in r.keys do
                if i > 1 then
                    D.text(kx + 11, y - 1, if r.either then "/" else "+", 22, D.TYPE, FADED, 1, 1)
                    kx += 22
                end
                kx += help_key(kx, y - 8, k, kind)
            end
        else
            D.dot(L + 8, y - 8, 4.5, RED, 1)
        end
        for i, row in r.list do
            y += if i > 1 then 32 * near else 0
            D.text(r.x, y, row, 25, D.NOTE, INK, 1)
        end
    end
end

-- The receipt of a delivery, its top left corner at bx, by and k times as big
-- (a wooden stamp comes in from the side, knocks down at STAMP seconds, and leaves again)
local function draw_receipt(r: any, since: number, a: number, bx: number, by: number, k: number)
    local after = since - STAMP
    if after > 0 and after < 0.5 then
        by += 3.5 * k * math.exp(-after * 13) * math.cos(after * 62) -- the paper jumps
    end
    local function image(file: string, x: number, y: number, w: number, h: number, alpha: number)
        D.image(file, bx + x * k, by + y * k, w * k, h * k, 1, 1, 1, alpha)
    end
    local function text(x: number, y: number, s: string, size: number, style: any, ink: { number }, align: number?, wide: number?)
        size *= k
        D.text(bx + x * k, by + y * k, s, if wide then D.fit(s, size, style, wide * k) else size, style, ink, a, align)
    end
    image("order_receipt", 0, 0, 440, 480, a)
    text(220, 85, say("delivered"), 42, D.HAND, LIGHT, 1, 200)
    local board = sign_of(r.from)
    if board then
        image(board, 120, 94, 200, 200 * 136 / 424, a)
    else
        text(220, 143, r.from, 38, D.HAND, INK, 1, 340)
    end
    text(220, if board then 174 else 170, r.thanks, 20, D.NOTE, FADED, 1, 344)
    -- the fish beside each other, one alone is bigger
    local n = math.min(#r.rows, 3)
    local wide = 348 / math.max(n, 1)
    local fw = if n == 1 then 168 elseif n == 2 then 136 else 104
    for i = 1, n do
        local row = r.rows[i]
        local x = 46 + wide * (i - 0.5)
        local name = K.name(K.by_key[row.key])
        if row.n > 1 then
            name = row.n .. " x " .. name
        end
        image(row.key, x - fw / 2, 224 - fw / 4, fw, fw / 2, a)
        text(x, 286, name, 21, D.NOTE, INK, 1, wide - 10)
        if row.grams then
            text(x, 307, K.kg(row.grams), 16, D.TYPE, FADED, 1)
        end
    end
    -- how he stands with this buyer
    local pop = if r.new then 1 + 0.35 * math.max(0, 1 - math.abs(since - 1.1) / 0.3) else 1
    for i = 1, #STARS do
        local size = 26 * (if i == r.stars then pop else 1)
        image(if i <= r.stars then "order_star" else "order_star_off", 62 + (i - 1) * 29 - size / 2, 353 - size / 2, size, size, a)
    end
    local next_star = STARS[r.stars + 1]
    local filled = r.card and r.n % CARD == 0
    local line = if filled then say("card_full") elseif r.new then say("r_star", math.floor(STAR_PAY * r.stars * 100 + 0.5)) elseif next_star then say("r_next", next_star - r.n) else say("r_all")
    text(146, 359, line, 19, D.NOTE, if r.new or filled then RED else FADED, nil, 246)
    -- the money counts up, then it is stamped
    text(50, 427, "+$" .. math.floor(r.pay * math.clamp((since - 0.2) / 0.7, 0, 1) + 0.5), 60, D.HAND, GREEN)
    if after >= 0 then
        image("order_stamp_" .. K.lang() .. "_paid", 200, 367, 200, 82, a)
    end
    if since < 0.45 or after > 1 then
        return
    end
    local function soft(p: number): number -- slow, fast, slow
        p = math.clamp(p, 0, 1)
        return p * p * (3 - 2 * p)
    end
    -- side, up = how far from its place, size, how much of it is there
    local come, fall = soft((since - 0.45) / (STAMP - 0.6)), math.clamp((after + 0.15) / 0.15, 0, 1) ^ 2
    local lift, leave = soft((after - 0.22) / 0.35), soft((after - 0.35) / 0.65)
    local up = if after < 0 then (54 + 120 * (1 - come)) * (1 - fall) else 46 * lift + 110 * leave
    local side = 150 * (1 - come) + 170 * leave
    local size = 1 + 0.16 * math.min(up / 100, 1.5)
    local there = math.min(come * 3, 1) * math.clamp((1 - leave) * 2, 0, 1)
    local near = 1 - math.clamp(up / 180, 0, 1)
    local w = 216 * size -- (its foot lies slanted over the print, seen from above)
    image("stamp_shadow", 191 + side * 0.8 + up * 0.3, 339 + up * 0.35, 218, 154, a * there * 0.6 * near)
    image("stamp_" .. K.lang(), 300 - w / 2 + side, 406 - up - 256 / 360 * w, w, w, a * there)
end

-- One delivery out of the book: the receipt again, and beside it what was ordered
local function draw_delivery(h: Done, number: number)
    local rows = {}
    for i, item in h.items do
        local g = if h.grams then h.grams[i] else nil
        rows[i] = { key = item.key, n = item.want, grams = if g and g > 0 then g else nil }
    end
    local c = customers[h.from]
    draw_receipt({ from = h.from, pay = h.pay, rows = rows, stars = stars(h.from), n = if c then c.n else 0, thanks = thanks_of(h) }, 9, 1, 150, 146, 1.3)
    D.image("order_note_3", 810, 150, 440, 620, 1, 1, 1, 1)
    local L = 860
    D.text(L, 236, say("number", number), D.fit(say("number", number), 40, D.HAND, 340), D.HAND, INK, 1)
    local y = 262
    local words = words_of(h.from, h.kind, K.lang())
    if words and h.text then
        for _, row in D.lines("\"" .. words[math.clamp(h.text, 1, #words)] .. "\"", 23, D.NOTE, 345) do
            y += 31
            D.text(L, y, row, 23, D.NOTE, INK, 1)
        end
    end
    local rule = if h.kind == "bulk" then say("c_bulk") elseif h.kind == "spear" then say("c_spear") elseif h.kind == "night" then say("c_night") else nil
    if rule then
        y += 38
        D.text(L, y, rule, D.fit(rule, 19, D.TYPE, 340), D.TYPE, RED, 1)
    end
    y = math.max(y + 24, if h.text then 420 else 280)
    D.box(L, y, 340, 1.6, FADED[1], FADED[2], FADED[3], 0.5, 0)
    if h.day then
        local days = DAYS[K.lang()] or DAYS.en
        local s = say("delivered_on", say("when", days[(h.day :: number) % 7 + 1], h.hour or 0, h.min or 0))
        y += 36
        D.text(L, y, s, D.fit(s, 19, D.TYPE, 340), D.TYPE, INK, 1)
    end
    if c then
        y += 36
        D.text(L, y, say("s_orders", c.n, c.fish), D.fit(say("s_orders", c.n, c.fish), 19, D.TYPE, 340), D.TYPE, INK, 1)
        y += 36
        D.text(L, y, say("s_earned", c.sum), D.fit(say("s_earned", c.sum), 19, D.TYPE, 340), D.TYPE, GREEN, 1)
    end
    local far = far_text(K.places[h.from])
    if far then
        local line = (if K.cjk and K.cjk.on then K.cjk.place[h.from] or h.from else h.from) .. ", " .. far
        D.text(L, 700, line, D.fit(line, 17, D.TYPE, 340), D.TYPE, FADED, 1)
    end
end

-- One customer: what he has bought so far, and his last deliveries
local function draw_customer(name: string)
    D.image("order_note_2", 495, 112, 510, 719, 1, 1, 1, 1) -- (the same shape as the picture)
    local L, R = 556, 944
    local c, k = customers[name], stars(name)
    if not sign(name, 596, 142, 308) then
        D.text(750, 226, name, D.fit(name, 54, D.HAND, 388), D.HAND, INK, 1, 1)
    end
    for i = 1, #STARS do
        D.image(if i <= k then "order_star" else "order_star_off", 750 - 66 + (i - 1) * 46, 244, 40, 40, 1, 1, 1, 1)
    end
    local next_star = STARS[k + 1]
    local s = if next_star then say("r_next", next_star - (if c then c.n else 0)) else say("r_all")
    if k > 0 then
        s ..= ". " .. say("s_pay", math.floor(STAR_PAY * k * 100 + 0.5))
    end
    D.text(750, 318, s, D.fit(s, 23, D.NOTE, 388), D.NOTE, FADED, 1, 1)
    local far = far_text(K.places[name])
    if far then
        D.text(750, 348, far, 18, D.TYPE, FADED, 1, 1)
    end
    D.box(L, 366, R - L, 1.6, FADED[1], FADED[2], FADED[3], 0.5, 0)
    if not c then
        D.text(750, 440, say("s_none"), D.fit(say("s_none"), 25, D.NOTE, 388), D.NOTE, INK, 1, 1)
    else
        D.text(L, 404, say("s_orders", c.n, c.fish), D.fit(say("s_orders", c.n, c.fish), 20, D.TYPE, 250), D.TYPE, INK, 1)
        D.text(R, 408, "$" .. c.sum, 48, D.HAND, GREEN, 1, 2)
        D.text(L, 462, say("s_last"), 34, D.HAND, INK, 1)
        local y = 462
        for _, h in history do
            if h.from == name and y < 540 then
                y += 50
                local x = L
                for _, item in h.items do
                    D.image(item.key, x, y - 28, 72, 36, 1, 1, 1, 1)
                    x += 76
                    if item.want > 1 then
                        D.text(x, y, item.want .. "x", 22, D.HAND, INK, 1)
                        x += 30
                    end
                end
                D.text(R, y, "+$" .. h.pay, 31, D.HAND, GREEN, 1, 2)
            end
        end
    end
    draw_card(name, if c then c.n // CARD else 0, if c then c.n % CARD else 0, 574, 566, 0.8, 1)
    local hint = say("card_hint", CARD, CARD_OFF * 100)
    D.text(750, 737, hint, D.fit(hint, 18, D.TYPE, 388), D.TYPE, FADED, 1, 1)
    for _, o in list do
        if o.from == name then
            local w = say(if o.taken then "waits" else "offers", o.pay)
            D.text(750, 765, w, D.fit(w, 19, D.TYPE, 388), D.TYPE, RED, 1, 1)
            break
        end
    end
end

-- Not on the phone: a small note at the side for every accepted order, complete ones on top (SET.notes = "ready": only
-- those, the one he drives for, and for a moment the one he caught something for). And the receipt after a delivery
local function draw_strip(s: any, y: number)
    local o = s.o
    D.image("order_strip", 0, y, 400, 130, 1, 1, 1, 0.96)
    local rule = if s.all then nil else rule_of(o)
    local time = if not_yet(o) then say("from_short") else time_text(o.left)
    local up = if rule then 9 else 0 -- (room for what else he asks for)
    D.text(32, y + 58 - up, o.from, D.fit(o.from, 30, D.HAND, 336 - D.width(time, 16, D.TYPE) - 14), D.HAND, INK, 1)
    D.text(368, y + 56 - up, time, 16, D.TYPE, if o.left < 900 then RED else FADED, 1, 2)
    local x = 28
    up = if rule then 13 else 0
    for i, item in o.items do
        D.image(item.key, x, y + 68 - up, 64, 32, 1, 1, 1, 1)
        local t = string.format("%d/%d", math.min(s.have[i], item.want), item.want)
        D.text(x + 68, y + 93 - up, t, 26, D.HAND, if s.have[i] >= item.want then GREEN else INK, 1)
        x += 74 + D.width(t, 26, D.HAND) + 14
    end
    D.text(368, y + 92 - up, "$" .. o.pay, 28, D.HAND, GREEN, 1, 2)
    if rule then
        D.text(32, y + 103, rule, D.fit(rule, 17, D.TYPE, 336), D.TYPE, RED, 1)
    end
end

function app.hud(sw: number, sh: number)
    local r = receipt
    if r and age(r) < 9 then
        local since = age(r)
        local a = math.clamp(since / 0.25, 0, 1) * math.clamp((9 - since) / 0.4, 0, 1)
        local u = sh * 0.45 / 480
        D.place(sw - 462 * u + (1 - a) * 60 * u, sh * 0.17, u)
        local out, hit = math.clamp((since - 2.4) / 0.45, 0, 1), since - CARD_STAMP
        local round, n = (r.n - 1) // CARD, (r.n - 1) % CARD + 1
        local card_y = 300 + 176 * (1 - (1 - out) ^ 3)
        if out > 0 then -- (behind the receipt at first)
            if hit > 0 and hit < 0.5 then
                card_y += 3.5 * math.exp(-hit * 13) * math.cos(hit * 62)
            end
            draw_card(r.from, round, if hit >= 0 then n else n - 1, 0, card_y, 1, a)
        end
        draw_receipt(r, since, a, 0, 0, 1)
        draw_card_tool(r.from, round, n, since, card_y, a)
        return
    end
    if #strips > 0 then -- a delivery is near: the pictures for it are loaded now, not in the middle of it
        D.place(0, 0, 1)
        for _, file in { "order_receipt", "stamp_shadow", "stamp_" .. K.lang(), "order_stamp_" .. K.lang() .. "_paid", "card_blank_2", "card_shadow", "card_tool_blue",
            "card_tool_gold", "card_fish_1", "card_fish_2", "card_fish_3", "card_fish_4", "card_fish_5", "card_fish_6", "card_fish_full" } do
            D.image(file, -20, -20, 4, 4, 1, 1, 1, 0)
        end
    end
    if not calm or K.menu() then
        return
    end
    D.place(sw * 0.012, sh * 0.30, sh * (if #strips > 1 then 0.092 else 0.105) / 130)
    local y = 0
    for _, s in strips do
        if table.find(list, s.o) then
            draw_strip(s, y)
            y += 128
        end
    end
    local when = WATCH_WHEN[watch_when]
    if game_time ~= "" and clock > wanted_until and (when == "always" or (when == "auto" and night_open)) then -- how late is it? Left of his money, and of all six stars
        D.place(sw - sh * 0.315, sh * 0.106, sh * 0.0727 / 90)
        draw_watch(0, 0, 90, game_time, false)
    end
end

local function draw_board()
    D.image("order_board", 0, 0, 1500, 860, 1, 1, 1, 1)
    D.text(750, 74, say("app"), 60, D.HAND, LIGHT, 1, 1)
    D.close(1376, 802, LIGHT, if details or zoomed or shelf.open then say("back") else nil)
    if details and list[sel] then
        draw_map(list[sel])
        return
    end
    draw_tabs()
    if PAGES[page_now] == "book" then
        local h = if shelf.side == 2 then history[shelf.line] else nil
        local name = if shelf.side == 1 then shelf.names[shelf.line] else if h then h.from else nil
        if shelf.open and (h or name) then
            if h then
                local all = 0
                for _, c in customers do
                    all += c.n
                end
                draw_delivery(h, all - shelf.line + 1)
            else
                draw_customer(name :: string)
            end
            local to = K.places[name :: string]
            if to then
                local x = D.button(116, 802, "Y", say(if K.going(to.x, to.y) then "way_off" else "way"), LIGHT)
                if clock - way_at < 3 then
                    plate(x + 24, 802, if way_name == "" then say("way_off") else say("way_set", way_name), 17, 0)
                end
            end
            return
        end
        draw_book()
        if name then
            D.button(116, 802, "A", say("more"), LIGHT)
        end
        return
    elseif PAGES[page_now] == "map" then
        draw_places()
        return
    end
    local soon = refresh_left()
    local function ask(x: number): number
        if soon > 0 then
            local w = say("fresh_soon", math.ceil(soon / 60))
            plate(x - 10, 802, w, 17, 0)
            return x + D.width(w, 17, D.TYPE) + 6
        end
        return D.button(x, 802, "Y", say("fresh_notes"), LIGHT)
    end
    if #list == 0 then
        ask(116)
        draw_message(say("none"), say("none_more"))
        return
    end
    sel = math.clamp(sel, 1, #list)
    plate(tabs_end + 22, 118, say("accepted", count(true), SET.taken), 19, 0)
    local x = ask(D.button(116, 802, "A", say("open"), LIGHT) + 34)
    local how = say(if count(true) == 0 then "how_first" else "how")
    plate(x + 24, 802, how, D.fit(how, 17, D.TYPE, 916 - x), 0)
    -- up to six notes: three offers and three accepted ones
    local rows, cols = if #list > 3 then 2 else 1, math.max(3, math.ceil(#list / 2))
    local step = math.min(438, 920 / (cols - 1)) -- (more than three: they lie over each other a little)
    for pass = 1, 2 do -- (the chosen one last, it lies on top)
        for i, o in list do
            local on = i == sel
            if on == (pass == 2) then
                local row = (i - 1) // cols
                local in_row = math.min(#list - row * cols, cols)
                local nx = 550 - (in_row - 1) * step / 2 + (i - 1) % cols * step
                local ny = if rows == 1 then 250 else 156 + row * 312
                draw_small(o, nx, ny - (if on then 6 * math.clamp((clock - sel_at) / 0.15, 0, 1) else 0), on, (i - 1) % 3 + 1, if rows == 1 then 80 else 0)
            end
        end
    end
end

function app.draw()
    draw_board()
    app.draw_watch(986)
end

return app
end

Orders.notes_first = SET.notes
return Orders
