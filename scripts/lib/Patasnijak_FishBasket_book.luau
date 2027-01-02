--!strict
-- Fish Basket: the fish book, an app on Jason's phone. Belongs into scripts/lib (the installer
-- puts it there); Patasnijak_FishBasket.luau does not run without it. Its pictures and fonts
-- are in scripts/Patasnijak_FishBasket.
-- In the book: D-pad = from fish to fish, L1 / R1 (LB / RB) = rarity,
-- Circle / B = close. Keyboard: arrow keys, Q / E, Backspace.

type Note = { n: number, best: number, trophy: boolean, hour: number?, how: string?, x: number?, y: number? }

local Book: any = {}

-- must be the version of the script: a file left over from an older version is noticed
Book.version = "2.0.0"

local STR: { [string]: { [string]: string } } = {
    app = { en = "Fish Book", de = "Fischbuch", es = "Libro de peces" },
    number = { en = "No. %d of %d", de = "Nr. %d von %d", es = "N. %d de %d" },
    count = { en = "%d species caught", de = "%d Arten gefangen", es = "%d especies capturadas" },
    count_all = { en = "All %d species caught", de = "Alle %d Arten gefangen", es = "Las %d especies capturadas" },
    did_you_know = { en = "Did you know?", de = "Schon gewusst?", es = "¿Sabías que...?" },
    look_here = { en = "Look here", de = "Hier suchen", es = "Busca aquí" },
    unknown = { en = "Not caught yet", de = "Noch nicht gefangen", es = "Aún sin capturar" },
    unknown_more = { en = "Catch it to find out more about it.", de = "Fang ihn, dann erfährst du mehr über ihn.", es = "Captúralo para saber más de él." },
    once = { en = "Caught once", de = "Einmal gefangen", es = "Capturado una vez" },
    times = { en = "Caught %d times", de = "%d-mal gefangen", es = "Capturado %d veces" },
    trophy = { en = ", with a trophy", de = ", mit Trophäe", es = ", con trofeo" },
    hour = { en = "%d:00", de = "%d Uhr", es = "%d:00" },
    rod = { en = "rod", de = "Angel", es = "caña" },
    harpoon = { en = "harpoon", de = "Harpune", es = "arpón" },
    from = { en = "%s from %s", de = "%s von %s", es = "A %s de %s" },
    record = { en = "My record: %s", de = "Mein Rekord: %s", es = "Mi récord: %s" },
    page = { en = "%s: %d of %d", de = "%s: %d von %d", es = "%s: %d de %d" },
    empty = { en = "Your fish book is still empty", de = "Dein Fischbuch ist noch leer", es = "Tu libro de peces aún está vacío" },
    empty_more = { en = "Catch your first fish, with the rod or with the harpoon, and keep it. Then it shows up here.",
        de = "Fang deinen ersten Fisch, mit der Angel oder mit der Harpune, und behalte ihn. Dann erscheint er hier.",
        es = "Captura tu primer pez, con la caña o con el arpón, y quédatelo. Entonces aparecerá aquí." },
    before = { en = "Caught before I had this book", de = "Gefangen, bevor ich dieses Buch hatte", es = "Capturado antes de tener este libro" },
    close = { en = "Close", de = "Schliessen", es = "Cerrar" },
    home = { en = "Fish Basket", de = "Fischkorb", es = "Cesta de pesca" },
    hold = { en = "Close (hold: phone away)", de = "Schliessen (halten: Handy weg)", es = "Cerrar (mantener: guardar teléfono)" },
    choose = { en = "Open", de = "Öffnen", es = "Abrir" },
    back = { en = "Back", de = "Zurück", es = "Volver" },
    of_all = { en = "%d of %d species", de = "%d von %d Arten", es = "%d de %d especies" },
    newest = { en = "New: %s", de = "Neu: %s", es = "Nuevo: %s" },
    mixed = { en = "The app can't be shown. Please copy all files of Fish Basket again, also those in scripts/lib",
        de = "Die App lässt sich nicht anzeigen. Bitte alle Dateien von Fish Basket nochmals kopieren, auch die in scripts/lib",
        es = "No se puede mostrar la app. Copia de nuevo todos los archivos de Fish Basket, también los de scripts/lib" },
    no_pics = { en = "This app can't be shown next to frame generation. Please turn it off and restart the game", de = "Diese App kann neben Frame Generation nicht angezeigt werden. Bitte schalte sie aus und starte das Spiel neu", es = "Esta app no se puede mostrar con la generación de fotogramas. Desactívala y reinicia el juego" },
    gear = { en = "Equipment", de = "Ausrüstung", es = "Equipo" },
    gear_both = { en = "Rod and harpoon", de = "Rute und Harpune", es = "Caña y arpón" },
    gear_rod = { en = "Fishing rod", de = "Angelrute", es = "Caña de pescar" },
    gear_harpoon = { en = "Harpoon", de = "Harpune", es = "Arpón" },
    gear_rod_more = { en = "For lakes, rivers and the pier", de = "Für Seen, Flüsse und den Steg", es = "Para lagos, ríos y el muelle" },
    gear_harpoon_more = { en = "%d spears, with or without rope", de = "%d Pfeile, mit oder ohne Seil", es = "%d arpones, con o sin cuerda" },
    gear_harpoon_with = { en = "%d spears, with rope", de = "%d Pfeile, mit Seil", es = "%d arpones, con cuerda" },
    gear_harpoon_without = { en = "%d spears, without rope", de = "%d Pfeile, ohne Seil", es = "%d arpones, sin cuerda" },
    rope_ask = { en = "Rope: ask every time", de = "Seil: jedes Mal fragen", es = "Cuerda: preguntar siempre" },
    rope_with = { en = "Rope: always", de = "Seil: immer", es = "Cuerda: siempre" },
    rope_without = { en = "Rope: never", de = "Seil: nie", es = "Cuerda: nunca" },
    gear_spear = { en = "1 spear left", de = "Noch 1 Pfeil", es = "Te queda 1 arpón" },
    gear_spears = { en = "%d spears left", de = "Noch %d Pfeile", es = "Te quedan %d arpones" },
    gear_held = { en = "In your hands", de = "In deiner Hand", es = "En tus manos" },
    gear_take = { en = "Take it", de = "Nehmen", es = "Tomar" },
    gear_car = { en = "Get out first", de = "Steig zuerst aus", es = "Sal primero" },
    gear_cooler = { en = "Put the cooler down first", de = "Stell zuerst die Kühlbox ab", es = "Deja primero la nevera" },
    gear_water = { en = "Not in the water", de = "Nicht im Wasser", es = "En el agua no" },
    gear_not_here = { en = "You have it with you, but can't hold it here. Take it out a bit further away", de = "Du hast sie jetzt dabei, kannst sie hier aber nicht in die Hand nehmen. Hol sie ein Stück weiter weg hervor", es = "Ya lo llevas contigo, pero aquí no puedes sacarlo. Sácalo un poco más lejos" },
    gear_no_room = { en = "You can't carry any more weapons. Put one away first", de = "Du kannst keine Waffe mehr tragen. Leg zuerst eine ab",
        es = "No puedes llevar más armas. Guarda una primero" },
    settings = { en = "Settings", de = "Einstellungen", es = "Ajustes" },
    set_keys = { en = "Keys", de = "Tasten", es = "Teclas" },
    set_show = { en = "Display", de = "Anzeige", es = "Pantalla" },
    o_markers = { en = "Buyers and grills on the map", de = "Händler und Grillplätze auf der Karte", es = "Compradores y parrillas en el mapa" },
    o_markers_1 = { en = "Within 1 km, while you have raw fish", de = "Im Umkreis von 1 km, solange du rohen Fisch hast", es = "A menos de 1 km, mientras tengas pescado crudo" },
    o_markers_2 = { en = "All of them, all the time", de = "Alle, die ganze Zeit", es = "Todos, todo el tiempo" },
    o_markers_3 = { en = "No markers, not for orders either", de = "Keine Marker, auch nicht für Aufträge", es = "Sin marcadores, tampoco para pedidos" },
    o_cooler = { en = "Cooler on the map", de = "Kühlbox auf der Karte", es = "Nevera en el mapa" },
    o_cooler_1 = { en = "Shows where you left it", de = "Zeigt, wo du sie abgestellt hast", es = "Muestra dónde la dejaste" },
    o_cooler_2 = { en = "No marker", de = "Kein Marker", es = "Sin marcador" },
    o_notes = { en = "Order notes on the screen", de = "Auftragszettel am Bildschirm", es = "Notas de pedidos en pantalla" },
    o_notes_1 = { en = "Every order you accepted", de = "Alle angenommenen Aufträge", es = "Todos los pedidos aceptados" },
    o_notes_2 = { en = "Mainly orders you have everything for", de = "Vor allem Aufträge, für die du alles hast", es = "Sobre todo los que ya tienes completos" },
    o_watch = { en = "Pocket watch while you play", de = "Taschenuhr beim Spielen", es = "Reloj de bolsillo al jugar" },
    o_watch_1 = { en = "Only when you have a night order", de = "Nur wenn du einen Nachtauftrag hast", es = "Solo si tienes un pedido nocturno" },
    o_watch_2 = { en = "Always on the screen", de = "Immer am Bildschirm", es = "Siempre en la pantalla" },
    o_watch_3 = { en = "Never on the screen", de = "Nie am Bildschirm", es = "Nunca en la pantalla" },
    o_board = { en = "Pocket watch in the app", de = "Taschenuhr in der App", es = "Reloj de bolsillo en la app" },
    o_board_1 = { en = "Hangs on the boards", de = "Hängt an den Brettern", es = "Cuelga en los tableros" },
    o_board_2 = { en = "No watch on the boards", de = "Keine Uhr an den Brettern", es = "Sin reloj en los tableros" },
    v_auto = { en = "Night orders", de = "Nachtaufträge", es = "De noche" },
    o_gauge = { en = "Fish display while grilling", de = "Fisch-Anzeige beim Grillen", es = "Indicador de peces al asar" },
    o_gauge_1 = { en = "Three fish at the bottom show how done they are", de = "Drei Fische unten zeigen, wie gar sie sind", es = "Tres peces abajo muestran su punto" },
    o_gauge_2 = { en = "Watch the fillets themselves", de = "Schau auf die Filets selbst", es = "Fíjate en los propios filetes" },
    o_pad = { en = "Controller shortcuts", de = "Controller-Kürzel", es = "Atajos del mando" },
    o_pad_1 = { en = "L1 / LB + D-pad: basket, eat, grill here", de = "L1 / LB + Steuerkreuz: Korb, essen, hier grillen", es = "L1 / LB + cruceta: cesta, comer, asar aquí" },
    o_pad_2 = { en = "Free for other mods, use the Basket page here", de = "Frei für andere Mods, nutze hier die Seite Korb", es = "Libres para otros mods, usa aquí la página Cesta" },
    in_app = { en = "In the app: Basket", de = "In der App: Korb", es = "En la app: Cesta" },
    mine = { en = "Basket", de = "Korb", es = "Cesta" },
    mine_fish = { en = "%d of %d fish", de = "%d von %d Fischen", es = "%d de %d peces" },
    mine_basket = { en = "Open the basket", de = "Korb öffnen", es = "Abrir la cesta" },
    mine_basket_more = { en = "Your fish and the cooler. In the basket: %d of %d", de = "Deine Fische und die Kühlbox. Im Korb: %d von %d", es = "Tus peces y la nevera. En la cesta: %d de %d" },
    mine_down = { en = "Put the cooler down", de = "Kühlbox abstellen", es = "Dejar la nevera" },
    mine_down_more = { en = "Jason has it in his hands", de = "Jason hat sie in den Händen", es = "Jason la lleva en las manos" },
    mine_eat = { en = "Eat a fish", de = "Fisch essen", es = "Comer un pez" },
    mine_eat_grilled = { en = "Grilled, gives back health", de = "Gegrillt, gibt Lebensenergie zurück", es = "Asado, devuelve salud" },
    mine_eat_raw = { en = "Only raw ones: they can make you sick", de = "Nur rohe: davon kann dir schlecht werden", es = "Solo crudos: pueden sentarte mal" },
    mine_eat_sure = { en = "Raw! Press again to eat it", de = "Roh! Nochmals drücken zum Essen", es = "¡Crudo! Pulsa otra vez para comerlo" },
    mine_eat_none = { en = "No fish you could eat", de = "Kein Fisch, den du essen kannst", es = "No hay peces que puedas comer" },
    mine_eat_choose = { en = "You have full health, but you can still choose one", de = "Du hast volle Gesundheit, kannst aber trotzdem einen auswählen", es = "Tienes toda la salud, pero puedes elegir uno igualmente" },
    mine_eat_full = { en = "You have full health", de = "Du hast volle Gesundheit", es = "Tienes toda la salud" },
    mine_grill = { en = "Grill here", de = "Hier grillen", es = "Asar aquí" },
    mine_grill_more = { en = "A grill just for now, gone when you walk away", de = "Ein Grill nur für jetzt, weg sobald du weggehst", es = "Una parrilla solo por ahora, se va cuando te alejas" },
    mine_own = { en = "My own places", de = "Eigene Plätze", es = "Mis lugares" },
    mine_own_more = { en = "The map with all grills and your own places. They stay", de = "Die Karte mit allen Grills und deinen eigenen Plätzen. Sie bleiben", es = "El mapa con las parrillas y tus propios lugares. Se quedan" },
    mine_foot = { en = "Only on foot", de = "Nur zu Fuss", es = "Solo a pie" },
    mine_busy = { en = "Not now", de = "Jetzt nicht", es = "Ahora no" },
    mine_go = { en = "Do it", de = "Machen", es = "Hacer" },
    own_mine = { en = "My own", de = "Meine eigenen", es = "Los míos" },
    own_always = { en = "Always there", de = "Immer da", es = "Siempre ahí" },
    own_none = { en = "None yet. Go where you want one and press Add here", de = "Noch keine. Geh an die Stelle und drücke Hier hinzufügen", es = "Ninguno. Ve al sitio y pulsa Añadir aquí" },
    own_go = { en = "Navigation", de = "Navigation", es = "Navegación" },
    own_stop = { en = "Navigation off", de = "Navigation aus", es = "Quitar ruta" },
    own_add = { en = "Add here", de = "Hier hinzufügen", es = "Añadir aquí" },
    own_take = { en = "Take away", de = "Entfernen", es = "Quitar" },
    own_zoom = { en = "Zoom", de = "Zoom", es = "Zoom" },
    own_sure = { en = "Press again to take it away", de = "Nochmals drücken zum Entfernen", es = "Pulsa otra vez para quitarlo" },
    own_way_on = { en = "The way is on your map", de = "Der Weg ist auf deiner Karte", es = "La ruta está en tu mapa" },
    own_way_off = { en = "Navigation is off", de = "Navigation ist aus", es = "Ruta quitada" },
    mine_stand = { en = "Call a fish buyer", de = "Fischhändler rufen", es = "Llamar a un pescadero" },
    mine_stand_wait = { en = "He restocks. You can call him again in %s", de = "Er füllt auf. Du kannst ihn in %s wieder rufen", es = "Está reponiendo. Puedes llamarlo de nuevo en %s" },
    mine_stand_none = { en = "You need a fresh fish for him, grilled ones he does not buy", de = "Du brauchst einen frischen Fisch, gegrillte kauft er nicht", es = "Necesitas un pescado fresco, los asados no los compra" },
    mine_stand_more = { en = "He comes with his stand, pays %d %% less and leaves after the deal", de = "Kommt mit seinem Stand, zahlt %d %% weniger und geht nach dem Verkauf", es = "Viene con su puesto, paga un %d %% menos y se va tras la venta" },
    v_near = { en = "Near by", de = "In der Nähe", es = "Cerca" }, v_always = { en = "Always", de = "Immer", es = "Siempre" },
    v_off = { en = "Off", de = "Aus", es = "No" }, v_on = { en = "On", de = "An", es = "Sí" },
    v_all = { en = "All", de = "Alle", es = "Todas" }, v_ready = { en = "Complete ones", de = "Fertige", es = "Completas" },
    set_change = { en = "Change", de = "Ändern", es = "Cambiar" },
    set_reset = { en = "Reset", de = "Zurücksetzen", es = "Restablecer" },
    set_all = { en = "All to default", de = "Alle auf Standard", es = "Todas por defecto" },
    set_sure = { en = "Press again: reset all keys", de = "Nochmals drücken: alle zurücksetzen", es = "Pulsa otra vez: restablecer todas" },
    set_all_done = { en = "All keys are back to default", de = "Alle Tasten sind auf Standard", es = "Todas las teclas por defecto" },
    set_no = { en = "%s belongs to the game. Another one?", de = "%s braucht das Spiel. Andere Taste?", es = "El juego usa %s. ¿Otra tecla?" },
    set_too = { en = "Saved, but the game uses it too", de = "Gespeichert, das Spiel nutzt sie auch", es = "Guardada, el juego también la usa" },
    set_with = { en = "Follows the basket menu key", de = "Hängt an der Taste für das Korbmenü", es = "Va con la tecla del menú de la cesta" },
    set_cancel = { en = "Cancel", de = "Abbrechen", es = "Cancelar" },
    set_press = { en = "Press the new key", de = "Neue Taste drücken", es = "Pulsa la nueva tecla" },
    set_swapped = { en = "Swapped with \"%s\"", de = "Getauscht mit «%s»", es = "Cambiada con «%s»" },
    set_done = { en = "Saved", de = "Gespeichert", es = "Guardado" },
    set_look = { en = "%s prompts", de = "%s-Symbole", es = "Botones de %s" },
    k_basket = { en = "Basket menu", de = "Korbmenü", es = "Menú de la cesta" },
    k_eat = { en = "Eat a fish", de = "Fisch essen", es = "Comer un pez" },
    k_keep = { en = "Keep the fish", de = "Fisch behalten", es = "Quedarse el pez" },
    k_act = { en = "Reel in, turn the fish", de = "Einholen, Fisch wenden", es = "Recoger, girar el pez" },
    k_cooler = { en = "Into the cooler", de = "In die Kühlbox", es = "A la nevera" },
    k_loose = { en = "Let the fish go", de = "Fisch loslassen", es = "Soltar el pez" },
    k_trunk = { en = "Cooler in or out of the trunk", de = "Kühlbox in den Kofferraum", es = "Nevera en el maletero" },
    k_own = { en = "Own spot, grill here", de = "Eigener Platz, hier grillen", es = "Lugar propio, asar aquí" },
    pad_down = { en = "D-pad down", de = "Steuerkreuz runter", es = "cruceta abajo" },
    pad_left = { en = "D-pad left", de = "Steuerkreuz links", es = "cruceta izquierda" },
    pad_right = { en = "D-pad right", de = "Steuerkreuz rechts", es = "Cruceta derecha" },
    pad_up = { en = "D-pad up, 2 s", de = "Steuerkreuz hoch, 2 s", es = "cruceta arriba, 2 s" },
    cross = { en = "Cross", de = "Kreuz", es = "Equis" }, circle = { en = "Circle", de = "Kreis", es = "Círculo" }, triangle = { en = "Triangle", de = "Dreieck", es = "Triángulo" },
    stop_first = { en = "Stop driving first", de = "Halte zuerst an", es = "Para primero" },
}

