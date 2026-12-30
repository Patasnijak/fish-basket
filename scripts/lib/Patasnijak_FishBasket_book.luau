--!strict
-- Fish Basket: the fish book, an app on Jason's phone. Belongs into scripts/lib (the installer
-- puts it there); Patasnijak_FishBasket.luau does not run without it. Its pictures and fonts
-- are in scripts/Patasnijak_FishBasket.
-- In the book: D-pad = from fish to fish, L1 / R1 (LB / RB) = rarity,
-- Circle / B = close. Keyboard: arrow keys, Q / E, Backspace.

type Note = { n: number, best: number, trophy: boolean, hour: number?, how: string?, x: number?, y: number? }

local Book: any = {}

-- must be the version of the script: a file left over from an older version is noticed
Book.version = "1.8.1"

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
    no_pics = { en = "This app can't be drawn next to frame generation. Close the game and run the Fish Basket installer, or set frame_gen_compat = off in vise.ini",
        de = "Diese App lässt sich neben Frame Generation nicht zeichnen. Spiel beenden und den Fish-Basket-Installer starten, oder in vise.ini frame_gen_compat = off setzen",
        es = "Esta app no se puede dibujar junto con la generación de fotogramas. Cierra el juego y ejecuta el instalador de Fish Basket, o pon frame_gen_compat = off en vise.ini" },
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

-- K.show_book = false leaves the book out, K.orders is the file with the second app (or nil).
-- K is what the script lends: K.vise, K.call, K.log, K.species, K.name(species), K.rarity(1..4),
-- K.kg(grams), K.lang(), K.unit(), K.busy() and K.notes (what was caught, by the fish's key).
function Book.start(K: any): any
local vise, call, log = K.vise, K.call, K.log
local SPECIES: { any } = K.species
local ui = vise.ui
local ok_zh, ZH = pcall(require, "Patasnijak_FishBasket_phone_zh")
if not ok_zh or type(ZH) ~= "table" then
    ZH = nil
end
local ok_cn, CN = pcall(require, "Patasnijak_FishBasket_cn_ui")
if not ok_cn or type(CN) ~= "table" then
    CN = nil
end
local function zh_mode(): boolean
    return K.lang() == "zh" and ZH ~= nil and CN ~= nil and CN.active()
end
local function art_lang(): string
    return if K.lang() == "zh" then "en" else K.lang()
end
local game_buttons: { number } = {}
for _, name in BLOCK_GAME do
    table.insert(game_buttons, vise.joaat("INPUT_" .. name))
end

local function say(id: string, ...: any): string
    local lang = K.lang()
    local text = if lang == "zh" and ZH ~= nil and ZH.book.strings[id] ~= nil
        then ZH.book.strings[id]
        else STR[id][lang] or STR[id].en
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
local away: { at: number, try: number, frames: number }? = nil -- the phone is being put away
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

local function add_icon(app: App, dt: number)
    if app.number ~= nil and app.shown_as ~= app.label() then -- the game's language changed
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
    app.shown_as = app.label()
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
    elseif clock - a.at > 0.1 and a.frames < 3 then
        a.frames += 1
        for _, control in CANCEL[a.try] do
            call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, control, 1.0)
        end
    end
end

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
                if not open then
                    show(app)
                end
            end
        end
    end
    if type(phone) == "table" and type(phone.is_open) == "function" and not open and not letting_go then -- (no phone in VISE: no apps, nothing to press)
        own_press()
    end
    if type(phone) == "table" and type(phone.is_open) == "function" then
        put_away()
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
-- cn: how large a square Chinese glyph should be next to the compact Latin
-- handwriting.  The raw overlay loads these scripts at tall * size; using
-- that inflated size for full-height CJK squares made dense lists overlap.
local HAND = { file = PIC .. "book_hand.ttf", tall = 1.26, up = 0.96, cn = 0.86 }
local NOTE = { file = PIC .. "book_note.ttf", tall = 1.594, up = 1.063, cn = 0.64 }
local BOLD = { file = PIC .. "book_bold.ttf", tall = 1.594, up = 1.063, cn = 0.68 }
local TYPE = { file = PIC .. "book_type.ttf", tall = 1.0, up = 0.703, cn = 0.90 }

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
    if zh_mode() then
        return -1, px -- phone text is drawn by CN's Unicode sprite atlas
    end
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

