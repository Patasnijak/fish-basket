# Changelog

## 2.0.0

**New**

- **Cook it yourself:** Jason stands at the grill with a spatula and turns three fillets. Green is perfect, gold is good, and how well you do decides how much health the fish bring: up to 50 % more, or less if they are raw or burnt. You can press a fillet down, throw it up for a trick, and eat the last one right away
- **Fish burger:** he eats bite by bite, at the grill, from the basket and while he walks. Hold the button and he finishes it by himself
- **Call a fish buyer:** he comes to you with his stand, pays 40 % less and can be called again 10 minutes after a deal
- **Stamp card and big orders:** ten stamps from one customer, then 10 % off the next delivery and a big order that pays 50 % more
- **Basket, a new page in the app:** open the basket, eat, grill here, call the buyer, and a map of your own places with navigation. A heart shows how Jason feels and what a fish would bring
- **Settings:** markers on the map, the cooler's marker, order notes, the pocket watch (while you play and in the app), the fish display at the grill, and the controller shortcuts can be changed or switched off (ideas by midgta and MiracleNomad)
- Logos of the restaurants and shops on the orders
- The help in the app is complete now: 25 pages, from the basket, prices and the map to grilling, keys, prompts and settings
- If you take the rod or harpoon in the app where the game allows no weapons, the message says that you have it with you
- Changing the rope in the app counts at once, also while Jason has the harpoon in his hands. With "ask every time" he is asked as soon as the app is closed
- After diving the cooler no longer comes by itself: the basket menu brings it when you want it. On your own boat it still goes onto the deck
- Messages are a line of text at the bottom instead of the game's big panel
- Eat a fish in the basket menu: with both kinds in the basket you first choose grilled or raw. On the page Basket he can eat with full health too
- At the grill hold Circle / B (Backspace) to stop, as long as you have not turned anything. The fish go back into the basket raw

**Better**

- The weights of 40 species now fit the game (numbers from Leonida Fishing Club by MrCloudy2). Some fish pay more, some less
- At the grill one list with all your fish, instead of two lists in a row
- Messages about frame generation say what to do (idea by YunxiRamito)
- An order for one single fish has its picture in the middle of the note, notes are taller while there are three or fewer
- "Next grill too close" also shows in the list, and stays long enough to read

**Fixed**

- After going back with Circle / B a menu could still show the words of the one before, such as the name of a fish on "Sell all"
- Confirming right after a list opened could sell a fish you hadn't seen yet
- The Equipment page didn't always know what Jason has in his hands
- Your own grill could stand a little too high or too low after loading
- In shallow water the cooler came and went again and again, with a message every time
- Installer: an open launcher was taken for the running game, and with the Native renderer of Vodka Continued the running game was not noticed
- Installer: with Vodka Continued the PlayStation prompts set in the launcher were not found, so the mod showed A and Y

## 1.9.0

**New**

- **Equipment:** the third page of the app hands you the fishing rod or the harpoon wherever you are
- **Settings in the app:** give the mod other keys on the keyboard. They are kept when you update (idea by midgta). Keys the game needs are refused, taken ones are swapped, and one button sets everything back
- **Help:** 13 pages about everything the mod can do, with the keys you have set. It moved from the orders to the settings
- **Button prompts:** with Fish Scale 1.4.0 the mod shows PlayStation or Xbox as set in your runner and follows within a second when you change it (Larp More Better and VODKA). You can also choose in the settings
- **Chinese,** Simplified (translated by MYAOAYM) and Traditional (translated by jermaineho)
- **Harpoon with or without the rope:** always, never or ask, on the Equipment page or in the basket menu. The question no longer has to come every time

**Better**

- New pictures on the first page of the app, and a dark plate below all buttons, so they are easy to read
- More space between the buyers beside the map in the app
- Weights show two digits like the game's catch screen: 1.05 kg, not 1.1 kg
- Shops and food stands write their own lines on the orders; a mini mart no longer talks about a full house

**Fixed**

- In the mission Recalibration the fish in Cal's cooler was taken for a second catch

**Changed**