-- The colour of each rarity's tab: common, uncommon, rare, legendary
local TAB = { { 0.27, 0.54, 0.58 }, { 0.33, 0.54, 0.30 }, { 0.74, 0.25, 0.16 }, { 0.42, 0.29, 0.62 } }
local SIZE = 0.78 -- height of the book, as a part of the screen
local PIC = "Patasnijak_FishBasket/"
local TOKEN = 0x46424F4B

-- Named places of Leonida, to say where a fish was caught: x, y
local PLACES: { { any } } = {
    { "Key Lento", -2300, -5750 }, { "Key Lento", -2700, -6150 }, { "Key Lento", -3083, -6527 },
    { "Abismo Key", -4805, -7303 }, { "Maroon Key", -4473, -6928 }, { "Kingfishers Dock", -3474, -4553 },
    { "Watson Bay", -4980, -3440 }, { "Watson Bay", -4185, -3271 }, { "Hamlet", -2238, -3329 },
    { "Grassrivers", -6229, -761 }, { "Grassrivers", -4098, -2360 }, { "Grassrivers", -3553, -2989 }, { "Grassrivers", -2667, -4725 },
    { "Big Pine", -4700, -2460 }, { "Buck Creek", -6865, 544 }, { "Buckskin Swamp", -4225, 923 }, { "Buckskin Swamp", -3597, 790 },
    { "Ambrosia", -2677, 3249 }, { "Port Gellhorn", -6450, 3700 }, { "Port Gellhorn", -5613, 5045 }, { "Draper Island", -7413, 5068 },
    { "Grayson", -5767, 6596 }, { "Millport", -735, 6164 }, { "Waning Sands", -293, 3651 }, { "Vice Beach", 1353, 2246 },
    { "Washington Beach", 1560, 1900 }, { "Ocean Beach", 1750, 700 }, { "Dalton Island", 1772, -887 }, { "Gloriana Key", 672, -1839 },
    { "Catalan Key", 43, -1659 }, { "Waxman Island", 300, 450 }, { "Bayside", -400, 1400 }, { "Downtown", 36, 135 },
    { "Peacock Bay", -1270, -1700 }, { "La Perle", -637, 1945 }, { "Rodgers Ranch", -5950, 4550 }, { "Mount Hailes", -1137, 5274 },
}

