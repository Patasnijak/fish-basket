--!strict
-- Fish Basket: every text of the mod in English, German and Spanish. Belongs into scripts/lib
-- (the installer puts it there); Patasnijak_FishBasket.luau does not run without it.
-- Spanish translation: BryanCisf. To add a language, copy one of the columns.

local Text = {}

-- must be the version of the script: a file left over from an older version is noticed
Text.version = "2.0.0"

-- What the game calls its language: the joaat hash of a code (German: joaat("de") = 1691048154,
-- seen in game) or the small numbers of GTA V. Everything else gets English.
Text.languages = { [2] = "de", [4] = "es", [11] = "es" } :: { [number]: string }
for language, codes in {
    de = { "de", "de-de", "de_de" },
    es = { "es", "es-es", "es_es", "es-mx", "es_mx", "es-419", "es_419", "es-la", "es-xl", "esmx", "mx", "xl" },
} do
    for _, code in codes do
        Text.languages[bit32.band(vise.joaat(code), 0xFFFFFFFF)] = language
    end
end

-- Does the game surely speak another language than Chinese? (only asked when the player set Chinese by hand)
function Text.not_chinese(id: number): boolean
    id = bit32.band(id, 0xFFFFFFFF)
    local known = Text.languages[id]
    if known == "de" or known == "es" or id <= 13 then
        return known == nil or known == "de" or known == "es"
    end
    for _, code in { "en", "en-us", "en_us", "en-gb", "en_gb", "fr", "fr-fr", "fr_fr", "it", "it-it", "it_it", "pt", "pt-br", "pt_br", "pl", "pl-pl", "pl_pl", "ru", "ru-ru", "ru_ru",
        "ja", "ja-jp", "ja_jp", "jp", "ko", "ko-kr", "ko_kr", "kr", "tr", "tr-tr", "ar", "th", "us", "uk", "american", "english" } do
        if bit32.band(vise.joaat(code), 0xFFFFFFFF) == id then
            return true
        end
    end
    return false
end

