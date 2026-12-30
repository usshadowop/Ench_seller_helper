# Code overview

Ench Seller Helper, version 0.59.0. One global table, `EnchSellerHelper` (`ESH` in every file); each file hangs its
part off it. Files load in `.toc` order.

## Files

| File | What it holds |
|---|---|
| `EnchSellerHelper.lua` | The core: saved settings and defaults, `ESH.on(event, fn)` (every file's events go through one frame), `ESH.refresh()` (redraws whatever is open), messages (`ESH.template`, `ESH.fill`, `ESH.messageFor`, `ESH.buildMessage`, `ESH.label`; `ESH.LIST` stands for the ticked list wherever a recipeID goes), sending (`ESH.send`, `ESH.tradeChannel`), the `/esh` command, `ESH.version()` (the `.toc`'s `## Version:`; since 0.60.0 shown in the settings window's title only, S7). |
| `Pause.lua` | (0.61.0, S13: wow_addon_notes research/OFF-SWITCH.md) The Pause switch: `ESH.paused` (saved `db.paused`), `ESH.PAUSE_OK` (the events a paused addon still takes), `ESH.setPaused(on)` (stops an AH scan, closes every window but the settings and Feature explanations, `pauseExempt`, and brings them back on resume), `ESH.pauseCommand` (`/esh pause`). Every `OnEvent` / `OnUpdate` / hook checks `ESH.paused` first (the core's `ESH.on` dispatcher once for every file); the tests sweep for it. `Window.show` / `toggle`, a bare `/esh` and the minimap button open the settings while paused; `/esh` refuses all but pause, settings, help, ?, version. |
| `Enchants.lua` | `ESH.Enchants`: reads the open Enchanting window (`read`), keeps the recipes per character, the link (`link`), the ticked list (`tick`, `isTicked`, `tickedIDs`, `untickAll`), the rows the window shows (`rows`), Open Enchanting (`open`). 0.21.0: casting (`cast`: `C_TradeSkillUI.CraftRecipe`, then `castCheck`). 0.24.0: each recipe's variable (`var`, `byVar`, `assignVars`, `varPrefix`). 0.16.0: the skill-up arrow (`skillUp`, `SKILL_UP`, `skillColor`) and how many you can make (`count`, with `windowOpen`; `materials` for the tooltip). 0.66.0: the rods (`tools`, `missingTool`). |
| `Nearby.lua` | `ESH.Nearby`: the people around you (`people`, `list`) from nameplates, target/mouseover, say/emote, and the zone scan (`scanZone`, a /who). Not from Trade or other channels (0.2.0), nor yells (0.3.0). Not saved. |
| `Window.lua` | `ESH.Window`: the main window (`/esh`): the message box, Find, All recipes, the list bar (Say, Yell, Trade, Whisper for the ticked list; Untick all), a row per enchant with Cast, a tick box, its variable (0.24.0: `putVar`, `putText`, `lastLine`), Say, Yell, Trade, Whisper and Msg; the box for an enchant's own message. Also the shared UI helpers (`ESH.tip`, `ESH.button`, `ESH.backdrop`, `ESH.insertLink`) and folding a window to its title bar (`ESH.collapsible`, `ESH.setCollapsed`, `ESH.syncCollapsed`, 0.7.0; `ESH.setFullHeight` for a window whose height follows its rows, 0.60.0). (0.60.0) Every window alike (`ESH.windows()`: the `EnchSellerHelper...` names in `UISpecialFrames` less stand-ins, plus `ESH.EXTRA_WINDOWS`): at `PLAYER_LOGIN` each gets Raise on show and on a mouse press, and one the addon does not place itself (`placesItself`, or its own `savePlace`) keeps where it was dragged (`db.places`, `ESH.restorePlace`). `ESH.backdrop` lays a solid fill under every window (S12). (0.62.0, S16) Minimize all: the gold button `EnchSellerHelperMinimizeAll` 20 px left of the main window's - / + (`ESH.openFoldable`, `ESH.allMinimized`, `ESH.minimizeAll(on)` through `setCollapsed`, `ESH.paintMinimizeAll` on every fold, show and hide; `/esh windows minimize | expand`). Everything but the title bar lives in `Window.body`; the title bar holds the settings cog (0.12.0; 0.60.0: the owner's yellow gear `ESH.GEAR`, `media/Gear.tga`, 4 px clear of the X, the - / + 4 px left of it: `ESH.TITLE_X1`, `TITLE_X2`; a click opens the settings window, 0.50.0). 0.69.0: Close all (`ESH.closeAll`, what Escape does). |
| `Whisper.lua` | `ESH.Whisper`: the whisper panel beside the window (0.34.0: a child of the main window itself, so it stays when the main window folds; its own body is `Whisper.body`), the checks (`checked`, `prune`, `clear`), whispering (`whisper`, `whisperTarget`) and the "Whisper again?" box (`ask`); each name with its level (`levelText`, 0.9.0). |
| `Macros.lua` | `ESH.Macros` (0.8.0): the action-bar macros, one per kind (`LIST`: Whisper target, Say, Yell, Trade; each one `/esh` line), made or rewritten by name (`make`, `find`) and put on the cursor; the Macros window (`open`, `toggle`, `refresh`). |
| `Minimap.lua` | `ESH.Minimap` (0.4.0): the minimap button (`button`), placed by its angle (`place`), shown or hidden (`refresh`, `set`, `/esh minimap`); (0.68.0, S23) a red X (`button.cross`, two rotated bars) shown while paused by `paintPaused` (in `ESH.refreshers`); a click toggles the window, a right-click the settings (0.10.0), a drag moves it along the minimap's edge. |
| `Classes.lua` | `ESH.Classes` (0.20.0): class whispers. The game's class list (`list`, `name`, `color`), a class's whisper (`get`, `links`, `template`, `messageFor`, `fill`), who gets one (`whisperFor`, `any`; 0.24.0: `named`, a message that names enchants by variable, counts), and the window: classes on the left, the picked one's message, enchants (`useTicked`) and line in the middle (`select`, `open`, `toggle`), and (0.24.0) your enchants by variable on the right (`paintVars`, `putVar`, `put`). (0.28.0) The stats each class wants: `WANTS` (class -> specs -> stats), `statOf` (an enchant's stat from its name), `wants`, `wantedBy`, `wantsText` (the line beside the class name), `wantsTip`; the picked class's wanted enchants are gold with a band in both lists. |
| `Pricing.lua` | `ESH.Pricing` (0.26.0): enchant prices. A material's price (`matPrice`: your own `db.matPrices`, else (0.43.0) `Scan.price` up to `Scan.FRESH_HOURS` old (kind `"ah"`), else Disenchant Flips' `DisenchantFlips.Prices.price(itemID, house)` live then last reading, this house then the other (`flips`, `houseName`), else an older scan, else TSM's DBMarket), an enchant's raw mat cost from its kept reagents (`cost`), its percent (`pct`, `setPct`; `db.priceDefault`), its price rounded to the silver (`price`, `round`), the words `{price}` `{matcost}` `{diff}` `{pct}` and numbered ones, and `{cut}` / `[cut]` (0.29.0: the price at the universal cut, `cut`, `cutNote`, `cutWords`) (`words`, `isWord`, `fillWords`, called by `ESH.fill`), the price line (`line`, `setLine`, `DEFAULT_LINE`) and whether an enchant's buttons send it (`isOn`, `setOn`). The Price box (`open`, `paint`, `close`, `/esh price`): materials with a price box each, the mat cost, the percent box, the line, the preview, the send-from-its-buttons tick, Say / Yell / Trade / Whisper (`"price:ID"`). Text: `money`, `parseMoney`, `parsePct`, `pctText`, `diffText`. A ticker repaints the box and the main window every 5 s (`REPAINT`). |
| `Auto.lua` | `ESH.Auto` (0.51.0): auto mode. (0.80.0) `candidates` keeps one version of an enchant (`Enchants.family`): (0.81.0) the better skill-up, else the better `Enchants.rank`. (0.76.0) The cost limit (`maxCost`, `setMaxCost`: `db.autoMaxCost`, copper; the Max box `EnchSellerHelperAutoMax` on the list bar): `candidates` leaves out an enchant whose `Pricing.cost` is over it, unpriced ones stay. `candidates(class)` (enchants with `Enchants.count` > 0, the class's wanted ones via `Classes.wants` when the class has a `WANTS` table, sorted by `Enchants.skillUp`: (0.67.0) orange and yellow as one group by `Pricing.cost` cheapest first, priced before unpriced, then rank, points, name; then green, then none), `build(template, class)` (greedy: each candidate kept when the filled line still fits `MAX_CHAT`; Price / Cut figures after each link, the cut note once), `messageFor(kind, class)`, `label`, `idFor(class)`; `ESH.AUTO` = "auto", "auto:MAGE" wherever a recipeID goes (`ESH.autoOf`). The list bar's Auto / Price / Cut ticks (`buildUI`, `paint`). |
| `Scan.lua` | `ESH.Scan` (0.43.0): the auction house scan of your materials. `mats` (every reagent item of every recipe on the list, with how many use it), `start` / `step` / `read` / `finish` / `stop` (one `C_AuctionHouse.SearchForItemKeys` per 100 keys, each key with the item's level, read at `AUCTION_HOUSE_BROWSE_RESULTS_UPDATED` / `_ADDED`), `price` (copper and `{ age, n }`), `house` / `houseKey` (realm-faction), `summary` / `short` (the words for the windows). Starts by itself once per auction house visit while the main window is shown and the last scan is older than `AUTO_MINUTES` (10). The AH mats window (`open`, `toggle`, `paint`, `/esh mats`, `/esh scan`; Scan now). |
| `Find.lua` | `ESH.Find` (0.15.0): the answers box. Who counts as answering (`why`), (0.91.0) a trade with someone you whispered (`onTrade`), the list (`list`, `add`, `dismiss`; 4 rows), the rows' secure Find buttons and their macro (`macro`), Reply, laying out (`layout`, held until combat ends), `open`, `toggle`, `close`. (0.63.0) Cast buttons `F.CAST_W` wide with the skill-up arrow (`ESH.makeSkill` / `paintSkill`) and a name cut to fit; `open` shows the box empty too (`ui.empty`; `layout(keep)`), from the main window's Answers button `EnchSellerHelperAnswersButton`. (0.65.0) Each row's secure Trade button (`EnchSellerHelperFindTradeN`, `tradeMacro`: target, then /trade), lit by `paintRange` every 0.25 s (`unitFor` key → target / mouseover / nameplate, `inTradeRange`: `CheckInteractDistance(unit, 2)`). (0.60.0) Folds like the others (rows in `EnchSellerHelperFindFrameBody`; not in combat, `secureInside`); Escape reaches it through a stand-in in `UISpecialFrames` (`F.standIn`, `EnchSellerHelperFindEscape`), since a frame holding secure buttons cannot be there itself. |
| `Given.lua` | `ESH.Given` (0.34.0): what you gave whom. `mark`, `has`, `ids`, `text`, `short` ("Enchant " cut off); by itself from a trade (`TRADE_SHOW` partner "NPC", `UNIT_SPELLCAST_SUCCEEDED` for an enchant recipe = spell ID, committed by `UI_INFO_MESSAGE` `ERR_TRADE_COMPLETE` or `TRADE_ACCEPT_UPDATE` 1,1 then `TRADE_CLOSED`; `complete`); the Gave box (`open`, `paintBox`, `close`), opened from the answers box's Gave buttons. (0.63.0) The thank-you (`thanksFor`, `sendThanks`): (0.83.0: whoever accepted first) once the trade completes (`complete` → `thanksDue`), the box `EnchSellerHelperThanksFrame` (`G.ask`: Send thanks / Not now). |
| `Invite.lua` | `ESH.Invite` (0.52.0): auto invite. Off to start with (`db.inviteOn`; `setOn`, `toggleOn`). Watches `I.FROM` (Say, Yell, `CHAT_MSG_CHANNEL`, whispers; guild off; `db.inviteFrom[kind]`). `match(text)`: a link to one of your enchants, else the words made plain (`plain`), each turned into a known word by `canon` (alias tables, the word, a prefix of 3+, or one letter off from 5 letters / two from 8 with a swap counting one, same first letter; cached per word, the index rebuilt by `build` when the enchant list changes); an enchant matches with all its effect words and its slot (or an uncommon effect word one slot has), a grade in the line must be its own; seller lines skipped. `heard(kind, text, sender)`: guards (self, `db.inviteGap` minutes per person in `I.recent`, already grouped, `cannot()`: not leader / party full), then `C_PartyInfo.InviteUnit(sender)` straight from the chat event (not restricted), a sound, the waiting list `I.waiting` and the window. `whisper(w)` / `whisperNewest()` (the binding, the rows' Whisper, `/esh invite whisper`) sends `message(w)` (`db.inviteLine`, `{name}`, `{enchant}`) from the click or key press and makes a whisper check. `CHAT_MSG_SYSTEM` notes "already in a group" etc. on the row. (0.56.0) Location specific (`db.inviteLocOnly`, `locOnly`): `here()` (the `I.CITIES` entry for `ESH.locCode()`, else the zone's name), `namesHere(text)` (a code, or the name as one word or two, fuzzy from 7 letters, any first letter); checked after the enchant match. The window (`open`, `toggle`, `paint`, `slash`). |
| `Requests.lua` | `ESH.Requests` (0.58.0): enchant requests. `R.EVENTS` (Say, Yell, `CHAT_MSG_CHANNEL`, whispers, guild) -> `heard(kind, text, sender)`: when `db.requestsOn` and (with `db.requestsCityOnly`) `inCity()` (`ESH.locCode()` or `R.CITY_ZONES`), `read(text)` (0.70.0) says "ask" (`Invite.match` with `fits`: the rank or number the line names must be your enchant's, `amount(id)` from the spell description; `advert` lines are nothing): logged unless the same person asked for it in the last `REPEAT_MINUTES` (`R.recent`, this session); else a line for another rank, or that `asksForEnchanter` (ench/chanter plus a buyer word, not `Invite.seller`, not "trainer") goes in `other`. `recount()` at login re-reads the old counts once (`db.requests.ranked`). `tally(secs)` (per enchant: asks, people, last, newest lines), `others(secs)`, `clear`. The window (`open`, `toggle`, `paint`, `slash`; Hour / Day / Week / All, Clear twice). Sends nothing. |
| `Restock.lua` | `ESH.Restock` (0.74.0; loaded right after Scan.lua): the Restock window and the only purchases the addon makes. What you want (`casts`, `setCasts`, `clear`: `char.restock`), what it takes (`lines`: need, have (`have`: bags and bank), mail, left, low from `Scan.house().prices` or a newer read (`lowSeen`), cap, status; `total`), the most a unit may cost (`cap`, `setCap`, `usual`: a typed Price box price, TSM DBMarket, the scan's lowest; `overPct`, `setOverPct`). The gate (`busy(press)`: closed, ours (`hold`), gate, itemsniper (`ItemSniper.IsScanning()`), scan, hand (`MouseOnWindow`, reads only); `why`). Reading (`next`, `read`: `SendSearchQuery` with the item's level or `RefreshCommoditySearchResults` for a held key; `OnRows` at `COMMODITY_SEARCH_RESULTS_*`; `decide`; `step` every 0.25 s while the window is shown; `skip`, `unanswered`, `notStackable`). The press (`press`, `EnchSellerHelper_RestockBuy`: `StartCommoditiesPurchase` from `prep`, `inflight`; confirm or cancel at `COMMODITY_PRICE_UPDATED`; `bought`). The mail count (`MAIL_SHOW` / `BAG_UPDATE_DELAYED` / `MAIL_CLOSED`, `mailTaken`). The window (`open`, `toggle`, `paint`, `enchantRows`, `nextText`, `slash`); (0.75.0) its enchant rows drawn as the main window's (`ESH.makeSkill` / `paintSkill`, `countText`, `Classes.codesAfter`), Slot headings (`slotsOn`, `setSlots`: `db.restockSlots`) and the order (`sort`, `setSort`, `sortKey`, `SORTS`: `db.restockSort`, `db.restockSortBack`). Modelled on Crafting Buddy's `Order.lua`, commodities only. |
| `Log.lua` | `ESH.Log` (0.68.0, S25: wow_addon_notes research/ACTIVITY-LOG.md; loaded right after Window.lua): `ESH.log(kind, fmt, ...)` / `L.add` (the core's `ESH.log` is a no-op until then) appends `{ t, k, m, c }` to `db.log`, trimmed to `L.MAX` (3000) in batches of 100; `L.sent(kind, msg, target)` from every send (`ESH.send`, Given's thank-you, Invite's whisper; Whisper's /wave and Nearby's /who log directly). It wraps `ESH.print` (each printed line logged, kind by `L.PRINT_KINDS`: Not sent -> error, Auto invite -> invite ...), listens to `CHAT_MSG_WHISPER` / `_INFORM` and `PLAYER_MONEY` (`GetMoney` diff), and `L.checkSettings` (first in `ESH.refreshers`) compares the plain values of `db` with a snapshot and logs each change. Requests, Scan, Given and Pause add their own lines. Kinds: `L.ORDER` / `L.KINDS`. The window (`open`, `toggle`, `paint`, `clear`, `slash`; `/esh log`, the main window's Log button): a tick per kind (`db.logHide`), Find, Clear twice, 20 rows newest at the bottom, wheel and bar scroll (`ui.offset`: lines scrolled up from the newest). `pauseExempt`. Sends nothing. |
| `LinkTest.lua` | (0.37.0, TEMPORARY) `/esh linktest`: whispers you four versions of one link (as sent, no `:0`, no colour, neither) to see which the game keeps clickable. Remove once answered. |
| `Help.lua` | `ESH.Help` (0.53.0): Feature explanations. `TOPICS` (key, title, text: a plain-words write-up of each feature, Auto mode first; each under `MAX_CHARS` so it fits without scrolling), the window (topic buttons on the left, the write-up on the right; `show(key)`, `open`, `toggle`, `close`), `/esh help [topic]` (`slash`). Opened from Settings' "Feature explanation" Open... button (`EnchSellerHelperSettingsHelp`, and the Options panel's). **When a feature changes, change its write-up here in the same commit.** Sends nothing. |
| `media/Gear.tga` | (0.60.0) The owner's yellow gear for the settings cog, a copy of wow_addon_notes `assets/Gear.tga` (S5). Not listed in the `.toc`: loaded by its path. |
| `Bindings.xml` | (0.33.0) The key bindings (Options, Keybindings, AddOns): toggle the window, the whisper list (`Whisper.toggle`), the answers box (`Find.toggle`); (0.52.0) auto invite on/off and whisper the newest auto-invited buyer (the only one that sends). Loaded by the client itself, not listed in the `.toc`; the texts (`BINDING_HEADER_` / `BINDING_NAME_`) are in `EnchSellerHelper.lua`. None sends. |
| `Settings.lua` | `ESH.Settings` (0.10.0, loaded last): the settings window (`open`, `toggle`, `refresh`; `/esh settings`, the Settings button, a right-click on the minimap button)., the cog in the main window's title bar (the owner's standard, wow_addon_notes research/OPTIONS-MENUS.md; 0.49.0's drop-down menu taken out in 0.50.0): open the whisper list with the window, the minimap button, `forgetAfter`, `nearbyMinutes`, `tradeChannel`, (0.27.0) the universal cut (`db.priceDefault`, with a line saying what `{cut}` puts in). (0.29.0) A Cut button after All on each line (`EnchSellerHelperSlot<Line>Cut`) and in the class whisper message puts `{cut}` in. The same controls (one builder, `Build`) also make the panel in the game's Options, AddOns tab (`panel`, `category`; 0.13.0: `Settings.RegisterCanvasLayoutCategory` and `RegisterAddOnCategory`, its `OnRefresh` called by the Options window); `refresh` redraws whichever is showing. (0.62.0, S17) Both scroll: the controls sit on a content frame in a `UIPanelScrollFrameTemplate` ScrollFrame (`S.scroll`/`S.content`, `S.panelScroll`/`S.panelContent`); `S.fit` makes the window as tall as the list but at most `S.MAX_SCREEN` (85 percent) of `UIParent`'s height, on each open. |

## Saved data

- `EnchSellerHelperDB` (account): `message` (the All line, once the default message), `messages[recipeID]` (an enchant's own message),
  `kindMessages[kind]` (0.17.0: the Say, Yell, Trade and Whisper lines, `SAY` / `YELL` / `TRADE` / `WHISPER`; none: the All line), `useAll` (0.17.0: every button sends the All line),
  `tradeChannel` ("Trade", or a channel number), `forgetAfter` (minutes a whisper check lasts, 0 = until cleared),
  `nearbyMinutes`, `showAll`, `pos` (the window's place), `collapsed[window name] = true` (0.7.0: folded to its
  title bar), `places[window name] = { point, relPoint, x, y }` (0.60.0: where every other window was dragged), `paused` (0.61.0: Pause.lua), `openWhisper` (0.10.0: the whisper list opens with the main window, `Window.show`), `findPopup`, `findMark`, `findOmw` and `findOmwLine` (0.71.0: Find's whisper to someone it found), `findInvite` and `findInviteLine` (0.72.0: declined invites),
  `findPos` (0.15.0: the answers box pops up, its Find puts the star, where it was dragged),
  `classWhispers[CLASS] = { on, message, enchants = { recipeID, ... } }` (0.20.0: a class's own whisper; CLASS is the game's class file name, "PALADIN"), `levelFilter`, `levelMin`, `levelMax` (0.25.0: the whisper list's level filter), `classFilter[CLASS] = true` (0.36.0: the whisper list's class filter; empty = all), (0.26.0, Pricing.lua) `priceLine` (the price line; nil: `Pricing.DEFAULT_LINE`), `priceAdjust[recipeID]` (percent, + over / - under the mat cost), `priceDefault` (the percent for the rest, 0), (0.42.0) `warnNoMats` (ask before sending an enchant you have no materials for: `ESH.outOfMats`, the box in `ESH.send`), (0.41.0) `thanksOn`, `thanksLine` (the thank-you whisper, Given.lua), (0.64.0) `waveOn` (`Whisper.wave` after the Whisper target macro's whisper), `priceOn[recipeID] = true` (its buttons send the price line), `matPrices[itemID]` (copper: a material price you typed, used first),
  (0.58.0, Requests.lua) `requestsOn`, `requestsCityOnly`, `requestsPeriod`, `requests = { log = { { t, id, label, who, kind, text } }, other = { { t, who, key, kind, text, plain } } }` (oldest first; log cut to `MAX_LOG`, other to `MAX_OTHER`),
  (0.51.0) `autoOn`, `autoPrice`, `autoCut` (Auto.lua's ticks), (0.54.0) `locOn` (the Loc tick: the city code in front), (0.55.0) `autoLine` (the Auto line; set at load by `ESH.defaultAutoLine`; blank: the buttons' own lines), (0.74.0, Restock.lua) `restockCap[itemID]` (copper: the most typed for a material), `restockOverPct` (percent over the usual price; nil: 25), (0.43.0) `ahScan["realm-faction"] = { at, asked, found, none, unloaded, prices = { [itemID] = { p, n, t } }, levels = { [itemID] = itemLevel } }` (Scan.lua: the scanned lowest price and quantity; `n = 0` none listed at the last look; the level each key was answered with),
  (0.68.0, Log.lua) `log = { { t, k, m, c }, ... }` (the log, oldest first, the newest 3000; c: the character), `logHide[kind] = true` (a kind unticked in the log window).
  (0.33.0) `scale` (the main window's size, 0.7 to 1.5, `ESH.scale` / `ESH.setScale`, applied by `Window.applyScale`), `minimap = { show, angle }` (the minimap button: shown or
  not, degrees around the minimap, 0 = east, 90 = north; 235 to start with).
- `EnchSellerHelperCharDB` (per character): (0.74.0, Restock.lua) `restock[recipeID] = casts`, `restockMail[itemID] = units bought and not yet taken from the mail`; `enchants[recipeID] = { name, link, icon, slot, enchant, skillUp, reagents, tools, var }`
  (0.24.0: `var`, the enchant's variable without braces, "bracer1": given once by `Enchants.assignVars`, kept on re-reads)
  (0.16.0: `skillUp = { d, n }` or false, the game's relative difficulty 0 to 2 and skill points; `reagents = { { items = { itemID, ... }, need }, ... }`, the required basic materials) (0.66.0: `tools = { "Runed Copper Rod", ... }`, the rods it needs; `toolStandIn[name] = true` when a read saw the game accept another item for that rod),
  `ticked = { recipeID, ... }` (0.6.0: the ticked list, in the order ticked), (0.34.0) `given[key] = { name, enchants = { [recipeID] = time } }` (Given.lua; kept apart from the checks),
  `whispered[key] = { t, name, enchant, n, traded, ids }` (0.34.0: `ids`, the enchants the whisper linked, `ESH.linkIDs`) (key: the lower-case name, `name-realm` for another realm;
  0.23.0: `traded` = the time of a trade with them, `n` = 0 when only traded), `skill`,
  `maxSkill`, `readAt`.

## Main flows

- **Reading enchants.** `TRADE_SKILL_SHOW` / `_LIST_UPDATE` / `_DATA_SOURCE_CHANGED` schedule a read half a second
  later (`Enchants.lua`, its own frame's `OnUpdate`). `Enchants.read` takes only your own Enchanting (skill line
  333), every learned recipe, with the game's link. A read adds and updates, never drops.
- **Arrows and counts** (0.16.0). The read keeps each recipe's `relativeDifficulty` and `numSkillUps`
  (`GetRecipeInfo`) and its required basic materials (`GetRecipeSchematic`). The window shows the game's own
  atlases (`Professions-Icon-Skill-High` / `-Medium` / `-Low`) and `[n]` after the name when n > 0. `Enchants.count`:
  `C_TradeSkillUI.GetCraftableCount` while your own Enchanting is open (`TRADE_SKILL_SHOW` / `_CLOSE` set
  `Enchants.shown`); else the fewest `floor(have / need)` over the kept materials, `C_Item.GetItemCount` summing
  each slot's items. `BAG_UPDATE_DELAYED` refreshes the window. (0.66.0) A rod counts as a material:
  `Enchants.missingTool` (`C_TradeSkillUI.GetRecipeRequirements`' Totem entries and their `met` while Enchanting is
  open; closed, the kept `tools` names looked for in your bags by each slot's link, `C_Container`) makes `count` 0,
  so auto mode skips it, the `[n]` goes, and `ESH.outOfMats` (the no-materials box) names the rod.
- **The link** (0.5.0). `Enchants.link(recipeID)` is what every send, the preview, shift-click and the name's tooltip
  use: the blue spell link `C_Spell.GetSpellLink(recipeID)`, asked for fresh each time (it needs no profession
  window) and kept, so a yellow link kept by an older build is replaced; else the kept link; else
  `C_TradeSkillUI.GetRecipeLink` (the yellow `[Enchanting: ...]`), else the recipe's `hyperlink`; else the name in
  brackets.
- **Which message** (0.17.0). `ESH.template(recipeID, kind)`: the enchant's own message, else `ESH.lineFor(kind)`:
  the All line when `useAll` is on or the button's line is empty, else the button's line. (0.24.0) Any `{word}` that
  is not `{enchant...}` (`ESH.NAMED`) is an enchant's variable (`Enchants.byVar`): `fill` puts that link there, and
  leaves it out of `{enchant}`; an unknown one refuses the line. A line with variables only (`ESH.onlyNamed`) needs
  nothing ticked: `messageFor(LIST)` fills it with no links, and the bar's buttons are on for it. `ESH.fill(template, links)`
  puts the links in: `{enchantN}` the Nth, `{enchant}` the rest joined by `ESH.LINK_SEP`, neither: in front. It
  refuses (nil, why) a number with no link; (0.19.0) with numbers and no `{enchant}` the other links are left out
  (its third value counts them, for the preview).
  The window's lines show each line's length as typed (`Window.paintLines`, on every keystroke). (0.18.0) A line is
  kept as typed (`OnTextChanged` with `userInput`), not only on Enter, since a click on a button leaves the box
  focused; the 1, 2, 3 beside each line insert `{enchantN}` at the cursor (`Window.putSlot`) and keep it; (0.19.0)
  All inserts `{enchant}` (`Window.putAll`; 0.44.0, the owner's call: always one, it holds every ticked enchant;
  before, one `{enchantN}` per ticked enchant).
- **Pricing** (0.26.0). `ESH.fill(template, links, ids)` gathers the enchants a line names by variable, then
  `Pricing.fillWords(template, ids or those, bare)` puts in `{price}` or `{priceN}` (the Nth of `ids`), and
  `{matcost}`, `{diff}`, `{pct}`: `Pricing.words(id)` from `Pricing.price` (cost from the kept reagents, each slot's
  cheapest priced item, times your percent, rounded). (0.29.0) `[cut]` (any case) is first made `{cut}`; `{cut}` / `{cutN}`
  is `Pricing.cutWords(cost)`: the price at `db.priceDefault` (the universal cut, not the enchant's own percent) and
  `Pricing.cutNote()`, "9s (25% under AH mat cost)". (0.44.0) A word without a number is for `bare` (`ESH.bareIDs`: what `{enchant}`
  shows, else the numbered ones, else the named, else all); with several it lists each one's, `ESH.LINK_SEP`
  between ("9s / 41c"; `{cut}` the prices then the cut once; `{diff}`/`{pct}` once when all agree). (0.45.0) `{price}` is the price with
  the percent only when `db.priceModifier` (Settings' Price modifier, `Pricing.modifierOn`) is on; off, `Pricing.words`
  gives the rounded raw cost and 0% for `{diff}`/`{pct}`. (0.46.0) `ESH.fill`'s fourth argument `withPrice` puts each link in
  with `Pricing.priceAfter(id)` after it (none: the link alone). (0.47.0) Callers take it from the "$" tick on the row
  of the line sent: `db.priceAfter[key]`, `ESH.priceAfterOn(key)`, `ESH.priceAfterFor(kind)` (the key `lineFor`
  returns); class whispers use the Whisper row; never the thank-you or the price line. No price for a material: the line is refused with why. The
  callers pass ids: `messageFor` ({recipeID}, the ticked IDs), `Classes.fill` (`Classes.ids`), the window's
  previews. `ESH.template` returns the price line (third value `"price"`) for an enchant with `priceOn`, after its own
  Msg. `"price:ID"` (`ESH.priceOf`) is the price line wherever a recipeID goes: `messageFor`, `label` ("... (price
  line)"), the whisper panel and its checks.
- **AH scan** (0.43.0). With `Scan.ahOpen` (`AUCTION_HOUSE_SHOW` .. `_CLOSED`) and the main window shown, a half-second
  ticker calls `Scan.start` once per visit unless `Scan.recent()`. `step` waits up to `LOAD_WAIT` for items the client
  has not loaded (`GetItemInfo` level, `RequestLoadItemDataByID`), then sends one batch whenever
  `IsThrottledMessageSystemReady()` (also on `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`). `read` takes every browse row for
  a material (any browse answer, not only its own), and with a full answer marks the asked ones not in it as none
  listed. No answer in `ANSWER_WAIT` s: given up. Not restricted, so nothing here needs a click.
- **Sending.** A button's `OnClick` calls `ESH.send(recipeID, kind, target)`: builds the line (`buildMessage(recipeID, kind)`:
  refused over 255 characters), finds the Trade channel for `TRADE`, and calls `C_ChatInfo.SendChatMessage` inside
  that click (it is restricted). The same line to the same place again within 2 s is dropped (double clicks).
- **The Auto line** (0.55.0). A sixth line row under Whisper (`ui.lines.AUTO`, `EnchSellerHelperMessageEditAuto`; its
  buttons Loc / All / Cut put `{loc}` / `{enchant}` / `{cutnote}` in). `Auto.messageFor` builds on `ESH.autoLine()`
  (blank: `ESH.lineFor(kind)`, as in 0.51.0), so in auto mode every button sends it; `Window`'s `Effective` does the
  same for the lengths and preview. `A.set` calls `ESH.autoLineWord` so ticking Loc / Cut puts `{loc}` (front) /
  `{cutnote}` (end) in and unticking takes it out. `ESH.fill` puts `{loc}` (`locPrefix`) and `{cutnote}` (the cut
  in brackets) in for any line; `Auto`'s `Fill` puts the cut at `{cutnote}` only with Cut ticked. Everything
  below the lines moved 22 px down (`ROWS_Y` -238). (0.86.0) The Auto row's tick box (`EnchSellerHelperUseAutoLineCheck`,
  `db.autoOwnLines` when unticked, `ESH.setAutoOwnLines`): `ESH.autoLineUsed()` is then nil, so `Auto.messageFor` and
  `Effective` build on the button's own line, and that row's `$` tick counts (`Auto.ownPrice`). (0.87.0) The Auto,
  Price, Cut, Loc ticks and Max (`Auto.buildUI`) sit on this row (`ROW_Y`), not the list bar; the Auto edit box is 270
  wide at x 94 (0.88.0: 220), its length at x 724. (0.88.0) `db.autoSkillOnly` (the Skill tick, `Auto.skillOnly`):
  `Auto.candidates` leaves out an enchant with no `Enchants.skillUp`.
- **Loc** (0.54.0). `ESH.messageFor` is `ESH.withLoc(ESH.rawMessageFor(...))`: with `db.locOn` and
  `ESH.locCode()` (`GetRealZoneText()` in `ESH.LOC_CODES`, else `C_Map.GetBestMapForUnit("player")` in `ESH.LOC_MAPS`)
  the line starts "UC-" / "TB-" / "Org-" (no space, 0.54.1) (`ESH.locPrefix`), not twice. So every send, preview and length through
  `messageFor` / `buildMessage` has it; `Auto.build` leaves room for it; `Window`'s `Out` adds it to the preview. The
  thank-you (Given) and the invite whisper do not use `messageFor` and keep none. The tick is built in `Auto.buildUI`
  (`EnchSellerHelperLocCheck`). `ZONE_CHANGED_NEW_AREA` refreshes the window while it is on.
- **Auto mode** (0.51.0). With `db.autoOn`, `ESH.messageFor(ESH.LIST, kind)` is `Auto.messageFor(kind)` and
  `Whisper.idFor` gives `"auto:<class>"` (or `"auto"`) for the ticked list or nothing, ahead of class whispers; so the
  list bar, macros, whisper list, Whisper next and "Whisper again?" all send the auto line through the usual
  `ESH.send`. `Window.paintLines` shows the auto lines (no class) in the lengths, the bar count and the preview.
- **The ticked list** (0.6.0). A row's tick box calls `Enchants.tick`. The list bar's buttons send `ESH.LIST`:
  `messageFor(ESH.LIST, kind)` is the button's line with the ticked enchants' links (`ESH.tickedLinks`, in the order
  ticked) put in by `ESH.fill` (with `{enchant}` alone: all of them joined by `ESH.LINK_SEP`, " / ", 0.14.0); enchants' own messages are not used, except that one ticked enchant goes out as its
  own line (0.8.0). One line only: over 255 characters it is refused, never split. The bar's Whisper opens the
  whisper panel with `recipeID = ESH.LIST`; checks and the "Whisper again?" box work the same, the check's `enchant`
  reading "your N ticked enchants" (one: the enchant's name).
- **Macros** (0.8.0). `Macros.make(kind)` finds the macro by name (`GetMacroInfo` over 1 .. 150) and rewrites it
  (`EditMacro`) or makes it (`CreateMacro`, general unless those 120 are full), then `PickupMacro`. Refused in combat
  and while the game's `MacroFrame` is open. A macro runs `/esh say|yell|trade` (`ESH.send(ESH.LIST, kind)`) or
  `/esh whisper [name]` (`Whisper.whisperTarget`: your target, a player of your faction and not you, through
  `Nearby.seeUnit`, then `Whisper.whisper(name, ESH.LIST)` with its check). The press on the action bar is the
  hardware event the send needs; a typed command's Enter is one too.
- **Whispering.** A click on a name in the panel calls `Whisper.whisper(name)`: with a check on that person it shows
  the "Whisper again?" box instead; otherwise it sends and records the check. The box's Whisper again button calls
  `whisper(name, recipeID, true)` (its own click). Checks run out after `forgetAfter` minutes; they are pruned at
  login. (0.33.0) While the mouse is over the names (`ui.area:IsMouseOver()`), `Whisper.people()` keeps the order
  shown last (`ui.order`; newcomers after), so a whispered person does not drop away under the cursor;
  `people(true)` is the usual order. Whisper next (`whisperNext`) whispers `nextPerson()`, the first without a check
  (the row's green band), through `whisper`; a second click within `NEXT_GAP` (1 s) is ignored. (0.25.0) `Whisper.people()` keeps only `Whisper.levelOK(p)` (db `levelFilter`, `levelMin`, `levelMax`; an
  unknown or hidden level passes) and returns how many it left out. (0.23.0) `TRADE_SHOW` calls `Whisper.traded()`: the unit "NPC" (the trade partner) is seen near you
  (`Nearby.seeUnit`) and gets a check with `traded`; `Whisper.what(rec, name)` words a check for the box, tooltip
  and chat. `Find.why` counts a check as an offer only when `n > 0`.
- **Folding a window** (0.7.0). `ESH.collapsible(frame, body, height)` gives a named window its - / + button (16 px,
  4 px clear of the close button, 0.60.0; the main window's 4 px left of its cog). `setCollapsed` hides the body, sets the height to 28 (the
  title bar), and records `db.collapsed[name]`; a window placed by its centre is re-placed by its top left corner
  first so the title bar does not move (the main window's new place is saved). `syncCollapsed` applies the saved
  state each time a window is shown (`Window.show`, `Whisper.open`). (0.34.0) The whisper panel is a child of the main window
  itself, not its body, so folding the main window leaves it open and unfolded. Popups that want an answer do not fold (the enchant's message box, Whisper again?, No materials, the Gave box). (0.60.0) The answers box, the Price box and the AH mats window fold too; each keeps everything but its title bar in a `...Body` frame.
- **Casting** (0.21.0). A row's Cast calls `Enchants.cast(id)` from the click: `C_TradeSkillUI.CraftRecipe(id, 1)`
  (the game's Create button's call with no item picked), so the cursor waits for the item (bags, or the trade
  window's slot 7). `CAST_CHECK` (0.5 s) later `castCheck` looks for `SpellIsTargeting`, `UnitCastingInfo` or a
  `UNIT_SPELLCAST_SENT` / `_START` / `_SUCCEEDED` for that spell; with none it says the game said why. Refused in
  combat. (0.22.0) The game casts only with Enchanting open: with it closed `cast` calls
  `C_TradeSkillUI.OpenTradeSkill(333)`, keeps `Enchants.pending` and sets `openedByCast`; `tryPending` (from the
  Enchants event frame on `TRADE_SKILL_SHOW` / `_LIST_UPDATE` / `_DATA_SOURCE_CHANGED`, and from `castCheck` each
  frame) casts once `windowOpen()`, not `IsDataSourceChanging()` and `IsTradeSkillReady()`. A cast made that way
  (`casting.auto`) that does not start asks for one more click on Cast. `castCheck` then watches the cast: done on
  `UNIT_SPELLCAST_SUCCEEDED` / `_FAILED` / `_FAILED_QUIET` / `_INTERRUPTED`, or when the cursor is let go (no
  targeting, no cast bar, no `_SENT` in the last `CAST_GAP` seconds); then, if `openedByCast`,
  `C_TradeSkillUI.CloseTradeSkill()`. `TRADE_SKILL_CLOSE` drops a pending cast and `openedByCast`. Gives up after
  `CAST_WAIT` (5 s, the window never opened) or `CAST_WATCH` (90 s, left open).
- **Class whispers** (0.20.0). `Whisper.whisper` asks `Whisper.idFor(key, recipeID)`: when the ticked list (or
  nothing) is picked and `Nearby.people[key].class` has a whisper on (`Classes.whisperFor`), the id becomes
  `"class:PALADIN"`, which the core takes wherever a recipeID goes (`ESH.classOf`; `messageFor` hands it to
  `Classes.messageFor`, `label` reads "your Paladin whisper"). The send, the check and "Whisper again?" are the
  usual ones. The Whisper target macro gets the class from `UnitClass` through `Nearby.seeUnit`.
- **Answers** (0.15.0). `CHAT_MSG_WHISPER` → `Find.why(key)`: a live whisper check (`Whisper.checked`), or a Say,
  Yell or Trade send in the last `Find.POST_MINUTES` (10; `ESH.lastSent`), or (0.32.1) from someone you sent any whisper in the last `Find.TOLD_MINUTES` (30; `Find.told`, from `CHAT_MSG_WHISPER_INFORM`), or (0.32.0) any whisper at all while the main window (`Window.frame`) is shown. `Find.add` puts them on top and opens the
  box. Each row's Find is a `SecureActionButtonTemplate` button (type `macro`, `useOnKeyDown` false, released
  click only) whose `macrotext` is `Find.macro(name)`: `/cleartarget`, `/targetexact Name`, `/tm [@target,exists] !1`
  (with `findMark`), `/ping [@target,exists] 3`. Its `PostClick` reads the target to say found or not in sight. (0.30.0) `PreClick` marks the row as the one clicked; a `PING_SYSTEM_ERROR` during the click or `Find.ERROR_SECONDS` after it is the game refusing that ping: the row shows its text and the cooldown left (`C_Ping.GetCooldownInfo`) instead of "pinged". A found row's button reads Re-ping and counts its pings; nothing pings without a click. (0.71.0) A found click also whispers them `db.findOmwLine` ("On my way to you!") from `PostClick`, inside the click (`Find.onMyWay`): once per person (`a.told`, `Find.omw[key]` for `Find.OMW_MINUTES`), never a `Find.test` row (`a.test`), off with `db.findOmw`. (0.72.0) `PARTY_INVITE_REQUEST` from someone you whispered (`Find.whispered`: a whisper check, or `Find.told` within `TOLD_MINUTES`) is declined by `Find.onInvite` (`DeclineGroup`, `StaticPopup_Hide("PARTY_INVITE")` now and next frame) and the person put on top of the box with `a.invite`; the next Find click whispers `db.findInviteLine` (in sight or not, once: `a.inviteTold`) and pings. Off with `db.findInvite`. (0.31.1) For a surnamed player ("Pub-Axe" here, "Pub Axe" in game) the macro tries `/targetexact Pub Axe`, then `[noexists] Pub-Axe`, then `[noexists] Pub`. (0.31.0) Each whisper-list row has a plain Ping button (`row.ping`) calling `Find.test(person)`: into the box with no whisper and no check, to try Find on. It is not secure on purpose: a secure button inside the panel would make the main window protected in combat.
  (0.82.0) The thank-you box (`Given.ask.choices`) offers up to three lines (`Given.THANKS`: `db.thanksLine`, `thanksMoreLine`, `thanksTipLine`); the third needs `trade.offered` (`Given.readOffer`: gold or items in their slots 1 to 6). (0.90.0) `sendThanks` then does that line's emote (`Given.EMOTES`: `db.thanksEmote`, `thanksMoreEmote`, `thanksTipEmote`; `Whisper.emoteToken`, `Whisper.emote`).
  (0.81.0) `Given.itemSlots(key)` (the item in their slot 7, by `C_Item.GetItemInfoInstant`'s equip slot, `Given.FITS`) and `Given.fits(slots, id)`: those Cast buttons are green (`b.fits`, `b.fitGlow`).
  (0.79.0) Given.lua: `TRADE_REPLACE_ENCHANT` notes `G.replace`; the hook on their slot 7's OnClick whispers `db.askReplaceLine` (`G.askReplace`; `db.askReplace`), else `G.replaceBox` asks for a click.
  (0.78.0) `Find.offer(key, ids, thanks)` keeps the offers: a new one goes in front of the earlier ones, up to `F.CASTS`; the thank-you never pushes one out.
  (0.77.0) Under each Cast button: `Pricing.costAndCount(id)` (raw mat cost, how many you can make); the whisper list's tooltips list the same per linked enchant (`Whisper.costLines`).
  (0.34.0) Each row also has a "Gave: ..." line (0.39.0: found from trades; a right-click on it opens `Given.open` to correct it), and up to `F.CASTS` plain Cast buttons (`Enchants.cast`) for `F.offered(key)`: the enchants the last whisper you sent them linked (`F.toldIDs`, from `CHAT_MSG_WHISPER_INFORM` through `ESH.linkIDs`), else the whisper check's `ids`.
  An addon cannot target by itself; the secure button is the way. In combat nothing touches the box's frames
  (`layout` and `open` wait for `PLAYER_REGEN_ENABLED`); text (`Paint`) still updates.
- **Auto invite** (0.52.0). A chat line of a watched kind -> `Invite.heard` -> `match` -> `InviteUnit` in the same
  event (no click needed: not `HasRestrictions` on Forever). The whisper waits on the waiting list for a key press
  (binding `ENCHSELLERHELPER_INVITE_WHISPER`) or a click: `SendChatMessage` is restricted.
- **Enchant requests** (0.58.0). Every watched chat line also goes to `Requests.heard` (its own handlers, apart from
  auto invite's): counted, never answered.
- **Who is around.** `Nearby.see(name, realm, source, extra)` is the one way in; a once-a-second ticker reads the
  nameplates (`nameplate1..40`). The zone scan sets `C_FriendList.SetWhoToUi(true)`, sends the /who from the click,
  reads `WHO_LIST_UPDATE` only when it asked, then sets `SetWhoToUi(false)` again (unless the game's Who window is
  open); with no answer in 6 s it gives up.

## Tests

`tests/run.py` runs `tests/run_tests.lua` on the fake client `tests/wow_stub.lua` (cut down from Item Sniper's;
it adds chat channels, `C_ChatInfo`, `C_TradeSkillUI`, units and nameplates, `C_FriendList` /who). `W.click(button)`
clicks as the player would; a restricted call outside a click lands in `W.violations`.