-- where it lives, its size in real life, something worth knowing
local FACT: { [string]: { [string]: { string } } } = {
    barracuda = {
        en = { "Salt water, reefs and open sea", "Up to 2 m long", "Shiny jewellery catches its eye. It takes it for a silvery fish to eat." },
        de = { "Salzwasser, Riff und offenes Meer", "Wird bis 2 m lang", "Glitzernder Schmuck reizt ihn. Er hält ihn für einen silbrigen Beutefisch." },
        es = { "Agua salada, arrecifes y mar abierto", "Hasta 2 m de largo", "Las joyas brillantes le llaman la atención. Las confunde con peces plateados." },
    },
    bass_lm = {
        en = { "Fresh water, lakes and calm rivers", "Up to 90 cm long", "The male builds the nest and even guards the young after they hatch." },
        de = { "Süsswasser, Seen und ruhige Flüsse", "Wird bis 90 cm lang", "Das Männchen baut das Nest und bewacht danach sogar die frisch geschlüpften Jungen." },
        es = { "Agua dulce, lagos y ríos tranquilos", "Hasta 90 cm de largo", "El macho construye el nido e incluso cuida a las crías cuando nacen." },
    },
    bass_sr = {
        en = { "Salt water, near the bottom", "Up to 30 cm long", "It is born female. Some turn into males later on." },
        de = { "Salzwasser, am Grund", "Wird bis 30 cm lang", "Er kommt als Weibchen zur Welt. Manche werden später zu Männchen." },
        es = { "Agua salada, cerca del fondo", "Hasta 30 cm de largo", "Nace hembra. Algunas se convierten después en macho." },
    },
    bass_st = {
        en = { "Sea and rivers", "Up to 1.8 m long", "It lives in the sea but swims far up the rivers to spawn." },
        de = { "Meer und Flüsse", "Wird bis 1,8 m lang", "Er lebt im Meer, schwimmt zum Laichen aber weit die Flüsse hinauf." },
        es = { "Mar y ríos", "Hasta 1,8 m de largo", "Vive en el mar, pero remonta los ríos muy arriba para desovar." },
    },
    bluegill = {
        en = { "Fresh water, lakes and ponds", "Up to 40 cm long", "The males build their nests side by side. From above it looks like a honeycomb." },
        de = { "Süsswasser, Seen und Teiche", "Wird bis 40 cm lang", "Die Männchen bauen ihre Nester dicht an dicht. Von oben sieht das aus wie eine Bienenwabe." },
        es = { "Agua dulce, lagos y estanques", "Hasta 40 cm de largo", "Los machos hacen sus nidos uno junto a otro. Desde arriba parecen un panal." },
    },
    koi = {
        en = { "Fresh water, ponds", "Up to 90 cm long", "A carp bred for its colours in Japan. In 2018 one koi was sold for about 1.8 million dollars." },
        de = { "Süsswasser, Teiche", "Wird bis 90 cm lang", "Eine Zuchtform des Karpfens aus Japan. 2018 wechselte ein Koi für rund 1,8 Millionen Dollar den Besitzer." },
        es = { "Agua dulce, estanques", "Hasta 90 cm de largo", "Una carpa criada en Japón por sus colores. En 2018 se vendió una por unos 1,8 millones de dólares." },
    },
    catfish = {
        en = { "Fresh water, near the bottom", "Up to 1.3 m long", "It tastes with its whole body. Tens of thousands of taste buds sit on its skin." },
        de = { "Süsswasser, am Grund", "Wird bis 1,3 m lang", "Er schmeckt mit dem ganzen Körper. Auf seiner Haut sitzen Zehntausende Geschmacksknospen." },
        es = { "Agua dulce, cerca del fondo", "Hasta 1,3 m de largo", "Saborea con todo el cuerpo. Tiene decenas de miles de papilas gustativas en la piel." },
    },
    chubsucker = {
        en = { "Fresh water, weedy lakes", "Up to 40 cm long", "It doesn't bother to hunt. It simply sucks its food off the bottom." },
        de = { "Süsswasser, Seen mit viel Kraut", "Wird bis 40 cm lang", "Er hat keine Lust auf Jagd und saugt sein Futter einfach mit dem Maul vom Grund auf." },
        es = { "Agua dulce, lagos con plantas", "Hasta 40 cm de largo", "No se molesta en cazar. Simplemente aspira la comida del fondo." },
    },
    cobia = {
        en = { "Salt water, open sea", "Up to 2 m long", "It follows rays and sharks and snaps up whatever they stir up." },
        de = { "Salzwasser, offenes Meer", "Wird bis 2 m lang", "Er begleitet Rochen und Haie und schnappt sich, was sie aufscheuchen." },
        es = { "Agua salada, mar abierto", "Hasta 2 m de largo", "Sigue a rayas y tiburones y atrapa todo lo que ellos levantan." },
    },
    damsel = {
        en = { "Salt water, reefs", "Up to 20 cm long", "The young are dark blue with glowing dots, like a tiny night sky." },
        de = { "Salzwasser, Riff", "Wird bis 20 cm lang", "Jungfische sind dunkelblau mit leuchtenden Punkten, wie ein kleiner Sternenhimmel." },
        es = { "Agua salada, arrecifes", "Hasta 20 cm de largo", "Las crías son azul oscuro con puntos brillantes, como un pequeño cielo nocturno." },
    },
    mahi = {
        en = { "Salt water, open sea", "Up to 2 m long", "Alive it shines gold, green and blue. Once caught, the colours fade within minutes." },
        de = { "Salzwasser, offenes Meer", "Wird bis 2 m lang", "Lebend leuchtet sie gold, grün und blau. Nach dem Fang verblassen die Farben in wenigen Minuten." },
        es = { "Agua salada, mar abierto", "Hasta 2 m de largo", "Vivo brilla en dorado, verde y azul. Una vez pescado, los colores se apagan en minutos." },
    },
    drum = {
        en = { "Salt water, coast and bays", "Up to 1.7 m long", "It drums with its swim bladder. In Florida people heard it at night in their bedrooms." },
        de = { "Salzwasser, Küste und Buchten", "Wird bis 1,7 m lang", "Er trommelt mit der Schwimmblase. In Florida hörten das Anwohner nachts bis ins Schlafzimmer." },
        es = { "Agua salada, costa y bahías", "Hasta 1,7 m de largo", "Hace sonar su vejiga natatoria como un tambor. En Florida la gente lo oía de noche en el dormitorio." },
    },
    eel = {
        en = { "Rivers, lakes and sea", "Up to 1.5 m long", "It hatches in the Sargasso Sea, lives in fresh water and returns just once, to spawn." },
        de = { "Flüsse, Seen und Meer", "Wird bis 1,5 m lang", "Er schlüpft in der Sargassosee, lebt im Süsswasser und kehrt zum Laichen ein einziges Mal zurück." },
        es = { "Ríos, lagos y mar", "Hasta 1,5 m de largo", "Nace en el mar de los Sargazos, vive en agua dulce y vuelve una sola vez, para desovar." },
    },
    moray_g = {
        en = { "Salt water, reefs", "Up to 2.5 m long", "It is really brown. Only the yellow slime on its skin makes it look green." },
        de = { "Salzwasser, Riff", "Wird bis 2,5 m lang", "Eigentlich ist sie braun. Grün wirkt sie nur durch den gelben Schleim auf ihrer Haut." },
        es = { "Agua salada, arrecifes", "Hasta 2,5 m de largo", "En realidad es marrón. Solo la mucosidad amarilla de su piel la hace parecer verde." },
    },
    moray_s = {
        en = { "Salt water, reefs", "Mostly around 60 cm long", "Morays have a second pair of jaws in their throat. It shoots forward and drags the prey in." },
        de = { "Salzwasser, Riff", "Meist um 60 cm lang", "Muränen haben ein zweites Kieferpaar im Rachen. Es schnellt vor und zieht die Beute hinein." },
        es = { "Agua salada, arrecifes", "Normalmente unos 60 cm de largo", "Las morenas tienen otra mandíbula en la garganta. Sale disparada y arrastra a la presa hacia dentro." },
    },
    salt = {
        en = { "Lake Leonida", "Only in Leonida", "A salt fish in a freshwater lake. Nobody in Leonida wonders about that any more." },
        de = { "Lake Leonida", "Nur in Leonida", "Ein Salzfisch in einem Süsswassersee. In Leonida wundert das niemanden mehr." },
        es = { "Lago Leonida", "Solo en Leonida", "Un pez de sal en un lago de agua dulce. En Leonida ya nadie se extraña." },
    },
    sweet = {
        en = { "Lake Leonida", "Only in Leonida", "A pink mutant. It only bites on a lure that looks like a candy cane." },
        de = { "Lake Leonida", "Nur in Leonida", "Ein rosa Mutant. Er beisst nur auf einen Köder, der aussieht wie eine Zuckerstange." },
        es = { "Lago Leonida", "Solo en Leonida", "Un mutante rosa. Solo pica con un señuelo que parece un bastón de caramelo." },
    },
    franken = {
        en = { "Fresh water, shallow and murky", "Up to 1 m long", "It can breathe air and survives on land for days, as long as it stays moist." },
        de = { "Süsswasser, flach und trüb", "Wird bis 1 m lang", "Er kann Luft atmen und überlebt an Land mehrere Tage, solange er feucht bleibt." },
        es = { "Agua dulce, poco profunda y turbia", "Hasta 1 m de largo", "Puede respirar aire y sobrevive días en tierra mientras siga húmedo." },
    },
    gar = {
        en = { "Fresh water, swamps and canals", "Up to 1.3 m long", "Its relatives already swam with the dinosaurs. Its eggs are toxic to people." },
        de = { "Süsswasser, Sümpfe und Kanäle", "Wird bis 1,3 m lang", "Seine Verwandten schwammen schon mit den Dinosauriern. Seine Eier sind für Menschen giftig." },
        es = { "Agua dulce, pantanos y canales", "Hasta 1,3 m de largo", "Sus parientes ya nadaban con los dinosaurios. Sus huevos son tóxicos para las personas." },
    },
    grouper_b = {
        en = { "Salt water, reefs and rocks", "Up to 1.5 m long", "It opens its mouth so fast that the prey is sucked in with the water." },
        de = { "Salzwasser, Riff und Felsen", "Wird bis 1,5 m lang", "Er reisst das Maul so schnell auf, dass die Beute einfach mit dem Wasser hineingesaugt wird." },
        es = { "Agua salada, arrecifes y rocas", "Hasta 1,5 m de largo", "Abre la boca tan rápido que la presa entra aspirada junto con el agua." },
    },
    goliath = {
        en = { "Salt water, reefs and wrecks", "Up to 2.5 m long", "It can weigh over 300 kg, and it booms so low that divers feel it in their stomach." },
        de = { "Salzwasser, Riff und Wracks", "Wird bis 2,5 m lang", "Er wird über 300 kg schwer und dröhnt so tief, dass Taucher es im Bauch spüren." },
        es = { "Agua salada, arrecifes y pecios", "Hasta 2,5 m de largo", "Puede pesar más de 300 kg y retumba tan grave que los buzos lo sienten en el estómago." },
    },
    grouper_t = {
        en = { "Salt water, reefs", "Up to 1 m long", "At cleaning stations it holds still while small fish and shrimp clean its mouth." },
        de = { "Salzwasser, Riff", "Wird bis 1 m lang", "An Putzstationen hält er still und lässt sich von kleinen Fischen und Garnelen das Maul reinigen." },
        es = { "Agua salada, arrecifes", "Hasta 1 m de largo", "En las estaciones de limpieza se queda quieto mientras pececillos y camarones le limpian la boca." },
    },
    grunt = {
        en = { "Salt water, reefs", "Up to 45 cm long", "It really does grunt, by grinding the teeth in its throat." },
        de = { "Salzwasser, Riff", "Wird bis 45 cm lang", "Er grunzt wirklich. Dafür reibt er die Zähne in seinem Rachen aneinander." },
        es = { "Agua salada, arrecifes", "Hasta 45 cm de largo", "De verdad ronca: frota los dientes que tiene en la garganta." },
    },
    herring = {
        en = { "Salt water, in schools", "Up to 35 cm long", "The last ray of its back fin is long and thin like a thread. That's where the name comes from." },
        de = { "Salzwasser, in Schwärmen", "Wird bis 35 cm lang", "Der letzte Strahl seiner Rückenflosse ist lang und dünn wie ein Faden. Daher der Name." },
        es = { "Agua salada, en bancos", "Hasta 35 cm de largo", "El último radio de su aleta dorsal es largo y fino como una hebra. De ahí viene el nombre." },
    },
    hogfish = {
        en = { "Salt water, reefs", "Up to 90 cm long", "It changes colour in a flash and can even sense light with its skin." },
        de = { "Salzwasser, Riff", "Wird bis 90 cm lang", "Er wechselt blitzschnell die Farbe und nimmt mit seiner Haut sogar Licht wahr." },
        es = { "Agua salada, arrecifes", "Hasta 90 cm de largo", "Cambia de color en un instante y hasta puede percibir la luz con la piel." },
    },
    amberjack = {
        en = { "Salt water, reefs and wrecks", "Up to 1.9 m long", "The young hide under drifting seaweed and travel the sea with it." },
        de = { "Salzwasser, Riff und Wracks", "Wird bis 1,9 m lang", "Jungfische verstecken sich unter treibenden Algen und reisen mit ihnen übers Meer." },
        es = { "Agua salada, arrecifes y pecios", "Hasta 1,9 m de largo", "Las crías se esconden bajo algas flotantes y viajan con ellas por el mar." },
    },
    lionfish = {
        en = { "Salt water, reefs", "Up to 45 cm long", "It isn't from the Atlantic and is a pest here. The spines are venomous, the meat is not." },
        de = { "Salzwasser, Riff", "Wird bis 45 cm lang", "Er stammt nicht aus dem Atlantik und ist hier eine Plage. Die Stacheln sind giftig, das Fleisch nicht." },
        es = { "Agua salada, arrecifes", "Hasta 45 cm de largo", "No es del Atlántico y aquí es una plaga. Las espinas son venenosas, la carne no." },
    },
    mackerel = {
        en = { "Salt water, near the coast", "Up to 90 cm long", "In summer it moves north along the coast, in winter it comes back to Florida." },
        de = { "Salzwasser, nahe der Küste", "Wird bis 90 cm lang", "Im Sommer zieht sie der Küste entlang nach Norden, im Winter kommt sie nach Florida zurück." },
        es = { "Agua salada, cerca de la costa", "Hasta 90 cm de largo", "En verano sube por la costa hacia el norte y en invierno vuelve a Florida." },
    },
    parrot = {
        en = { "Salt water, reefs", "Up to 60 cm long", "It scrapes algae off corals and leaves sand behind. Some dream beaches are partly made of it." },
        de = { "Salzwasser, Riff", "Wird bis 60 cm lang", "Er raspelt Algen von Korallen und scheidet Sand aus. Manch ein Traumstrand besteht zum Teil daraus." },
        es = { "Agua salada, arrecifes", "Hasta 60 cm de largo", "Raspa las algas de los corales y deja arena. Algunas playas de ensueño son en parte obra suya." },
    },
    permit = {
        en = { "Salt water, shallow bays", "Up to 1.2 m long", "It cracks crabs with bony plates in its throat. For fly fishers it is the final exam." },
        de = { "Salzwasser, flache Buchten", "Wird bis 1,2 m lang", "Er knackt Krabben mit Knochenplatten im Rachen. Unter Fliegenfischern gilt er als Meisterprüfung." },
        es = { "Agua salada, bahías poco profundas", "Hasta 1,2 m de largo", "Parte cangrejos con las placas óseas de su garganta. Para los pescadores a mosca es el examen final." },
    },
    pickerel = {
        en = { "Fresh water, among plants", "Up to 40 cm long", "The pike's little relative stands still in the weeds, then suddenly shoots out." },
        de = { "Süsswasser, zwischen Pflanzen", "Wird bis 40 cm lang", "Der kleine Verwandte des Hechts steht reglos im Kraut und schnellt dann plötzlich hervor." },
        es = { "Agua dulce, entre plantas", "Hasta 40 cm de largo", "El pariente pequeño del lucio espera inmóvil entre las hierbas y de pronto sale disparado." },
    },
    porgy = {
        en = { "Salt water, near the bottom", "Up to 45 cm long", "Its strong teeth crack snails and crabs, shell and all." },
        de = { "Salzwasser, am Grund", "Wird bis 45 cm lang", "Mit seinen kräftigen Zähnen knackt sie Schnecken und Krebse samt Schale." },
        es = { "Agua salada, cerca del fondo", "Hasta 45 cm de largo", "Sus fuertes dientes parten caracoles y cangrejos, con concha y todo." },
    },
    eagleray = {
        en = { "Salt water, reefs and bays", "Up to 3 m wide", "It leaps out of the water and sometimes lands in boats. No two have the same pattern of spots." },
        de = { "Salzwasser, Riff und Buchten", "Wird bis 3 m breit", "Er springt aus dem Wasser und landet manchmal sogar in Booten. Sein Punktmuster gibt es nur einmal." },
        es = { "Agua salada, arrecifes y bahías", "Hasta 3 m de ancho", "Salta fuera del agua y a veces cae en los barcos. No hay dos con el mismo dibujo de manchas." },
    },
    sailfish = {
        en = { "Salt water, open sea", "Up to 3 m long", "One of the fastest fish there is. It herds schools of fish with its sail." },
        de = { "Salzwasser, offenes Meer", "Wird bis 3 m lang", "Er gehört zu den schnellsten Fischen. Mit seinem Segel treibt er Schwärme zusammen." },
        es = { "Agua salada, mar abierto", "Hasta 3 m de largo", "Uno de los peces más rápidos que existen. Acorrala los bancos de peces con su vela." },
    },
    blacktip = {
        en = { "Salt water, near the coast", "Up to 2.7 m long", "When hunting it shoots out of the water and spins around itself in the air." },
        de = { "Salzwasser, nahe der Küste", "Wird bis 2,7 m lang", "Beim Jagen schiesst er aus dem Wasser und dreht sich in der Luft um die eigene Achse." },
        es = { "Agua salada, cerca de la costa", "Hasta 2,7 m de largo", "Cuando caza sale disparado del agua y gira sobre sí mismo en el aire." },
    },
    bullshark = {
        en = { "Sea and rivers", "Up to 3.5 m long", "It copes with fresh water too. One swam more than 1000 km up the Mississippi." },
        de = { "Meer und Flüsse", "Wird bis 3,5 m lang", "Er kommt auch mit Süsswasser klar. Einer schwamm den Mississippi über 1000 km weit hinauf." },
        es = { "Mar y ríos", "Hasta 3,5 m de largo", "También soporta el agua dulce. Uno remontó más de 1000 km por el Misisipi." },
    },
    hammer = {
        en = { "Salt water, coast and open sea", "Up to 6 m long", "With its wide head it senses the weak electric fields of rays hidden in the sand." },
        de = { "Salzwasser, Küste und offenes Meer", "Wird bis 6 m lang", "Mit dem breiten Kopf spürt er die schwachen Stromfelder von Rochen, die im Sand versteckt sind." },
        es = { "Agua salada, costa y mar abierto", "Hasta 6 m de largo", "Con su ancha cabeza detecta los débiles campos eléctricos de las rayas enterradas en la arena." },
    },
    nurse = {
        en = { "Salt water, near the bottom", "Up to 3 m long", "By day it rests on the bottom, often piled up with others. It hunts at night." },
        de = { "Salzwasser, am Grund", "Wird bis 3 m lang", "Tagsüber ruht er am Grund, oft mit anderen übereinandergestapelt. Gejagt wird nachts." },
        es = { "Agua salada, cerca del fondo", "Hasta 3 m de largo", "De día descansa en el fondo, a menudo amontonado con otros. Caza de noche." },
    },
    tiger = {
        en = { "Salt water, coast and open sea", "Up to 5.5 m long", "It eats almost anything. Car tyres and licence plates have been found in its stomach." },
        de = { "Salzwasser, Küste und offenes Meer", "Wird bis 5,5 m lang", "Er frisst fast alles. In seinem Magen fand man schon Autoreifen und Nummernschilder." },
        es = { "Agua salada, costa y mar abierto", "Hasta 5,5 m de largo", "Come casi de todo. En su estómago se han encontrado neumáticos y matrículas de coche." },
    },
    snapper_r = {
        en = { "Salt water, reefs and wrecks", "Up to 1 m long", "It can live for more than 50 years. The next one on your hook may be older than you." },
        de = { "Salzwasser, Riff und Wracks", "Wird bis 1 m lang", "Er kann über 50 Jahre alt werden. Der nächste am Haken ist vielleicht älter als du." },
        es = { "Agua salada, arrecifes y pecios", "Hasta 1 m de largo", "Puede vivir más de 50 años. Quizá el próximo que pesques sea mayor que tú." },
    },
    snapper_y = {
        en = { "Salt water, above the reef", "Up to 80 cm long", "Other snappers stay near the bottom. This one prefers the open water above the reef." },
        de = { "Salzwasser, über dem Riff", "Wird bis 80 cm lang", "Andere Schnapper bleiben am Grund. Er zieht lieber im Schwarm durch das offene Wasser über dem Riff." },
        es = { "Agua salada, sobre el arrecife", "Hasta 80 cm de largo", "Otros pargos se quedan cerca del fondo. Este prefiere el agua abierta sobre el arrecife." },
    },
    snook = {
        en = { "Coast, mangroves and rivers", "Up to 1.4 m long", "It is born male. Many turn into females later on." },
        de = { "Küste, Mangroven und Flüsse", "Wird bis 1,4 m lang", "Er kommt als Männchen zur Welt. Viele werden später zu Weibchen." },
        es = { "Costa, manglares y ríos", "Hasta 1,4 m de largo", "Nace macho. Muchos se convierten después en hembra." },
    },
    spade = {
        en = { "Salt water, reefs, wrecks and piers", "Up to 90 cm long", "The young drift on their side and look just like a dead leaf." },
        de = { "Salzwasser, Riff, Wracks und Stege", "Wird bis 90 cm lang", "Jungfische lassen sich auf der Seite treiben und sehen dabei aus wie ein welkes Blatt." },
        es = { "Agua salada, arrecifes, pecios y muelles", "Hasta 90 cm de largo", "Las crías flotan de lado y parecen exactamente una hoja seca." },
    },
    stingray = {
        en = { "Salt water, shallow sand", "Up to 60 cm wide", "The spine on its tail is venomous. Shuffle your feet when wading and it swims off in time." },
        de = { "Salzwasser, flacher Sandgrund", "Wird bis 60 cm breit", "Der Stachel am Schwanz ist giftig. Wer beim Waten schlurft, verscheucht ihn rechtzeitig." },
        es = { "Agua salada, arena poco profunda", "Hasta 60 cm de ancho", "La espina de su cola es venenosa. Arrastra los pies al caminar por el agua y se irá a tiempo." },
    },
    sunfish = {
        en = { "Fresh water, rivers and streams", "Up to 30 cm long", "The male fans a hollow into the gravel with his tail and guards the eggs in it." },
        de = { "Süsswasser, Flüsse und Bäche", "Wird bis 30 cm lang", "Das Männchen fächelt mit dem Schwanz eine Mulde in den Kies und bewacht darin die Eier." },
        es = { "Agua dulce, ríos y arroyos", "Hasta 30 cm de largo", "El macho abre un hueco en la grava con la cola y vigila allí los huevos." },
    },
    sword = {
        en = { "Salt water, deep in the open sea", "Up to 4.5 m long", "It heats its eyes. That way it sees better than its prey in the cold depths." },
        de = { "Salzwasser, tief im offenen Meer", "Wird bis 4,5 m lang", "Er heizt seine Augen. So sieht er in der kalten Tiefe schärfer als seine Beute." },
        es = { "Agua salada, en lo profundo del mar abierto", "Hasta 4,5 m de largo", "Calienta sus ojos. Así ve mejor que sus presas en las frías profundidades." },
    },
    tarpon = {
        en = { "Salt water, coast and bridges", "Up to 2.5 m long", "It gulps air at the surface and jumps up to 3 metres high on the hook." },
        de = { "Salzwasser, Küste und Brücken", "Wird bis 2,5 m lang", "Er schnappt an der Oberfläche Luft und springt am Haken bis zu 3 Meter hoch." },
        es = { "Agua salada, costa y puentes", "Hasta 2,5 m de largo", "Toma aire en la superficie y, enganchado al anzuelo, salta hasta 3 metros." },
    },
    bluefin = {
        en = { "Salt water, open sea", "Up to 3 m long", "It keeps its body warm and crosses the Atlantic in less than two months." },
        de = { "Salzwasser, offenes Meer", "Wird bis 3 m lang", "Er hält seinen Körper warm und durchquert den Atlantik in weniger als zwei Monaten." },
        es = { "Agua salada, mar abierto", "Hasta 3 m de largo", "Mantiene el cuerpo caliente y cruza el Atlántico en menos de dos meses." },
    },
    yellowfin = {
        en = { "Salt water, open sea", "Up to 2.4 m long", "It swims all its life without a break. If it stops, it gets too little oxygen." },
        de = { "Salzwasser, offenes Meer", "Wird bis 2,4 m lang", "Er schwimmt sein Leben lang ohne Pause. Hält er an, bekommt er zu wenig Sauerstoff." },
        es = { "Agua salada, mar abierto", "Hasta 2,4 m de largo", "Nada toda su vida sin descanso. Si se para, le falta oxígeno." },
    },
}

-- The buttons a menu or the phone may listen to: the game's own menu, script and frontend actions
-- (up, down, left, right, accept, back, two more, shoulders), and the phone button.
local BLOCK: { number } = {
    0x911CB09E, 0x0DC15ADD, 0x6319DB71, 0x4403F97F, 0xB1DA5574, 0x05CA7C52,
    0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4, 0x65F9EC5B, 0x82A9B758, 0xDEB34313,
    0x43DBF61F, 0x37933367, 0xC7B5340A, 0x308588E6, 0x22A3B800, 0x156F7119,
    0xFBD7B3E6, 0xA4DB0458, 0x6DB8C62F, 0xD596CFB0, 0x771D6E13, 0x7C0162C0,
    0xCBD5B26E, 0xE624C062, 0xE885EF16, 0x110AD1D2, 0x91E9231C, 0x17BEC168,
    0x4CF871D0,
}
-- What the same buttons do in the game (leave the wheel, horn, jump, reload, weapons, camera ...): not while the app is open.
-- Steering and gas stay: driving off closes the app.
local BLOCK_GAME = string.split("ENTER VEH_EXIT CONTEXT CONTEXT_A CONTEXT_B CONTEXT_X CONTEXT_Y CONTEXT_SECONDARY JUMP SPRINT DUCK DIVE COVER RELOAD "
    .. "MELEE_ATTACK MELEE_ATTACK_LIGHT MELEE_ATTACK_HEAVY MELEE_ATTACK_ALTERNATE MELEE_BLOCK ATTACK ATTACK2 AIM DRAW_WEAPON SELECT_WEAPON "
    .. "SELECT_NEXT_WEAPON SELECT_PREV_WEAPON OPEN_WHEEL_MENU CHARACTER_WHEEL SPECIAL_ABILITY HUD_SPECIAL LOOK_BEHIND NEXT_CAMERA VEH_HORN "
    .. "VEH_HANDBRAKE VEH_HEADLIGHT VEH_NEXT_RADIO VEH_PREV_RADIO VEH_ATTACK VEH_ATTACK2 VEH_AIM VEH_SELECT_NEXT_WEAPON VEH_SELECT_PREV_WEAPON", " ")