- Real time in the app is now **T** on the keyboard instead of **M**, which opens the map in some runners
- README: the harpoon works under water, on a boat and on land. Only in and close around safehouses the game allows no weapons

## 1.8.1 – 2026-12-30

- **Fixed:** your stash bag could disappear when you took the cooler while carrying it. Jason now asks you to put the bag down first (reported by nfcintra)
- **Fixed:** standing right at the cooler, its button could stay away until you walked off and came back
- **Fixed:** PlayStation buttons with an Xbox controller. Who copied every file of the download by hand also copied the two files meant for PlayStation prompts. They are now in a folder of their own, `PlayStation-buttons` (reported by jermaineho)
- `TURN_BUTTON = "A"` or `"X"` now also counts for the app on the phone, not only at the grill and for the harpoon
- README: what to do when a message at the edge of the screen is cut off

## 1.8.0 – 2026-12-29

**New**

- **Fish orders:** a new app on Jason's phone. 28 restaurants, bars and shops pin notes to a board: plain orders, fresh fish, big ones, harpoon only, or caught at night. Up to 3 at a time, with a time limit, a stamp on the receipt when you deliver, and stars from regular customers (+5 % pay each)
- **Accepted orders on the screen:** a small note for each, with what is missing, the time and what else the buyer asks for. The time of a night order only starts at 22:00
- **Fish Book:** all 49 species with photo, place, time and your record; the missing ones as a shadow with a hint where to look
- **Order book, map and help** in the same app. The map has all buyers, navigation, and where you last caught each fish
- **Pink markers** for buyers whose order you have complete, wherever you are
- **Pocket watch** with the game's time in the app, and on the screen while a night order is open (△ on the app's first page: night orders, always or off). □ / M shows the real time
- **30 fish buyers** instead of 7: restaurants pay 10 % more, stands and shops the normal price, bars 10 % less
- **Sell to the staff:** hold L2 at somebody who works in a restaurant, a shop or a bar, and "Greet" becomes "Sell fish" or "Deliver order"

**Better**

- **Bring the cooler here** also works when it is in a far away car or boat. It stands right beside you, and on a boat straight on the deck. The menu shows how far away it is
- **Put the cooler away with its fish** and set it up again anywhere
- **Throw several fish away** one after another; the least fresh is on top
- **Selling one by one** tells you after every fish what you got
- **Buttons:** the mod shows those of what you used last, controller or keyboard
- **The picture of basket and cooler** is always on the left, on wide screens too. `PICTURE_SIDE` and `PICTURE_SCALE` change that
- **Jason walks off** right after putting the cooler down; before, he stood still for about 3 seconds

**Fixed**

- Cartons could stay behind after carrying the cooler, for example in the water beside the boat
- With the cooler in a moving car, coolers could fall onto the road
- On a boat, the cooler could land in the sea first when something lay on the deck
- The cooler's marker could be missing on the map

**Changed**

- Chuck's Tackle & Shot no longer buys fish
- **Two new files, `Patasnijak_FishBasket_book.luau` and `Patasnijak_FishBasket_orders.luau`.** They belong into `scripts\lib`; the installer puts them there. The folder `Patasnijak_FishBasket` has many new pictures
- Needs VISE 1.1.0 or newer. Tested with VISE 1.1.0 and 1.2.1 on Larp More Better 0.8.1, on 16:9 and 21:9 screens

## 1.7.1 – 2026-12-27

- **Fixed:** in a crowded reef (about 90 fish around you) the mod could miss the fish you had just hit with the harpoon: no rope, no button, and the spear counted as lost
- **Fixed:** when a big fish took two spears, you got only one of them back
- **Fixed:** thin fish like the moray could weigh less than their kind ever does when you harpooned them
- **Real photos of all 49 fish** in the picture of your basket and cooler
- Two parts of the script moved into the **new file `Patasnijak_FishBasket_parts.luau`**. It belongs into `scripts\lib`; the installer puts it there. If it is missing, the mod tells you in the game
- Tested with VISE 1.1.0 on Larp More Better 0.8.1

