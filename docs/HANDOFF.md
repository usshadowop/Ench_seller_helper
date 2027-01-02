# Handoff

Where the last chat left off. Bring it up to date when you end a stretch of work.

## Start here (left off at 0.95.0, 1 January 2027)

1 Jan, last: 0.95.0 (owner's ask, S34) show and hide columns in every list (`Columns.lua`, `/esh columns`). Not seen in game.

1 Jan: 0.94.0 (owner's ask) the Restock window says when enchants not on screen have casts, with a Show them button
(`R.offscreen`): he had bought 47 Soul Dust for casts he could not see. Not seen in game: the line's place.

30 Dec, last: 0.93.1 the whisper list follows the ticks while open (`Whisper.picked`); 0.93.0 (owner's ask) an "I have it" column in the requests window (`Requests.mine`); 0.92.2 the settings window is 560 wide (his screenshot: options cut off at 440); 0.92.1 (owner's ask) a Default button beside the replace question in Settings (`ESH.DEFAULTS`).

30 Dec, last: 0.92.0 (owner's asks) three auto modes (`AutoModes.lua`: `A.pickMoney`, `A.pickMats`, `A.setMode`, the menu).
Auto 1 is the old pick, untouched. `Sales.lua`: every sale (`char.sales`) and the report window. Decision trees: https://claude.ai/artifact/J5fGPjsBEPjUgXDPurhN9V. Not seen in game.

30 Dec, last: 0.91.0 (owner's ask) a trade with someone he whispered puts them on top of the answers box
(`Find.onTrade`, on TRADE_SHOW), under the same `findPopup` tick. Not seen in game: whether the box covers the trade window.

30 Dec, last: 0.90.0 (owner's ask) an emote per thank-you line, typed in Settings (`Given.EMOTES`,
`Whisper.emoteToken` through the game's `hash_EmoteTokenList`); replaces 0.89's `thanksBow` tick. Not seen in game: the
narrower line boxes' layout.

30 Dec, last: 0.89.0 (owner's ask) a /bow (`Whisper.emote("BOW", name)`, tick `db.thanksBow`, on) with the
thank-you or the tip line; 0.89.1 (owner's ask): not with Any others?. Not seen in game: whether the bow is aimed by name at someone who is not the target.

30 Dec, last: 0.88.0 (owner's yes, after asking why a no-skill enchant was offered: it was the only cloak one with
mats) the Skill tick right of Max (`db.autoSkillOnly`): `Auto.candidates` drops enchants with no skill-up. The Auto
edit box is 220 wide. His screenshot showed 0.87.0's row without overlap [game]. 0.88.0 not seen in game.

30 Dec, last: 0.87.0 (owner's "do it") the Auto, Price, Cut, Loc ticks and Max moved from the list bar onto the Auto
line's row (`Auto.buildUI`, `ROW_Y`); the Auto edit box is 270 wide. Laid out by arithmetic only: not seen in game,
overlaps at his UI scale are the thing to check.

30 Dec, last: 0.86.0 (owner's ask: auto mode picks {enchant}, the buttons keep their own words) a tick box left of the
Auto line (`db.autoOwnLines` when unticked; `ESH.autoLineUsed`, `Auto.ownPrice`). Ticked to start with, so nothing is
altered. A blank Auto line already did this; the tick makes it a choice that keeps the Auto line. He also asked for a
UI redo "if it makes sense": not done, the tick sits where All's does; offered folding Price / Cut / Max into one Auto
row. Not seen in game.

30 Dec, last: 0.85.0 (owner's yes to "a blank {enchant} should block the send") sends already refused
(`ESH.rawMessageFor`: "nothing is ticked"); only the preview fell back to the first enchant listed. It now says nothing
goes out (`Example` in `Win.paintLines`). Not seen in game.

30 Dec, later: 0.83.0 (owner's yes) the thank-you box after every completed trade; the Trade button hook is gone. Not
seen in game. 0.84.0 (his choice): in auto
mode a click on an enchant's name no longer switches the open whisper list to it (`Window.lua`, the name's OnClick);
that had sent a one-enchant whisper.

30 Dec, later: 0.82.0 (owner's ask) three choices in the thank-you box (`Given.THANKS`, `thanksFor(t, which)`,
`t.offered` from `Given.readOffer`). His log shows 0.79.0's replace question going out with the click [game]. 0.82.0 not seen in game.

30 Dec, later: 0.81.0 (owner's ask) the Cast buttons that go on the item in their trade slot 7 turn green
(`Given.itemSlots`, `Given.fits`, `Given.FITS`; painted by `Find.paintRow`). Auto mode's one version per enchant is now the
better skill-up first, then the better rank (the owner: "skill-ups should always take priority"). Not seen in game.

30 Dec, later: 0.80.0 (owner's ask) auto mode keeps only the best version of an enchant per slot (`Enchants.family`,
`Enchants.rank`) among those that pass every filter, whatever the skill-ups. Matched by name only, so Cloak - Defense
and Cloak - Lesser Protection count as different. Not seen in game.

30 Dec, later: 0.79.0 (owner's ask) `TRADE_REPLACE_ENCHANT` -> whisper asking before their enchant is replaced
(`Given.askReplace`, from a hook on `TradeRecipientItem7ItemButton`'s OnClick; the Ask them box when the event comes
after the click). Not seen in game: whether the event comes inside the click, and how the two enchant names read.

30 Dec: 0.78.0 (owner's ask) the answers box keeps all 3 offered enchants: the thank-you's link had replaced them
(seen in his log). `Find.offer` merges, `Find.thanksAt` marks the thank-you. Not seen in game.

29 Dec: 0.77.0 (owner's ask) mat cost and count (`Pricing.costAndCount`) under each Cast button in the answers box, and
in the whisper list's tooltips (`Whisper.costLines`). Read "whisper window" as the answers box again, "cost" as the raw
mat cost (his auto line offers free enchants), "amount I can make" as the count. Not seen in game.

28 Dec, last: 0.76.0 (owner's ask) Auto mode's cost limit: the Max box on the list bar (`Auto.maxCost`,
`db.autoMaxCost`); `Auto.candidates` leaves out an enchant whose raw mat cost (`Pricing.cost`) is over it. Read "cost"
as the raw mat cost, not the price with the cut on; an unpriced enchant stays in (told the owner). Installed. Not seen
in game.

28 Dec, later: 0.75.0 (owner's asks) the Restock window's enchant rows as the main window's (arrow, short name, [n],
class codes, slot headings); the Can cast now column gone; a Slot headings tick (on to start with: his first ask was
"just like the main window"; he then asked for the tick "if I want", so off may be what he wants as the start) and
Sort: List / Level up / Price. Installed. Not seen in game. The owner: a /reload loads a new file, no restart.

28 Dec: 0.74.0 (owner's ask) the Restock window (`Restock.lua`, the Restock button, `/esh restock`): casts per enchant,
the materials short, priced by the AH mats scan, bought one press at a time under a most (Crafting Buddy's `Order.lua`
cut down to commodities). Read "how many of each" as casts of each enchant to hold materials for, not units of each
material. The addon now buys at the auction house: it stands back for `ItemSniper.IsScanning()` (ADDON-MAP sections
1, 3, 4). Purchases log under Gold (a 13th log kind would not fit the Log window's two rows of six). `db.restockCap`,
`db.restockOverPct` are also saved (account-wide). Not seen in game: any of it; `GetItemCount(id, true)` counting the
bank; the mail count falling; the narrowed main window buttons. Not asked: S31 (records while paused) for purchases.

26 Dec, last: 0.73.0 (owner's ask) each slot's enchants run lowest to highest by the rank word in the name
(`Enchants.rank`, `Enchants.RANK`), A to Z within a rank. Read "lowest to highest" as rank first, not grouped by
stat; told the owner the other reading. Installed. Not seen in game.

26 Dec, later still: 0.72.0 (owner's ask) a party invite from someone you whispered is declined (`Find.onInvite`,
`DeclineGroup`), they go on top of the answers box, and the Find click whispers "No invite necessary, on my way to
you!" (`db.findInviteLine`) and pings. The owner asked for all three by themselves; only the decline can (chat,
target and ping need a click) and he was told. Installed. Not seen in game: an addon calling `DeclineGroup`, the
pop-up closing. Offered: a key binding for "tell and ping the newest declined inviter".

26 Dec, later: 0.71.0 (owner's ask) the Find click that finds someone whispers them "On my way to you!"
(`Find.onMyWay`, from PostClick; `db.findOmw`, `db.findOmwLine`; once per person, never a Ping-button test row).
Read "found with the ping" as Find targeting them, so a refused ping still whispers. Installed. Not seen in game:
that the whisper goes out from a secure button's PostClick. The settings window now scrolls on a 768-high UI.

26 Dec: 0.70.0 Enchant requests counts only your own rank (`Requests.fits`, `R.amount`) and no adverts (`R.advert`);
`R.recount` re-reads the saved counts once (`db.requests.ranked`). Auto invite still uses `Invite.match` without the
rank check: ask the owner before giving it the same (S22). Not seen in game: whether `C_Spell.GetSpellDescription`
of a recipe id gives the enchant's number on Forever.

20 Dec: 0.63.0 (owner's asks, read "whisper menu" as the answers box from his screenshot): skill-up arrows on the
answers box's Cast buttons and room so they no longer overlap (box 520 wide); an Answers button in the main window;
the thank-you only once the trade completes (sent with the Trade click when they had accepted already, else a
Send thanks box after completion). Installed to "Wow Add Ons" on Tyr. **Waiting on the owner from the game:** all of
it. Asked whether to adopt S23 (red X on minimap when paused) and S25 (Log window); S24 is followed (memory), but
the CLAUDE.md marker still reads S22.

20 Dec, later: 0.64.0 a Settings tick (`waveOn`) for a /wave (`C_ChatInfo.PerformEmote("WAVE")`) at your target after
the Whisper target macro's whisper; never from the whisper list. Installed. Not seen in game.

20 Dec, later still: 0.65.0 a Trade button on each answers box row (secure macro: target, /trade), lit green while
`CheckInteractDistance(unit, 2)` says in range for a unit the game sees (target, mouseover, nameplate). Installed.
Read "whisper window" as the answers box (where Find and Reply are). Not seen in game.

21 Dec: 0.66.0 a missing rod counts as missing materials (`Enchants.missingTool`, from
`C_TradeSkillUI.GetRecipeRequirements`' Totem entries; closed window: bags by name). `count` 0 without it, so auto
mode, the [n] and the no-materials box follow. Installed. Not seen in game: whether the game lists rods as Totem
requirements on Forever, and whether a better rod stands in for a lower one (`toolStandIn` learns it).

21 Dec, later: 0.67.0 (owner's ask) auto mode puts orange and yellow together, cheapest raw mat cost first
(`Pricing.cost`; unpriced after priced; tie: orange, points, name); green and none after, as before. Read as one
group, not orange-then-yellow each by price; asked the owner to say if he wants the latter. Installed. Not seen in
game.

21 Dec, later still: the owner adopted S23 and S25; 0.68.0 builds both. S23: red X on the minimap button while
paused (`Minimap.paintPaused`). S25: Log.lua, the log window (Log button, `/esh log`), `db.log` (newest 3000) and
`db.logHide`; kinds in `Log.ORDER`. CLAUDE.md marker now S25. Installed. Not seen in game: the rotated bars' look,
the log window's layout, whether CHAT_MSG_WHISPER_INFORM fires for the addon's own whispers on Forever (the log
skips the echo of a whisper it just logged as sent).

## Before that (left off at 0.62.0, 18 December 2026)

18 Dec: the owner asked to check the addon against wow_addon_notes' standards (S1..S22). The marker is now in
CLAUDE.md ("Notes read up to: S22"). Adopted: 0.60.0 the gaps (S5 "?" icons and yellow gear `media/Gear.tga`, S7
version only in the settings window, S11 every window folds and keeps its place in `db.places`, S12 main window
DIALOG + Raise + solid fill, S21 Escape reaches the answers box through a stand-in); 0.61.0 Pause (`Pause.lua`,
S13; the owner: chat scanning and auto invite stop while paused, but keep running with windows closed); 0.62.0
Minimize all (S16) and a scrolling settings window and Options page (S17). Not taken up: S14/S18 layouts.
**Waiting on the owner from the game:** all three builds, none seen in game (the gear and "?" icons drawing, the
layering, Escape on the answers box, Pause, the gold Minimize all button, the settings scroll bar).

Before that (left off at 0.59.0, 17 December 2026; 0.59.0 Settings ticks "Scan chats for enchant requests" and "... only in capital cities" (owner: scan with the window closed); 0.58.0 enchant requests: counts which of your enchants people ask for in city chat (Requests.lua, `/esh requests`), installed; 0.57.1 the line rows' tooltips open under the lines (a local Tip in Window.lua's lines block), installed; 0.57.0 AH mats window without scrolling (other thread); 0.56.3 the bar ticks' words are hoverable (SetHitRectInsets), installed; 0.56.2 the Auto line's words in yellow, installed; 0.56.1 Help page "Auto line: words" ({enchant}/{loc}/{cutnote} with examples) and clearer Auto line tooltips, installed; 0.56.0 auto invite's Location specific tick (Invite.lua); 0.55.1 the bar's Auto/Price/Cut/Loc ticks moved down with the bar (0.55.0 left them on the Find row), installed; 0.55.0 the Auto line under Whisper (every button's in auto mode; {loc} / {enchant} / {cutnote}, Loc and Cut ticks put theirs in), installed; 0.54.1 Loc code joined straight on ("UC-WTS ..."), installed; 0.54.0 Loc tick on the list bar right of Cut: every line sent through `ESH.messageFor` starts "UC-" / "TB-" / "Org-" for the city you are in (zone name, then map ID; unchecked in game whether the names match), installed; 0.53.0 Feature explanations window from Settings (Help.lua: a write-up per feature; keep them up to date when a feature changes; `/esh help` opens it, the command list moved to `/esh ?`), installed; 0.52.0 auto invite (Invite.lua, see Shipped: 0.52.0); 0.51.0 auto mode (Auto / Price / Cut ticks in the list bar, Auto.lua; see Shipped: 0.51.0), installed; 0.50.0 cog beside the X opens the settings window (owner's call; 0.49.0's menu removed), installed; 0.48.1 Options panel's Open button no longer covers the last tick, installed; 0.48.0 whole-message tooltips on the preview line and each row's length, installed; 0.47.0 price-after-enchant tick per line row (replaces 0.46.0's Settings tick), installed; 0.46.0 Settings' Price after each enchant, installed; 0.45.0 Price button and Settings' Price modifier ({price} raw unless ticked), installed; 0.44.0 All always puts one {enchant}, bare {price}/{cut} list each ticked enchant's price, installed; 0.43.0 AH scan of every material, the AH mats window; 0.42.0 no-materials warning; 0.41.0 thank-you whisper on the Trade click; 0.40.0 sturdier trade detection and /esh tradedebug; 0.39.0 took the Gave button off, detection from trades only; 0.37.1 fixed Druid in the class filter, 0.38.0 short names in the main window; 0.37.0: class codes on enchants and a temporary link test, see its Shipped; 0.35.0 added class codes to the whisper list, 0.36.0 a class filter there and arrows and counts in the Classes window)

0.34.0 answered three asks in a row (details in Shipped: 0.34.0): mark which enchant was given to whom in the answers
box (by hand with Gave, and by itself after a trade), Cast buttons in the answers box for the enchants the last
whisper to that person linked, and the whisper list staying open when the main window is folded. Installed to the
owner's AddOns folder ("Wow Add Ons" on Tyr). 0.33.0 before it was a free-hand UI pass (Whisper next, the list holding
still under the mouse, window size, key bindings).

**Waiting on the owner from the game:** whether a completed trade marks the enchant given by itself (0.34.0: which of `UI_INFO_MESSAGE` / `TRADE_ACCEPT_UPDATE` Forever fires is unchecked), how the taller answers box looks; how 0.33.0 looks (the whisper list's top row of buttons fitting, the green
band, the window size), plus everything still listed under "Not tested in game yet" and these from 0.30.0 to 0.32.1:

- 0.32.1: do replies now show in the answers box? If not, ask for the person's name exactly as chat shows it, and
  how they were whispered.
- 0.30.0: does the row show the game's reason when a ping is refused (click Re-ping fast)? Rests on
  `PING_SYSTEM_ERROR` firing for a macro ping, which is inferred, not seen.
- The blue arrow over a pinged player's head is most likely the On My Way ping (type 3); `/ping 1` to `/ping 6`
  shows each type (`Find.PING`).

**Learned about Forever** (also in the Shipped sections): players have surnames (`UnitName` gives name, surname;
the addon's key is "pub-axe"); `/ping` and its six types; pings and markers work with no group (owner). Reading
`Gethe/wow-ui-source` (`forever`): a blobless clone, `git ls-tree -r --name-only HEAD` once into a file, then
`git show HEAD:<path> | grep`. Never `git grep` it.

**Offered, not taken up (do not build without a yes):** one-click ping from the whisper list (a small secure box of
its own, never secure buttons inside the main window); `SetRaidTarget("nameplateN", n)`; another ping type. Ideas
from the 0.33.0 pass not built: folding the five lines away to make the main window shorter (the rows, the whisper
list's height and the fold would all move; worth it only if the owner finds the window too tall); removing the
Settings text button now the cog is there.

**Older history** (the "Shipped" sections, 0.1.0 to 0.58.0) is in `docs/HANDOFF-ARCHIVE.md`. Keep this page to the state and the open threads: when a State entry is no longer needed to start work, move it there.