-- K.show_gear = the page with rod and harpoon, K.carries() = the cooler is in his hands,
-- K.rope(on) = harpoon with a rope: "ask", "with", "without" (on = the next one), nil = never a rope at all.
-- K.show_book = false leaves the book out, K.orders is the file with the second app (or nil).
-- K is what the script lends: K.vise, K.call, K.log, K.species, K.name(species), K.rarity(1..4),
-- K.kg(grams), K.lang(), K.unit(), K.busy() and K.notes (what was caught, by the fish's key).
function Book.start(K: any): any
local vise, call, log = K.vise, K.call, K.log
local SPECIES: { any } = K.species
local ui = vise.ui
local CJK = K.cjk -- Chinese: the characters (nil = the files aren't there), K.cn = the texts
for lang, ZH in K.cn or {} do
    for id, entry in STR do
        entry[lang] = ZH.book.strings[id]
    end
    for id, entry in FACT do
        entry[lang] = ZH.book.facts[id]
    end
end
local game_buttons: { number } = {}
for _, name in BLOCK_GAME do
    table.insert(game_buttons, vise.joaat("INPUT_" .. name))
end

local function say(id: string, ...: any): string
    local text = STR[id][K.lang()] or STR[id].en
    return if select("#", ...) > 0 then string.format(text, ...) else text
end

local function note_of(key: string): Note?
    return K.notes()[key]
end

local phone: any = nil
local home: any = nil -- the one app with both in it: home.sub is the page that is open
type App = { id: string, icon: string, label: () -> string, opened: () -> (), input: (any, any) -> (), draw: () -> (),
    number: number?, shown_as: string?, key: any, wait: number?, tries: number? }
local apps: { App } = {}
local page_of: App? = nil -- the app that is open
local open, opened_at, clock = false, -99.0, 0.0
local block_until = -99.0
local HOLD = 0.55 -- seconds: Circle held that long closes everything and puts the phone away
local held_at: number? = nil -- since when Circle is held
local away: { at: number, try: number, frames: number, quick: boolean? }? = nil -- the phone is being put away
-- what "back" is called in the game's menus and on the phone; then the phone button itself
local CANCEL = { { 0x308588E6, 0x156F7119, 0x22A3B800 }, { 0x4CF871D0 } }
local letting_go = false -- closed with Circle: the phone gets the button back once it is let go
local told_until = -99.0
local hidden_until = -99.0
local tab, sel = 1, 1
local next_step = 0.0
local nudge, nudge_at = 0, -9.0 -- pressed on at the end of the row
local pressed = { left = -9.0, right = -9.0 } -- when a shoulder button was used last
local seen: { number } = {} -- the fish he looked at last, per rarity
local came_from, sel_at = 0, -99.0 -- the big fish slides in from the side he pressed
local told_hud = false
local broken = false -- an error while drawing
local drawn_at = -99.0 -- when the open page was last drawn with its pictures
local hud_frames = 0 -- frames drawn since the last tick: many of them mean the game is paused

local function page(): { any }
    local out = {}
    for _, s in SPECIES do
        if s.rarity == tab then
            table.insert(out, s)
        end
    end
    return out
end

local function close(why: string)
    if not open then
        return
    end
    open = false
    block_until, letting_go = clock + 0.3, true
    if phone then
        phone.overlay_set(TOKEN, false)
    end
    log(string.format("%s: closed (%s) after %.1f s", if page_of then page_of.id else "?", why, clock - opened_at))
end

-- Speed of the car or boat he sits in, in m/s (0 on foot or when the game doesn't say).
local function driving(): number
    local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not ped then
        return 0
    end
    local ok2, inside = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    if not ok2 or inside ~= true then
        return 0
    end
    local ok3, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
    return if ok3 and type(speed) == "number" and speed == speed then speed else 0
end

local function first_caught(r: number): number
    local i = 0
    for _, s in SPECIES do
        if s.rarity == r then
            i += 1
            if note_of(s.key) then
                return i
            end
        end
    end
    return 1
end

-- The fish caught last is the first thing to see
function Book.caught(k: string)
    Book.last = k
end

local function show(app: App)
    local why = K.busy()
    local speed = driving()
    if why or speed > 2 then
        if not why then
            told_until = clock + 3
        end
        phone.overlay_set(app.number, false) -- nothing opened: the phone goes on
        log(app.id .. ": not opened, " .. (why or "driving"))
        return
    end
    open, opened_at, page_of, held_at, away = true, clock, app, nil, nil
    app.opened()
    local ok, err = phone.overlay_set(TOKEN, true, app.id)
    log(app.id .. ": opened, overlay " .. (if ok then "ok" else tostring(err)))
end

-- the name on the phone's own screen
local ENGLISH: { [string]: string } = { patasnijak_fish_book = "Fish Book", patasnijak_fish_orders = "Fish Orders", patasnijak_fish_mine = "Basket", patasnijak_fish_gear = "Equipment" }
local function phone_name(app: App): string
    return if CJK then CJK.for_game(app.label(), ENGLISH[app.id] or "Fish Basket") else app.label()
end

local function add_icon(app: App, dt: number)
    if app.number ~= nil and app.shown_as ~= phone_name(app) then -- the game's language changed
        phone.app_remove(app.number)
        app.number, app.tries, app.wait = nil, 0, 0
    end
    if app.number ~= nil or (app.tries or 0) >= 20 then
        return
    end
    app.wait = (app.wait or 0) - dt
    if app.wait > 0 then
        return
    end
    app.wait = 1.0
    if type(vise.gameui) ~= "table" or type(vise.gameui.available) ~= "function" or not vise.gameui.available() then
        return
    end
    app.tries = (app.tries or 0) + 1
    phone = vise.gameui.phone
    if type(phone) ~= "table" or type(phone.app_add) ~= "function" then
        app.tries = 99
        log("this VISE has no phone apps")
        return
    end
    if not app.key then
        local key, err = vise.gameui.picture_load(PIC .. app.icon .. ".png", app.id)
        if not key then
            log(app.id .. ": icon not loaded yet: " .. tostring(err))
            return
        end
        app.key = key
    end
    app.shown_as = phone_name(app)
    local id, err = phone.app_add(app.id, app.shown_as, app.key)
    if type(id) == "number" then
        app.number = id
        log(string.format("%s: on the phone, id %d (%s)", app.id, id, tostring(err or "ok")))
    else
        log(app.id .. ": not on the phone: " .. tostring(err))
    end
end

local pad = vise.input.pad_is_down
local hit = vise.input.pad_just_pressed
local typed = vise.input.just_pressed

local COLUMNS = 6 -- fish in a row
local STEP = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, -1 }, DOWN = { 0, 1 } }

local function input()
    if hit("START") or typed("ESC") then
        hidden_until = clock + 0.5 -- the pause menu: the page waits (the clock stands still) and comes back
        return
    end
    if (hit("B") or typed("BACKSPACE")) and clock - opened_at > 0.3 then
        held_at = clock
        local back = page_of and (page_of :: any).back
        if not (back and back()) then
            close("back")
        end
        return
    end
    local app = page_of
    if app then
        app.input(hit, typed)
    end
end

local function book_input()
    if next(K.notes()) == nil then
        return
    end
    local list = page()
    local side = (if hit("R1") or typed("E") then 1 else 0) - (if hit("L1") or typed("Q") then 1 else 0)
    if side ~= 0 then
        tab = (tab - 1 + side) % #TAB + 1
        sel, came_from, sel_at = seen[tab] or first_caught(tab), side, clock
        next_step = 0
        if side > 0 then
            pressed.right = clock
        else
            pressed.left = clock
        end
        return
    end
    -- D-pad: from fish to fish, in all four directions; held it goes on by itself
    local dx, dy, fresh = 0, 0, false
    for name, way in STEP do
        if pad("DPAD_" .. name) or vise.input.is_down(name) then
            dx += way[1]
            dy += way[2]
        end
        fresh = fresh or hit("DPAD_" .. name) or typed(name)
    end
    if dx == 0 and dy == 0 then
        next_step = 0
    elseif fresh or (next_step > 0 and clock >= next_step) then
        next_step = clock + (if fresh then 0.4 else 0.14)
        local to = sel
        if dx ~= 0 then
            to = math.clamp(sel + dx, 1, #list)
        elseif dy < 0 and sel > COLUMNS then
            to = sel - COLUMNS
        elseif dy > 0 and (sel - 1) // COLUMNS < (#list - 1) // COLUMNS then
            to = math.min(sel + COLUMNS, #list) -- (the last row may be shorter)
        end
        if to ~= sel then
            sel, came_from, sel_at = to, if to > sel then 1 else -1, clock
            seen[tab] = sel
        elseif fresh and dx ~= 0 then
            nudge, nudge_at = dx, clock
        end
    end
end

-- VISE counts the presses on our icons. Should one get lost (seen after a cold start), it is noticed here:
-- our icon has the focus and the button goes down, but nothing arrives.
local press: { app: App, at: number }? = nil
local told_focus = 0
local function own_press()
    local a = hit("A") or typed("ENTER")
    if a and phone.is_open() and phone.screen_state then
        local state = phone.screen_state()
        local mine: App? = nil
        for _, app in apps do
            if state and app.number ~= nil and state.focused_app_id == app.number then
                mine = app
            end
        end
        if mine then
            press = press or { app = mine, at = clock }
        elseif told_focus < 6 then
            told_focus += 1
            log(string.format("phone: pressed elsewhere (%s, slot %s, id %s)", tostring(state and state.focused_app_kind),
                tostring(state and state.focused_slot), tostring(state and state.focused_app_id)))
        end
    end
    local p = press
    if p and clock - p.at > 0.35 then
        press = nil
        if phone.is_open() then
            log(p.app.id .. ": the press did not arrive, opened by the mod itself")
            show(p.app)
        end
    end
end

-- Circle held: the app closes, and once he lets go the game gets a press of its own "back" for the phone
local function put_away()
    if held_at then
        if not (pad("B") or vise.input.is_down("BACKSPACE")) then
            held_at = nil
        elseif clock - (held_at :: number) >= HOLD then
            held_at = nil
            close("held")
            away = { at = clock, try = 1, frames = 0 }
        end
    end
    local a = away
    if not a then
        return
    elseif not phone.is_open() then
        away = nil
        log(string.format("phone put away (%s)", if a.frames == 0 then "by itself" else "way " .. a.try))
    elseif letting_go or pad("B") or vise.input.is_down("BACKSPACE") then
        a.at = clock
    elseif clock - a.at > 0.8 then -- it didn't listen: the other way, then never mind
        a.at, a.try, a.frames = clock, a.try + 1, 0
        if a.try > #CANCEL then
            away = nil
            log("phone: could not be put away")
        end
    elseif (a.quick or clock - a.at > 0.1) and a.frames < 3 then
        a.frames += 1
        for _, control in CANCEL[a.try] do
            call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, control, 1.0)
        end
    end
end

Book.no_pause = -9.0
function Book.tick(dt: number)
    clock += dt
    hud_frames = 0
    if Book.orders then
        Book.orders.tick(dt)
    end
    for _, app in apps do
        add_icon(app, dt)
        if app.number ~= nil then
            local presses = phone.app_poll(app.number)
            if type(presses) == "number" and presses > 0 then
                press = nil
                if not open and not Book.taking then
                    show(app)
                end
            end
        end
    end
    if type(phone) == "table" and type(phone.is_open) == "function" and not open and not letting_go and not Book.taking then -- (no phone in VISE: no apps, nothing to press)
        own_press()
    end
    if type(phone) == "table" and type(phone.is_open) == "function" then
        put_away()
    end
    if Book.gear_tick then
        Book.gear_tick()
    end
    if Book.mine_tick then
        Book.mine_tick()
    end
    if letting_go and Book.taking and (pad("A") or vise.input.is_down("ENTER")) then
        block_until = clock + 0.05 -- the press that chose something must not reach the phone, it would open the app again
    end
    if letting_go and clock >= block_until and not pad("B") then
        letting_go = false
    end
    if open or letting_go then
        for _, control in BLOCK do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, true)
        end
        for _, control in game_buttons do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, true)
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 2, control, true)
        end
    end
    if clock < Book.no_pause then -- a new key is being pressed: P or M would open the pause menu
        for _, name in { "INPUT_FRONTEND_PAUSE", "INPUT_FRONTEND_PAUSE_ALTERNATE" } do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, vise.joaat(name), true)
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 2, vise.joaat(name), true)
        end
    end
    if not open then
        return
    end
    if not phone.is_open() then
        close("phone put away")
        return
    end
    if driving() > 4 then
        told_until = clock + 3
        close("driving off")
        return
    end
    if clock - math.max(opened_at, drawn_at, hidden_until) > 2 then
        close(if broken then "an error" else "nothing is drawn, frame generation?")
        K.later(say(if broken then "mixed" else "no_pics"))
        broken = false
        return
    end
    input()
end

function Book.is_open(): boolean
    return open or letting_go
end

-- ---------------------------------------------------------------------------
-- Drawing: an angler's diary, 1500 x 860 units big, its picture is book_open.png
-- ---------------------------------------------------------------------------

local OX, OY, U = 0.0, 0.0, 1.0 -- its top left corner and the size of one unit, in pixels
local INK, FADED, RED = { 0.23, 0.15, 0.09 }, { 0.36, 0.27, 0.19 }, { 0.66, 0.23, 0.14 }
-- the four handwritings: line height and height above the baseline, for a size of 1
-- (cn = how big a Chinese character is beside them)
local HAND = { file = PIC .. "book_hand.ttf", tall = 1.26, up = 0.96, cn = 0.88 }
local NOTE = { file = PIC .. "book_note.ttf", tall = 1.594, up = 1.063, cn = 1.0 }
local BOLD = { file = PIC .. "book_bold.ttf", tall = 1.594, up = 1.063, cn = 1.0 }
local TYPE = { file = PIC .. "book_type.ttf", tall = 1.0, up = 0.703, cn = 1.0 }