-- Pixels for our square glyphs in the phonetic-script metrics of this style.
local function cn_px(style: any, px: number): number
    return math.max(1, math.floor(px * (style.cn or 1) + 0.5))
end

-- (in units, not in pixels)
local function width(s: string, size: number, style: any): number
    local font, px = font_of(style, size)
    if zh_mode() then
        return CN.phone_measure(s, cn_px(style, px), if style == BOLD then 1 else 0) / U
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
    if zh_mode() then
        local vp = cn_px(style, px)
        -- Line anchor y is the bottom of the glyphs, as with the Latin face.
        CN.phone_text(math.floor(OX + x * U + 0.5), math.floor(OY + y * U - vp * 0.92 + 0.5),
            s, vp, ink[1], ink[2], ink[3], a, if style == BOLD then 1 else 0, 0)
        return
    end
    ui.draw_text(math.floor(OX + x * U + 0.5), math.floor(OY + y * U - px / style.tall * style.up + 0.5), s, ink[1], ink[2], ink[3], a, font)
end

-- The size that makes it fit
local function fit(s: string, size: number, style: any, wide: number): number
    local w = width(s, size, style)
    if w <= wide then
        return size
    end
    local _, px = font_of(style, size)
    if zh_mode() then
        return rung(cn_px(style, px) * wide / w / (style.cn or 1), true) / (U * style.tall)
    end
    return rung(px * wide / w, true) / (U * style.tall) -- (down to the next step, so that it does fit)
end

-- Breaks a text into lines of this width; kept until the text or the size changes.
local wrapped: { [string]: { string } } = {}
-- The VISE Luau sandbox has no global utf8 library; decode byte ranges here.
local function cn_decode_at(s: string, i: number): (number, number)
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

local function lines(s: string, size: number, style: any, wide: number): { string }
    local id = string.format("%s|%d|%d|%.3f", s, size, wide, U)
    if wrapped[id] then
        return wrapped[id]
    end
    if zh_mode() then
        local out, row = {}, ""
        local at = 1
        while at <= #s do
            local code, nxt = cn_decode_at(s, at)
            local ch = string.sub(s, at, nxt - 1)
            at = nxt
            if code == 10 then
                table.insert(out, row)
                row = ""
            elseif row ~= "" and width(row .. ch, size, style) > wide then
                table.insert(out, row)
                row = if ch == " " then "" else ch
            elseif row ~= "" or ch ~= " " then
                row ..= ch
            end
        end
        if row ~= "" or #out == 0 then
            table.insert(out, row)
        end
        wrapped[id] = out
        return out
    end
    if width("Fish", size, style) <= 0 then
        return {} -- the font isn't there yet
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

local ps = pcall(require, "Patasnijak_FishBasket_ps") -- (there = PlayStation prompts are set)
local function pad_kind(): string
    if not K.pad() then
        return "keys"
    end
    if K.buttons == "A" or K.buttons == "X" then
        return if K.buttons == "A" then "xbox" else "ps" -- (TURN_BUTTON in Patasnijak_FishBasket.luau)
    end
    return if ps or vise.input.pad_type() ~= "xbox" then "ps" else "xbox"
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

-- Button A (or Y) and what it does, starting at x
local function draw_button(x: number, y: number, which: string, label: string, ink: { number }): number
    local kind = pad_kind()
    local w = 36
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
        local s = if kind == "xbox" then which elseif which == "A" then "Enter" elseif which == "X" then "M" else "X"
        w = math.max(width(s, 17, TYPE) + 18, 34)
        key(x + w / 2, y, s, ink, -9)
    end
    text(x + w + 10, y + 8, label, 25, BOLD, ink, 1)
    return x + w + 10 + width(label, 25, BOLD)
end