## 1.7.0 – 2026-12-27

- **Freshness:** a fish just caught pays 20 % more, an old one less, and after 5 hours of play in the basket it is rotten. In the cooler everything takes 8 times as long, and grilled fish keep 4 times as long. Rotten fish can't be sold or eaten; throw them away in the menu. Settings: `FRESH` (`on = false` turns it off)
- **Look into your basket and your cooler:** a picture shows your fish with name, weight, price and freshness, and it changes while you move them. With fish in both, you see the basket above and the cooler below, and how far away the cooler is. The picture replaces the message that darkened the whole screen
- **Move fish between basket and cooler,** one by one or all that fit
- **Set up the cooler whenever you like** in the basket menu, or bring it to you from far away. An empty cooler stays until you put it away
- **A second button at your catch** (△ / Y) puts the fish straight into the cooler, and sets it up if there is none
- **Fish buyers** only offer what can be sold, and tell you why something can't
- **Fewer messages:** no more window that darkens the screen after you keep, move or throw away a fish. What you may not expect (basket or cooler full, a fish going off) is a short line at the bottom
- **Fixed:** a cooler you put down on a boat hung in the air, and you couldn't take it again once the boat had moved. It now stands on the deck and has its menu there too (△ / interact)
- **Harpoon:** a big fish may live through a hit. That no longer counts as a missed spear, and once you take the fish, all the spears that hit it come back
- **Fixed:** the cooler had no button while a rod you put away or lost still had its lure in the water
- **Fixed:** the cooler's lid was open in the trunk after loading a save
- **New folder `Patasnijak_FishBasket`** with the pictures. It belongs into `scripts`; the installer (1.3.3) puts it there
- Freshness, moving fish between basket and cooler, and showing what's in the cooler are based on ideas by [BryanCisf](https://github.com/BryanCisf30). Thank you!
- Tested with VISE 1.1.0 on Larp More Better 0.8.1

## 1.6.3 – 2026-12-27