-- Spanish names of the fish (English and German are in the script's own fish list)
Text.fish_es = {
    barracuda = "Gran barracuda",
    bass_lm = "Lobina negra",
    bass_sr = "Serrano de roca",
    bass_st = "Lubina rayada",
    bluegill = "Pez sol de agallas azules",
    koi = "Carpa koi",
    catfish = "Bagre de canal",
    chubsucker = "Matalote de lago",
    cobia = "Cobia",
    damsel = "Damisela de cola amarilla",
    mahi = "Dorado",
    drum = "Corvina negra",
    eel = "Anguila americana",
    moray_g = "Morena verde",
    moray_s = "Morena moteada",
    salt = "Pez de agua salada",
    sweet = "Pez caramelo",
    franken = "Cabeza de serpiente del norte",
    gar = "Pejelagarto de Florida",
    grouper_b = "Abadejo negro",
    goliath = "Mero guasa del Atlántico",
    grouper_t = "Mero tigre",
    grunt = "Ronco de rayas azules",
    herring = "Sardina de hebra",
    hogfish = "Pez perro",
    amberjack = "Pez limón",
    lionfish = "Pez león rojo",
    mackerel = "Sierra del Atlántico",
    parrot = "Pez loro semáforo",
    permit = "Pámpano de penacho",
    pickerel = "Lucio de aletas rojas",
    porgy = "Sargo de cabeza pequeña",
    eagleray = "Raya águila moteada",
    sailfish = "Pez vela del Atlántico",
    blacktip = "Tiburón de puntas negras",
    bullshark = "Tiburón toro",
    hammer = "Gran tiburón martillo",
    nurse = "Tiburón nodriza",
    tiger = "Tiburón tigre",
    snapper_r = "Pargo rojo del norte",
    snapper_y = "Pargo de cola amarilla",
    snook = "Róbalo común",
    spade = "Paguala del Atlántico",
    stingray = "Raya látigo del Atlántico",
    sunfish = "Pez sol de pecho rojo",
    sword = "Pez espada",
    tarpon = "Sábalo del Atlántico",
    bluefin = "Atún rojo",
    yellowfin = "Atún de aleta amarilla",
} :: { [string]: string }
Text.rarity_es = { "Común", "Poco común", "Raro", "Legendario" }

Text.strings = {
    mod_name = { en = "Fish Basket", de = "Fischkorb", es = "Cesta de pesca" },
    oz = { en = "%d oz", de = "%d Unze(n)", es = "%d oz" },
    lb_oz = { en = "%d lb %d oz", de = "%d Pfund %d Unze(n)", es = "%d lb %d oz" },
    grilled_name = { en = "%s (grilled)", de = "%s (gebraten)", es = "%s (a la parrilla)" },
    trophy_tag = { en = " (trophy!)", de = " (Trophäe!)", es = " (¡trofeo!)" },
    trophy_short = { en = " (trophy)", de = " (Trophäe)", es = " (trofeo)" },
    full_title = { en = "Basket full", de = "Fischkorb voll", es = "Cesta llena" },
    full_body = { en = "Only %d fish fit in. Sell some first.", de = "Es passen nur %d Fische hinein. Verkauf zuerst welche.", es = "Solo caben %d peces. Vende algunos primero." },
    kept_title = { en = "Fish kept", de = "Fisch behalten", es = "Captura guardada" },
    spear_cooler_full = { en = "Basket and cooler are full. Let the fish go to get your spear back.", de = "Korb und Kühlbox sind voll. Lass den Fisch los, dann kommt der Pfeil zurück.", es = "La cesta y la nevera están llenas. Suelta el pez para recuperar el arpón." },
    spear_cooler_away = { en = "The basket is full and your cooler is in the car. Let the fish go to get your spear back.", de = "Der Korb ist voll und deine Kühlbox ist im Auto. Lass den Fisch los, dann kommt der Pfeil zurück.", es = "La cesta está llena y la nevera está en el vehículo. Suelta el pez para recuperar el arpón." },
    cooler_in_boat = { en = "Your cooler is on the boat. Fish in it: %d", de = "Deine Kühlbox steht im Boot. Fische darin: %d", es = "Tu nevera está en el barco. Peces dentro: %d" },
    spear_cooler_wait = { en = "Your cooler with %d fish comes once you are on land.", de = "Deine Kühlbox mit %d Fischen kommt, sobald du an Land bist.", es = "La nevera aparecerá al llegar a tierra. Peces dentro: %d." },
    spear_cooler_new = { en = "Fish in your cooler: %d. The basket menu brings it to you", de = "Fische in deiner Kühlbox: %d. Das Korbmenü holt sie her", es = "Peces en tu nevera: %d. Tráela desde el menú de la cesta" },
    in_basket = { en = " · In basket: %d/%d", de = " · Im Korb: %d/%d", es = " · Cesta: %d/%d" },
    keep_label = { en = "Keep", de = "Behalten", es = "Guardar" }, -- beside the button over a catch
    prompt_keep = { en = "KEEP FISH", de = "FISCH BEHALTEN", es = "GUARDAR PEZ" },
    how_keep_pad = { en = "Interact or L1 + D-pad down", de = "Interagieren oder L1 + Steuerkreuz unten", es = "Interactuar o L1 + cruceta abajo" },
    how_keep_key = { en = "Interact or %s", de = "Interagieren oder %s", es = "Interactuar o %s" },
    catch_body = { en = "%s: %s to keep it.", de = "%s: %s, um ihn zu behalten.", es = "%s. Para guardar la captura, pulsa %s." },
    wallet = { en = "Wallet: $%d", de = "Portemonnaie: $%d", es = "Efectivo: $%d" },
    wallet_unknown = { en = "Wallet: ?", de = "Portemonnaie: ?", es = "Efectivo: ?" },
    own_sell = { en = "Your fish buyer", de = "Eigene Verkaufsstelle", es = "Tu punto de venta" },
    own_cook = { en = "Your grill spot", de = "Eigener Grillplatz", es = "Tu zona de parrilla" },
    shop_title = { en = "Fish buyer", de = "Fischhändler", es = "Comprador de pescado" },
    nothing_to_sell = { en = "Nothing to sell.", de = "Nichts zu verkaufen.", es = "No tienes pescado para vender." },
    pay_failed = { en = "Payment failed right now. Try again in a moment.", de = "Bezahlung ging gerade nicht. Versuch es gleich nochmal.", es = "No se pudo cobrar. Inténtalo de nuevo en un momento." },
    sold_body = { en = "%s: sold %d fish for $%d. Wallet: $%d · Left: %d", de = "%s: %d Fisch(e) für $%d verkauft. Portemonnaie: $%d · Übrig: %d", es = "%s. Vendidos: %d por $%d. Efectivo: $%d · Quedan: %d" },
    more_after = { en = " (%d more after that)", de = " (%d weitere danach)", es = " (%d más)" },
    which_sell = { en = "Which fish do you want to sell?", de = "Welchen Fisch verkaufen?", es = "¿Qué pescado quieres vender?" },
    done = { en = "Done", de = "Fertig", es = "Listo" },
    what_single = { en = "Single", de = "Einzeln", es = "Por unidad" },
    what_all = { en = "All", de = "Alles", es = "Todo" },
    what_common = { en = "Common", de = "Gewöhnliche", es = "Comunes" },
    sold_one = { en = "Sold %s for $%d", de = "%s für $%d verkauft", es = "Venta de %s por $%d" },
    shop_empty = { en = "You have no fish on you. Come back when you have some.", de = "Du hast keine Fische dabei. Komm wieder, wenn du welche hast.", es = "No llevas pescado. Vuelve cuando tengas algo que vender." },
    shop_cooler_away = { en = "Your cooler is not here (%d fish). Bring it here.", de = "Deine Kühlbox steht nicht hier (%d Fische). Bring sie her.", es = "Tu nevera está lejos. Trae la nevera con tus capturas (%d)." },
    shop_cooler_in_car = { en = "Your cooler is in your car or boat (%d fish). Take it out and bring it here.", de = "Deine Kühlbox ist im Auto oder Boot (%d Fische). Hol sie raus und bring sie her.", es = "La nevera está en el vehículo o el barco. Sácala y tráela aquí. Peces: %d." },
    shop_no_cooler = { en = "You have no cooler with fish on you.", de = "Du hast keine Kühlbox mit Fischen dabei.", es = "No llevas una nevera con pescado." },
    shop_basket_empty = { en = "There are no raw fish in your basket.", de = "Im Korb sind keine rohen Fische.", es = "No hay pescado crudo en la cesta." },
    shop_stealth = { en = "Nobody saw you: pays %d%% more! ", de = "Niemand hat dich gesehen: zahlt %d %% mehr! ", es = "¡Nadie te vio! Te pagan un %d%% más. " },
    stealth_lost = { en = "You've been noticed: Palmer now pays only +%d%%", de = "Du bist aufgeflogen: Palmer zahlt nur noch +%d %%", es = "Te han visto. Ahora Palmer solo paga un %d%% más." },
    shop_bonus = { en = "Pays %d%% more here. ", de = "Zahlt hier %d %% mehr. ", es = "Aquí pagan un %d%% más. " },
    shop_from_body = { en = "Basket: %d raw fish ($%d). Cooler: %d fish ($%d). %s", de = "Korb: %d rohe Fische ($%d). Kühlbox: %d Fische ($%d). %s", es = "Cesta: %d sin cocinar ($%d). Nevera: %d ($%d). %s" },
    row_from_basket = { en = "Sell from the basket", de = "Aus dem Korb verkaufen", es = "Vender de la cesta" },
    row_from_cooler = { en = "Sell from the cooler", de = "Aus der Kühlbox verkaufen", es = "Vender de la nevera" },
    row_from_both = { en = "Sell all (basket and cooler)", de = "Alles verkaufen (Korb und Kühlbox)", es = "Vender todo (cesta y nevera)" },
    what_both = { en = "Basket and cooler", de = "Korb und Kühlbox", es = "Cesta y nevera" },
    shop_only_grilled = { en = "We don't buy grilled fish. That's for eating!", de = "Gebratenen Fisch kaufen wir nicht an. Der ist zum Essen da!", es = "No compramos pescado a la parrilla. ¡Ese es para comer!" },
    shop_body = { en = "Raw fish: %d for $%d. Common ones: %d for $%d. %s", de = "Rohe Fische: %d für $%d. Davon gewöhnlich: %d für $%d. %s", es = "Sin cocinar: %d ($%d). Comunes: %d ($%d). %s" },
    row_pick = { en = "Choose single fish", de = "Einzeln auswählen", es = "Elegir por unidad" },
    row_sell_all = { en = "Sell all", de = "Alles verkaufen", es = "Vender todo" },
    row_sell_common = { en = "Sell common only", de = "Nur gewöhnliche verkaufen", es = "Vender solo los comunes" },
    row_cancel = { en = "Cancel", de = "Abbrechen", es = "Cancelar" },
    x_closes = { en = " (X closes)", de = " (X schliesst)", es = " (X para cerrar)" },
    no_fish = { en = "You have no fish on you.", de = "Du hast keine Fische dabei.", es = "No llevas pescado." },
    all_grilled = { en = "Every fish in your basket is already grilled.", de = "Alle Fische im Korb sind schon gebraten.", es = "Ya cocinaste todo el pescado de la cesta." },
    grill_body = { en = "Raw fish in basket: %d. Smallest: %s. Biggest: %s.", de = "Rohe Fische im Korb: %d. Kleinster: %s. Grösster: %s.", es = "Sin cocinar: %d. El más pequeño: %s. El más grande: %s." },
    row_grill_small = { en = "Grill the smallest", de = "Kleinsten Fisch grillen", es = "Asar el más pequeño" },
    row_grill_big = { en = "Grill the biggest", de = "Grössten Fisch grillen", es = "Asar el más grande" },
    row_grill_all = { en = "Grill all", de = "Alle grillen", es = "Asar todo" },
    grill_title = { en = "Grilling", de = "Grillen", es = "A la parrilla" },
    cooler_put_down_first = { en = "Put the cooler down first.", de = "Stell zuerst die Kühlbox ab.", es = "Deja la nevera en el suelo primero." },
    cooler_rod_line = { en = "Put the fishing rod away to open the cooler.", de = "Steck die Angelrute weg, um die Kühlbox zu öffnen.", es = "Guarda la caña para abrir la nevera." },
    cooler_hands_line = { en = "You need free hands to open the cooler.", de = "Du brauchst freie Hände, um die Kühlbox zu öffnen.", es = "Necesitas las manos libres para abrir la nevera." },
    grill_rod_away = { en = "Put the fishing rod away first.", de = "Steck zuerst die Angelrute weg.", es = "Guarda la caña primero." },
    grill_started = { en = "%d fish on the grill (%d s).", de = "%d Fisch(e) auf dem Grill (%d s).", es = "En la parrilla: %d (%d s)." },
    which_grill = { en = "Which fish do you want to grill?", de = "Welchen Fisch grillen?", es = "¿Qué pescado quieres asar?" },
    grill_done = { en = "Done: %d fish grilled. L1 + D-pad left (or %s) to eat one.", de = "Fertig: %d Fisch(e) gebraten. Mit L1 + Steuerkreuz links (oder %s) isst du einen.", es = "Listo. Pescados asados: %d. Pulsa L1 + cruceta izquierda o %s para comer." },
    eat_title = { en = "Eating", de = "Essen", es = "Comer" },
    row_basket_eat = { en = "Eat a fish", de = "Fisch essen", es = "Comer pescado" },
    row_basket_drop = { en = "Throw a fish away", de = "Fisch wegwerfen", es = "Tirar un pez" },
    row_close = { en = "Close", de = "Schliessen", es = "Cerrar" },
    eat_grilled = { en = "Grilled (%d)", de = "Gegrillt (%d)", es = "Asados (%d)" },
    eat_raw = { en = "Raw (%d), can make you sick", de = "Roh (%d), davon kann dir schlecht werden", es = "Crudos (%d), pueden sentarte mal" },
    which_eat = { en = "Which fish do you want to eat?", de = "Welchen Fisch essen?", es = "¿Qué pescado quieres comer?" },
    which_drop = { en = "Which fish do you want to throw away?", de = "Welchen Fisch wegwerfen?", es = "¿Qué pez quieres tirar?" },
    dropped = { en = "%s thrown away.", de = "%s weggeworfen.", es = "Has tirado esta captura: %s." },
    on_foot_only = { en = "You can only eat on foot.", de = "Das geht nur zu Fuss.", es = "Solo puedes comer cuando vas a pie." },
    full_health = { en = "Your health is full. Save the fish for later.", de = "Du bist bei voller Lebensenergie. Heb dir den Fisch auf.", es = "Tu salud está al máximo. Guarda el pescado para después." },
    raw_title = { en = "Only raw fish", de = "Nur roher Fisch", es = "Solo queda pescado crudo" },
    raw_confirm = { en = "Press again to eat %s raw. You'll probably feel sick.", de = "Nochmal drücken, um %s roh zu essen. Dir wird wahrscheinlich übel.", es = "Pulsa de nuevo para comer sin cocinar: %s. Es probable que te siente mal." },
    yum_title = { en = "Delicious!", de = "Lecker!", es = "¡Delicioso!" },
    ate_grilled = { en = "Ate %s: +%d %% health.", de = "%s gegessen: +%d %% Lebensenergie.", es = "Has comido %s. Salud: +%d%%." },
    ate_raw_title = { en = "Eaten raw", de = "Roh gegessen", es = "Pescado crudo" },
    ate_raw = { en = "%s: +%d %% health. Hm, that tasted odd …", de = "%s: +%d %% Lebensenergie. Hm, schmeckt komisch …", es = "%s. Salud: +%d%%. Mmm… sabía raro." },
    grilled_top = { en = "%s (perfect)", de = "%s (perfekt)", es = "%s (perfecto)" },
    grilled_bad = { en = "%s (badly grilled)", de = "%s (schlecht gegrillt)", es = "%s (mal asado)" },
    grill_serve_stop = { en = "Serve (hold: stop)", de = "Servieren (halten: Stopp)", es = "Servir (mantener: parar)" },
    grill_stopped = { en = "The fish are back in the basket, still raw.", de = "Die Fische sind wieder im Korb, noch roh.", es = "Los peces vuelven a la cesta, aún crudos." },
    grill_serve = { en = "Serve", de = "Servieren", es = "Servir" },
    grill_trick = { en = "Trick", de = "Kunststück", es = "Truco" },
    grill_press = { en = "Press", de = "Andrücken", es = "Presionar" },
    grill_raw = { en = "Raw", de = "Roh", es = "Crudo" },
    grill_good = { en = "Good", de = "Gut", es = "Bien" },
    grill_perfect = { en = "Perfect", de = "Perfekt", es = "Perfecto" },
    grill_burning = { en = "Burning!", de = "Verbrennt!", es = "¡Se quema!" },
    grill_bite = { en = "Bite (hold: eat it all)", de = "Abbeissen (halten: aufessen)", es = "Morder (mantener: toda)" },
    grill_eat = { en = "Eat", de = "Essen", es = "Comer" },
    grill_basket = { en = "Into the basket", de = "In den Korb", es = "A la cesta" },
    grill_again = { en = "Another one", de = "Noch einen", es = "Otro" },
    grill_pack = { en = "Pack up", de = "Einpacken", es = "Guardar" },
    grill_golden = { en = "Perfect! Full health.", de = "Perfekt! Volle Gesundheit.", es = "¡Perfecto! Salud al máximo." },
    grill_burnt = { en = "Burnt", de = "Verbrannt", es = "Quemado" },
    grill_top = { en = "All six sides perfect! These fish fill you up far better.", de = "Alle sechs Seiten perfekt! Diese Fische machen viel satter.", es = "¡Los seis lados perfectos! Estos peces recuperan mucha más salud." },
    grill_fine = { en = "Well done. Perfect sides: %d of 6.", de = "Gut gemacht. Perfekte Seiten: %d von 6.", es = "Bien hecho. Lados perfectos: %d de 6." },
    grill_bad = { en = "Raw or burnt sides: %d of 6. These fish fill you up less.", de = "Rohe oder verbrannte Seiten: %d von 6. Diese Fische machen weniger satt.", es = "Lados crudos o quemados: %d de 6. Estos peces recuperan menos salud." },
    grill_still_raw = { en = "Still raw! The fish are back in the basket.", de = "Noch roh! Die Fische sind wieder im Korb.", es = "¡Aún están crudos! Los peces vuelven a la cesta." },
    grill_hurt = { en = "You were hurt.", de = "Du wurdest verletzt.", es = "Te han herido." },
    grill_keys = { en = "Cross / A (or E): turn. Circle / B (or Backspace): serve.", de = "X / A (oder E): wenden. Kreis / B (oder Rücktaste): servieren.", es = "Cruz / A (o E): dar la vuelta. Círculo / B (o Retroceso): servir." },
    grill_cancelled = { en = "Grilling cancelled", de = "Grillen abgebrochen", es = "Cocción cancelada" },
    eat_cancelled = { en = "Eating cancelled", de = "Essen abgebrochen", es = "Comida cancelada" },
    not_on_foot = { en = "You're no longer on foot.", de = "Du bist nicht mehr zu Fuss.", es = "Ya no vas a pie." },
    walked_from_grill = { en = "You walked away from the grill.", de = "Du bist vom Grill weggelaufen.", es = "Te alejaste de la parrilla." },
    walked_away = { en = "You walked away.", de = "Du bist weggelaufen.", es = "Te alejaste demasiado." },
    sick_title = { en = "You feel sick …", de = "Dir ist übel …", es = "Tienes náuseas…" },
    sick_body = { en = "That raw fish was not a good idea.", de = "Der rohe Fisch war keine gute Idee.", es = "Comer ese pescado crudo fue mala idea." },
    better_title = { en = "Feeling better", de = "Geht wieder", es = "Ya te sientes mejor" },
    better_body = { en = "The nausea is gone. Grill it next time!", de = "Die Übelkeit ist vorbei. Nächstes Mal lieber grillen!", es = "Ya no tienes náuseas. ¡La próxima vez, cocina el pescado!" },
    prompt_grill = { en = "START GRILL", de = "GRILL STARTEN", es = "ENCENDER PARRILLA" },
    how_keep_only = { en = "Interact", de = "Interagieren", es = "Interactuar" },
    staff_sell = { en = "SELL FISH", de = "FISCH VERKAUFEN", es = "VENDER PESCADO" }, -- (in the game's own menu, at the staff)
    prompt_sell = { en = "SELL FISH", de = "FISCH VERKAUFEN", es = "VENDER PESCADO" },
    blip_grill = { en = "Grill spot", de = "Grillplatz", es = "Zona de parrilla" },
    blip_cooler = { en = "Your cooler", de = "Deine Kühlbox", es = "Tu nevera" },
    blip_shop = { en = "Fish buyer", de = "Fischhändler", es = "Comprador de pescado" },
    blip_guarded = { en = "Fish buyer, guarded: +%d%%, unseen +%d%%", de = "Fischhändler, bewacht: +%d %%, ungesehen +%d %%", es = "Comprador vigilado: +%d%%, sin ser visto +%d%%" },
    own_title = { en = "Your own spot", de = "Eigener Ort", es = "Punto personalizado" },
    own_body = { en = "What should be here?", de = "Was soll hier sein?", es = "¿Qué quieres colocar aquí?" },
    row_own_sell = { en = "Fish buyer here", de = "Verkaufsstelle hier", es = "Punto de venta" },
    row_own_grill = { en = "Grill spot here", de = "Grillplatz hier", es = "Zona de parrilla" },
    row_grill_here = { en = "Grill here (just now)", de = "Hier grillen (nur jetzt)", es = "Asar aquí solo esta vez" },
    temp_grill = { en = "Grill", de = "Grill", es = "Parrilla" },
    row_stand_here = { en = "Fish buyer (just now)", de = "Fischhändler (nur jetzt)", es = "Pescadero solo esta vez" },
    stand_hint = { en = "Talk to him to sell your fish.", de = "Sprich ihn an, um deine Fische zu verkaufen.", es = "Habla con él para vender tu pescado." },
    stand_wait = { en = "He restocks. You can call him again in %s.", de = "Er füllt auf. Du kannst ihn in %s wieder rufen.", es = "Está reponiendo. Puedes llamarlo de nuevo en %s." },
    stand_no_space = { en = "Not enough room for his stand here. Go a few steps further.", de = "Hier ist zu wenig Platz für seinen Stand. Geh ein paar Schritte weiter.", es = "No hay sitio para su puesto. Camina unos pasos." },
    stand_indoors = { en = "He only comes outdoors.", de = "Er kommt nur im Freien.", es = "Solo viene al aire libre." },
    stand_no_fish = { en = "You have no fresh fish to sell.", de = "Du hast keinen frischen Fisch zum Verkaufen.", es = "No tienes pescado fresco para vender." },
    stand_name = { en = "Fish stand", de = "Fischstand", es = "Puesto de pescado" },
    stand_no_room = { en = "There is no firm ground for his stand here.", de = "Hier ist kein fester Boden für seinen Stand.", es = "Aquí no hay suelo firme para su puesto." },
    row_own_remove_grill = { en = "Remove this grill", de = "Diesen Grill entfernen", es = "Quitar esta parrilla" },
    row_own_remove_sell = { en = "Remove this buyer", de = "Diese Verkaufsstelle entfernen", es = "Quitar este comprador" },
    own_near = { en = "too close", de = "zu nah", es = "muy cerca" },
    own_grill_added = { en = "You can grill fish here now.", de = "Hier kannst du jetzt Fische grillen.", es = "Ya puedes asar pescado aquí." },
    grill_too_close = { en = "The next grill (%s) is only %d m away. A new grill spot needs %d m.", de = "Der nächste Grill (%s) ist nur %d m entfernt. Ein neuer Grillplatz braucht %d m Abstand.", es = "La parrilla más cercana (%s) está a %d m. La distancia mínima es de %d m." },
    own_sell_added = { en = "You can sell fish here now.", de = "Hier kannst du jetzt Fische verkaufen.", es = "Ya puedes vender pescado aquí." },
    own_here_sell = { en = "Your own fish buyer is here.", de = "Hier ist deine eigene Verkaufsstelle.", es = "Aquí está tu punto de venta." },
    own_here_grill = { en = "Your own grill spot is here.", de = "Hier ist dein eigener Grillplatz.", es = "Aquí está tu zona de parrilla." },
    row_own_remove = { en = "Remove this spot", de = "Diesen Ort entfernen", es = "Eliminar este punto" },
    own_sell_removed = { en = "Your fish buyer here was removed.", de = "Deine Verkaufsstelle hier wurde entfernt.", es = "Eliminaste este punto de venta." },
    own_grill_removed = { en = "Your grill spot here was removed.", de = "Dein Grillplatz hier wurde entfernt.", es = "Eliminaste esta zona de parrilla." },
    own_removed = { en = "Your own fish buyers and grill spots were removed.", de = "Eigene Verkaufsstellen und Grillplätze gelöscht.", es = "Eliminaste todos tus puntos de venta y zonas de parrilla." },
    basket_empty = { en = "Empty (0/%d). Earned so far: $%d", de = "Leer (0/%d). Insgesamt verdient: $%d", es = "Cesta vacía (0/%d). Ganancias: $%d" },
    basket_title = { en = "Fish Basket %d/%d · Value $%d", de = "Fischkorb %d/%d · Wert $%d", es = "Cesta de pesca %d/%d · Valor: $%d" },
    cooler_prompt = { en = "TAKE COOLER", de = "KÜHLBOX MITNEHMEN", es = "RECOGER NEVERA" },
    cooler_put_prompt = { en = "INTO THE COOLER", de = "IN DIE KÜHLBOX", es = "PASAR A LA NEVERA" },
    basket_put_prompt = { en = "INTO THE BASKET", de = "IN DEN KORB", es = "PASAR A LA CESTA" },
    draw_title = { en = "Fish Basket: drawing is off", de = "Fish Basket: Zeichnen ist aus", es = "Cesta de pesca: efectos desactivados" },
    draw_off = { en = "The glowing lure and the grill's fire and smoke can't be shown. Please turn off frame generation and restart the game.", de = "Leuchtköder, Grillfeuer und Rauch können nicht angezeigt werden. Bitte schalte Frame Generation aus und starte das Spiel neu.", es = "No se pueden mostrar el señuelo brillante ni el fuego y el humo de la parrilla. Desactiva la generación de fotogramas y reinicia el juego." },
    first_catch = { en = "%s is in your basket (%d of %d). Once it's full, a cooler appears behind you.", de = "%s ist im Korb (%d von %d). Ist er voll, erscheint hinter dir eine Kühlbox.", es = "En la cesta: %s (%d de %d). Cuando se llene, aparecerá una nevera detrás de ti." },
    cooler_started = { en = "Basket full (%d). Further catches go into the cooler.", de = "Korb voll (%d). Weitere Fänge kommen in die Kühlbox.", es = "Cesta llena (%d). Las próximas capturas irán a la nevera." },
    cooler_catch = { en = "%s: Circle to throw it back.", de = "%s: Kreis zum Zurückwerfen.", es = "%s. Pulsa círculo para devolver el pez al agua." },
    cooler_title = { en = "Cooler", de = "Kühlbox", es = "Nevera" },
    cooler_in = { en = "%s · In the cooler: %d/%d", de = "%s · In der Kühlbox: %d/%d", es = "%s · Nevera: %d/%d" },
    cooler_full = { en = "The cooler is full (%d fish). This one won't end up on the grill today, throw it back.", de = "Die Kühlbox ist voll (%d Fische). Dieser landet heute nicht auf dem Grill, wirf ihn zurück.", es = "La nevera está llena (%d). Devuelve este pez al agua." },
    cooler_taken = { en = "%d fish from the cooler are now in your basket (%d/%d).", de = "%d Fische aus der Kühlbox sind jetzt im Korb (%d/%d).", es = "Pasaste %d peces de la nevera a la cesta (%d/%d)." },
    cooler_left = { en = "%d fish from the cooler are in your basket; %d did not fit and stay in the box.", de = "%d Fische aus der Kühlbox sind im Korb; %d passten nicht hinein und bleiben in der Box.", es = "Pasaste %d peces a la cesta. En la nevera quedan %d por falta de espacio." },
    cooler_moved = { en = "Your cooler from before: %d fish went into the basket.", de = "Deine Kühlbox von vorhin: %d Fische sind in den Korb gekommen.", es = "De tu nevera anterior pasaron %d peces a la cesta." },
    cooler_count = { en = " · Cooler: %d", de = " · Kühlbox: %d", es = " · Nevera: %d" },
    cooler_carry_prompt = { en = "CARRY COOLER", de = "KÜHLBOX TRAGEN", es = "LLEVAR NEVERA" },
    cooler_prompt_menu = { en = "COOLER", de = "KÜHLBOX", es = "NEVERA" },
    cooler_menu_body = { en = "In the cooler: %d fish. Basket: %d of %d.", de = "In der Kühlbox: %d Fische. Im Korb: %d von %d.", es = "Peces en la nevera: %d. Cesta: %d de %d." },
    row_cooler_carry = { en = "Carry the cooler", de = "Kühlbox tragen", es = "Llevar la nevera" },
    row_cooler_take_fish = { en = "Fish into the basket", de = "Fische in den Korb", es = "Pasar peces a la cesta" },
    cooler_load_prompt = { en = "LOAD COOLER", de = "KÜHLBOX EINLADEN", es = "CARGAR NEVERA" },
    cooler_unload_prompt = { en = "TAKE OUT COOLER", de = "KÜHLBOX HERAUSNEHMEN", es = "SACAR NEVERA" },
    spear_mark = { en = "Spear", de = "Pfeil", es = "Arpón" }, -- where a lost one lies
    loose_label = { en = "Let go", de = "Loslassen", es = "Soltar" }, -- the second button there
    rope_yes = { en = "With rope", de = "Mit Seil", es = "Con cuerda" }, -- the two buttons after putting on the diving gear
    rope_no = { en = "Without rope", de = "Ohne Seil", es = "Sin cuerda" },
    rope_ask = { en = "Harpoon", de = "Harpune", es = "Arpón" },
    rope_ask_text = { en = "Cross / A (Y): with rope. Circle / B (N): without rope.", de = "Kreuz / A (Y): mit Seil. Kreis / B (N): ohne Seil.", es = "Cruz / A (Y): con cuerda. Círculo / B (N): sin cuerda." },
    spear_label = { en = "Take fish", de = "Fisch einholen", es = "Recoger pez" }, -- beside the button over a speared fish
    turn_label = { en = "Turn over", de = "Wenden", es = "Dar la vuelta" }, -- beside the button over the grill
    turn_line = { en = "Cross (or E): turn the fish over", de = "X (oder E): Fisch wenden", es = "Cruz (o E): dar la vuelta al pescado" },
    turn_lines = { en = "Cross (or E): turn the fish over", de = "X (oder E): Fische wenden", es = "Cruz (o E): dar la vuelta al pescado" },
    trunk_load_line = { en = "D-pad right (or %s): load the cooler", de = "Steuerkreuz rechts (oder %s): Kühlbox einladen", es = "Cruceta derecha (o %s): cargar la nevera" },
    trunk_unload_line = { en = "D-pad right (or %s): take out the cooler", de = "Steuerkreuz rechts (oder %s): Kühlbox herausnehmen", es = "Cruceta derecha (o %s): sacar la nevera" },
    cooler_no_trunk = { en = "This car has no trunk for the cooler.", de = "Dieses Auto hat keinen Kofferraum für die Kühlbox.", es = "Este vehículo no tiene maletero para la nevera." },
    cooler_car_gone = { en = "The car or boat with your cooler is gone. The cooler (%d fish) is now next to you.", de = "Das Auto oder Boot mit deiner Kühlbox ist weg. Die Kühlbox (%d Fische) steht jetzt bei dir.", es = "El vehículo o barco ya no está. La nevera con tus capturas (%d) está a tu lado." },
    cooler_to_basket = { en = "%d fish from the cooler went into the basket.", de = "%d Fische aus der Kühlbox sind in den Korb gekommen.", es = "Pasaste %d peces de la nevera a la cesta." },
    cooler_car_catch = { en = "Your cooler is in the car: %s went into the basket.", de = "Deine Kühlbox ist im Auto: %s ist in den Korb gekommen.", es = "La nevera está en el vehículo. Guardaste en la cesta: %s." },
    line_tight = { en = "Line is tight! Stop reeling until the fish calms down.", de = "Schnur spannt! Hör auf einzuholen, bis sich der Fisch beruhigt.", es = "¡Sedal tenso! Deja de recoger hasta que el pez se calme." },
    bar_ok = { en = "Line", de = "Schnur", es = "Sedal" },
    bar_careful = { en = "Careful!", de = "Vorsicht!", es = "¡Cuidado!" },
    bar_stop = { en = "Let go!", de = "Loslassen!", es = "¡Afloja!" },
    bar_snapped = { en = "Line snapped! The fish got away.", de = "Schnur gerissen! Der Fisch ist weg.", es = "¡Se rompió el sedal! El pez escapó." },
    line_snapped = { en = "Line snapped! The fish got away. Reel in and try again.", de = "Schnur gerissen! Der Fisch ist weg. Schnur einholen und nochmal versuchen.", es = "¡Se rompió el sedal! El pez escapó. Recoge el sedal e inténtalo de nuevo." },
    fresh_title = { en = "Freshness", de = "Frische", es = "Frescura" },
    fresh_left = { en = "%d%% fresh", de = "%d %% frisch", es = "%d %% fresco" },
    rotten_name = { en = "%s (rotten)", de = "%s (verdorben)", es = "%s (podrido)" },
    fresh_first = { en = "Fish go off over time. Fresh ones pay more, rotten ones nothing. In the cooler they last %d times as long.", de = "Fische verderben mit der Zeit. Frische bringen mehr Geld, verdorbene gar keins. In der Kühlbox halten sie %d-mal so lange.", es = "El pescado se estropea con el tiempo. Fresco vale más; podrido, nada. En la nevera dura %d veces más." },
    fresh_warn = { en = "%s is starting to go off. Sell it soon or put it in the cooler.", de = "%s wird langsam alt. Verkauf ihn bald oder leg ihn in die Kühlbox.", es = "%s empieza a estropearse. Véndelo pronto o guárdalo en la nevera." },
    fresh_gone = { en = "%s has gone rotten.", de = "%s ist verdorben.", es = "%s se ha podrido." },
    rotten_only = { en = "Your fish is rotten. Throw it away.", de = "Dein Fisch ist verdorben. Wirf ihn weg.", es = "Tu pescado está podrido. Tíralo." },
    shop_rotten = { en = "Phew, that is rotten! We are not buying it.", de = "Puh, der ist ja verdorben! Den kaufen wir nicht.", es = "¡Uf, eso está podrido! No lo compramos." },
    chill_label = { en = "Cooler (%d/%d)", de = "Kühlbox (%d/%d)", es = "Nevera (%d/%d)" },
    row_cooler_put_fish = { en = "Fish into the cooler", de = "Fische in die Kühlbox", es = "Pasar peces a la nevera" },
    row_cooler_away = { en = "Put the cooler away", de = "Kühlbox wegräumen", es = "Guardar la nevera" },
    row_cooler_new = { en = "Set up the cooler", de = "Kühlbox aufstellen", es = "Colocar la nevera" },
    cooler_carry_other = { en = "You can't take the cooler with a bag. Put the bag down first.", de = "Mit einer Tasche kannst du die Kühlbox nicht nehmen. Leg zuerst die Tasche ab.", es = "No puedes coger la nevera con una bolsa. Deja primero la bolsa en el suelo." },
    cooler_on_foot = { en = "Cooler: stand up or get out to use it.", de = "Kühlbox: Steh auf oder steig aus, um sie zu benutzen.", es = "Nevera: levántate o baja del vehículo para usarla." },
    row_cooler_inside = { en = "Cooler: only outside", de = "Kühlbox: nur draussen", es = "Nevera: solo fuera" },
    row_cooler_waits = { en = "Cooler: only out of the water", de = "Kühlbox: nur ausserhalb des Wassers", es = "Nevera: solo fuera del agua" },
    row_cooler_here = { en = "Bring the cooler here", de = "Kühlbox hierher holen", es = "Traer la nevera aquí" },
    cooler_no_place = { en = "There is no room for the cooler here.", de = "Hier ist kein Platz für die Kühlbox.", es = "Aquí no cabe la nevera." },
    row_toss = { en = "Throw the rotten fish away", de = "Verdorbene Fische wegwerfen", es = "Tirar el pescado podrido" },
    tossed = { en = "%d rotten fish thrown away.", de = "%d verdorbene Fische weggeworfen.", es = "Peces podridos tirados: %d." },
    row_move_all = { en = "All that fit", de = "Alle, die passen", es = "Todos los que quepan" },
    row_move_more = { en = "More fish", de = "Weitere Fische", es = "Más peces" },
    row_back = { en = "Back", de = "Zurück", es = "Volver" },
    move_cooler_full = { en = "The cooler is full (%d fish).", de = "Die Kühlbox ist voll (%d Fische).", es = "La nevera está llena (%d)." },
    moved_to_cooler = { en = "%d fish went into the cooler.", de = "%d Fische sind in die Kühlbox gekommen.", es = "Pasaste %d peces a la nevera." },
    food_short = { en = " +%d%% health", de = " +%d %% Leben", es = " +%d %% salud" },
    basket_food = { en = "Fish Basket %d/%d · grilled, +%d%% health", de = "Fischkorb %d/%d · gebraten, +%d %% Leben", es = "Cesta de pesca %d/%d · asado, +%d %% salud" },
    cooler_value = { en = "Cooler %d/%d · Value $%d", de = "Kühlbox %d/%d · Wert $%d", es = "Nevera %d/%d · Valor: $%d" },
    cooler_none = { en = "The cooler is empty.", de = "Die Kühlbox ist leer.", es = "La nevera está vacía." },
    fresh_range = { en = "%d–%d%% fresh", de = "%d–%d %% frisch", es = "%d–%d %% fresco" },
    cooler_at_car = { en = "In your car", de = "Im Auto", es = "En tu coche" },
    cooler_at_boat = { en = "On your boat", de = "Auf dem Boot", es = "En tu barco" },
    cooler_at_m = { en = "%d m away", de = "%d m entfernt", es = "A %d m" },
    fresh_warn_grilled = { en = "Your grilled %s is starting to go off. Eat it soon.", de = "Gebraten, aber langsam alt: %s. Iss ihn bald.", es = "Tu %s asado empieza a estropearse. Cómelo pronto." },
    navi_buyer = { en = "Navigation: deliver the order to %s", de = "Navi: Auftrag liefern bei %s", es = "Navegación: entrega el pedido a %s" },
    navi_fish = { en = "Navigation: where you last caught %s", de = "Navi: hier hast du zuletzt %s gefangen", es = "Navegación: donde capturaste %s por última vez" },
    row_order = { en = "Deliver order", de = "Auftrag liefern", es = "Entregar pedido" },
    order_text = { en = "Order: %s.", de = "Auftrag: %s.", es = "Pedido: %s." },
    order_paid = { en = "%s: order delivered, +$%d (Wallet: $%d)", de = "%s: Auftrag geliefert, +$%d (Portemonnaie: $%d)", es = "%s: pedido entregado, +$%d (Efectivo: $%d)" },
    blip_order = { en = "Fish order: %s", de = "Fischauftrag: %s", es = "Pedido de pescado: %s" },
    row_rope_on = { en = "Harpoon: use the rope", de = "Harpune: mit Seil benutzen", es = "Arpón: usar con cuerda" },
    row_rope_off = { en = "Harpoon: use without the rope", de = "Harpune: ohne Seil benutzen", es = "Arpón: usar sin cuerda" },
    phone_first = { en = "Where are the fish buyers? Open Fish Basket on your phone: Fish Orders has a map and a help page.", de = "Wo sind die Fischhändler? Öffne Fischkorb auf dem Handy: Bei den Fischaufträgen gibt es eine Karte und eine Hilfe.", es = "¿Dónde están los compradores? Abre Cesta de pesca en tu teléfono: en Pedidos hay un mapa y una página de ayuda." },
    navi_own = { en = "Your own destination stays. Remove it, and the way to your fish order comes.", de = "Dein eigenes Ziel bleibt. Lösche es, dann kommt der Weg zu deinem Fischauftrag.", es = "Tu destino se mantiene. Quítalo y aparecerá la ruta de tu pedido." },
    navi_water = { en = "Your fish order. %s", de = "Dein Fischauftrag. %s", es = "Tu pedido de pescado. %s" },
    navi_unknown = { en = "Your order: %s. No place known yet, look where you like to fish.", de = "Dein Auftrag: %s. Noch kein Fangplatz bekannt, such an deinen Lieblingsstellen.", es = "Tu pedido: %s. Aún no se conoce un lugar, busca donde te guste pescar." },
    navi_here = { en = "You last caught %s right here, no navigation needed.", de = "%s hast du zuletzt gleich hier gefangen, das Navi braucht es nicht.", es = "La última vez capturaste %s aquí mismo, no hace falta navegación." },
    navi_here_buyer = { en = "%s is right here: deliver your order.", de = "%s ist gleich hier: Liefere deinen Auftrag.", es = "%s está aquí mismo: entrega tu pedido." },
    fish_place = { en = "Fishing place", de = "Fangplatz", es = "Lugar de pesca" },
    staff_restaurant = { en = "Restaurant", de = "Restaurant", es = "Restaurante" },
    staff_bar = { en = "Bar", de = "Bar", es = "Bar" },
    staff_market = { en = "Market", de = "Markt", es = "Mercado" },
    staff_order = { en = "DELIVER ORDER", de = "AUFTRAG LIEFERN", es = "ENTREGAR PEDIDO" },
    shop_less = { en = "Pays %d%% less here. ", de = "Zahlt hier %d %% weniger. ", es = "Aquí pagan un %d%% menos. " },
    cooler_stored = { en = "Put away with %d fish. The basket menu brings it back.", de = "Weggeräumt, mit %d Fischen darin. Das Korbmenü holt sie zurück.", es = "Nevera guardada. Peces dentro: %d. Recupérala en el menú de la cesta." },
    cooler_at_away = { en = "Put away", de = "Weggeräumt", es = "Guardada" },
} :: { [string]: { en: string, de: string, es: string } }

-- The fish: model hash, name (German / English), weight min/max in kg, rarity 1..4
Text.species = {
    { key = "barracuda", model = "0x7F9C9A53448B095E", name = "Grosser Barrakuda", en = "Great Barracuda", min = 5, max = 8, rarity = 2 }, -- vise-validate: model-hash
    { key = "bass_lm", model = "0x763AEC56FEF02612", name = "Forellenbarsch", en = "Largemouth Bass", min = 0.4, max = 1.2, rarity = 1 }, -- vise-validate: model-hash
    { key = "bass_sr", model = "0x394D5729078711DB", name = "Felsenbarsch", en = "Rock Sea Bass", min = 0.25, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "bass_st", model = "0x31A72D634EE06CFC", name = "Streifenbarsch", en = "Striped Bass", min = 2.25, max = 4, rarity = 2 }, -- vise-validate: model-hash
    { key = "bluegill", model = "0x7EFE132328B8A025", name = "Blauer Sonnenbarsch", en = "Bluegill", min = 0.25, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "koi", model = "0x7EB1764F767D6DB6", name = "Koi", en = "Koi", min = 1, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "catfish", model = "0x7DB8AF74BA896E37", name = "Getüpfelter Gabelwels", en = "Channel Catfish", min = 1.75, max = 3.25, rarity = 1 }, -- vise-validate: model-hash
    { key = "chubsucker", model = "0xF2ECFE4F3DADC788", name = "Seesauger", en = "Lake Chubsucker", min = 0.25, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "cobia", model = "0x14DD6EE78894DBED", name = "Offiziersbarsch", en = "Cobia", min = 6, max = 10, rarity = 2 }, -- vise-validate: model-hash
    { key = "damsel", model = "0xF91F69A1FA7E3482", name = "Gelbschwanz-Riffbarsch", en = "Yellowtail Damselfish", min = 0.05, max = 0.2, rarity = 1 }, -- vise-validate: model-hash
    { key = "mahi", model = "0x7443A70527844EB4", name = "Goldmakrele", en = "Mahi-Mahi", min = 6, max = 10, rarity = 2 }, -- vise-validate: model-hash
    { key = "drum", model = "0x590C4FEC573771A1", name = "Schwarzer Trommler", en = "Black Drum", min = 6, max = 10, rarity = 2 }, -- vise-validate: model-hash
    { key = "eel", model = "0xA6DA38950FE0CD06", name = "Amerikanischer Aal", en = "American Eel", min = 1.5, max = 2.75, rarity = 1 }, -- vise-validate: model-hash
    { key = "moray_g", model = "0x3483B991545EB8C3", name = "Grüne Muräne", en = "Green Moray", min = 6, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "moray_s", model = "0xE07715A62483A78F", name = "Gefleckte Muräne", en = "Spotted Moray", min = 1.75, max = 3.25, rarity = 2 }, -- vise-validate: model-hash
    { key = "salt", model = "0x9C2151090FF80B2A", name = "Salzfisch", en = "Salt Fish", min = 2.25, max = 4, rarity = 1 }, -- vise-validate: model-hash
    { key = "sweet", model = "0x0B135E2D42816BCB", name = "Candyfisch", en = "Candy Fish", min = 6, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "franken", model = "0x0D8BB09A64DBF5F9", name = "Schlangenkopffisch", en = "Northern Snakehead", min = 1, max = 8, rarity = 3 }, -- vise-validate: model-hash
    { key = "gar", model = "0xB6E532E2CA5A44DB", name = "Florida-Knochenhecht", en = "Florida Gar", min = 1.75, max = 3.25, rarity = 2 }, -- vise-validate: model-hash
    { key = "grouper_b", model = "0x6BF3296CA050F086", name = "Schwarzer Zackenbarsch", en = "Black Grouper", min = 1.75, max = 3.25, rarity = 3 }, -- vise-validate: model-hash
    { key = "goliath", model = "0x5BA85D8A8C5DF8FF", name = "Goliath-Zackenbarsch", en = "Atlantic Goliath Grouper", min = 30, max = 300, rarity = 4 }, -- vise-validate: model-hash
    { key = "grouper_t", model = "0xB6A3DAC55A48CBAF", name = "Tiger-Zackenbarsch", en = "Tiger Grouper", min = 1.75, max = 3.25, rarity = 2 }, -- vise-validate: model-hash
    { key = "grunt", model = "0x20A01E0A3DFB74DF", name = "Blaustreifen-Grunzer", en = "Bluestriped Grunt", min = 0.25, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "herring", model = "0xD2EB9FFBE65A59E4", name = "Fadenhering", en = "Atlantic Thread Herring", min = 0.2, max = 0.8, rarity = 1 }, -- vise-validate: model-hash
    { key = "hogfish", model = "0xF9E6D0D00315F95F", name = "Schweinslippfisch", en = "Hogfish", min = 2.25, max = 4, rarity = 2 }, -- vise-validate: model-hash
    { key = "amberjack", model = "0x5768F373FBEB1D09", name = "Grosse Bernsteinmakrele", en = "Greater Amberjack", min = 6, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "lionfish", model = "0x43593B465A4CAEE5", name = "Rotfeuerfisch", en = "Red Lionfish", min = 1.75, max = 3.25, rarity = 2 }, -- vise-validate: model-hash
    { key = "mackerel", model = "0xC70D3751ADB2F360", name = "Spanische Makrele", en = "Spanish Mackerel", min = 0.4, max = 1.2, rarity = 1 }, -- vise-validate: model-hash
    { key = "parrot", model = "0x55583DCC6F7F4F4D", name = "Grüner Papageifisch", en = "Stoplight Parrotfish", min = 0.4, max = 1.2, rarity = 2 }, -- vise-validate: model-hash
    { key = "permit", model = "0x8D8BB9C60CC63D76", name = "Pompano", en = "Permit", min = 6, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "pickerel", model = "0x04739EA95782A9C9", name = "Rotflossen-Hecht", en = "Redfin Pickerel", min = 0.2, max = 0.6, rarity = 1 }, -- vise-validate: model-hash
    { key = "porgy", model = "0x4B600D7CC43F914B", name = "Kleinkopf-Meerbrasse", en = "Littlehead Porgy", min = 0.25, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "eagleray", model = "0x69013EA33CA9D767", name = "Gefleckter Adlerrochen", en = "Spotted Eagle Ray", min = 10, max = 150, rarity = 3 }, -- vise-validate: model-hash
    { key = "sailfish", model = "0x04018E13211264C8", name = "Atlantischer Fächerfisch", en = "Atlantic Sailfish", min = 20, max = 60, rarity = 4 }, -- vise-validate: model-hash
    { key = "blacktip", model = "0x3C01CDE11F3550CE", name = "Schwarzspitzenhai", en = "Blacktip Shark", min = 100, max = 125, rarity = 3 }, -- vise-validate: model-hash
    { key = "bullshark", model = "0x849096680F879F41", name = "Bullenhai", en = "Bull Shark", min = 300, max = 500, rarity = 4 }, -- vise-validate: model-hash
    { key = "hammer", model = "0x617DEE7EADF9B4E4", name = "Grosser Hammerhai", en = "Great Hammerhead", min = 600, max = 800, rarity = 4 }, -- vise-validate: model-hash
    { key = "nurse", model = "0x4014084A72F4F532", name = "Ammenhai", en = "Nurse Shark", min = 200, max = 300, rarity = 3 }, -- vise-validate: model-hash
    { key = "tiger", model = "0xCBA36F16F60127AB", name = "Tigerhai", en = "Tiger Shark", min = 300, max = 500, rarity = 4 }, -- vise-validate: model-hash
    { key = "snapper_r", model = "0x150551C453EA7AF1", name = "Roter Schnapper", en = "Northern Red Snapper", min = 1.75, max = 3.25, rarity = 2 }, -- vise-validate: model-hash
    { key = "snapper_y", model = "0x16F688DD327AB1AF", name = "Gelbschwanz-Schnapper", en = "Yellowtail Snapper", min = 0.4, max = 1.2, rarity = 1 }, -- vise-validate: model-hash
    { key = "snook", model = "0x8B19306E7F81E808", name = "Snook", en = "Common Snook", min = 1.75, max = 3.25, rarity = 2 }, -- vise-validate: model-hash
    { key = "spade", model = "0xC141C11066A12B8F", name = "Atlantischer Spatenfisch", en = "Atlantic Spadefish", min = 1.75, max = 3.25, rarity = 1 }, -- vise-validate: model-hash
    { key = "stingray", model = "0x16D9C21E0562FBFB", name = "Atlantischer Stechrochen", en = "Atlantic Stingray", min = 0.5, max = 5, rarity = 2 }, -- vise-validate: model-hash
    { key = "sunfish", model = "0xA7CF530F0F0C474F", name = "Rotbrust-Sonnenbarsch", en = "Redbreast Sunfish", min = 0.2, max = 0.8, rarity = 1 }, -- vise-validate: model-hash
    { key = "sword", model = "0xA81503572F836490", name = "Schwertfisch", en = "Swordfish", min = 40, max = 300, rarity = 4 }, -- vise-validate: model-hash
    { key = "tarpon", model = "0x00A7CA802D95CF65", name = "Atlantischer Tarpon", en = "Atlantic Tarpon", min = 6, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "bluefin", model = "0x60484B4C8192A3B9", name = "Blauflossen-Thun", en = "Bluefin Tuna", min = 50, max = 500, rarity = 4 }, -- vise-validate: model-hash
    { key = "yellowfin", model = "0xE3B9AC6FEE19E020", name = "Gelbflossen-Thun", en = "Yellowfin Tuna", min = 6, max = 10, rarity = 3 }, -- vise-validate: model-hash
}

local function picture(ui: any, name: string, ...: number): boolean
    return ui.draw_image("Patasnijak_FishBasket/" .. name .. ".png", ...)
end

-- The basket or the cooler as a picture, the fish lying in it, next to a menu. It darkens
-- nothing (the game's hint box does, the menu too).
local function draw_one(ui: any, p: any, a: number, tr: any, fresh_on: boolean, x: number, bottom: number, bw: number, h: number, foot: string)
    local bh = bw / 2
    local y = bottom - bh
    local rect = ui.draw_rect
    local function text(tx: number, ty: number, s: string, px: number, r: number, g: number, b: number, weight: number)
        Text.px(ui, tx + px * 0.07, ty + px * 0.07, s, px, 0, 0, 0, 0.8 * a, weight, 1)
        Text.px(ui, tx, ty, s, px, r, g, b, a, weight, 1)
    end
    local function width(s: string, px: number, weight: number): number
        if Text.cjk and Text.cjk.on then
            return Text.cjk.measure_px(ui, s, px, weight)
        end
        local n = ui.measure_text_px and ui.measure_text_px(s, px, weight)
        return if type(n) == "number" and n > 0 then n else #(string.gsub(s, "[\128-\191]", "")) * px * 0.54
    end
    local function plate(cy: number, s: string, px: number, weight: number)
        local pw, ph = width(s, px, weight) + px * 1.6, px * 1.7
        rect(x + (bw - pw) / 2, cy - ph / 2, pw, ph, 0.07, 0.06, 0.06, 0.88 * a, ph / 2)
        text(x + bw / 2, cy - px * 0.62, s, px, 1, 1, 1, weight)
    end
    if not picture(ui, p.box, x, y, bw, bh, 1, 1, 1, a) then
        rect(x, y, bw, bh, 0.1, 0.09, 0.09, 0.85 * a, bh * 0.1)
    end
    local cells = p.cells
    local small = p.box == "cooler" and #cells > 6
    local cols, rows = if small then 4 else 3, if small then 3 else 2
    local n = if #cells > cols * rows then cols * rows - 1 else #cells
    local cw, ch = bw * 0.85 / cols, bh * 0.71 / rows
    local px = math.min(math.max(h, bw / 0.74) * (if small then 0.0125 else 0.0155), bw * (if small then 0.0185 else 0.0235)) -- (a smaller picture: smaller words)
    for i = 1, n do
        local c = cells[i]
        local cx = x + bw * 0.075 + cw * ((i - 1) % cols + 0.5)
        local top = y + bh * 0.135 + ch * ((i - 1) // cols)
        local room = ch - px * 2.55
        local fw = math.min(cw * 0.96, room * 2.1) * (0.74 + 0.26 * c.size)
        local fh = fw / 2
        -- old fish goes dull, rotten fish green, grilled fish brown
        local k = if c.bad then 0 elseif fresh_on then math.clamp(c.left / 60, 0.25, 1) else 1
        local r, g, b = 0.42 + 0.58 * k, 0.5 + 0.5 * k, 0.3 + 0.7 * k
        if c.cooked then
            r, g, b = 0.72, 0.5, 0.33
        end
        local fx, fy = cx - fw / 2, top + (room - fh) / 2 + px * 0.2
        picture(ui, c.key, fx + fh * 0.05, fy + fh * 0.09, fw, fh, 0, 0, 0, 0.5 * a) -- its shadow
        picture(ui, c.key, fx, fy, fw, fh, r, g, b, a)
        local name = c.name
        local size = math.min(px, px * cw * 0.93 / width(name, px, 1))
        local ty = top + ch - px * 2.5
        rect(cx - cw * 0.48, ty - px * 0.1, cw * 0.96, px * 2.5, 0, 0, 0, 0.5 * a, px * 0.5)
        if c.trophy then
            text(cx, ty + (px - size) / 2, name, size, 1, 0.82, 0.35, 1)
        else
            text(cx, ty + (px - size) / 2, name, size, 1, 1, 1, 1)
        end
        if c.bad then
            r, g, b = 1, 0.42, 0.36
        elseif not fresh_on or c.left >= 60 then
            r, g, b = 0.62, 0.95, 0.6
        elseif c.left >= 30 then
            r, g, b = 1, 0.85, 0.4
        else
            r, g, b = 1, 0.6, 0.35
        end
        text(cx, ty + px * 1.12, c.line, px * 0.95, r, g, b, 0)
    end
    if n < #cells then
        text(x + bw * 0.925 - cw / 2, y + bh * 0.865 - ch * 0.62, string.format("+ %d", #cells - n), px * 1.7, 1, 1, 1, 1)
    end
    if n == 0 then
        text(x + bw / 2, y + bh / 2 - h * 0.011, p.empty, h * 0.02, 0.92, 0.92, 0.92, 0)
    end
    plate(y + bh * 0.045, p.title, h * 0.021, 1)
    if foot ~= "" and p.box == "cooler" then
        -- where the cooler is: easy to miss in grey (his test), so it stands out
        local fp = h * 0.019
        local pw, ph, cy = width(foot, fp, 2) + fp * 2, fp * 1.8, y + bh * 0.935
        rect(x + (bw - pw) / 2 - h * 0.002, cy - ph / 2 - h * 0.002, pw + h * 0.004, ph + h * 0.004, 0, 0, 0, 0.6 * a, ph / 2)
        rect(x + (bw - pw) / 2, cy - ph / 2, pw, ph, 1, 0.76, 0.2, a, ph / 2)
        Text.px(ui, x + bw / 2, cy - fp * 0.62, foot, fp, 0.1, 0.08, 0.05, a, 2, 1)
    elseif foot ~= "" then
        plate(y + bh * 0.945, foot, h * 0.0155, 0)
    end
end

-- One box, or with p.left or p.right both, the basket always above. side: "right" and "left" leave the middle
-- to the menu, "middle" is for when there is none.
function Text.draw_box(ui: any, p: any, a: number, tr: any, fresh_on: boolean, side: string, scale: number)
    local w, h = ui.viewport_size()
    if w <= 0 or h <= 0 then
        return
    end
    -- the menu begins 0.9325 of the height from the left on every screen, its rows go to about 1.44
    local gw = math.min(w, h * 16 / 9)
    local bw = math.min(h * 0.83, gw * 0.48) * math.clamp(scale, 0.4, 1)
    local x = (if w / h < 1.9 then (w - gw) / 2 else 0) + (gw * 0.5245 - bw) / 2 -- (a window has black edges beside the game)
    if side == "right" then
        bw = math.min(h * 0.81, math.max(w * 0.985 - h * 1.47, w * 0.35)) * math.clamp(scale, 0.4, 1)
        x = w * 0.985 - bw
    end
    if p.left or p.right then
        local bottom = h * 0.94
        draw_one(ui, p.left or p, a, tr, fresh_on, x, bottom - bw * 0.515, bw, h, "") -- (its line tells about the cooler, that is right below)
        local c = p.right or p
        draw_one(ui, c, a, tr, fresh_on, x, bottom, bw, h, c.foot)
    elseif side == "middle" then
        bw = math.min(h * 0.74, w * 0.9)
        draw_one(ui, p, a, tr, fresh_on, (w - bw) / 2, h * 0.975, bw, h, p.foot)
    else
        draw_one(ui, p, a, tr, fresh_on, x, h * 0.94, bw, h, p.foot)
    end
end

-- What he used last, controller or keyboard: its buttons are shown (the game's own "Auto" does the same).
-- F keys and the number pad don't count, they are for menus of other mods.
local KEYS = { "W", "A", "S", "D", "UP", "DOWN", "LEFT", "RIGHT", "SPACE", "ENTER", "BACKSPACE", "E", "F", "Q", "R", "M", "TAB", "PAGEDOWN", "PAGEUP", "DELETE" }
local BUTTONS = { "A", "B", "X", "Y", "LB", "RB", "LS", "RS", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "START" }
local STICKS = { "LX", "LY", "RX", "RY", "LT", "RT" }
local on_keys = false
function Text.look(input: any)
    if not input.pad_connected() then
        return
    end
    if on_keys then
        for _, b in BUTTONS do
            if input.pad_is_down(b) then
                on_keys = false
                return
            end
        end
        for _, s in STICKS do
            if math.abs(input.pad_axis(s)) > 0.5 then
                on_keys = false
                return
            end
        end
    else
        for _, list in { KEYS, Text.own_keys } do
            for _, k in list do
                if input.is_down(k) then
                    on_keys = true
                    return
                end
            end
        end
    end
end

-- The keys that can be chosen for the mod, and what is printed on them. Not among them: what the menus need (Esc, Enter,
-- arrows ...), Shift and Ctrl, the left and right mouse button, and keys that are different on every keyboard.
Text.own_keys = {} :: { string } -- the ones in use now
-- Nor what walks or pauses in the game: W A S D, M and P (the game gets every press too).
Text.game_needs = { "W", "A", "S", "D", "M", "P" }
-- These do something else in the game or in the launchers as well: possible, but it is said.
Text.game_uses = string.split("C E F G H Q R V X TAB MMB COMMA PERIOD 0 1 2 3 4 5 6 7 8 9 NUMPAD4 NUMPAD5 NUMPAD6 NUMPAD8 F2 F4 F5 F6 F7 F8 F9 F10 F11 INSERT", " ")
Text.can_be_key = string.split("B C E F G H I J K L N O Q R T U V X Y Z 0 1 2 3 4 5 6 7 8 9 F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 "
    .. "PAGEUP PAGEDOWN HOME END INSERT DELETE TAB CAPSLOCK COMMA PERIOD MINUS MMB MOUSE4 MOUSE5 MULTIPLY ADD SUBTRACT DIVIDE DECIMAL "
    .. "NUMPAD0 NUMPAD1 NUMPAD2 NUMPAD3 NUMPAD4 NUMPAD5 NUMPAD6 NUMPAD7 NUMPAD8 NUMPAD9", " ")
local PRINTED: { [string]: { en: string, de: string, es: string } } = {
    DOWN = { en = "Arrow down", de = "Pfeil ab", es = "Flecha abajo" }, UP = { en = "Arrow up", de = "Pfeil auf", es = "Flecha arriba" },
    LEFT = { en = "Arrow left", de = "Pfeil links", es = "Flecha izq." }, RIGHT = { en = "Arrow right", de = "Pfeil rechts", es = "Flecha der." },
    PAGEUP = { en = "Page Up", de = "Bild auf", es = "Re Pág" }, PAGEDOWN = { en = "Page Down", de = "Bild ab", es = "Av Pág" },
    HOME = { en = "Home", de = "Pos1", es = "Inicio" }, END = { en = "End", de = "Ende", es = "Fin" },
    INSERT = { en = "Insert", de = "Einfg", es = "Insert" }, DELETE = { en = "Delete", de = "Entf", es = "Supr" },
    TAB = { en = "Tab", de = "Tab", es = "Tab" }, CAPSLOCK = { en = "Caps Lock", de = "Feststell", es = "Bloq Mayús" },
    COMMA = { en = ",", de = ",", es = "," }, PERIOD = { en = ".", de = ".", es = "." }, MINUS = { en = "-", de = "-", es = "-" },
    MMB = { en = "Mouse 3", de = "Maus 3", es = "Ratón 3" }, MOUSE4 = { en = "Mouse 4", de = "Maus 4", es = "Ratón 4" }, MOUSE5 = { en = "Mouse 5", de = "Maus 5", es = "Ratón 5" },
    MULTIPLY = { en = "Num *", de = "Num *", es = "Num *" }, ADD = { en = "Num +", de = "Num +", es = "Num +" }, SUBTRACT = { en = "Num -", de = "Num -", es = "Num -" },
    DIVIDE = { en = "Num /", de = "Num /", es = "Num /" }, DECIMAL = { en = "Num .", de = "Num ,", es = "Num ." },
}
function Text.key_label(key: string, lang: string): string
    local p = PRINTED[key]
    if p then
        return (p :: any)[lang] or p.en
    end
    return (string.gsub(key, "^NUMPAD", "Num "))
end

-- The symbols of the controller: "X" = PlayStation, "A" = Xbox, nil = nothing chosen in the app
Text.symbols = nil :: string?
Text.symbols_file = "auto" -- (TURN_BUTTON in Patasnijak_FishBasket.luau)
Text.ps = pcall(require, "Patasnijak_FishBasket_ps") -- (put into scripts/lib by the installer: PlayStation prompts are set)
-- What is set in the runner, told by Patasnijak_FishScale.asi 1.4.0+ at the start of the game: "X", "A", "auto" = the runner
-- goes by the controller, nil = not known (then it counts what the installer found)
Text.runner = nil :: string?
Text.runner_says = { playstation = "X", xbox = "A", steam = "A", keys = "auto", auto = "auto" } :: { [string]: string }
function Text.xbox(input: any): boolean
    local s = Text.symbols or (if Text.symbols_file ~= "auto" then Text.symbols_file else Text.runner)
    if s == "A" or s == "X" then
        return s == "A"
    end
    return (s == "auto" and Text.runner == "auto" or not Text.ps) and input.pad_type() == "xbox"
end
function Text.pad(input: any): boolean
    return input.pad_connected() and not on_keys
end

-- food markets (x y): only here the staff of liquor stores and petrol stations buys fish
Text.marts = "-420 1621 -1798 2702 -897 106 -3374 -3374 -2000 -5353 -1426 6359 1801 311 -305 4237 937 2906 -4487 224 -5282 3577 -1100 1204 -1098 731 -765 660 -889 888 -2805 -6301 1800 43 -794 -278 -1283 803 -2750 918 -2068 1145 -1053 212 -1980 177 -1707 -1772 1648 1730 -1125 6471 -1008 1541 -1424 2523 -3634 751 -3560 834 -701 1156 -6228 -779 -4098 -2360 -622 1918 -1289 996 -1572 -88 -5332 1098 -1674 -2187 -6379 -6397 -1109 -888 159 4041 -781 987 -2223 -3188 -6362 3532 -798 2942 -1176 -1732 -2800 4370 -2883 759 -2823 -3421 -5145 -3186 -6843 537 -2589 -3051 -4931 -3427 -2588 -3288 -76 1937 -2660 4159 -6536 -184 -3371 2816 1611 123 -4039 7183 -4850 -3374 -6324 3285 -2675 -6114 -677 1232 -1001 1359 -846 1731"

-- who works where: the models of the staff
Text.staff = { restaurant = {
    "FA1513528A6ABE0F D8455942FCEB3A27 E62041BB5DB6D006 C18F69DF9F38F949 AB72526C1C8E2FF1",
    "C1584D5E4A81F33C 0C9465AE960722CF 71076DFB34AE0BA6 8B7E5342261BC610 F5CED99F3700900D",
    "33289F18DE16A6CA 7EB8DC9C85E14433 37913E3B16DD87AF E6BDBD6D14D00076 6F1EB9300A003ECC",
    "C2A87C8072207FB4 D1C2D92A76D4C40C A833D65B3E5588F0 1251BB8027E693A0 4795797CF0290574",
    "7E757DD4BCD52A43 A07C8B5F4D119282 BBFE50E13F9082D8 C6091DD9591D6FC0 1E811153D56958CB",
    "450CFB5DF954EF93 02B0B23DA28F4F6B C86C061F5C639A0E 8C517E980E770E62 15351206AFC0F40F",
    "1E75BC06FE09AE9E 84350F14903CEBD1",
}, bar = {
    "E7E014D482974E05 51670CEC4D9F01BE FDD9ED0FBD176350 84ABAC117236888E AAB687C6C46CBB55 CEE5DA994D271F5E",
    "8C6841A3A768B1A7 3BB1FE94AD3DB056 E2BD8703AE591682 87E77BD9C80374F1 301AE4367F491EE3",
    "5BB467FE36740E23 253F301DEA35B4AC B8765C7261FD163C",
}, market = {
    "DA82F898AF0D7473 730BC1ACDBE180FD 365BC2CCB8FAF1F3 227C0E58D6CA2AF2 CC2CBFF93FF06366",
    "4DDB80509ECA7DE7 E20B19E5DA026C07 B699F6873437CD94 AE96CFAE5B896B61 7D023DCE2FE11E84",
    "2F792E16FB6D07AE 8E717F7A58C010DD F3BFD1424BB6885D 5206B59D2760907A 6D3A69E9DF2C549D",
    "CBBE9E407F67D2CC 89CE90F5A669ABBC DF0E54B4C4DB2A5C C3A38B1650588A41 B7CDC72BA413E96E",
    "73D7FFFC4F4E5175 D9D34D3F77704724",
} }
-- only at this one place: model, kind, x, y, metres (, the buyer he sells for)
Text.only_here = {
    { "595D63438780DDFD", "restaurant", -2659.42, -4726.00, 8 }, -- Grassrivers Cafe & Deli, two counters
    { "595D63438780DDFD", "restaurant", -2640.50, -4726.00, 8 },
    { "595D63438780DDFD", "restaurant", -2542.04, -3441.38, 10 }, -- Valentín's Cuban Cuisine
    { "BADF481359D393AF", "restaurant", -2659.42, -4726.00, 8 },
    { "BADF481359D393AF", "restaurant", -2640.50, -4726.00, 8 },
    { "595D63438780DDFD", "restaurant", -6701.33, -117.37, 10 }, -- Chang Thai & Sushi
    { "998D6E05939D9E14", "restaurant", -1050.43, 1597.43, 12 }, -- Calypso's Crab House
    { "E83461BCA1F0E254", "restaurant", -1049.80, 1596.98, 6 },
    { "591535639CA309A9", "market", -5144.14, -3190.50, 8 }, -- Jim's Mini Mart
    { "3E1500D1253A2474", "market", -4930.72, -3429.54, 8 }, -- Poppers Convenience Store
    { "00877B07824E6D74", "market", -5159.54, -3158.00, 9, "Paul Fisher & Sons" }, -- the fisherman at the gate
}
-- cash registers looked up in the game
Text.tills = {
    { "market", -2806.31, -6296.11, 4.82 }, -- Key Lento Mini Mart
    { "market", -2001.30, -5347.64, 6.57 }, -- 247, Key Lento
    { "bar", -2469.64, -5647.50, 3.37, "Tiki Touchdown" }, -- its second counter
    { "restaurant", -2641.30, -4726.49, 3.09, "Grassrivers Cafe & Deli" }, -- its second counter
    { "restaurant", -2640.03, -4729.78, 2.94, "Grassrivers Cafe & Deli" }, -- and the third place
}

function Text.far(metres: number, unit: string): string -- " (1.2 km)"
    return if unit == "lb" then string.format(" (%.1f mi)", metres / 1609) else string.format(" (%.1f km)", metres / 1000)
end

-- The help in the app (Settings, third tab). One entry = one subject: its picture (help_….png), its name, then the rows. A row with pad / key
-- begins with buttons: on a controller, on the keyboard ("*basket" = the key chosen for it; left out = no such row there).
-- either = one or the other. D U L R = D-pad, "interact" = the game's own key, "rmb" = right mouse button.
Text.help = {
    { pic = "start", en = "First steps", de = "Erste Schritte", es = "Primeros pasos", rows = {
        { en = "Catch a fish, with the rod or with the harpoon. Then keep it with the button that shows at the fish.", de = "Fang einen Fisch, mit der Rute oder der Harpune. Behalte ihn dann mit der Taste, die beim Fisch erscheint.", es = "Pesca un pez, con la caña o con el arpón. Quédatelo con el botón que aparece junto al pez." },
        { en = "6 fish fit into your basket, which you always have on you. After that a cooler for 20 more stands behind you.", de = "In deinen Korb passen 6 Fische, du hast ihn immer dabei. Danach steht eine Kühlbox für 20 weitere hinter dir.", es = "En la cesta caben 6 peces y siempre la llevas contigo. Después aparece detrás de ti una nevera para 20 más." },
        { en = "Sell the fish to a buyer, or bring somebody exactly what he ordered: that pays more.", de = "Verkauf die Fische einem Händler oder bring jemandem genau das, was er bestellt hat: Das bringt mehr.", es = "Vende el pescado a un comprador o lleva a alguien justo lo que ha pedido: eso paga más." },
        { en = "Or grill them and eat them: that gives you health back.", de = "Oder grill sie und iss sie: Das gibt dir Lebensenergie zurück.", es = "O ásalos y cómetelos: así recuperas salud." },
        { en = "All of it is in the app \"Fish Basket\" on Jason's phone: basket, orders, fish book, equipment, settings and this help.", de = "Alles steckt in der App «Fischkorb» auf Jasons Handy: Korb, Aufträge, Fischbuch, Ausrüstung, Einstellungen und diese Hilfe.", es = "Todo está en la app «Cesta de pesca» del móvil de Jason: cesta, pedidos, libro de peces, equipo, ajustes y esta ayuda." },
        { en = "Basket and cooler are part of your saved game. So save before you quit.", de = "Korb und Kühlbox gehören zu deinem Spielstand. Speichere also, bevor du aufhörst.", es = "La cesta y la nevera forman parte de tu partida. Guarda antes de salir." },
    } },
    { pic = "keep", en = "Your catch", de = "Dein Fang", es = "Tu captura", rows = {
        { pad = { "A" }, key = { "*act" }, en = "Put your catch into the basket", de = "Den Fang in den Korb legen", es = "Meter la captura en la cesta" },
        { pad = { "Y" }, key = { "*cooler" }, en = "Put it straight into the cooler", de = "Ihn direkt in die Kühlbox legen", es = "Meterla directamente en la nevera" },
        { pad = { "B" }, en = "Throw it back", de = "Ihn zurückwerfen", es = "Devolverla al agua" },
        { key = { "*keep" }, en = "Keep it at once, before the button shows", de = "Ihn sofort behalten, bevor die Taste erscheint", es = "Quedártela enseguida, antes de que salga el botón" },
        { en = "Nothing happens by itself: look at your catch as long as you like.", de = "Von selbst passiert nichts: Schau dir deinen Fang an, so lange du willst.", es = "Nada pasa solo: mira tu captura todo el tiempo que quieras." },
        { en = "When the basket is full, the next 20 fish go into the cooler. When you fish with the rod it comes by itself. After diving you bring it with the basket menu.", de = "Ist der Korb voll, kommen die nächsten 20 Fische in die Kühlbox. Beim Angeln kommt sie von selbst. Nach dem Tauchen holst du sie mit dem Korbmenü.", es = "Con la cesta llena, los 20 siguientes van a la nevera. Con la caña aparece sola. Después de bucear, tráela con el menú de la cesta." },
        { en = "A golden name is a trophy: extra heavy and worth 20 % more.", de = "Ein goldener Name ist eine Trophäe: besonders schwer und 20 % mehr wert.", es = "Un nombre dorado es un trofeo: muy pesado y vale un 20 % más." },
    } },
    { pic = "catch", en = "The basket", de = "Der Korb", es = "La cesta", rows = {
        { pad = { "L1", "D" }, key = { "*basket" }, en = "Open the basket, or choose \"Open the basket\" in the app, page Basket", de = "Korb öffnen, oder in der App, Seite Korb: «Korb öffnen»", es = "Abrir la cesta, o «Abrir la cesta» en la app, página Cesta" },
        { en = "In the picture you see weight, price and freshness of every fish.", de = "Im Bild siehst du Gewicht, Preis und Frische von jedem Fisch.", es = "En la imagen ves el peso, el precio y la frescura de cada pez." },
        { en = "\"Eat a fish\": first grilled or raw, if you have both, then which one. It works even with full health.", de = "«Fisch essen»: zuerst gegrillt oder roh, wenn du beides hast, dann welchen. Das geht auch bei voller Gesundheit.", es = "«Comer pescado»: primero asado o crudo, si tienes ambos, y luego cuál. También con la salud al máximo." },
        { en = "\"Throw a fish away\": one you choose, or all rotten ones at once.", de = "«Fisch wegwerfen»: einen bestimmten oder alle verdorbenen auf einmal.", es = "«Tirar un pez»: uno a tu elección o todos los podridos a la vez." },
        { en = "\"Fish into the cooler\": one by one or all that fit.", de = "«Fische in die Kühlbox»: einzeln oder alle, die passen.", es = "«Pasar peces a la nevera»: uno a uno o todos los que quepan." },
        { en = "\"Set up the cooler\", or \"Bring the cooler here\" when it is far away, even out of a car.", de = "«Kühlbox aufstellen» oder «Kühlbox hierher holen», wenn sie weit weg ist, sogar aus einem Auto.", es = "«Colocar la nevera», o «Traer la nevera aquí» si está lejos, incluso desde un coche." },
        { en = "With a harpoon you also switch the rope on or off here.", de = "Mit einer Harpune schaltest du hier auch das Seil ein oder aus.", es = "Con un arpón, aquí también pones o quitas la cuerda." },
        { pad = { "B" }, key = { "Backspace" }, en = "One menu back", de = "Ein Menü zurück", es = "Un menú atrás" },
    } },
    { pic = "cooler", en = "Cooler", de = "Kühlbox", es = "Nevera", rows = {
        { pad = { "Y" }, key = { "interact" }, en = "At the cooler: look inside, carry it, move fish into the basket, put it away", de = "Bei der Kühlbox: hineinschauen, tragen, Fische in den Korb legen, wegräumen", es = "Junto a la nevera: mirar dentro, llevarla, pasar peces a la cesta, recogerla" },
        { pad = { "L1", "D" }, key = { "*basket" }, en = "Put down the cooler you carry", de = "Die getragene Kühlbox abstellen", es = "Dejar en el suelo la nevera que llevas" },
        { pad = { "R" }, key = { "*trunk" }, en = "At an open trunk: load the cooler or take it out", de = "Am offenen Kofferraum: Kühlbox einladen oder herausnehmen", es = "En un maletero abierto: cargar la nevera o sacarla" },
        { en = "It holds 20 fish and keeps them fresh 8 times as long.", de = "Sie fasst 20 Fische und hält sie 8-mal so lange frisch.", es = "Caben 20 peces y los conserva frescos 8 veces más." },
        { en = "It stays where you leave it, and the map shows where. Too far away? Bring it to you in the basket menu.", de = "Sie bleibt, wo du sie abstellst, und die Karte zeigt wo. Zu weit weg? Hol sie im Korbmenü zu dir.", es = "Se queda donde la dejas y el mapa muestra dónde. ¿Está lejos? Tráela desde el menú de la cesta." },
        { en = "On a boat it stands on the deck and rides along. On a kayak or a jet ski there is no room for it.", de = "Auf einem Boot steht sie auf dem Deck und fährt mit. Auf Kajak und Jetski hat sie keinen Platz.", es = "En un barco va en la cubierta. En un kayak o una moto de agua no hay sitio." },
        { en = "Jason needs free hands: put away rod, weapon or stash bag first.", de = "Jason braucht freie Hände: Leg Rute, Waffe oder Tasche zuerst weg.", es = "Jason necesita las manos libres: guarda antes la caña, el arma o la bolsa." },
        { en = "After diving it goes onto the deck of your boat. On land it waits until you call it with the basket menu.", de = "Nach dem Tauchen kommt sie auf das Deck deines Boots. An Land wartet sie, bis du sie mit dem Korbmenü holst.", es = "Después de bucear va a la cubierta de tu barco. En tierra espera hasta que la llames con el menú de la cesta." },
        { en = "You can put it away with its fish and set it up again somewhere else.", de = "Du kannst sie samt Fischen wegräumen und anderswo wieder aufstellen.", es = "Puedes guardarla con sus peces y volver a colocarla en otro sitio." },
    } },
    { pic = "fresh", en = "Freshness", de = "Frische", es = "Frescura", rows = {
        { en = "A fish just caught pays 20 % more. After half an hour it is down to the normal price.", de = "Frisch gefangener Fisch bringt 20 % mehr. Nach einer halben Stunde gilt der normale Preis.", es = "El pescado recién capturado vale un 20 % más. A la media hora baja al precio normal." },
        { en = "After 2 hours in the basket it loses value. After 5 hours it is rotten: nobody buys it and you can't eat it.", de = "Nach 2 Stunden im Korb verliert er an Wert. Nach 5 Stunden ist er verdorben: Niemand kauft ihn, und essen kannst du ihn auch nicht.", es = "Tras 2 horas en la cesta pierde valor. Tras 5 horas está podrido: nadie lo compra y no puedes comerlo." },
        { en = "In the cooler all of this takes 8 times as long.", de = "In der Kühlbox dauert das alles 8-mal so lange.", es = "En la nevera todo esto tarda 8 veces más." },
        { en = "Grilled fish counts as fresh again and keeps 4 times as long.", de = "Gegrillter Fisch gilt wieder als frisch und hält 4-mal so lange.", es = "El pescado asado vuelve a contar como fresco y dura 4 veces más." },
        { en = "Only the time you play counts, not the clock in the game.", de = "Es zählt nur die Zeit, die du spielst, nicht die Uhr im Spiel.", es = "Solo cuenta el tiempo que juegas, no el reloj del juego." },
        { en = "You get a message when a fish starts to go off. Then sell it soon, eat it, or put it into the cooler.", de = "Du bekommst eine Meldung, wenn ein Fisch alt wird. Dann bald verkaufen, essen oder in die Kühlbox legen.", es = "Recibes un aviso cuando un pez empieza a estropearse. Véndelo pronto, cómelo o mételo en la nevera." },
    } },
    { pic = "sell", en = "Selling", de = "Verkaufen", es = "Vender", rows = {
        { pad = { "Y" }, key = { "interact" }, en = "At a buyer or at the till: sell fish", de = "Beim Händler oder an der Kasse: Fische verkaufen", es = "Junto a un comprador o en la caja: vender pescado" },
        { pad = { "L2" }, key = { "rmb" }, en = "Hold it at somebody who works in a restaurant, a shop or a bar: there \"Sell fish\" shows up", de = "Bei Leuten halten, die in Restaurant, Laden oder Bar arbeiten: Dort erscheint «Fisch verkaufen»", es = "Mantenlo ante alguien que trabaje en un restaurante, tienda o bar: ahí aparece «Vender pescado»" },
        { en = "Choose single fish, sell all of them, or only the common ones.", de = "Wähle einzelne Fische, verkaufe alle oder nur die gewöhnlichen.", es = "Elige peces sueltos, véndelos todos o solo los comunes." },
        { en = "You sell from the basket and from the cooler, if you carry it or it stands within 15 metres.", de = "Du verkaufst aus dem Korb und aus der Kühlbox, wenn du sie trägst oder sie höchstens 15 Meter weit weg steht.", es = "Vendes de la cesta y de la nevera, si la llevas o está a menos de 15 metros." },
        { en = "Nobody buys grilled or rotten fish.", de = "Gegrillte und verdorbene Fische kauft niemand.", es = "Nadie compra peces asados ni podridos." },
        { en = "The money goes straight into your wallet.", de = "Das Geld kommt direkt ins Portemonnaie.", es = "El dinero va directo a tu cartera." },
        { en = "All buyers are on the map in Fish Orders. On the game's map they show near by, if you have raw fish.", de = "Alle Händler stehen auf der Karte bei den Fischaufträgen. Auf der Karte des Spiels siehst du sie in der Nähe, wenn du rohen Fisch hast.", es = "Todos los compradores están en el mapa de Pedidos. En el mapa del juego salen de cerca, si llevas pescado crudo." },
    } },
    { pic = "pay", en = "What a fish pays", de = "Was ein Fisch bringt", es = "Cuánto vale un pez", rows = {
        { en = "Size and rarity count most: common, uncommon, rare, legendary.", de = "Am meisten zählen Grösse und Seltenheit: gewöhnlich, ungewöhnlich, selten, legendär.", es = "Lo que más cuenta es el tamaño y la rareza: común, poco común, raro, legendario." },
        { en = "Just caught: 20 % more. A trophy: another 20 % more.", de = "Frisch gefangen: 20 % mehr. Trophäe: nochmals 20 % mehr.", es = "Recién pescado: un 20 % más. Trofeo: otro 20 % más." },
        { en = "Shops and fish buyers by the water pay the normal price.", de = "Läden und Fischhändler am Wasser zahlen den normalen Preis.", es = "Las tiendas y los pescaderos junto al agua pagan el precio normal." },
        { en = "Restaurants pay 10 % more, bars 10 % less. Big and rare fish bring the most.", de = "Restaurants zahlen 10 % mehr, Bars 10 % weniger. Grosse und seltene Fische bringen am meisten.", es = "Los restaurantes pagan un 10 % más y los bares un 10 % menos. Los peces grandes y raros valen más." },
        { en = "Palmer Fisheries is guarded, and they shoot. It pays 25 % more, and 50 % more if nobody sees you.", de = "Palmer Fisheries wird bewacht, und die schiessen. Dafür gibt es 25 % mehr, ungesehen sogar 50 %.", es = "Palmer Fisheries está vigilado y disparan. Paga un 25 % más, y un 50 % si nadie te ve." },
        { en = "The buyer you call to you pays 40 % less.", de = "Der Händler, den du rufst, zahlt 40 % weniger.", es = "El pescadero al que llamas paga un 40 % menos." },
        { en = "An order pays more than selling. Look at the board first!", de = "Ein Auftrag bringt mehr als der Verkauf. Schau zuerst an die Pinnwand!", es = "Un pedido paga más que vender. ¡Mira antes el tablón!" },
    } },
    { pic = "stand", en = "Fish stand", de = "Fischstand", es = "Puesto de pescado", rows = {
        { en = "In the app, page Basket: \"Call a fish buyer\". He comes to you with his stand.", de = "In der App, Seite Korb: «Fischhändler rufen». Er kommt mit seinem Stand zu dir.", es = "En la app, página Cesta: «Llamar a un pescadero». Viene a ti con su puesto." },
        { pad = { "L1", "U" }, key = { "Shift", "*basket" }, en = "Without the app: hold for 2 seconds and choose \"Fish buyer (just now)\"", de = "Ohne App: 2 Sekunden halten und «Fischhändler (nur jetzt)» wählen", es = "Sin la app: mantén 2 segundos y elige «Pescadero solo esta vez»" },
        { pad = { "L2" }, key = { "rmb" }, en = "Hold it at him and choose \"Sell fish\"", de = "Bei ihm halten und «Fisch verkaufen» wählen", es = "Mantén sobre él y elige «Vender pescado»" },
        { en = "He pays 40 % less than a buyer in town, because he comes to you.", de = "Er zahlt 40 % weniger als ein Händler in der Stadt, weil er zu dir kommt.", es = "Paga un 40 % menos que un comprador de la ciudad, porque viene a ti." },
        { en = "You need a fresh fish, in the basket or in the cooler near by. He doesn't buy grilled ones.", de = "Du brauchst einen frischen Fisch, im Korb oder in der Kühlbox in der Nähe. Gegrillte kauft er nicht.", es = "Necesitas un pescado fresco, en la cesta o en la nevera cercana. Los asados no los compra." },
        { en = "His stand needs about 3 x 3 metres of level ground. He doesn't come into houses or onto boats.", de = "Sein Stand braucht etwa 3 x 3 Meter ebenen Boden. In Häuser und auf Boote kommt er nicht.", es = "Su puesto necesita unos 3 x 3 metros de suelo llano. No entra en casas ni sube a barcos." },
        { en = "Close his menu and he leaves. If you sold him something, you can call him again after 10 minutes.", de = "Schliess sein Menü, und er geht. Hast du ihm etwas verkauft, kannst du ihn nach 10 Minuten wieder rufen.", es = "Cierra su menú y se va. Si le vendiste algo, puedes llamarlo de nuevo a los 10 minutos." },
    } },
    { pic = "orders", en = "Fish orders", de = "Fischaufträge", es = "Pedidos", rows = {
        { pad = { "A" }, key = { "Enter" }, en = "Open a note on the board and accept it, up to 3 at a time", de = "Zettel an der Pinnwand öffnen und annehmen, bis zu 3 gleichzeitig", es = "Abrir una nota del tablón y aceptarla, hasta 3 a la vez" },
        { pad = { "Y" }, key = { "X" }, en = "Ask for new notes. In an open note: give the order back", de = "Neue Zettel holen. Im geöffneten Zettel: Auftrag zurückgeben", es = "Pedir notas nuevas. En una nota abierta: devolver el pedido" },
        { en = "Some want fresh fish, big ones, only from the harpoon, or caught at night between 22:00 and 5:00.", de = "Manche wollen frischen Fisch, grosse, nur mit der Harpune oder nachts gefangene, zwischen 22 und 5 Uhr.", es = "Algunos lo quieren fresco, grande, solo con arpón o pescado de noche, entre las 22:00 y las 5:00." },
        { en = "Got everything? Go to him and choose \"Deliver order\". It pays more than selling, and a long way pays extra.", de = "Alles da? Geh hin und wähle «Auftrag liefern». Das bringt mehr als Verkaufen, und ein weiter Weg gibt extra.", es = "¿Lo tienes todo? Ve allí y elige «Entregar pedido». Paga más que vender, y un camino largo da un extra." },
        { en = "Small notes at the edge of the screen show what is missing and how much time is left. A pink marker means: complete.", de = "Kleine Zettel am Bildschirmrand zeigen, was fehlt und wie viel Zeit bleibt. Eine rosa Markierung heisst: komplett.", es = "Las notas al borde de la pantalla muestran lo que falta y el tiempo que queda. Marca rosa: completo." },
        { en = "Time up, or given back? It costs you nothing, the order is just gone.", de = "Zeit abgelaufen oder zurückgegeben? Das kostet nichts, der Auftrag ist einfach weg.", es = "¿Se acabó el tiempo o lo devolviste? No cuesta nada, solo pierdes el pedido." },
        { en = "For a night order the time only starts at 22:00.", de = "Bei einem Nachtauftrag läuft die Zeit erst ab 22 Uhr.", es = "En un pedido nocturno el tiempo empieza a las 22:00." },
    } },
    { pic = "regulars", en = "Regular customers", de = "Stammkunden", es = "Clientes fijos", rows = {
        { en = "3, 8 and 15 orders bring a star. Each one pays 5 % more.", de = "3, 8 und 15 Aufträge bringen je einen Stern: 5 % mehr Lohn.", es = "Con 3, 8 y 15 pedidos, una estrella: cada una paga un 5 % más." },
        { en = "Every delivery is a stamp on the customer's card. His next delivery after ten stamps costs 10 % less.", de = "Jede Lieferung ist ein Stempel auf der Karte des Kunden. Die nächste nach zehn Stempeln ist für ihn 10 % günstiger.", es = "Cada entrega es un sello en la tarjeta del cliente. Tras diez sellos, la siguiente le sale un 10 % más barata." },
        { en = "After that he has a big order for you: many fish, and 50 % more pay. It hangs on the board with a golden frame.", de = "Danach hat er einen Grossauftrag: viele Fische und 50 % mehr Lohn. Er hängt mit goldenem Rahmen an der Pinnwand.", es = "Después te hace un gran pedido: muchos peces y un 50 % más. Cuelga en el tablón con marco dorado." },
        { en = "Order book: your receipts, what you earned, and the stars of every customer.", de = "Auftragsbuch: deine Quittungen, was du verdient hast und die Sterne jedes Kunden.", es = "Libro de pedidos: tus recibos, lo que has ganado y las estrellas de cada cliente." },
    } },
    { pic = "map", en = "The map", de = "Die Karte", es = "El mapa", rows = {
        { en = "In Fish Orders, third page: all fish buyers, and where you last caught each fish.", de = "In den Fischaufträgen, dritte Seite: alle Fischhändler und wo du jeden Fisch zuletzt gefangen hast.", es = "En Pedidos, tercera página: todos los pescaderos y dónde pescaste cada pez por última vez." },
        { pad = { "A" }, key = { "Enter" }, en = "Zoom in, and back to the whole map", de = "Vergrössern und zurück zur ganzen Karte", es = "Acercar y volver al mapa entero" },
        { pad = { "Y" }, key = { "X" }, en = "Navigation to this place, on or off", de = "Navigation zu diesem Ort, ein oder aus", es = "Navegación a este lugar, sí o no" },
        { en = "Zoomed in: look around with the right stick or with I J K L.", de = "Vergrössert: Mit dem rechten Stick oder mit I J K L umschauen.", es = "Ampliado: muévete con la palanca derecha o con I J K L." },
        { en = "Accepted an order? As soon as you drive, the way to the buyer, or to the last place of that fish, is set by itself. Your own destination stays.", de = "Auftrag angenommen? Sobald du fährst, stellt sich der Weg zum Händler oder zur letzten Stelle dieses Fisches von selbst ein. Dein eigenes Ziel bleibt.", es = "¿Pedido aceptado? En cuanto conduces, la ruta al comprador o al último lugar de ese pez se activa sola. Tu propio destino se respeta." },
    } },
    { pic = "grill", en = "Grilling", de = "Grillen", es = "Asar", rows = {
        { pad = { "Y" }, key = { "interact" }, en = "At a grill: choose which fish. The result counts for all of them", de = "Am Grill: Fische auswählen. Das Ergebnis gilt für alle", es = "En la parrilla: elige los peces. El resultado vale para todos" },
        { pad = { "A" }, key = { "*act" }, en = "Turn the fillet. Left stick or arrow keys: another fillet", de = "Filet wenden. Linker Stick oder Pfeiltasten: anderes Filet", es = "Girar el filete. Palanca izquierda o flechas: otro filete" },
        { pad = { "X" }, key = { "=DOWN" }, en = "Press it down: this side is done 3 seconds sooner", de = "Andrücken: Diese Seite ist 3 Sekunden früher gar", es = "Presionar: ese lado se hace 3 segundos antes" },
        { pad = { "B" }, key = { "Backspace" }, en = "Take it off the grate. After the third one you are done", de = "Vom Rost nehmen. Nach dem dritten bist du fertig", es = "Sacarlo de la parrilla. Con el tercero has terminado" },
        { pad = { "B" }, key = { "Backspace" }, en = "Hold it to stop, as long as you have not turned anything. The fish go back into the basket raw", de = "Halten: abbrechen, solange du noch nichts gewendet hast. Die Fische kommen roh zurück in den Korb", es = "Mantén para parar, mientras no hayas girado nada. Los peces vuelven crudos a la cesta" },
        { pad = { "Y" }, key = { "=UP" }, en = "Throw it up high and catch it on the other side. It counts like a normal turn", de = "Hoch in die Luft werfen und auf der anderen Seite auffangen. Zählt wie normales Wenden", es = "Lánzalo alto y recógelo por el otro lado. Cuenta como un giro normal" },
        { en = "The fish on the screen fill up from the tail. Turn at the green mark: perfect, in the gold: good. You see the result when you turn.", de = "Die Fische füllen sich vom Schwanz her. Beim grünen Strich wenden: perfekt, im Gold: gut. Das Ergebnis siehst du beim Wenden.", es = "Los peces se llenan desde la cola. Gira en la marca verde: perfecto; en el dorado: bien. El resultado se ve al girar." },
        { pad = { "L1", "U" }, key = { "Shift", "*basket" }, en = "Hold for 2 seconds, or the page Basket in the app: \"Grill here\" works anywhere", de = "2 Sekunden halten oder Seite Korb in der App: «Hier grillen» geht überall", es = "Mantén 2 segundos o usa Cesta en la app: «Asar aquí» vale en todas partes" },
    } },
    { pic = "perfect", en = "Perfectly grilled", de = "Perfekt gegrillt", es = "Asado perfecto", rows = {
        { en = "All six sides green: the fish fill you up 50 % more. Otherwise each green side brings 5 % more.", de = "Alle sechs Seiten grün: Die Fische machen 50 % satter. Sonst bringt jede grüne Seite 5 % mehr.", es = "Los seis lados en verde: recuperas un 50 % más de salud. Si no, cada lado verde da un 5 % más." },
        { en = "With raw or burnt sides there is no bonus, and each one costs 10 %. Four raw sides: the fish stay raw.", de = "Mit rohen oder verbrannten Seiten gibt es keinen Bonus, und jede kostet 10 %. Vier rohe Seiten: Die Fische bleiben roh.", es = "Con lados crudos o quemados no hay extra y cada uno quita un 10 %. Con cuatro crudos, los peces siguen crudos." },
        { en = "There are three fillets with two sides each. What you do counts for all the fish you chose.", de = "Es sind drei Filets mit je zwei Seiten. Dein Ergebnis gilt für alle gewählten Fische.", es = "Son tres filetes con dos lados cada uno. El resultado vale para todos los peces elegidos." },
        { en = "Green is a short moment after about 22 seconds. From 25 seconds on the side burns.", de = "Grün ist ein kurzer Moment nach rund 22 Sekunden. Ab 25 Sekunden verbrennt die Seite.", es = "El verde es un instante a los 22 segundos. Desde los 25 segundos, ese lado se quema." },
        { en = "Too easy? Switch off the fish display under Settings, Display, and watch only the fillets.", de = "Zu einfach? Schalte unter Einstellungen, Anzeige, die Fisch-Anzeige aus und schau nur auf die Filets.", es = "¿Muy fácil? En Ajustes, Pantalla, quita los peces de ayuda y mira solo los filetes." },
        { en = "If you are hurt or pulled away from the grill, the fish go back into the basket raw.", de = "Wirst du verletzt oder kommst vom Grill weg, sind die Fische wieder roh im Korb.", es = "Si te hieren o te alejas de la parrilla, los peces vuelven crudos a la cesta." },
    } },
    { pic = "eat", en = "Eating", de = "Essen", es = "Comer", rows = {
        { pad = { "L1", "L" }, key = { "*eat" }, en = "Eat a fish on the way, also on the page Basket in the app. If it is raw, press twice", de = "Unterwegs einen Fisch essen, auch auf der Seite Korb in der App. Ist er roh, zweimal drücken", es = "Comer un pez por el camino, también en Cesta en la app. Si está crudo, pulsa dos veces" },
        { pad = { "A" }, key = { "*act" }, en = "At the grill, with the last fillet on the spatula: eat one now", de = "Am Grill, mit dem letzten Filet auf der Kelle: jetzt einen essen", es = "En la parrilla, con el último filete en la espátula: comer uno" },
        { pad = { "B" }, key = { "Backspace" }, en = "Or all of them go into the basket", de = "Oder alle kommen in den Korb", es = "O todos van a la cesta" },
        { pad = { "R1" }, key = { "Q" }, en = "Press: one bite of five. Hold: he eats it all by himself", de = "Drücken: ein Bissen von fünf. Halten: Er isst alles alleine", es = "Pulsar: un mordisco de cinco. Mantener: se la come toda solo" },
        { pad = { "B" }, key = { "Backspace" }, en = "You can walk about while you eat. Pack up puts the fish away before the first bite", de = "Du kannst beim Essen herumlaufen. Einpacken legt den Fisch vor dem ersten Bissen zurück", es = "Puedes caminar mientras comes. Guardar devuelve el pez antes del primer mordisco" },
        { en = "Only fish from the basket can be grilled and eaten. Grilled fish can't be sold.", de = "Nur Fische aus dem Korb kannst du grillen und essen. Gegrillte kannst du nicht verkaufen.", es = "Solo se pueden asar y comer peces de la cesta. Los asados no se pueden vender." },
    } },
    { pic = "health", en = "Health", de = "Gesundheit", es = "Salud", rows = {
        { en = "The bigger the fish, the more health. Raw fish gives little and usually makes you sick.", de = "Je grösser der Fisch, desto mehr Lebensenergie. Roher Fisch bringt wenig, und meistens wird dir davon schlecht.", es = "Cuanto más grande el pez, más salud. El pescado crudo da poca y casi siempre te sienta mal." },
        { en = "With full health he only eats at the grill if all six sides are perfect.", de = "Bei voller Gesundheit isst er am Grill nur, wenn alle sechs Seiten perfekt sind.", es = "Con la salud al máximo solo come en la parrilla si los seis lados son perfectos." },
        { en = "On the way you can eat with full health too: in the basket menu or on the page Basket in the app, where you choose the fish.", de = "Unterwegs kannst du auch mit voller Gesundheit essen: im Korbmenü oder in der App auf der Seite Korb. Dort wählst du den Fisch.", es = "Por el camino también puedes comer con la salud al máximo: en el menú de la cesta o en la página Cesta de la app, donde eliges el pez." },
        { en = "Perfectly grilled fish bring 50 % more, badly grilled ones less.", de = "Perfekt gegrillte Fische bringen 50 % mehr, schlecht gegrillte weniger.", es = "Un pez asado perfecto da un 50 % más, uno mal asado da menos." },
        { en = "Raw fish brings less than half. Three times out of four Jason gets sick: the picture sways and he loses a little health.", de = "Roher Fisch bringt weniger als die Hälfte. In drei von vier Fällen wird Jason schlecht: Das Bild schwankt, und er verliert etwas Gesundheit.", es = "El pescado crudo da menos de la mitad. Tres de cada cuatro veces sienta mal: la imagen se mueve y Jason pierde algo de salud." },
        { en = "The heart on the page Basket shows how he is. With muscles: full health. Hungry: something grilled is there. Green: only raw fish. Sad: nothing to eat.", de = "Das Herz auf der Seite Korb zeigt, wie es ihm geht. Mit Muskeln: volle Gesundheit. Hungrig: Gegrilltes ist da. Grün: nur roher Fisch. Traurig: nichts zu essen.", es = "El corazón de la página Cesta muestra cómo está. Con músculos: salud al máximo. Hambriento: hay pescado asado. Verde: solo crudo. Triste: nada que comer." },
        { en = "The number beside it is how much health the next fish brings.", de = "Die Zahl daneben sagt, wie viel Gesundheit der nächste Fisch bringt.", es = "El número de al lado indica cuánta salud da el próximo pez." },
    } },
    { pic = "harpoon", en = "Harpoon", de = "Harpune", es = "Arpón", rows = {
        { pad = { "A" }, key = { "*act" }, en = "Pull in the fish on the rope, together with the spear", de = "Den Fisch am Seil einholen, samt Pfeil", es = "Recoger el pez de la cuerda, junto con el arpón" },
        { pad = { "B" }, key = { "*loose" }, en = "Let it go. The spear comes back", de = "Ihn loslassen. Der Pfeil kommt zurück", es = "Soltarlo. El arpón vuelve" },
        { pad = { "A", "B" }, key = { "Y", "N" }, either = true, en = "The question when you take it: with rope / without rope", de = "Die Frage, wenn du sie nimmst: mit Seil / ohne Seil", es = "La pregunta al cogerlo: con cuerda / sin cuerda" },
        { pad = { "L3", "R3" }, en = "Focus: shows where lost spears are", de = "Fokus: zeigt, wo verlorene Pfeile liegen", es = "Concentración: muestra dónde están los arpones perdidos" },
        { en = "The rope is 12 metres long. Without the rope you go to the fish and take it yourself.", de = "Das Seil ist 12 Meter lang. Ohne Seil gehst du zum Fisch und nimmst ihn selbst.", es = "La cuerda mide 12 metros. Sin cuerda vas hasta el pez y lo coges tú." },
        { en = "Rope always, never or ask every time: choose it on the Equipment page or in the basket menu. It counts at once.", de = "Seil immer, nie oder jedes Mal fragen: Das wählst du bei der Ausrüstung oder im Korbmenü. Es gilt sofort.", es = "Cuerda siempre, nunca o preguntar cada vez: elígelo en Equipo o en el menú de la cesta. Vale al instante." },
        { en = "You carry up to 10 spears. Swordfish, sailfish and goliath grouper need two.", de = "Du trägst bis zu 10 Pfeile. Schwertfisch, Segelfisch und Riesenzackenbarsch brauchen zwei.", es = "Llevas hasta 10 arpones. El pez espada, el pez vela y el mero goliat necesitan dos." },
        { en = "It works under water, on a boat and on land. Only in and around safehouses the game allows no weapons.", de = "Sie funktioniert unter Wasser, auf dem Boot und an Land. Nur in Safehäusern und nahe dabei erlaubt das Spiel keine Waffen.", es = "Funciona bajo el agua, en barco y en tierra. Solo en los pisos francos y muy cerca el juego no permite armas." },
    } },
    { pic = "gear", en = "Equipment", de = "Ausrüstung", es = "Equipo", rows = {
        { pad = { "A" }, key = { "Enter" }, en = "Take the rod or the harpoon in your hands, wherever you are", de = "Rute oder Harpune in die Hand nehmen, egal wo du bist", es = "Coger la caña o el arpón, estés donde estés" },
        { pad = { "Y" }, key = { "X" }, en = "Harpoon with or without the rope", de = "Harpune mit oder ohne Seil", es = "Arpón con o sin cuerda" },
        { en = "The phone goes away by itself, and you can start.", de = "Das Handy geht von selbst weg, und du kannst loslegen.", es = "El teléfono se guarda solo y puedes empezar." },
        { en = "It doesn't work in a car, with the cooler in your hands, or in and around safehouses. The rod doesn't work in the water either.", de = "Es geht nicht im Auto, mit der Kühlbox in den Händen und in Safehäusern oder nahe dabei. Die Rute geht auch nicht im Wasser.", es = "No funciona en un coche, con la nevera en las manos ni en los pisos francos o muy cerca. La caña tampoco en el agua." },
        { en = "If the place doesn't allow it, Jason still has it with him: on his back. Take it out later as usual.", de = "Erlaubt es der Ort nicht, hat Jason sie trotzdem dabei, auf dem Rücken. Hol sie später wie gewohnt hervor.", es = "Si el lugar no lo permite, Jason lo lleva igualmente, a la espalda. Sácalo luego como siempre." },
        { en = "No free hand for another weapon? Put one away first.", de = "Kein Platz für eine weitere Waffe? Leg zuerst eine ab.", es = "¿No puedes llevar más armas? Guarda una antes." },
    } },
    { pic = "book", en = "Fish book", de = "Fischbuch", es = "Libro de peces", rows = {
        { either = true, pad = { "L1", "R1" }, key = { "Q", "E" }, en = "Common, uncommon, rare and legendary fish", de = "Gewöhnliche, ungewöhnliche, seltene und legendäre Fische", es = "Peces comunes, poco comunes, raros y legendarios" },
        { en = "All 49 species. Caught ones have a photo, the place, the time, how many there were and your record.", de = "Alle 49 Arten. Gefangene haben ein Foto, den Ort, die Zeit, die Anzahl und deinen Rekord.", es = "Las 49 especies. Las pescadas tienen foto, lugar, hora, cantidad y tu récord." },
        { en = "What you still miss is only a shadow, with a hint in which water to look.", de = "Was dir noch fehlt, ist nur ein Schatten, mit einem Tipp, in welchem Wasser du suchen musst.", es = "Lo que te falta es solo una sombra, con una pista de en qué agua buscar." },
        { en = "A fish counts once you keep it, with the rod or with the harpoon.", de = "Ein Fisch zählt, sobald du ihn behältst, mit der Rute oder mit der Harpune.", es = "Un pez cuenta cuando te lo quedas, con la caña o con el arpón." },
    } },
    { pic = "lure", en = "Line and lure", de = "Schnur und Köder", es = "Sedal y señuelo", rows = {
        { en = "The bar shows the tension of your line: green is fine, yellow means careful, red means let go.", de = "Der Balken zeigt die Spannung der Schnur: Grün ist gut, Gelb heisst aufpassen, Rot heisst loslassen.", es = "La barra muestra la tensión del sedal: verde va bien, amarillo cuidado, rojo suelta." },
        { en = "Keep reeling in the red and the line snaps. So stop while the fish fights, and reel in while it rests.", de = "Kurbelst du im Roten weiter, reisst die Schnur. Hör also auf, wenn der Fisch kämpft, und kurble, wenn er ruht.", es = "Si sigues recogiendo en rojo, el sedal se rompe. Para mientras el pez lucha y recoge cuando descansa." },
        { en = "The red dot is your lure. In focus you see the school of fish: steer the lure right into it.", de = "Der rote Punkt ist dein Köder. Im Fokus siehst du den Fischschwarm: Lenk den Köder mitten hinein.", es = "El punto rojo es tu señuelo. Con la concentración ves el banco de peces: lleva el señuelo hacia él." },
        { en = "Your fish weigh exactly what the catch screen says.", de = "Deine Fische wiegen genau so viel, wie der Fangbildschirm anzeigt.", es = "Tus peces pesan justo lo que dice la pantalla de captura." },
        { en = "All of this needs the plugin Fish Scale (Patasnijak_FishScale.asi) that comes with the mod.", de = "Für all das braucht es das Plugin Fish Scale (Patasnijak_FishScale.asi), das beim Mod dabei ist.", es = "Todo esto necesita el plugin Fish Scale (Patasnijak_FishScale.asi) que viene con el mod." },
        { en = "Too hard or too easy? LINE_SNAP at the top of the file Patasnijak_FishBasket.luau: easy, normal, hard or off.", de = "Zu schwer oder zu leicht? LINE_SNAP oben in der Datei Patasnijak_FishBasket.luau: easy, normal, hard oder off.", es = "¿Muy difícil o muy fácil? LINE_SNAP al principio del archivo Patasnijak_FishBasket.luau: easy, normal, hard u off." },
    } },
    { pic = "own", en = "Own spots", de = "Eigene Plätze", es = "Lugares propios", rows = {
        { en = "In the app, page Basket: \"My own places\" is a map with the grills that are always there and your own spots.", de = "In der App, Seite Korb: «Eigene Plätze» ist eine Karte mit den festen Grills und deinen eigenen.", es = "En la app, página Cesta: «Mis lugares» es un mapa con las parrillas fijas y las tuyas." },
        { pad = { "Y" }, key = { "X" }, en = "There: put a buyer or a grill where you stand. They stay", de = "Dort: Händler oder Grill aufstellen, wo du stehst. Sie bleiben", es = "Allí: poner un comprador o una parrilla donde estás. Se quedan" },
        { pad = { "X" }, key = { "T" }, en = "Take one of your own away, from anywhere. Press twice", de = "Einen eigenen entfernen, auch von weitem. Zweimal drücken", es = "Quitar uno tuyo, también de lejos. Pulsa dos veces" },
        { either = true, pad = { "A", "R1" }, key = { "Enter", "E" }, en = "Navigation to it / zoom in on it", de = "Navigation dorthin / näher heran", es = "Navegación hasta allí / acercar" },
        { pad = { "L1", "U" }, key = { "Shift", "*basket" }, en = "Without the app: hold for 2 seconds. At one of your own spots this removes it", de = "Ohne die App: 2 Sekunden halten. An einem eigenen Platz entfernst du ihn so", es = "Sin la app: mantén 2 segundos. En un lugar tuyo, así lo quitas" },
        { key = { "Ctrl", "Shift", "*basket" }, en = "Remove all of your own", de = "Alle eigenen entfernen", es = "Quitar todos los tuyos" },
        { en = "Grills that stay must be at least 1 km apart. \"Grill here\" works everywhere, but it is gone when you walk away.", de = "Grills, die bleiben, müssen mindestens 1 km auseinander sein. «Hier grillen» geht überall, ist aber weg, sobald du weggehst.", es = "Las parrillas fijas deben estar al menos a 1 km. «Asar aquí» vale en todas partes, pero desaparece cuando te alejas." },
    } },
    { pic = "app", en = "The app", de = "Die App", es = "La app", rows = {
        { en = "Take out Jason's phone and open \"Fish Basket\". It has four pages: Basket, Fish Orders, Fish Book, Equipment.", de = "Nimm Jasons Handy und öffne «Fischkorb». Es gibt vier Seiten: Korb, Fischaufträge, Fischbuch, Ausrüstung.", es = "Saca el móvil de Jason y abre «Cesta de pesca». Tiene cuatro páginas: Cesta, Pedidos, Libro de peces y Equipo." },
        { either = true, pad = { "L1", "R1" }, key = { "Q", "E" }, en = "Turn the pages", de = "Seiten wechseln", es = "Cambiar de página" },
        { pad = { "U" }, key = { "=UP" }, en = "On the start page: up to the ship's wheel, that is where the settings and this help are", de = "Auf der Startseite: hoch zum Steuerrad, dort sind die Einstellungen und diese Hilfe", es = "En la página inicial: arriba, al timón, están los ajustes y esta ayuda" },
        { pad = { "B" }, key = { "Backspace" }, en = "One page back. Hold it: the phone goes away", de = "Eine Seite zurück. Gedrückt halten: Handy weg", es = "Volver. Si lo mantienes, se guarda el teléfono" },
        { en = "The page Basket does what L1 / LB and the D-pad do: open the basket, eat, grill here, call a fish buyer, your own places.", de = "Die Seite Korb kann alles, was L1 / LB mit dem Steuerkreuz kann: Korb öffnen, essen, hier grillen, Fischhändler rufen, eigene Plätze.", es = "La página Cesta hace lo mismo que L1 / LB con la cruceta: abrir la cesta, comer, asar aquí, llamar a un pescadero, tus lugares." },
        { en = "The app doesn't open while you drive, and it can't be shown with frame generation.", de = "Die App geht nicht beim Fahren auf, und mit Frame Generation kann sie nicht angezeigt werden.", es = "La app no se abre mientras conduces y no puede mostrarse con generación de fotogramas." },
    } },
    { pic = "watch", en = "Pocket watch", de = "Taschenuhr", es = "Reloj de bolsillo", rows = {
        { en = "In the app it hangs on the boards and shows the time in the game. Under Settings, Display, you can take it down.", de = "In der App hängt sie an den Brettern und zeigt die Zeit im Spiel. Unter Einstellungen, Anzeige, kannst du sie abnehmen.", es = "En la app cuelga en los tableros y muestra la hora del juego. En Ajustes, Pantalla, puedes quitarla." },
        { pad = { "X" }, key = { "T" }, en = "Watch: the real time instead of the game's", de = "Uhr: echte Zeit statt der Zeit im Spiel", es = "Reloj: la hora real en vez de la del juego" },
        { pad = { "Y" }, key = { "X" }, en = "On the start page: when the watch shows while you play", de = "Auf der Startseite: wann die Uhr beim Spielen am Bildschirm erscheint", es = "En el inicio: cuándo sale el reloj en la pantalla mientras juegas" },
        { en = "There are three choices: only with a night order, always, or never. You also find them under Settings, Display.", de = "Es gibt drei Möglichkeiten: nur bei einem Nachtauftrag, immer oder nie. Du findest sie auch unter Einstellungen, Anzeige.", es = "Hay tres opciones: solo con un pedido nocturno, siempre o nunca. También están en Ajustes, Pantalla." },
    } },
    { pic = "keys", en = "Keys and buttons", de = "Tasten und Symbole", es = "Teclas y botones", rows = {
        { pad = { "A" }, key = { "Enter" }, en = "PlayStation or Xbox: in the settings, page Keys, go up to the field at the top right and switch it", de = "PlayStation oder Xbox: In den Einstellungen, Seite Tasten, hoch zum Feld oben rechts und dort umschalten", es = "PlayStation o Xbox: en Ajustes, página Teclas, sube al campo de arriba a la derecha y cámbialo" },
        { en = "The plugin Fish Scale takes this over from your launcher by itself. If it doesn't, as in Vodka Continued, choose it here.", de = "Das Plugin Fish Scale übernimmt das von selbst aus deinem Launcher. Klappt es nicht, wie bei Vodka Continued, wähle es hier.", es = "El plugin Fish Scale lo toma solo de tu launcher. Si no funciona, como en Vodka Continued, elígelo aquí." },
        { pad = { "A" }, key = { "Enter" }, en = "Another key for the keyboard: choose the line, confirm, then press the new key", de = "Andere Taste für die Tastatur: Zeile wählen, bestätigen, dann die neue Taste drücken", es = "Otra tecla del teclado: elige la línea, confirma y pulsa la tecla nueva" },
        { pad = { "Y" }, key = { "X" }, en = "This one back to default", de = "Nur diese auf Standard zurück", es = "Solo esta a su valor original" },
        { pad = { "X" }, key = { "T" }, en = "All of them back to default. Press twice", de = "Alle auf Standard zurück. Zweimal drücken", es = "Todas a su valor original. Pulsa dos veces" },
        { en = "If a key is taken already, the two are swapped. Keys the game needs itself can't be chosen.", de = "Ist eine Taste schon vergeben, werden die beiden getauscht. Tasten, die das Spiel selbst braucht, gehen nicht.", es = "Si una tecla ya está ocupada, se intercambian. Las que necesita el propio juego no se pueden elegir." },
        { en = "The buttons of the controller stay as they are. You always see the buttons of what you used last.", de = "Die Knöpfe am Controller bleiben, wie sie sind. Du siehst immer die Tasten von dem, was du zuletzt benutzt hast.", es = "Los botones del mando no cambian. Siempre ves los del dispositivo que usaste por último." },
    } },
    { pic = "show", en = "Display settings", de = "Anzeige einstellen", es = "Ajustes de pantalla", rows = {
        { pad = { "L", "R" }, key = { "=LEFT", "=RIGHT" }, either = true, en = "In the settings, page Display: change the chosen line", de = "In den Einstellungen, Seite Anzeige: die gewählte Zeile ändern", es = "En Ajustes, página Pantalla: cambiar la línea elegida" },
        { en = "Buyers and grills on the map: near by, all the time, or off.", de = "Händler und Grillplätze auf der Karte: in der Nähe, immer oder aus.", es = "Pescaderos y parrillas en el mapa: cerca, siempre o no." },
        { en = "Cooler on the map: shows where you left it, or not.", de = "Kühlbox auf der Karte: zeigt, wo sie steht, oder nicht.", es = "Nevera en el mapa: muestra dónde la dejaste, o no." },
        { en = "Order notes on the screen: all of them, or mainly those you have everything for.", de = "Auftragszettel am Bildschirm: alle oder vor allem die, für die du alles hast.", es = "Notas de pedidos en pantalla: todas o sobre todo las que ya tienes completas." },
        { en = "Pocket watch while you play: only with a night order, always, or never. In the app: on or off.", de = "Taschenuhr beim Spielen: nur bei einem Nachtauftrag, immer oder nie. In der App: ein oder aus.", es = "Reloj de bolsillo al jugar: solo con un pedido nocturno, siempre o nunca. En la app: sí o no." },
        { en = "Fish display while grilling: three fish at the bottom show how done the fillets are, or you only watch the fillets.", de = "Fisch-Anzeige beim Grillen: Drei Fische unten zeigen, wie gar die Filets sind, oder du schaust nur auf die Filets.", es = "Peces al asar: tres peces abajo muestran el punto de los filetes, o miras solo los filetes." },
        { en = "Controller shortcuts: off if another mod needs L1 / LB + D-pad. Then use the page Basket in the app.", de = "Controller-Kürzel: aus, wenn ein anderer Mod L1 / LB + Steuerkreuz braucht. Dann nimmst du die Seite Korb in der App.", es = "Atajos del mando: no, si otro mod necesita L1 / LB + cruceta. Entonces usa la página Cesta de la app." },
        { en = "Everything you change is kept, also after an update of the mod.", de = "Alles, was du änderst, bleibt, auch nach einem Update des Mods.", es = "Todo lo que cambies se guarda, también tras actualizar el mod." },
    } },
    { pic = "more", en = "More and problems", de = "Mehr und Probleme", es = "Más y problemas", rows = {
        { en = "More settings, like prices and freshness, stand at the top of the file Patasnijak_FishBasket.luau.", de = "Weitere Einstellungen wie Preise und Frische stehen oben in der Datei Patasnijak_FishBasket.luau.", es = "Más ajustes, como precios y frescura, están al principio del archivo Patasnijak_FishBasket.luau." },
        { en = "The language follows your game. LANGUAGE in the same file changes it.", de = "Die Sprache richtet sich nach deinem Spiel. Mit LANGUAGE in derselben Datei änderst du sie.", es = "El idioma es el de tu juego. Se cambia con LANGUAGE en ese mismo archivo." },
        { en = "No buttons, no rope, no glowing lure, or the app doesn't show? Turn off frame generation and run the installer again.", de = "Keine Knöpfe, kein Seil, kein Leuchtköder, oder die App erscheint nicht? Schalte Frame Generation aus und starte den Installer nochmals.", es = "¿Sin botones, sin cuerda, sin señuelo brillante o sin app? Apaga la generación de fotogramas y ejecuta otra vez el instalador." },
        { en = "A message is cut off at the edge of the screen? Set the size of the HUD in your launcher to 100 %.", de = "Ist eine Meldung am Bildrand abgeschnitten? Stell die Grösse der Anzeigen im Launcher auf 100 %.", es = "¿Un mensaje se corta en el borde? Pon el tamaño del HUD en tu launcher al 100 %." },
        { en = "Is the mod gone after an update of your launcher? Run the installer again before you save. If you save without the mod, the fish in basket and cooler are lost.", de = "Ist der Mod nach einem Update deines Launchers weg? Starte den Installer nochmals, bevor du speicherst. Speicherst du ohne den Mod, sind die Fische in Korb und Kühlbox verloren.", es = "¿Desapareció el mod tras actualizar tu launcher? Ejecuta otra vez el instalador antes de guardar. Si guardas sin el mod, pierdes los peces de la cesta y la nevera." },
        { en = "Questions, mistakes, ideas: github.com/Patasnijak/fish-basket", de = "Fragen, Fehler, Ideen: github.com/Patasnijak/fish-basket", es = "Preguntas, errores, ideas: github.com/Patasnijak/fish-basket" },
    } },
} :: { any }


-- Chinese (more in Patasnijak_FishBasket_cjk.luau and Patasnijak_FishBasket_zh.luau; without these files the mod speaks English)
Text.cjk = nil :: any
do
    local found, layer = pcall(require, "Patasnijak_FishBasket_cjk")
    local cn: any = {} -- zh = Simplified, zht = Traditional
    local there, words = pcall(require, "Patasnijak_FishBasket_zh")
    if there and type(words) == "table" then
        cn.zh = words
    end
    there, words = pcall(require, "Patasnijak_FishBasket_zht")
    if there and type(words) == "table" then
        cn.zht = words
    end
    if found and next(cn) and type(layer) == "table" and layer.version == Text.version then
        Text.cjk, Text.cn = layer, cn
        for lang, zh in cn do
            for key, entry in Text.strings :: any do
                entry[lang] = zh.strings[key]
            end
            for i, subject in Text.help do
                local list = zh.help[i] or {}
                subject[lang] = list[1]
                for j, row in subject.rows do
                    row[lang] = list[j + 1]
                end
            end
            layer.places[lang] = {}
            for _, list in { zh.places, zh.book.places } do
                for name, word in list do
                    layer.places[lang][name] = word
                end
            end
            Text.languages[if lang == "zh" then 12 else 9] = lang -- (the numbers of GTA V)
            for _, code in zh.codes do
                Text.languages[bit32.band(vise.joaat(code), 0xFFFFFFFF)] = lang
            end
        end
    end
end
-- vise.ui.draw_text_px for every language
function Text.px(ui: any, x: number, y: number, s: string, px: number, r: number, g: number, b: number, a: number, weight: number, align: number)
    if Text.cjk then
        Text.cjk.text_px(ui, x, y, s, px, r, g, b, a, weight, align)
    else
        ui.draw_text_px(x, y, s, px, r, g, b, a, weight, align)
    end
end

return Text