-- "Close", with the button that does it, ending at x
local function draw_close(x: number, y: number, ink: { number }?, other: string?)
    local col, dot = ink or FADED, ink or RED
    local label, kind = other or say(if home and home.sub then "back" else "close"), pad_kind()
    local lx = x - width(label, 21, TYPE)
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
        return if K.lang() == "zh" and ZH ~= nil then ZH.book.places[best] or best else best
    end
    local zh = K.lang() == "zh"
    local far = if zh then
        if K.unit() == "lb" then string.format("%.1f 英里", best_d / 1609) else string.format("%.1f 公里", best_d / 1000)
    elseif K.unit() == "lb" then string.format("%.1f mi", best_d / 1609) else string.format("%.1f km", best_d / 1000)
    if K.lang() == "de" or K.lang() == "es" then
        far = (string.gsub(far, "%.", ","))
    end
    local place = if zh and ZH ~= nil then ZH.book.places[best] or best else best
    return say("from", far, place)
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
    image(string.format("book_stamp_%s_%d", art_lang(), s.rarity), 438, 118, 300, 120, 1, 1, 1, 1)

    local facts = if zh_mode() and ZH.book.facts[s.key] ~= nil then ZH.book.facts[s.key]
        else FACT[s.key][K.lang()] or FACT[s.key].en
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

-- One icon on the phone for both: a page to choose from, and Circle leads back to it.
if #apps > 1 then
    local book, orders = apps[1], apps[2]
    local WOOD = { 1, 0.95, 0.84 }
    local at, at_time = 1, -9.0
    home = {
        id = "patasnijak_fish_basket", icon = "basket_icon",
        label = function() return say("home") end,
        opened = function()
            home.sub = nil
            Book.orders.turn_watch(true) -- (it starts with the game's time)
            if Book.last then
                at = 2 -- a fish was caught: the book first, unless an order is ready
            end
            if Book.orders.news().ready > 0 then
                at = 1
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
            if home.sub ~= book and (h("X") or t("M")) then
                Book.orders.turn_watch()
                return
            end
            if home.sub then
                home.sub.input(h, t)
                return
            end
            if h("Y") or t("X") then
                Book.orders.next_watch()
                return
            end
            local way = (if h("DPAD_RIGHT") or t("RIGHT") or h("R1") or t("E") then 1 else 0) - (if h("DPAD_LEFT") or t("LEFT") or h("L1") or t("Q") then 1 else 0)
            local to = math.clamp(at + way, 1, 2)
            if to ~= at then
                at, at_time = to, clock
            elseif h("A") or t("ENTER") then
                home.sub = if at == 1 then orders else book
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
            local news = Book.orders.news()
            local last = nil
            for _, s in SPECIES do
                if s.key == Book.last then
                    last = K.name(s)
                end
            end
            for i, card in { { "home_orders", orders.label(), news.text, news.ready > 0 }, { "home_book", book.label(), if last then say("newest", last) else say("of_all", caught, all), last ~= nil } } do
                local on = i == at
                local grow = if on then math.clamp((clock - at_time) / 0.14, 0, 1) else 0
                local size = 390 + 34 * grow
                local cx, cy = if i == 1 then 440 else 1060, 372
                if on then
                    local g = size + 26
                    ui.draw_rect(OX + (cx - g / 2) * U, OY + (cy - g / 2) * U, g * U, g * U, 1, 0.83, 0.36, 0.85 * grow, 104 * U)
                end
                local tone = if on then 1 else 0.72
                image(card[1] :: string, cx - size / 2, cy - size / 2, size, size, tone, tone, tone, 1)
                -- its name on a paper sign
                ui.draw_rect(OX + (cx - 210) * U, OY + 612 * U, 420 * U, 122 * U, 0, 0, 0, 0.35, 10 * U)
                ui.draw_rect(OX + (cx - 214) * U, OY + 606 * U, 428 * U, 122 * U, 0.97 * tone, 0.93 * tone, 0.84 * tone, 1, 10 * U)
                text(cx, 660, card[2] :: string, fit(card[2] :: string, 50, HAND, 396), HAND, INK, 1, 1)
                local line = card[3] :: string
                text(cx, 706, line, fit(line, 21, TYPE, 396), TYPE, if card[4] then { 0.17, 0.35, 0.20 } else FADED, 1, 1)
            end
            draw_button(116, 802, "A", say("choose"), WOOD)
            draw_close(1376, 802, WOOD, say("hold"))
            draw_button(270, 802, "Y", Book.orders.watch_label(), WOOD)
            Book.orders.draw_watch(690)
        end,
    }
    apps = { home }
end

return Book
end

return Book