- **Spanish:** all texts and fish names, translated by [BryanCisf](https://github.com/BryanCisf30). The mod follows the language of your game; `LANGUAGE = "es"` sets it for good
- **Menus:** "Sell all" could open the list of single fish instead, when the mod missed a quick press of the D-pad. The mod now also reads the controller and the keyboard directly and keeps the highlight in line (found and first solved by BryanCisf)
- **Runs on Larp More Better.** With frame generation the buttons, the lure's glow, the fire and the smoke are now drawn without pictures (needs VISE 1.0.1 or newer)
- **The grill cover** comes off and goes back on without flickering
- **Jason's hand comes down sooner** after a fish goes into the cooler
- **Fixed:** when the script was reloaded or the game loaded while Jason carried the cooler, it could end up inside the car it came from
- **Fixed:** the covered grill at a grill spot was gone after loading a save, until you went away and came back. Map markers now come back after loading too
- **New file `Patasnijak_FishBasket_text.luau`** with all texts. It belongs into `scripts\lib`; the installer puts it there. If it is missing, the mod tells you in the game
- **Installer 1.3.2:** searches your drives for runners with VISE, shows them by name, always asks which one to use, and leaves backup folders alone
- Tested with VISE 1.1.0 and 1.0.1 on Larp More Better 0.8.1

## 1.6.2 – 2026-12-27

- **Harpoon with or without the rope:** each time you put on the diving gear, two buttons ask. ✕ / A (keyboard Y) = with rope, ◯ / B (N) = without: swim to the fish and take it yourself, the spear comes back with it. Settings: `ask` and `ask_keys` in `SPEAR`
- **Focus (L3 + R3) also marks the fish your spear is stuck in** when you dive without the rope, with name and distance. Spears that missed now show up to 150 m away
- **Fixed: a hit in the middle of a school was sometimes taken for a miss**, so there was no rope and the mark was in the wrong place
- **Fixed: buttons and marks stayed on the screen in the pause menu.** Everything the mod draws now disappears there
- Tested with VISE 0.9.8 on VODKA 0.9.1

## 1.6.1 – 2026-12-26

- **The fishing line no longer snaps at once** (reported by players): one short, strong pull was enough. Now it only snaps when you keep reeling for about 1.5 seconds above the limit, never in the first 3 seconds after the bite, and letting go helps right away. Leading the fish with the rod never counts, only reeling does. Works with stick, "hold to reel", keyboard and mouse
- **Line tension bar:** as long as your lure is in the water, a bar shows how close the line is to snapping. Green = fine, yellow = careful, red = let go. It replaces the subtitle, which often ran into Jason's lines. Setting: `LINE_BAR`
- **Names:** Salt Fish and Candy Fish are now called that
- **Installer 1.3.1:** also finds Vodka Continued, Tequila and runners that keep the game in a `bin` folder
- Tested with VISE 0.9.8 on VODKA 0.9.1

## 1.6.0 – 2026-12-23

- **Harpoon fishing:** a fish you hit hangs on a rope. ✕ / A (E) pulls it in, with the spear, into the basket or cooler. ◯ / B (Q) lets it go and gives the spear back. The rope is 12 m long and drags the fish along when you swim away. Under water and from a boat
- **Harpooned fish weigh what their size suggests**, and about 1 in 15 is a trophy
- **Find your spears:** focus mode (L3 + R3) shows where spears that missed have landed, with the distance
- **Cooler on the boat:** out at sea the cooler stands on the deck of your boat and rides along. While you dive it waits until you're out of the water
- **The cooler looks for firm ground:** on a jetty it no longer lands in the water
- **Look at your catch as long as you like** (requested by players): it's no longer kept by itself after 3 seconds. A button at the fish says ✕ / A – Keep, ◯ / B throws it back. `RELEASE_SECONDS = 3` brings back the old way
- Fewer messages: the game already shows name and weight of your catch
- New settings: `SPEAR`
- New picture `Patasnijak_FishBasket_circle.png`; the installer copies it
- Tested with VISE 0.9.8 on VODKA 0.9.1

## 1.5.0 – 2026-12-22

- **Fire and smoke in the grill:** embers and small flames flicker under the grate and wander, smoke rises. They stay behind the fish and behind Jason's hands
- **Turn the fish:** a bit before half time a button shows over the grill. ✕ / A (E) turns the fish over; they come out browned and with grill marks. Optional
- **New fish buyers:** Peterson Fisheries (easy to reach by boat) and Fish Bits Seafood Processing (at the crates on the quay)
- **Palmer Fisheries is guarded and pays for it:** 25 % more, or 50 % more if you get there unseen and without violence. The map says so, and a message tells you when you've been noticed
- **New keyboard keys:** Page Down (basket, was F9), Page Up (eat, was F8), Delete (trunk, was F7). VODKA uses F5 to F11 itself
- **First catch:** a short hint explains the basket and the cooler, once
- **Your cooler is on the map**, also when it is in your car (`COOLER_BLIP`)
- **At the cooler with the rod in hand:** the prompt now shows too, and pressing it tells you to put the rod away first
- **Drawing is off?** The mod tells you once in the game when VISE can't draw the glowing lure and the fire, and how to fix it
- Look of the grill in the settings: `GRILL_LOOK`, `TURN_KEYS`, `TURN_BUTTON`; the guarded buyer: `GUARDED`
- **Installer 1.3.0:** checks `vise.ini` and, after asking, sets what VISE needs to draw (`frame_gen_compat = off`, with a backup). Shows ✕ instead of A when PlayStation prompts are set in VODKA
- Tested with VISE 0.9.7

## Installer 1.2.0 – 2026-12-22 (mod unchanged, still 1.4.0)

- AmericasLauncher now runs VODKA from `%LOCALAPPDATA%\vodka`. The installer finds that folder, skips the old build folder and tells you if VISE is still missing there
- Your own fish buyers and grill spots are copied over from the old VODKA folder
- Also finds the CNF-Larp folders

## 1.4.0 – 2026-12-21

- **Basket first, cooler for a big catch:** every catch goes into your basket (now 6 fish, always with you). Once it's full, the cooler appears behind you (now 20 fish)
- **Carry the cooler:** at the cooler, Triangle / interact opens a menu: *Carry the cooler* (both hands, the game's own carrying) or *Fish into the basket*. Put it down with □ / X or L1 + D-pad down
- **Load it into any car:** at an open trunk or tailgate, D-pad right (F7) loads the carried cooler and takes it out again. After loading a save the cooler is found in your car again; if the car is gone, it stands behind you with all its fish
- **Fish buyers:** choose to sell from the basket, from the cooler (carried or within 15 m) or both. Clear messages when the cooler is in the car or too far away. An empty cooler is put away
- **Real grilling:** grill spots have a covered gas grill with a bag of charcoal. "START GRILL" opens it, Jason stands at the grill and the fish lie on the grate. Grill time 15 s, +5 s for each extra fish
- **Grill anywhere:** L1 + D-pad up (2 s) → *Grill here (just now)*. Your own grill spots must be at least 1 km apart (`GRILL_SPACING`)
- **Basket = eating and grilling, cooler = for selling:** you eat and grill only from the basket, and not while carrying the cooler
- **Basket menu:** L1 + D-pad down / F9 lets you eat a fish of your choice (also at full health) or throw one away
- **Menus:** ◯ / B goes one menu back. Messages are shorter and close with ✕ / A
- Jason's House is no longer a grill spot (its spot lay inside the house)
- A basket from 1.3 with more than 6 fish is kept in full
- Tested with VISE 0.9.5

## 1.3.0 – 2026-12-20

- **Cooler box:** every catch goes into a cooler with ice behind you. Throw it back with ◯ / B within 3 seconds, or put it in at once with L1 + D-pad down. "TAKE COOLER" at the box moves all its fish into the basket. The cooler stays put, leaves the world when you're far away and comes back, and is saved with your story save. `COOLER = false` brings back the old way
- No more throw-back animation after the catch: your character simply puts the rod away
- **Glowing lure:** the dot now hides behind your character, people, cars and walls
- **New file names:** `Patasnijak_FishBasket.luau`, `Patasnijak_FishBasket_glow.png`, `Patasnijak_FishScale.asi`. The installer removes the old files and moves your own spots over
- Installer 1.1.0 with a new banner and a link to GitHub
- Tip for frame generation (VODKA): `frame_gen_compat = off` in `vise.ini` if the glowing dot never shows
- Tested with VISE 0.9.1

## 1.2.1 – 2026-12-20

- **Installer:** `Install-Patasnijak.cmd` finds your runner folders with VISE, installs or updates Fish Basket, removes it again, and shows what is installed. Replaced and removed files go into a backup folder
- No changes in the mod itself

## 1.2.0 – 2026-12-20

- **Glowing lure:** while your lure is in the water, a small red dot pulses on it (fades in, out, short dark pause), with a faint red light at night. `LURE_GLOW = true/false`. Needs `fish_scale.asi` 1.3.0 and the new `fish_basket_glow.png`
- `fish_scale.asi` 1.3.0 also reports the lure

## 1.1.0 – 2026-12-19

- **New plugin `fish_scale.asi` (optional):** the basket uses the real weight from the catch screen instead of a rolled one
- **The line can snap:** keep reeling while the fish fights and the line gets tight, then snaps. Wait until it calms down, then reel in again. `LINE_SNAP`: easy / normal / hard / off (needs the plugin)
- **Remove your own spots:** hold L1 + D-pad up (Shift + F9) at one of your own fish buyers or grill spots to remove it
- `vise.log` now says whether raw fish made you sick
- Tested with VISE 0.9.0

## 1.0.0 – 2026-12-17

First release.

- Keep caught fish in a basket (up to 20), saved with your story save
- Sell at 5 fish buyers (including two in Key Lento): single fish, all, or only common ones
- Grill at 4 grill spots, eat to restore health; raw fish heals less and can make you sick
- Add your own fish buyer or grill spot anywhere
- 49 species in four rarities; price by size and rarity, trophy bonus
- Keyboard and controller support
- English and German text, pounds/ounces or kilograms, following the game settings