local function image(file: string, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    ui.draw_image(PIC .. file .. ".png", OX + x * U, OY + y * U, w * U, h * U, r, g, b, a)
end

-- VISE holds 32 fonts for all mods together, and every size counts as one: only the steps of a
-- ladder are used (each 20 % bigger than the last one), whatever size is asked for.
local STEP = math.log(1.2)
local function rung(px: number, down: boolean?): number
    local i = math.log(math.clamp(px, 8, 128) / 12) / STEP
    return math.min(math.floor(12 * math.exp((if down then math.floor(i + 0.02) else math.floor(i + 0.5)) * STEP) + 0.5), 128)
end
local loaded: { [string]: { [number]: number } } = {}
local function font_of(style: any, size: number): (number?, number)
    local px = rung(size * U * style.tall)
    local mine = loaded[style.file] or {}
    loaded[style.file] = mine
    -- (VISE looks for the file on the disk each time it is asked: with every text of a page that took 20 ms a picture)
    local asked = style.asked or {}
    style.asked = asked
    if mine[px] and clock - asked[px] < 5 then
        return mine[px], px
    end
    local font = ui.load_font(style.file, px)
    if font then
        mine[px], asked[px] = font, clock
        return font, px
    end
    -- all 32 taken (by other mods): the nearest size there is, better than no text at all
    local best: number?, off = nil, math.huge
    for file, sizes in loaded do
        for have, id in sizes do
            local far = math.abs(have - px) + (if file == style.file then 0 else 1000) -- (another handwriting only if this one has none)
            if far < off then
                best, off, font = have, far, id
            end
        end
    end
    return font, best or px
end

-- (in units, not in pixels)
local function width(s: string, size: number, style: any): number
    local font = font_of(style, size)
    if font and CJK and CJK.on and CJK.has(s) then
        return CJK.wide(s, size * U * style.cn, function(t: string): number
            return (ui.measure_text(t, font))
        end) / U
    end
    return if font then (ui.measure_text(s, font)) / U else 0
end

-- One line of text, y = the line it stands on; align 0 left, 1 centre, 2 right
local function text(x: number, y: number, s: string, size: number, style: any, ink: { number }, a: number, align: number?)
    local font, px = font_of(style, size)
    if not font then
        return
    end
    if align then
        x -= width(s, size, style) * (if align == 2 then 1 else align / 2)
    end
    local left, top = math.floor(OX + x * U + 0.5), math.floor(OY + y * U - px / style.tall * style.up + 0.5)
    if CJK and CJK.on and CJK.has(s) then
        CJK.write(ui, s, left, OY + y * U, size * U * style.cn, ink[1], ink[2], ink[3], a, style == BOLD, function(t: string): number
            return (ui.measure_text(t, font))
        end, function(t: string, at: number)
            ui.draw_text(math.floor(at + 0.5), top, t, ink[1], ink[2], ink[3], a, font)
        end)
        return
    end
    ui.draw_text(left, top, s, ink[1], ink[2], ink[3], a, font)
end

-- The size that makes it fit
local function fit(s: string, size: number, style: any, wide: number): number
    local w = width(s, size, style)
    if w <= wide then
        return size
    end
    if CJK and CJK.on and CJK.has(s) then
        return size * wide / w * 0.99
    end
    local _, px = font_of(style, size)
    return rung(px * wide / w, true) / (U * style.tall) -- (down to the next step, so that it does fit)
end

-- Breaks a text into lines of this width; kept until the text or the size changes.
local wrapped: { [string]: { string } } = {}
local function lines(s: string, size: number, style: any, wide: number): { string }
    local id = string.format("%s|%d|%d|%.3f", s, size, wide, U)
    if wrapped[id] then
        return wrapped[id]
    end
    if width("Fish", size, style) <= 0 then
        return {} -- the font isn't there yet
    end
    if CJK and CJK.on and CJK.has(s) then
        wrapped[id] = CJK.lines(s, function(t: string): boolean
            return width(t, size, style) <= wide
        end)
        return wrapped[id]
    end
    local out, row = {}, ""
    for word in string.gmatch(s, "%S+") do
        local more = if row == "" then word else row .. " " .. word
        if row ~= "" and width(more, size, style) > wide then
            table.insert(out, row)
            row = word
        else
            row = more
        end
    end
    table.insert(out, row)
    wrapped[id] = out
    return out
end

local show_pad = false -- the controller's buttons, also while he uses the keyboard
local function pad_kind(): string
    if not K.pad() and not show_pad then
        return "keys"
    end
    return if K.xbox() then "xbox" else "ps"
end

-- A button with its letters on it, x = its middle
local function key(x: number, y: number, s: string, ink: { number }, at: number): number
    local w = math.max(width(s, 17, TYPE) + 18, 34)
    local lit = 1 - math.clamp((clock - at) / 0.35, 0, 1)
    if lit > 0 then
        ui.draw_rect(OX + (x - w / 2) * U, OY + (y - 17) * U, w * U, 34 * U, ink[1], ink[2], ink[3], lit * 0.35, 17 * U)
    end
    ui.draw_rect_outline(OX + (x - w / 2) * U, OY + (y - 17) * U, w * U, 34 * U, ink[1], ink[2], ink[3], 0.85, 17 * U, math.max(1, 2 * U))
    text(x, y + 6, s, 17, TYPE, ink, 0.95, 1)
    return w
end

-- Something dark behind the light buttons at the bottom of a page, so that they can be read on any board
local function draw_plate(from: number, to: number, y: number)
    ui.draw_rect(OX + from * U, OY + (y - 24) * U, (to - from) * U, 48 * U, 0.13, 0.07, 0.03, 0.62, 10 * U)
end
-- What button A, X or Y is called
local function button_name(kind: string, which: string): string
    return if kind == "xbox" then which elseif which == "A" then "Enter" elseif which == "X" then "T" else "X" -- (not M: that is the game's own map and pause)
end
-- Button A (or Y) and what it does, starting at x. The next one: 34 further than what comes back
local function draw_button(x: number, y: number, which: string, label: string, ink: { number }): number
    local kind = pad_kind()
    local w = if kind == "ps" then 36 else math.max(width(button_name(kind, which), 17, TYPE) + 18, 34)
    if ink[1] > 0.6 then
        draw_plate(x - 10, x + w + 24 + width(label, 25, BOLD), y)
    end
    local green = if ink[1] > 0.6 then { 0.45, 0.88, 0.70 } else { 0.13, 0.48, 0.38 }
    local blue = if ink[1] > 0.6 then { 0.62, 0.80, 1 } else { 0.18, 0.37, 0.66 }
    if kind == "ps" then
        local mx, my, thick = OX + (x + 18) * U, OY + y * U, math.max(1.5, 2.8 * U)
        ui.draw_rect_outline(OX + x * U, OY + (y - 18) * U, 36 * U, 36 * U, ink[1], ink[2], ink[3], 0.9, 18 * U, math.max(1, 2 * U))
        local r = 7 * U
        if which == "X" then
            ui.draw_rect_outline(mx - r * 0.95, my - r * 0.95, r * 1.9, r * 1.9, 0.86, 0.45, 0.66, 1, 0, thick)
        elseif which == "A" then
            ui.draw_line(mx - r, my - r, mx + r, my + r, blue[1], blue[2], blue[3], 1, thick)
            ui.draw_line(mx - r, my + r, mx + r, my - r, blue[1], blue[2], blue[3], 1, thick)
        elseif which == "B" then
            ui.draw_rect_outline(mx - r, my - r, r * 2, r * 2, RED[1], RED[2], RED[3], 1, r, thick)
        else
            ui.draw_line(mx, my - r * 1.2, mx + r * 1.15, my + r * 0.8, green[1], green[2], green[3], 1, thick)
            ui.draw_line(mx + r * 1.15, my + r * 0.8, mx - r * 1.15, my + r * 0.8, green[1], green[2], green[3], 1, thick)
            ui.draw_line(mx - r * 1.15, my + r * 0.8, mx, my - r * 1.2, green[1], green[2], green[3], 1, thick)
        end
    else
        key(x + w / 2, y, button_name(kind, which), ink, -9)
    end
    text(x + w + 10, y + 8, label, 25, BOLD, ink, 1)
    return x + w + 10 + width(label, 25, BOLD)
end

-- "Close", with the button that does it, ending at x
local function draw_close(x: number, y: number, ink: { number }?, other: string?)
    local col, dot = ink or FADED, ink or RED
    local label, kind = other or say(if home and home.sub then "back" else "close"), pad_kind()
    local lx = x - width(label, 21, TYPE)
    if ink then
        draw_plate(lx - (if kind == "ps" then 53 else 20 + math.max(width(if kind == "xbox" then "B" else "Backspace", 17, TYPE) + 18, 34)), x + 14, y)
    end
    text(lx, y + 7, label, 21, TYPE, col, 1)
    if kind == "ps" then
        local bx = lx - 27
        ui.draw_rect_outline(OX + (bx - 16) * U, OY + (y - 16) * U, 32 * U, 32 * U, col[1], col[2], col[3], 0.9, 16 * U, math.max(1, 2 * U))
        ui.draw_rect_outline(OX + (bx - 7) * U, OY + (y - 7) * U, 14 * U, 14 * U, dot[1], dot[2], dot[3], 1, 7 * U, math.max(1.5, 2.6 * U))
    else
        local s = if kind == "xbox" then "B" else "Backspace"
        key(lx - 10 - math.max(width(s, 17, TYPE) + 18, 34) / 2, y, s, col, -9)
    end
end

-- Where it was: "At Key Lento", or how far from the next place
local function where(n: Note): string?
    local x, y = n.x, n.y
    if x == nil or y == nil then
        return nil
    end
    local best, best_d = "", math.huge
    for _, p in PLACES do
        local d = math.sqrt((p[2] - x) ^ 2 + (p[3] - y) ^ 2)
        if d < best_d then
            best, best_d = p[1], d
        end
    end
    if best_d < 700 then
        return if CJK and CJK.on then CJK.place[best] or best else best
    end
    local far = if K.unit() == "lb" then string.format("%.1f mi", best_d / 1609) else string.format("%.1f km", best_d / 1000)
    if K.lang() == "de" or K.lang() == "es" then
        far = (string.gsub(far, "%.", ","))
    end
    if CJK and CJK.on then
        far = string.gsub(string.gsub(far, " mi", " 英里"), " km", " 公里")
        best = CJK.place[best] or best
    end
    return say("from", far, best)
end

local PHOTO_X, PHOTO_Y = 92, 124 -- the photo on the left page
local RIGHT = 812 -- where the text of the right page starts

local function draw_photo(key_of: string, known: boolean, shift: number, a: number, caption: string)
    image("book_photo", PHOTO_X, PHOTO_Y, 580, 430, 1, 1, 1, 1)
    ui.push_clip_rect(OX + (PHOTO_X + 50) * U, OY + (PHOTO_Y + 62) * U, 480 * U, 268 * U)
    local x, y = PHOTO_X + 64 + shift, PHOTO_Y + 84
    if known then
        image("book_" .. key_of, x + 8, y + 16, 452, 226, 0, 0.08, 0.14, 0.32 * a)
        image("book_" .. key_of, x, y, 452, 226, 1, 1, 1, a)
    else
        image("book_" .. key_of, x, y, 452, 226, 0, 0.10, 0.16, 0.42 * a)
    end
    ui.pop_clip_rect()
    if caption ~= "" then
        text(PHOTO_X + 290, PHOTO_Y + 374, caption, fit(caption, 25, NOTE, 470), NOTE, INK, 1, 1)
    end
end

local function draw_book()
    local notes = K.notes()
    local empty = next(notes) == nil
    local kind = pad_kind()
    local got, have, all = 0, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
    local number = 0 -- the fish's number in the whole book
    local list = page()
    local s = list[sel]
    for i, e in SPECIES do
        all[e.rarity] += 1
        if e == s then
            number = i
        end
        if notes[e.key] then
            got += 1
            have[e.rarity] += 1
        end
    end

    -- the tabs look out from behind the book, the open one further
    if not empty then
        for i = 1, #TAB do
            local on = i == tab
            local x, y, c = 124 + (i - 1) * 232, if on then 2 else 14, TAB[i]
            local k = if on then 1 else 0.8
            image("book_tab", x, y, 230, 90, c[1] * k, c[2] * k, c[3] * k, 1)
            local name = K.rarity(i)
            local size = fit(name, 23, TYPE, 180)
            text(x + 115, y + 39, name, size, TYPE, { 1, 1, 1 }, if on then 1 else 0.85, 1)
        end
        key(92, 38, if kind == "ps" then "L1" elseif kind == "xbox" then "LB" else "Q", { 1, 1, 1 }, pressed.left)
        key(1084, 38, if kind == "ps" then "R1" elseif kind == "xbox" then "RB" else "E", { 1, 1, 1 }, pressed.right)
    end
    image("book_open", 0, 0, 1500, 860, 1, 1, 1, 1)

    if empty then
        draw_photo("snook", false, 0, 1, "?")
        text(124, 628, say("app"), 78, HAND, INK, 1)
        text(RIGHT, 190, say("empty"), fit(say("empty"), 56, HAND, 520), HAND, INK, 1)
        for i, row in lines(say("empty_more"), 27, NOTE, 510) do
            text(RIGHT, 210 + i * 40, row, 27, NOTE, INK, 1)
        end
        draw_close(1340, 772)
        return
    end
    if not s then
        return
    end
    local n: Note? = notes[s.key]

    -- left page: the photo, a stamp, the name
    text(124, 122, say("number", number, #SPECIES), 20, TYPE, FADED, 1)
    text(690, 122, if got == #SPECIES then say("count_all", got) else say("count", got), 20, TYPE, FADED, 1, 2)
    local caption = say("unknown")
    if n then
        local bits = {}
        local place = where(n)
        if place then
            table.insert(bits, place)
        end
        if n.hour then
            table.insert(bits, say("hour", n.hour))
        end
        if n.how then
            table.insert(bits, say(if n.how == "h" then "harpoon" else "rod"))
        end
        caption = if #bits > 0 then table.concat(bits, ", ") else say("before")
    end
    local t = math.clamp((clock - sel_at) / 0.22, 0, 1)
    local rest = (1 - t) * (1 - t) * (1 - t)
    draw_photo(s.key, n ~= nil, came_from * rest * 90 + nudge * math.sin(math.clamp((clock - nudge_at) / 0.2, 0, 1) * math.pi) * 14,
        1 - rest * 0.8, caption)
    image(string.format("book_stamp_%s_%d", K.lang(), s.rarity), 438, 118, 300, 120, 1, 1, 1, 1)

    local facts = FACT[s.key][K.lang()] or FACT[s.key].en
    local name = if n then K.name(s) else "?"
    text(124, 626, name, fit(name, 78, HAND, 566), HAND, INK, 1)
    text(126, 668, facts[1], fit(facts[1], 21, TYPE, 560), TYPE, FADED, 1)
    if n then
        text(126, 698, facts[2], 21, TYPE, FADED, 1)
        text(126, 750, (if n.n == 1 then say("once") else say("times", n.n)) .. (if n.trophy then say("trophy") else ""), 26, BOLD, INK, 1)
    end

    -- right page: what there is to know, the record, and all fish of this rarity
    text(RIGHT, 150, say(if n then "did_you_know" else "look_here"), 52, HAND, INK, 1)
    for i, row in lines(if n then facts[3] else facts[1] .. ". " .. say("unknown_more"), 25, NOTE, 520) do
        text(RIGHT, 156 + i * 36, row, 25, NOTE, INK, 1)
    end
    if n then
        local best = say("record", K.kg(n.best))
        text(RIGHT, 372, best, fit(best, 52, HAND, 516), HAND, INK, 1)
        image("book_ruler", RIGHT - 8, 400, 530, 56, 1, 1, 1, 1)
        local at = math.clamp((n.best / 1000 - s.min) / math.max(s.max - s.min, 0.001), 0, 1)
        local mx = OX + (RIGHT + 514 * at) * U -- a little red arrow on the ruler
        for i = 0, 23 do
            local half = (24 - i) * 0.47 * U
            ui.draw_rect(mx - half, OY + (385 + i * 0.75) * U, half * 2, 0.75 * U + 0.5, RED[1], RED[2], RED[3], 1, 0)
        end
        text(RIGHT, 474, K.kg(s.min * 1000), 19, TYPE, FADED, 1)
        text(RIGHT + 514, 474, K.kg(s.max * 1000), 19, TYPE, FADED, 1, 2)
    end
    text(RIGHT, 542, say("page", K.rarity(tab), have[tab], all[tab]), 44, HAND, INK, 1)
    for i, e in list do
        local x, y = RIGHT - 4 + (i - 1) % COLUMNS * 88, 560 + (i - 1) // COLUMNS * 58
        if i == sel then
            ui.draw_rect(OX + x * U, OY + y * U, 86 * U, 54 * U, 1, 1, 1, 0.55, 6 * U)
            ui.draw_rect_outline(OX + x * U, OY + y * U, 86 * U, 54 * U, RED[1], RED[2], RED[3], 1, 6 * U, math.max(1.5, 2.4 * U))
        end
        if notes[e.key] then
            image(e.key, x + 3, y + 7, 80, 40, 1, 1, 1, 1)
        else
            image(e.key, x + 3, y + 7, 80, 40, INK[1], INK[2], INK[3], 0.28)
        end
    end
    draw_close(1340, 772)
end

-- Can VISE draw pictures now? Next to frame generation it draws nothing, or (from 1.2) only plain boxes and text.
local function pictures(): boolean
    return ui.draw_image(PIC .. "order_star.png", -20, -20, 4, 4, 1, 1, 1, 0) ~= false
end

local function draw()
    local sw, sh = ui.viewport_size()
    local app = page_of
    if sw <= 0 or sh <= 0 or not app or not pictures() then
        return
    end
    U = math.min(sh * SIZE / 860, sw * 0.96 / 1500)
    OX, OY = math.floor((sw - 1500 * U) / 2), math.floor((sh - 860 * U) / 2)
    ui.draw_rect(0, 0, sw, sh, 0, 0, 0, 0.35, 0)
    local ok, err = pcall(app.draw)
    if ok then
        drawn_at = clock
    elseif not broken then -- (files of different days: the page says so, it isn't the frame generation then)
        broken = true
        log(app.id .. ": can't be drawn: " .. string.sub(tostring(err), 1, 200))
    end
end

pcall(ui.on_hud, function()
    hud_frames += 1
    if open and hud_frames < 30 and clock >= hidden_until then
        draw()
    elseif clock < told_until and hud_frames < 30 then
        local vw, vh = ui.viewport_size()
        U = vh / 1000
        OX, OY = vw / 2, vh * 0.12
        local w = width(say("stop_first"), 28, BOLD) + 60
        ui.draw_rect(OX - w / 2 * U, OY, w * U, 60 * U, 0.94, 0.89, 0.77, 0.96, 8 * U)
        text(0, 40, say("stop_first"), 28, BOLD, INK, 1, 1)
    elseif not open and Book.orders and hud_frames < 30 and clock >= hidden_until then
        local w, h = ui.viewport_size()
        if w > 0 and h > 0 and pictures() then
            local ok, err = pcall(Book.orders.hud, w, h)
            if not ok and not told_hud then
                told_hud = true
                log("the notes can't be drawn: " .. string.sub(tostring(err), 1, 200))
            end
        end
    end
end)

function Book.stop()
    if phone then
        phone.overlay_set(TOKEN, false)
        for _, app in apps do
            if app.number then
                phone.app_remove(app.number)
            end
        end
    end
end

if K.show_book then
    table.insert(apps, {
        id = "patasnijak_fish_book", icon = "book_icon", draw = draw_book, input = book_input,
        label = function() return say("app") end,
        opened = function()
            local last = Book.last
            if last then
                Book.last = nil
                for _, s in SPECIES do
                    if s.key == last then
                        tab = s.rarity
                    end
                end
                for i, s in page() do
                    if s.key == last then
                        seen[tab] = i
                    end
                end
            end
            sel = seen[tab] or first_caught(tab)
            came_from, sel_at = 0, clock
        end,
    } :: any)
end
if K.orders then
    Book.orders = K.orders.start(K, {
        image = image, text = text, width = width, fit = fit, lines = lines, close = draw_close, button = draw_button,
        HAND = HAND, NOTE = NOTE, BOLD = BOLD, TYPE = TYPE, INK = INK, FADED = FADED, RED = RED,
        box = function(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, round: number)
            ui.draw_rect(OX + x * U, OY + y * U, w * U, h * U, r, g, b, a, round * U)
        end,
        place = function(x: number, y: number, unit: number)
            OX, OY, U = math.floor(x), math.floor(y), unit
        end,
        clip = function(x: number, y: number, w: number, h: number)
            ui.push_clip_rect(OX + x * U, OY + y * U, w * U, h * U)
        end,
        unclip = ui.pop_clip_rect,
        dot = function(x: number, y: number, r: number, c: { number }, a: number)
            ui.draw_rect(OX + (x - r) * U, OY + (y - r) * U, 2 * r * U, 2 * r * U, c[1], c[2], c[3], a, r * U)
        end,
        ring = function(x: number, y: number, r: number, c: { number }, a: number)
            ui.draw_rect_outline(OX + (x - r) * U, OY + (y - r) * U, 2 * r * U, 2 * r * U, c[1], c[2], c[3], a, r * U, math.max(1, 2.4 * U))
        end,
        cross = function(x: number, y: number, r: number, c: { number }, thick: number)
            local mx, my, k = OX + x * U, OY + y * U, r * U
            ui.draw_line(mx - k, my - k, mx + k, my + k, c[1], c[2], c[3], 1, thick * U)
            ui.draw_line(mx - k, my + k, mx + k, my - k, c[1], c[2], c[3], 1, thick * U)
        end,
        line = function(x: number, y: number, x2: number, y2: number, c: { number }, thick: number)
            ui.draw_line(OX + x * U, OY + y * U, OX + x2 * U, OY + y2 * U, c[1], c[2], c[3], 1, thick * U)
        end,
        kind = pad_kind,
        -- a button with letters, x = its left side; gives back how wide it is
        cap = function(x: number, y: number, s: string, ink: { number }): number
            local w = math.max(width(s, 17, TYPE) + 18, 34)
            return key(x + w / 2, y, s, ink, -9)
        end,
        -- the D-pad with one direction filled in, x = its left side
        dpad = function(x: number, y: number, way: string, ink: { number }): number
            for id, d in { L = { -1, 0 }, R = { 1, 0 }, U = { 0, -1 }, D = { 0, 1 } } do
                local bx, by = OX + (x + 18 + d[1] * 12 - 5.5) * U, OY + (y + d[2] * 12 - 5.5) * U
                if id == way then
                    ui.draw_rect(bx, by, 11 * U, 11 * U, ink[1], ink[2], ink[3], 1, 2 * U)
                else
                    ui.draw_rect_outline(bx, by, 11 * U, 11 * U, ink[1], ink[2], ink[3], 0.5, 2 * U, math.max(1, 1.6 * U))
                end
            end
            return 36
        end,
        -- L1 (-1) or R1 (1), gives back how wide it is
        side = function(x: number, y: number, way: number, ink: { number }, at: number): number
            local kind = pad_kind()
            local s = if kind == "ps" then (if way < 0 then "L1" else "R1") elseif kind == "xbox" then (if way < 0 then "LB" else "RB") elseif way < 0 then "Q" else "E"
            return key(x, y, s, ink, at)
        end,
        -- a small arrow head pointing left (-1) or right (1)
        arrow = function(x: number, y: number, way: number)
            for i = 0, 27 do
                local half = (28 - i) * 0.9 * U
                ui.draw_rect(OX + (x + way * i * 0.8) * U, OY + y * U - half, 0.8 * U + 0.5, half * 2, 1, 0.95, 0.84, 0.95, 0)
            end
        end,
    })
    table.insert(apps, Book.orders)
end

-- The third page: the rod and the harpoon, to be taken at any time. They are only ever asked for in the
-- two ways in which the game never swaps or drops a weapon he carries.
if K.show_gear then
    type Tool = { id: string, hash: number, sign: number }
    local TOOLS: { Tool } = { { id = "rod", hash = 0xCCCA787D, sign = 417 }, { id = "harpoon", hash = 0x9C7767FE, sign = 1085 } }
    local SPEARS = 10 -- the most he can carry
    -- where everything lies on the page: x, y, width, height
    local AT: { [string]: { number } } = {
        board = { 17.4, 13.3, 1465.2, 857.0 }, ring = { 549.3, 63.8, 409.6, 470.4 }, sign = { 463.3, 1.5, 573.3, 121.5 },
        tag_1 = { 186.3, 584.4, 462.2, 159.3 }, tag_2 = { 853.7, 584.4, 462.2, 158.5 },
        tagglow_1 = { 175.7, 562.9, 482.9, 180.0 }, tagglow_2 = { 842.9, 562.9, 484.3, 180.0 },
        rod = { 160.3, 338.1, 621.3, 275.7 }, rodglow = { 122.6, 299.4, 676.6, 325.0 },
        harpoon = { 837.7, 352.5, 547.4, 237.8 }, harpoonglow = { 807.0, 321.1, 591.4, 277.1 }, oars = { -140.3, 36.5, 261.8, 856.1 },
    }
    local roped, roped_at = 1, -9.0 -- 1 = the harpoon is drawn with its rope
    local LIGHT = { 1, 0.95, 0.84 }
    local at, at_time = 1, -9.0
    local why: string?, why_at = nil, -9.0 -- what is in the way, shown for a moment
    type Take = { tool: Tool, since: number, way: number?, asked: number, drawn: number?, next: number, held: number?, new: boolean, gone: number? }
    local take: Take? = nil

    local function me(): string?
        local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
        return if ok and ped and vise.native.handle_valid(ped) then ped else nil
    end
    local function has(ped: string, tool: Tool): boolean
        local ok, got = call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, tool.hash, 0, false)
        return ok and got == true
    end
    local function holds(ped: string, tool: Tool): boolean
        local ok, w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
        return ok and w == tool.hash
    end
    local function spears(ped: string): (number?, number?)
        local ok, kind = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", ped, TOOLS[2].hash)
        if not ok or type(kind) ~= "number" or kind == 0 then
            return nil, nil
        end
        local okn, n = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", ped, kind)
        return if okn and type(n) == "number" then n else nil, kind
    end
    local function ask(ped: string, t: Take, way: number)
        local ok, answer = call("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32,i32->i32", ped, t.tool.hash, 1, way)
        log(string.format("gear: %s asked for, way %d: %s", t.tool.id, way, string.sub(tostring(answer), 1, 120)))
        t.way, t.asked, t.new = way, clock, true
    end
    -- nil = it can be taken now, else the reason
    local function hindered(ped: string, tool: Tool): string?
        local okc, inside = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
        if okc and inside == true then
            return "gear_car"
        elseif K.carries() then
            return "gear_cooler"
        end
        if tool.id == "rod" then
            local oks, swims = call("PED::IS_PED_SWIMMING", "h->b", ped)
            if oks and swims == true then
                return "gear_water"
            end
        end
        return nil
    end

    -- The phone goes away, and at the same time he is given what he hasn't got. Nothing waits longer than it must.
    local seen: any, seen_at = {}, -9.0 -- what he holds, and how many spears: for the drawing
    Book.gear_tick = function()
        if type(phone) == "table" and type(phone.is_open) == "function" and phone.is_open() and clock - seen_at > 0.2 then
            local ped = me()
            seen, seen_at = {}, clock
            for _, tool in TOOLS do
                seen[tool.id] = ped ~= nil and holds(ped, tool)
            end
            seen.spears = if ped and has(ped, TOOLS[2]) then (spears(ped)) else nil
        end
        local t = take
        Book.taking = t ~= nil
        if not t then
            return
        end
        local ped = me()
        if not ped then
            take = nil
            return
        end
        local tool = t.tool
        if t.gone == nil then -- first the phone (with something in his hands he would keep it)
            if type(phone) == "table" and type(phone.is_open) == "function" and phone.is_open() then
                if clock - t.since > 5 then
                    take = nil
                    log("gear: " .. tool.id .. ": the phone stayed open")
                end
                return
            end
            t.gone = clock
        end
        if not has(ped, tool) then
            if t.way == nil then
                ask(ped, t, 0)
            elseif t.way == 0 and clock - t.asked > 1.2 then
                ask(ped, t, 3)
            elseif t.way == 3 and clock - t.asked > 4.5 then
                take = nil
                log("gear: " .. tool.id .. ": the game gave nothing")
                K.later(say("gear_no_room"))
            end
            return
        end
        if t.drawn == nil then
            t.drawn, t.next = clock, clock
            if tool.id == "harpoon" then
                local n, kind = spears(ped)
                if kind and (t.new or n == 0) and (n or 0) < SPEARS then
                    call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", ped, kind, SPEARS, 0)
                end
            end
        end
        if holds(ped, tool) then
            t.held = t.held or clock
            if clock - (t.held :: number) > 0.5 then -- (the game leaves it there)
                take = nil
                log(string.format("gear: %s in his hands%s, %.2f s after the press, phone gone after %.2f s", tool.id, if t.new then " (new)" else "",
                    (t.held :: number) - t.since, (t.gone :: number) - t.since))
            end
            return
        end
        t.held = nil
        if clock - (t.drawn :: number) > 2.5 then
            take = nil
            log("gear: " .. tool.id .. ": not into his hands here")
            K.later(say("gear_not_here"))
        elseif clock >= t.next then
            t.next = clock + 0.12
            call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", ped, tool.hash, true, 0, false, false, 4)
        end
    end

    table.insert(apps, {
        id = "patasnijak_fish_gear", icon = "home_gear",
        label = function() return say("gear") end,
        opened = function()
            at_time, why = clock, nil
        end,
        input = function(h: any, t: any)
            local way = (if h("DPAD_RIGHT") or t("RIGHT") or h("R1") or t("E") then 1 else 0) - (if h("DPAD_LEFT") or t("LEFT") or h("L1") or t("Q") then 1 else 0)
            local to = math.clamp(at + way, 1, #TOOLS)
            if to ~= at then
                at, at_time, why = to, clock, nil
            elseif h("Y") or t("X") then
                if K.rope(true) and at ~= 2 then
                    at, at_time, why = 2, clock, nil -- (it is about the harpoon)
                end
            elseif h("A") or t("ENTER") then
                local ped = me()
                if not ped then
                    return
                end
                why, why_at = hindered(ped, TOOLS[at]), clock
                if why then
                    log("gear: " .. TOOLS[at].id .. " not now, " .. why)
                    return
                end
                take = { tool = TOOLS[at], since = clock, asked = clock, next = clock, new = false }
                Book.taking = true
                close("taking the " .. TOOLS[at].id)
                held_at, away = nil, { at = clock, try = 1, frames = 0, quick = true }
                block_until = clock + 0.05
            end
        end,
        draw = function()
            local function part(name: string, a: number)
                local q = AT[name]
                if name == "harpoon" or name == "harpoonglow" then -- (with its rope or without, fading over)
                    image("gear_" .. name .. "_free", q[1], q[2], q[3], q[4], 1, 1, 1, a * (1 - roped))
                    a *= roped
                end
                image("gear_" .. name, q[1], q[2], q[3], q[4], 1, 1, 1, a)
            end
            local lit = math.clamp((clock - at_time) / 0.16, 0, 1)
            local now = if K.rope() == "with" or K.rope() == "ask" then 1 else 0
            if clock - roped_at > 0.3 then
                roped = now -- (just opened)
            end
            roped = if now > roped then math.min(now, roped + (clock - roped_at) / 0.18) else math.max(now, roped - (clock - roped_at) / 0.18)
            roped_at = clock
            part("board", 1)
            part("ring", 1)
            part("sign", 1)
            text(750, 74, say("gear"), 60, HAND, LIGHT, 1, 1)
            for i, tool in TOOLS do
                local on = i == at
                if on then
                    part("tagglow_" .. i, lit)
                end
                part("tag_" .. i, 1)
                if on then
                    part(tool.id .. "glow", lit * (0.86 + 0.14 * math.sin(clock * 3)))
                end
                part(tool.id, 1)
                local name = say("gear_" .. tool.id)
                text(tool.sign, 650, name, fit(name, 50, HAND, 400), HAND, INK, 1, 1)
                local line, colour = "", FADED
                if seen[tool.id] then
                    line, colour = say("gear_held"), { 0.17, 0.35, 0.20 }
                elseif tool.id == "harpoon" then
                    local n = seen.spears
                    line = if n == nil or n == 0 then say("gear_harpoon_" .. (if K.rope() == "with" then "with" elseif K.rope() == "ask" then "more" else "without"), SPEARS) elseif n == 1 then say("gear_spear") else say("gear_spears", n)
                else
                    line = say("gear_rod_more")
                end
                if on and why and clock - why_at < 2.5 then
                    line, colour = say(why :: string), RED
                end
                text(tool.sign, 690, line, fit(line, 20, TYPE, 400), TYPE, colour, 1, 1)
            end
            part("oars", 1)
            local rope = K.rope()
            local after = draw_button(116, 802, "A", say("gear_take"), LIGHT)
            if rope then
                draw_button(after + 34, 802, "Y", say("rope_" .. rope), LIGHT)
            end
            draw_close(1376, 802, LIGHT)
        end,
    } :: any)
end

-- The basket's page: everything that L1 / LB and the D-pad do, without those buttons (they can be switched off in the settings).
-- The phone goes away first, then it happens.
if K.mine then
    local WHITE = { 1, 0.95, 0.84 }
    local ROWS: { { string } } = { { "basket", "help_catch" }, { "eat", "help_eat" }, { "grill", "help_grill" }, { "stand", "help_stand" }, { "own", "help_own" } }
    local at, at_time, sure_at = 1, -9.0, -9.0
    local run: any = nil
    local looked_at = -9.0
    Book.mine_tick = function()
        if K.mine.seen == nil or (type(phone) == "table" and type(phone.is_open) == "function" and phone.is_open() and clock - looked_at > 0.2) then
            looked_at, K.mine.seen = clock, K.mine.look()
        end
        if run == nil then
            if not Book.gear_tick then
                Book.taking = false
            end
            return
        end
        Book.taking = true
        if phone.is_open() then
            if clock - run.since > 5 then
                run = nil
                log("basket page: the phone stayed open")
            end
            return
        end
        run.gone = run.gone or clock
        if clock - run.gone >= 0.25 then
            local id = run.id
            run = nil
            log("basket page: " .. id)
            K.mine.act(id)
        end
    end
    -- "My own places": the map of Leonida with every grill that is always there and what he has put up himself
    local GREEN, AMBER, LIGHTER = { 0.17, 0.35, 0.20 }, { 0.93, 0.66, 0.17 }, { 0.97, 0.93, 0.84 }
    local own: any = { open = false, list = {}, at = 1, since = -9.0, sure = -9.0, near = false, x = 650.0, y = 777.5, s = 0.4225, drawn = -9.0, told = nil, told_at = -9.0 }
    local function dot(x: number, y: number, r: number, c: { number }, a: number)
        ui.draw_rect(OX + (x - r) * U, OY + (y - r) * U, 2 * r * U, 2 * r * U, c[1], c[2], c[3], a, r * U)
    end
    local function ring(x: number, y: number, r: number)
        ui.draw_rect_outline(OX + (x - r) * U, OY + (y - r) * U, 2 * r * U, 2 * r * U, INK[1], INK[2], INK[3], 0.85, r * U, math.max(1, 2.4 * U))
    end
    function own.read()
        own.list = {}
        for pass = 1, 2 do -- his own first
            for _, s in K.mine.places() do
                if (pass == 1) == (s.own == true) then
                    table.insert(own.list, s)
                end
            end
        end
        own.at = math.clamp(own.at, 1, math.max(#own.list, 1))
    end
    function own.tell(s: string, no: boolean?)
        own.told, own.told_at, own.no = s, clock, no
    end
    function own.show()
        own.open, own.at, own.since, own.sure, own.near, own.told = true, 1, clock, -9, false, nil
        own.x, own.y, own.s = 650, 777.5, 0.4225
        own.read()
        log(string.format("own places: %d on the map", #own.list))
    end
    -- a mark on the map or in the list: a grill is a flame-coloured point with a fish on it, a buyer a green one with a $
    function own.mark(s: any, x: number, y: number, r: number)
        if s.kind == "cook" then
            dot(x, y, r, { 0.80, 0.34, 0.14 }, 1)
            image("help_grill", x - r * 0.82, y - r * 0.82, r * 1.64, r * 1.64, 1, 1, 1, 1)
        else
            dot(x, y, r, GREEN, 1)
            text(x, y + r * 0.62, "$", r * 1.7, HAND, LIGHTER, 1, 1)
        end
        ring(x, y, r)
    end
    function own.input(h: any, t: any): string? -- "add" = the phone goes away and he chooses
        local dy = (if h("DPAD_DOWN") or t("DOWN") then 1 else 0) - (if h("DPAD_UP") or t("UP") then 1 else 0)
        local p = own.list[own.at]
        if dy ~= 0 then
            own.at, own.since, own.sure = math.clamp(own.at + dy, 1, math.max(#own.list, 1)), clock, -9
        elseif h("R1") or t("E") then
            own.near = not own.near
        elseif h("Y") or t("X") then
            return "add"
        elseif p and (h("A") or t("ENTER")) then
            if K.going(p.x, p.y) then
                K.stay()
                own.tell(say("own_way_off"))
            elseif K.go(p.x, p.y, p.name) then
                own.tell(say("own_way_on"))
                log("own places: navigation to " .. p.name)
            end
        elseif p and p.own and (h("X") or t("T")) then
            if clock - own.sure > 4 then
                own.sure = clock
            else
                own.sure = -9
                log("own places: taken away, " .. p.kind)
                K.mine.remove(p.spot)
                own.read()
            end
        end
        return nil
    end
    function own.draw()
        local dt = math.clamp(clock - own.drawn, 0, 0.1)
        own.drawn = clock
        image("order_board", 0, 0, 1500, 860, 1, 1, 1, 1)
        text(750, 74, say("mine_own"), 60, HAND, WHITE, 1, 1)
        local p = own.list[own.at]
        local function paper(x: number, y: number): (number, number)
            return 40 + (math.clamp(x, -10400, 3960) + 10540) / 12, 40 + (9800 - math.clamp(y, -7760, 9660)) / 12
        end
        local vx, vy, vw, vh = 84, 148, 520, 618
        local ts, tx, ty = 0.4225, 650, 777.5
        if own.near and p then
            ts, tx, ty = 1.5, paper(p.x, p.y)
            tx, ty = math.clamp(tx, 42 + vw / 2 / ts, 1258 - vw / 2 / ts), math.clamp(ty, 42 + vh / 2 / ts, 1513 - vh / 2 / ts)
        end
        local k = 1 - math.exp(-dt * 11)
        own.x += (tx - own.x) * k
        own.y += (ty - own.y) * k
        own.s += (ts - own.s) * k
        local mx, my, s = vx + vw / 2 - own.x * own.s, vy + vh / 2 - own.y * own.s, own.s
        ui.draw_rect(OX + (vx - 8) * U, OY + (vy - 8) * U, (vw + 16) * U, (vh + 16) * U, 0.95, 0.90, 0.78, 1, 0)
        ui.push_clip_rect(OX + vx * U, OY + vy * U, vw * U, vh * U)
        ui.draw_rect(OX + vx * U, OY + vy * U, vw * U, vh * U, 0.52, 0.69, 0.70, 1, 0)
        image("order_map", mx, my, 1300 * s, 1555 * s, 1, 1, 1, 1)
        for pass = 1, 2 do -- (the chosen one on top)
            for i, q in own.list do
                if (i == own.at) == (pass == 2) then
                    local x, y = paper(q.x, q.y)
                    x, y = mx + x * s, my + y * s
                    local r = if own.near then 20 else 15
                    if pass == 2 then
                        dot(x, y, r + 7 + 2 * math.sin(clock * 5), AMBER, 0.95)
                        ring(x, y, r + 7 + 2 * math.sin(clock * 5))
                    elseif q.own then
                        dot(x, y, r + 4, LIGHTER, 1)
                    end
                    own.mark(q, x, y, r)
                end
            end
        end
        local me = K.mine.seen and K.mine.seen.at
        if me then
            local x, y = paper(me.x, me.y)
            local beat = 1 + 0.12 * math.sin(clock * 5)
            dot(mx + x * s, my + y * s, 10 * beat, { 1, 1, 1 }, 1)
            dot(mx + x * s, my + y * s, 7 * beat, { 0.18, 0.42, 0.75 }, 1)
        end
        ui.pop_clip_rect()
        -- the list beside the map
        image("order_sheet", 610, 128, 820, 676, 1, 1, 1, 1)
        local L, y, mine = 656, 184, 0
        for _, q in own.list do
            mine += if q.own then 1 else 0
        end
        local SHOWN = 7
        local from = math.clamp(own.at - 4, 0, math.max(#own.list - SHOWN, 0))
        if from == 0 then
            text(L, y, say("own_mine"), 36, HAND, INK, 1)
            y += 14
            if mine == 0 then
                text(L, y + 26, say("own_none"), fit(say("own_none"), 22, NOTE, 720), NOTE, FADED, 1)
                y += 44
            end
        end
        for i = from + 1, math.min(from + SHOWN, #own.list) do
            local q = own.list[i]
            if i == mine + 1 then
                text(L, y + 42, say("own_always"), 36, HAND, INK, 1)
                y += 56
            end
            if i == own.at then
                ui.draw_rect(OX + (L - 8) * U, OY + y * U, 744 * U, 56 * U, AMBER[1], AMBER[2], AMBER[3], 0.45, 7 * U)
            end
            own.mark(q, L + 20, y + 28, 17)
            local name = if CJK and CJK.on then CJK.place[q.name] or q.name else q.name
            text(L + 52, y + 27, name, fit(name, 25, NOTE, 560), NOTE, INK, 1)
            local line = if q.own then where({ x = q.x, y = q.y } :: any) or "" else ""
            if q.own and i == own.at and clock - own.sure < 4 then
                text(L + 52, y + 48, say("own_sure"), fit(say("own_sure"), 18, TYPE, 560), TYPE, RED, 1)
            elseif line ~= "" then
                text(L + 52, y + 48, line, fit(line, 18, TYPE, 560), TYPE, FADED, 1)
            end
            if me then
                local d = math.sqrt((me.x - q.x) ^ 2 + (me.y - q.y) ^ 2)
                local far = if K.unit() == "lb" then string.format("%.1f mi", d / 1609) else string.format("%.1f km", d / 1000)
                far = if CJK and CJK.on then string.gsub(string.gsub(far, " mi", " 英里"), " km", " 公里") elseif K.lang() == "de" or K.lang() == "es" then string.gsub(far, "%.", ",") else far
                text(L + 726, y + 35, far, 20, TYPE, FADED, 1, 2)
            end
            y += 60
        end
        if own.told and clock - own.told_at < 3 then
            text(L, 760, own.told, fit(own.told, 21, TYPE, 728), TYPE, if own.no then RED else GREEN, 1)
        end
        local bx = 116
        if p then
            bx = draw_button(bx, 802, "A", say(if K.going(p.x, p.y) then "own_stop" else "own_go"), WHITE) + 34
        end
        bx = draw_button(bx, 802, "Y", say("own_add"), WHITE) + 34
        if p and p.own then
            bx = draw_button(bx, 802, "X", say("own_take"), WHITE) + 34
        end
        local kind = pad_kind()
        local zoom = (if kind == "ps" then "R1" elseif kind == "xbox" then "RB" else "E")
        local wide = math.max(width(zoom, 17, TYPE) + 18, 34)
        draw_plate(bx - 10, bx + wide + 24 + width(say("own_zoom"), 25, BOLD), 802)
        key(bx + wide / 2, 802, zoom, WHITE, -9)
        text(bx + wide + 10, 810, say("own_zoom"), 25, BOLD, WHITE, 1)
        draw_close(1376, 802, WHITE)
    end
    -- what stands below it, and whether it can be done
    local function line_of(id: string, m: any): (string, boolean)
        if id == "basket" then
            return say(if m.carried then "mine_down_more" else "mine_basket_more", m.fish, m.size), true
        elseif id == "own" then
            return say("mine_own_more"), true
        elseif m.carried then
            return say("gear_cooler"), false
        elseif not m.foot then
            return say("mine_foot"), false
        elseif m.busy then
            return say("mine_busy"), false
        elseif id == "stand" and m.wait then
            return say("mine_stand_wait", m.wait), false
        elseif id == "stand" and m.fresh == 0 then
            return say("mine_stand_none"), false
        elseif id == "eat" then
            local sure = m.eat == "raw" and clock - sure_at < 4
            local choose = m.eat == "full" and m.gain < 0
            return say("mine_eat_" .. (if sure then "sure" elseif choose then "choose" else m.eat)), choose or m.eat == "raw" or m.eat == "grilled"
        elseif id == "stand" then
            return say("mine_stand_more", m.less), true
        end
        return say("mine_" .. id .. "_more"), true
    end
    -- How he feels, beside "Eat a fish": a heart as full as his health. Full = it shows its muscles; something grilled in the basket = it is
    -- hungry; only raw fish = it feels sick already; nothing to eat = it is sad.
    local function heart(m: any, x: number, y: number)
        local low = 1 - m.full
        local beat = 1 + (0.02 + 0.05 * low) * math.max(0, math.sin(clock * (3 + 5 * low))) ^ 3
        local w, h = 135 * beat, 108 * beat
        local left, top = x - w / 2, y - h / 2
        if m.eat == "full" then
            image("heart_strong", left, top, w, h, 1, 1, 1, 1)
            return
        end
        image("heart_base", left, top, w, h, 1, 1, 1, 1)
        local from = (232 - 180 * m.full) / 256 * h -- (in the picture the heart goes from 52 to 232 of 256)
        ui.push_clip_rect(OX + left * U, OY + (top + from) * U, w * U, (h - from) * U)
        image("heart_fill", left, top, w, h, 1, 1, 1, 1)
        ui.pop_clip_rect()
        image(if m.eat == "grilled" then "heart_hungry" elseif m.eat == "raw" then "heart_sick" else "heart_sad", left, top, w, h, 1, 1, 1, 1)
        if m.gain >= 1 then
            text(x + 92, y + 12, string.format("+%.0f %%", math.min(m.gain, low * 100)), 36, HAND, if m.eat == "raw" then FADED else { 0.17, 0.35, 0.20 }, 1)
        end
    end
    local function go_do(id: string) -- the phone goes away, then it happens
        run = { id = id, since = clock }
        Book.taking = true
        close("basket page")
        held_at, away = nil, { at = clock, try = 1, frames = 0, quick = true }
        block_until = clock + 0.05
    end
    table.insert(apps, {
        id = "patasnijak_fish_mine", icon = "home_mine",
        label = function() return say("mine") end,
        opened = function()
            at_time, sure_at, own.open = clock, -9, false
        end,
        back = function(): boolean -- from the map back to the rows
            local was = own.open
            own.open = false
            return was
        end,
        input = function(h: any, t: any)
            if own.open then
                if own.input(h, t) == "add" then
                    local more, can = line_of("grill", K.mine.look()) -- (the same conditions)
                    if can then
                        go_do("own")
                    else
                        own.tell(more, true)
                    end
                end
                return
            end
            local dy = (if h("DPAD_DOWN") or t("DOWN") then 1 else 0) - (if h("DPAD_UP") or t("UP") then 1 else 0)
            if dy ~= 0 then
                at, at_time, sure_at = math.clamp(at + dy, 1, #ROWS), clock, -9
            elseif h("A") or t("ENTER") then
                local id, m = ROWS[at][1], K.mine.look()
                local _, can = line_of(id, m)
                if not can then
                    log("basket page: " .. id .. " not now")
                    return
                elseif id == "own" then
                    own.show()
                    return
                elseif id == "eat" and m.eat == "raw" then
                    if clock - sure_at >= 4 then
                        sure_at = clock
                        return
                    end
                    id = "eat_raw"
                end
                go_do(id)
            end
        end,
        draw = function()
            if own.open then
                own.draw()
                return
            end
            image("order_board", 0, 0, 1500, 860, 1, 1, 1, 1)
            text(750, 74, say("mine"), 60, HAND, WHITE, 1, 1)
            local m = K.mine.seen -- (asked in the tick: while drawing the game gives no answers)
            if m == nil then
                return
            end
            for i, r in ROWS do
                local x, y, on = 112, 152 + (i - 1) * 126, i == at -- (five of them, each 116 high)
                local more, can = line_of(r[1], m)
                if on then
                    ui.draw_rect(OX + (x - 6) * U, OY + (y - 5) * U, 1288 * U, 120 * U, 1, 0.83, 0.36, math.clamp((clock - at_time) / 0.12, 0, 1), 9 * U)
                end
                image("keys_strip_" .. (i % 2 + 1), x - 12, y - 5, 1306, 135, 1, 1, 1, 1)
                local size = if on then 96 + 8 * math.clamp((clock - at_time) / 0.14, 0, 1) else 92
                local a = if can then 1 else 0.45
                image(r[2], x + 84 - size / 2, y + 55 - size / 2, size, size, 1, 1, 1, a)
                local name = say(if r[1] == "basket" and m.carried then "mine_down" else "mine_" .. r[1])
                local wide = 1080
                if r[1] == "eat" and m.full then
                    wide = 830
                    -- right behind the writing
                    heart(m, x + 168 + math.max(width(name, fit(name, 42, HAND, wide), HAND), width(more, fit(more, 22, TYPE, wide), TYPE)) + 104, y + 55)
                end
                text(x + 168, y + 53, name, fit(name, 42, HAND, wide), HAND, INK, a)
                text(x + 170, y + 88, more, fit(more, 22, TYPE, wide), TYPE, if r[1] == "eat" and can and m.eat == "raw" and clock - sure_at < 4 then RED else FADED, 1)
            end
            draw_button(116, 802, "A", say("mine_go"), WHITE)
            draw_close(1376, 802, WHITE)
        end,
    } :: any)
end

-- One icon on the phone for all of them: a page to choose from, and Circle leads back to it.
if #apps > 1 then
    local pages: { any } = {} -- from left to right: basket, orders, book, equipment
    local number: { [string]: number } = {}
    for _, name in { "mine", "orders", "book", "gear" } do
        for _, app in apps do
            if app.id == "patasnijak_fish_" .. name then
                table.insert(pages, app)
                number[name] = #pages
            end
        end
    end
    local watch = Book.orders
    if watch and watch.watch_option and #K.options > 2 and K.options[4] ~= watch.watch_option then
        table.insert(K.options, 4, watch.watch_option) -- (below the notes)
        table.insert(K.options, 5, watch.board_option)
    end
    local WOOD = { 1, 0.95, 0.84 }
    local gear_on = false -- the gear wheel at the top is chosen
    local AMBER = { 1, 0.83, 0.36 }

    -- The settings: every key on the keyboard, to be changed here (the controller stands there to be read only)
    local GREEN_INK = { 0.17, 0.35, 0.20 }
    local settings: any = { id = "patasnijak_fish_settings" }
    do
        local ROWS = { { "basket", "L1", "pad_down" }, { "eat", "L1", "pad_left" }, { "keep", "A" }, { "act", "A" }, { "cooler", "Y" }, { "loose", "B" },
            { "trunk", nil :: any, "pad_right" }, { "own", "L1", "pad_up" } }
        local row, row_at = 1, -9.0
        local waits: number? = nil -- since when it waits for the new key
        local told: string?, told_at, told_ink = nil, -9.0, GREEN_INK
        local no: string?, no_at = nil, -9.0 -- a key that cannot be had
        local sure_at, all_at = -9.0, -9.0 -- all to default: asked, done

        local function on_pad(r: { any }): string? -- the same on the controller, in words
            if not vise.input.pad_connected() then
                return nil
            end
            local xbox = K.xbox()
            local first = r[2]
            if first == "L1" and K.combos and not K.combos() then
                return say("in_app")
            elseif first == "L1" then
                first = if xbox then "LB" else "L1"
            elseif first and not xbox then
                first = say(if first == "A" then "cross" elseif first == "B" then "circle" else "triangle")
            end
            return if first and r[3] then first .. " + " .. say(r[3]) elseif first then first else say(r[3])
        end
        -- a key of a keyboard, right = its right side
        local function key_width(s: string, size: number): number
            return math.max(if size < 23 then 60 else 72, width(s, size, TYPE) + (if size < 23 then 28 else 40))
        end
        local function draw_key(right: number, y: number, s: string, on: boolean, ask: boolean, small: boolean?)
            local size = if small then 18 else 23
            local w = key_width(s, size)
            local x = right - w
            local function box(dx: number, dy: number, ww: number, h: number, c: { number }, a: number, round: number)
                ui.draw_rect(OX + (x + dx) * U, OY + (y + dy) * U, ww * U, h * U, c[1], c[2], c[3], a, round * U)
            end
            if on then
                box(-5, -5, w + 10, 80, AMBER, 1, 15)
            end
            box(2, 6, w, 70, { 0, 0, 0 }, 0.28, 13)
            box(0, 0, w, 70, { 0.33, 0.29, 0.21 }, 1, 12)
            box(0, 0, w, 65, { 0.62, 0.56, 0.44 }, 1, 12)
            local k = if ask then 0.93 + 0.07 * math.sin(clock * 6) else 1
            box(6, 3, w - 12, 55, if ask then { 0.94 * k, 0.72 * k, 0.24 * k } else { 0.88, 0.83, 0.71 }, 1, 9)
            box(6, 3, w - 12, 46, if ask then { 1 * k, 0.83 * k, 0.36 * k } else { 0.95, 0.92, 0.84 }, 1, 9)
            text(x + w / 2, y + 38 - (23 - size) * 0.4, s, size, TYPE, INK, 1, 1)
        end

        -- which button symbols are shown, with two of them
        local function draw_symbols(on: boolean)
            local function box(x: number, y: number, w: number, h: number, c: { number }, a: number, round: number)
                ui.draw_rect(OX + x * U, OY + y * U, w * U, h * U, c[1], c[2], c[3], a, round * U)
            end
            if on then
                box(1041, 91, 353, 54, AMBER, math.clamp((clock - row_at) / 0.12, 0, 1), 12)
            end
            box(1046, 96, 343, 44, { 0.97, 0.93, 0.84 }, 1, 8)
            local s = say("set_look", if K.keys.symbols() == "A" then "Xbox" else "PlayStation")
            text(1060, 124, s, fit(s, 20, TYPE, 236), TYPE, INK, 1)
            show_pad = true
            draw_button(1306, 118, "A", "", INK)
            draw_button(1346, 118, "Y", "", INK)
            show_pad = false
        end

        local tab, turned, turned_at = 1, 1, -9.0 -- the keys, what is shown, or the help
        local line, line_at, flip_at = 1, -9.0, -9.0

        -- What is shown: one strip each, with the choice on the right
        local function show_input(h: any, t: any)
            local dy = (if h("DPAD_DOWN") or t("DOWN") then 1 else 0) - (if h("DPAD_UP") or t("UP") then 1 else 0)
            local dx = (if h("DPAD_RIGHT") or t("RIGHT") or h("A") or t("ENTER") then 1 else 0) - (if h("DPAD_LEFT") or t("LEFT") then 1 else 0)
            if dy ~= 0 then
                line, line_at = math.clamp(line + dy, 1, #K.options), clock
            elseif dx ~= 0 then
                local o = K.options[line]
                local n = (o.now() - 1 + dx) % #o.values + 1
                o.set(n)
                flip_at = clock
                log("settings: " .. o.id .. " = " .. o.values[n])
            end
        end
        local function show_draw()
            for i, o in K.options do
                local f = math.min(1, 4 / #K.options) -- (more than four: a bit lower)
                local x, y, on, now = 112, 168 + (i - 1) * 148 * f, i == line, o.now()
                if on then
                    ui.draw_rect(OX + (x - 6) * U, OY + (y - 6) * U, 1288 * U, (128 * f + 3 * (1 - f)) * U, AMBER[1], AMBER[2], AMBER[3], math.clamp((clock - line_at) / 0.12, 0, 1), 9 * U)
                end
                image("keys_strip_" .. (i % 2 + 1), x - 12, y - 6, 1306, 146 * f, 1, 1, 1, 1)
                local name, what = say("o_" .. o.id), say("o_" .. o.id .. "_" .. now)
                text(x + 34, y + 56 * f, name, fit(name, if f < 0.6 then 35 elseif f < 1 then 38 else 42, HAND, 590), HAND, INK, 1)
                text(x + 36, y + 91 * f, what, fit(what, if f < 0.6 then 18 elseif f < 1 then 20 else 21, TYPE, 590), TYPE, FADED, 1)
                -- a picture of it: another one for every choice
                local pop = if on then 1 + 0.10 * math.exp(-(clock - flip_at) * 9) * math.cos((clock - flip_at) * 20) else 1
                local pw, ph = 246 * pop * f, 131 * pop * f
                image("show_" .. o.id .. "_" .. now, x + 785 - pw / 2, y + 59 * f - ph / 2, pw, ph, 1, 1, 1, 1)
                -- the choice, between two arrows
                local value, mid, half = say("v_" .. o.values[now]), x + 1099, 116
                local off = o.values[now] == "off"
                local c = if off then { 0.62, 0.57, 0.47 } else { 0.24, 0.43, 0.28 }
                local k = math.clamp((clock - flip_at) / 0.15, 0, 1)
                local grow = if on then 4 * (1 - k) else 0
                ui.draw_rect(OX + (mid - half - grow) * U, OY + (y + 58 * f - 28 - grow) * U, (half * 2 + grow * 2) * U, (56 + grow * 2) * U, c[1], c[2], c[3], 1, 12 * U)
                text(mid, y + 58 * f + 9, value, fit(value, 26, TYPE, half * 2 - 24), TYPE, { 1, 0.98, 0.92 }, 1, 1)
                for _, s in { -1, 1 } do
                    local ax, ay, a = OX + (mid + s * (half + 26)) * U, OY + (y + 58 * f) * U, if on then 1 else 0.35
                    ui.draw_line(ax, ay, ax - s * 11 * U, ay - 12 * U, INK[1], INK[2], INK[3], a, 4 * U)
                    ui.draw_line(ax, ay, ax - s * 11 * U, ay + 12 * U, INK[1], INK[2], INK[3], a, 4 * U)
                end
            end
            draw_button(116, 802, "A", say("set_change"), WOOD)
        end
        settings.opened = function()
            tab, turned_at = 1, -9
            row, row_at, waits, told, sure_at, all_at = 1, clock, nil, nil, -9, -9
        end
        settings.back = function(): boolean
            if waits then
                waits = nil
                return true
            end
            return false
        end
        settings.input = function(h: any, t: any)
            if waits then
                Book.no_pause = clock + 0.6
                local key, bad = K.keys.pressed(), K.keys.refused()
                if bad then
                    waits, no, no_at = clock, bad, clock
                    log("key: " .. bad .. " belongs to the game")
                elseif key and clock - waits > 0.12 then
                    local other = K.keys.set(ROWS[row][1], key)
                    local too = K.keys.shared(ROWS[row][1])
                    waits, told, told_at = nil, if too then say("set_too") elseif other then say("set_swapped", say("k_" .. other)) else say("set_done"), clock
                    told_ink = if too then RED else GREEN_INK
                elseif clock - waits > 10 then
                    waits = nil
                end
                return
            end
            local left, right = h("L1") or t("Q"), h("R1") or t("E")
            if watch and (left or right) then
                tab, turned, turned_at, told, sure_at = (tab - 1 + (if right then 1 else -1)) % 3 + 1, if right then 1 else -1, clock, nil, -9
                log("settings: " .. (if tab == 1 then "keys" elseif tab == 2 then "display" else "help"))
                return
            elseif tab == 2 then
                show_input(h, t)
                return
            elseif tab == 3 then
                watch.help_input(h, t)
                return
            end
            if h("X") or t("T") then
                if clock - sure_at < 3 then
                    K.keys.reset()
                    sure_at, all_at, told = -9, clock, nil
                else
                    sure_at, all_at = clock, -9
                end
                return
            end
            local dx = (if h("DPAD_RIGHT") or t("RIGHT") then 1 else 0) - (if h("DPAD_LEFT") or t("LEFT") then 1 else 0)
            local dy = (if h("DPAD_DOWN") or t("DOWN") then 1 else 0) - (if h("DPAD_UP") or t("UP") then 1 else 0)
            if dx ~= 0 or dy ~= 0 or h("A") or t("ENTER") or h("Y") or t("X") then
                sure_at, all_at = -9, -9 -- (something else: not meant)
            end
            local to = row
            if dx > 0 and row % 2 == 1 or dx < 0 and row % 2 == 0 then
                to = row + dx
            elseif dy ~= 0 then
                to = row + dy * 2
            end
            if row ~= 9 and to > 8 then -- (the last row stays the last one)
                to = row
            end
            if row == 9 then -- (the button symbols, above the keys)
                to = if dy > 0 then 2 else 9
                if h("A") or t("ENTER") or dx ~= 0 then
                    K.keys.symbols(true)
                end
            elseif row <= 2 and dy < 0 then
                to = 9
            end
            if to ~= row and to >= 1 and to <= 9 then
                row, row_at, told = to, clock, nil
            elseif row == 9 then
                return
            elseif row == 8 then -- (no key of its own)
                if h("A") or t("ENTER") or h("Y") or t("X") then
                    told, told_at, told_ink = say("set_with"), clock, RED
                end
            elseif h("A") or t("ENTER") then
                waits, told, no = clock, nil, nil
            elseif h("Y") or t("X") then
                local other = K.keys.set(ROWS[row][1], nil)
                told_ink = GREEN_INK
                told, told_at = if other then say("set_swapped", say("k_" .. other)) else say("set_done"), clock
            end
        end
        settings.draw = function()
            image("order_board", 0, 0, 1500, 860, 1, 1, 1, 1)
            text(750, 74, say("settings"), 60, HAND, WOOD, 1, 1)
            if watch then
                watch.draw_tabs({ say("set_keys"), say("set_show"), watch.help_name() }, tab, turned, turned_at)
                if tab == 2 then
                    show_draw()
                    draw_close(1376, 802, WOOD)
                    return
                elseif tab == 3 then
                    watch.draw_help()
                    draw_close(1376, 802, WOOD)
                    return
                end
            end
            draw_symbols(row == 9)
            for i, r in ROWS do
                local x, y = if i % 2 == 1 then 112 else 764, 162 + (i - 1) // 2 * 140
                local on, last = i == row, i == 8
                local ask = on and waits ~= nil
                if on then
                    local k = math.clamp((clock - row_at) / 0.12, 0, 1)
                    ui.draw_rect(OX + (x - 6) * U, OY + (y - 6) * U, 636 * U, 128 * U, AMBER[1], AMBER[2], AMBER[3], k, 9 * U)
                end
                image("keys_strip_" .. (if (i + (i - 1) // 2) % 2 == 0 then 2 else 1), x - 12, y - 6, 652, 146, 1, 1, 1, 1)
                -- the key first: the name gets the room that is left
                local label = K.keys.label(K.keys.get(if last then "basket" else r[1]))
                local room = 560 - key_width(label, if last then 18 else 23)
                if last then -- Shift and the one of the basket menu
                    local left = x + 598 - key_width(label, 18)
                    draw_key(x + 598, y + 22, label, false, false, true)
                    text(left - 15, y + 61, "+", 24, TYPE, FADED, 1, 1)
                    draw_key(left - 30, y + 22, "Shift", false, false, true)
                    room -= 30 + key_width("Shift", 18)
                else
                    draw_key(x + 598, y + 22, if ask then "?" else label, on, ask)
                end
                local name = say("k_" .. r[1])
                text(x + 28, y + 56, name, fit(name, 40, HAND, room), HAND, INK, 1)
                local line, colour = on_pad(r) or "", FADED
                if ask then
                    line, colour = if no and clock - no_at < 4 then say("set_no", no) else say("set_press"), RED
                elseif on and told and clock - told_at < 5 then
                    line, colour = told :: string, told_ink
                end
                text(x + 30, y + 90, line, fit(line, 19, TYPE, room), TYPE, colour, 1)
            end
            if not waits then
                local bx = draw_button(116, 802, "A", say("set_change"), WOOD)
                if row ~= 9 then
                    bx = draw_button(bx + 34, 802, "Y", say("set_reset"), WOOD)
                end
                local sure, done = clock - sure_at < 3, clock - all_at < 3
                draw_button(bx + 34, 802, "X", say(if sure then "set_sure" elseif done then "set_all_done" else "set_all"),
                    if sure then { 1, 0.80, 0.36 } else WOOD)
            end
            draw_close(1376, 802, WOOD, if waits then say("set_cancel") else nil)
        end
    end
    local at, at_time = 1, -9.0
    home = {
        id = "patasnijak_fish_basket", icon = "basket_icon",
        label = function() return say("home") end,
        opened = function()
            home.sub, gear_on = nil, false
            if watch then
                watch.turn_watch(true) -- (it starts with the game's time)
            end
            if Book.last and number.book then
                at = number.book -- a fish was caught: the book first, unless an order is ready
            end
            if watch and watch.news().ready > 0 then
                at = number.orders
            end
            at_time = clock
        end,
        back = function(): boolean
            local sub = home.sub
            if not sub then
                return false
            end
            local inner = (sub :: any).back
            if not (inner and inner()) then
                home.sub, at_time = nil, clock
                log(sub.id .. ": back to the start page")
            end
            return true
        end,
        input = function(h: any, t: any)
            if watch and (home.sub == nil or home.sub == watch) and (h("X") or t("T")) then
                watch.turn_watch()
                return
            end
            if home.sub then
                home.sub.input(h, t)
                return
            end
            if watch and (h("Y") or t("X")) then
                watch.next_watch()
                return
            end
            local way = (if h("DPAD_RIGHT") or t("RIGHT") or h("R1") or t("E") then 1 else 0) - (if h("DPAD_LEFT") or t("LEFT") or h("L1") or t("Q") then 1 else 0)
            if h("DPAD_UP") or t("UP") then
                gear_on, at_time = true, clock
                return
            elseif gear_on and (way ~= 0 or h("DPAD_DOWN") or t("DOWN")) then
                gear_on, at_time = false, clock
                return
            elseif gear_on and (h("A") or t("ENTER")) then
                home.sub = settings
                settings.opened()
                log("settings opened")
                return
            end
            local to = math.clamp(at + way, 1, #pages)
            if to ~= at then
                at, at_time = to, clock
            elseif h("A") or t("ENTER") then
                home.sub = pages[at]
                home.sub.opened()
                log(home.sub.id .. ": opened from the start page")
            end
        end,
        draw = function()
            if home.sub then
                home.sub.draw()
                return
            end
            image("order_board", 0, 0, 1500, 860, 1, 1, 1, 1)
            text(750, 74, say("home"), 60, HAND, WOOD, 1, 1)
            local caught, all = 0, #SPECIES
            for _, s in SPECIES do
                if note_of(s.key) then
                    caught += 1
                end
            end
            local last = nil
            for _, s in SPECIES do
                if s.key == Book.last then
                    last = K.name(s)
                end
            end
            local cards: { any } = {} -- picture, name, line below, green line?
            for _, app in pages do
                if app == watch then
                    local news = watch.news()
                    table.insert(cards, { "home_orders_2", app.label(), news.text, news.ready > 0 })
                elseif app.id == "patasnijak_fish_book" then
                    table.insert(cards, { "home_book_3", app.label(), if last then say("newest", last) else say("of_all", caught, all), last ~= nil })
                elseif app.id == "patasnijak_fish_mine" then
                    local m = K.mine.seen or { fish = 0, size = 0 }
                    table.insert(cards, { "home_mine", app.label(), say("mine_fish", m.fish, m.size), false })
                else
                    table.insert(cards, { "home_gear", app.label(), say("gear_both"), false })
                end
            end
            -- two big ones, or three a bit smaller
            local three, four = #cards > 2, #cards > 3
            local big, wide = if four then 262 elseif three then 322 else 390, if four then 156 elseif three then 194 else 214
            local low = if three then 20 else 0 -- (below the watch)
            for i, card in cards do
                local on = i == at and not gear_on
                local grow = if on then math.clamp((clock - at_time) / 0.14, 0, 1) else 0
                local size = big + 34 * grow
                local cx, cy = if four then 748 + (i - 2.5) * 338 elseif three then 744 + (i - 2) * 424 else 750 + (i - 1.5) * 620, if three then 410 else 372
                if on then
                    local g = size + 26
                    ui.draw_rect(OX + (cx - g / 2) * U, OY + (cy - g / 2) * U, g * U, g * U, 1, 0.83, 0.36, 0.85 * grow, 0.231 * g * U)
                end
                local tone = if on then 1 else 0.72
                image(card[1] :: string, cx - size / 2, cy - size / 2, size, size, tone, tone, tone, 1)
                -- its name on a paper sign
                ui.draw_rect(OX + (cx - wide + 4) * U, OY + (612 + low) * U, (wide * 2 - 8) * U, 122 * U, 0, 0, 0, 0.35, 10 * U)
                ui.draw_rect(OX + (cx - wide) * U, OY + (606 + low) * U, wide * 2 * U, 122 * U, 0.97 * tone, 0.93 * tone, 0.84 * tone, 1, 10 * U)
                text(cx, 660 + low, card[2] :: string, fit(card[2] :: string, 50, HAND, wide * 2 - 32), HAND, INK, 1, 1)
                local line = card[3] :: string
                text(cx, 706 + low, line, fit(line, 21, TYPE, wide * 2 - 32), TYPE, if card[4] then { 0.17, 0.35, 0.20 } else FADED, 1, 1)
            end
            -- the small ship's wheel: settings
            local g = if gear_on then math.clamp((clock - at_time) / 0.14, 0, 1) else 0
            local name = say("settings")
            local wide_ = width(name, 26, BOLD)
            if gear_on then
                ui.draw_rect(OX + 131 * U, OY + 96.8 * U, (140 + wide_) * U, 72 * U, AMBER[1], AMBER[2], AMBER[3], 0.95 * g, 36 * U)
            end
            ui.draw_rect(OX + 136 * U, OY + 101.8 * U, (130 + wide_) * U, 62 * U, 0.13, 0.07, 0.03, 0.78, 31 * U)
            image("settings_wheel", 84.6 - 6 * g, 67.5 - 6 * g, 130.6 + 12 * g, 130.6 + 12 * g, 1, 1, 1, 1)
            text(234, 141.8, name, 26, BOLD, if gear_on then AMBER else WOOD, 1)
            local bx = draw_button(116, 802, "A", say("choose"), WOOD) + 34
            draw_close(1376, 802, WOOD, say("hold"))
            if watch then
                bx = draw_button(bx, 802, "Y", watch.watch_label(), WOOD) + 34
                watch.draw_watch(bx)
            end
        end,
    }
    apps = { home }
end

return Book
end

return Book
