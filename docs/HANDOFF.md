# Handoff

Where the last chat left off. Bring it up to date when you end a stretch of work.

## Start here (left off at 0.68.0, 21 December 2026)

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

## Shipped: 0.58.0

Owner's ask: monitor every chat in a city, Trade or otherwise, and track which enchants people ask for.
`Requests.lua` (see CODE-OVERVIEW). Readings taken (tell the owner if wrong): on by default, only in cities by
default, whispers and guild counted too, a repeat by the same person within 15 min is one ask, kept account-wide.
It can only name enchants the character knows (Invite.match's index); asks for anything else are kept as raw lines.
**Waiting on the owner:** whether the counts look right in game; Alliance city zone names unchecked for Forever.

## Shipped: 0.52.0

Owner's ask: auto invite people who mention one of his enchants in chat (fuzzy), then whisper "I can be of
assistance, where are you? I'll come to you.", speed first. `Invite.lua` (see CODE-OVERVIEW). The invite goes from
the chat event ([doc]: `C_PartyInfo.InviteUnit` has no `HasRestrictions` in the forever branch). The whisper cannot:
one key press (binding) or click per whisper. **Waiting on the owner:** does the invite really go out from a chat
line; do surnamed players get it (the sender string is passed as chat gave it); false matches in Trade (tune the
alias / COMMON / SELLER tables); whether the ready-check sound is OK.

## Shipped: 0.51.0

Owner's ask: an auto mode that builds class-fitted whispers and general lines by itself: only enchants with mats,
best skill-up first, class's wanted stats for whispers, filled to 255, with include price / include cut ticks.
`Auto.lua` (see CODE-OVERVIEW). Readings taken (tell the owner if wrong): one global tick, not per line row; Cut =
the price at the universal cut after each enchant plus the cut note once; enchants with no stat (speed,
resistance) are left out of class-fitted whispers; bags only, not the bank. **Waiting on the owner:** how it reads
in game, and whether the list bar's left side (three ticks, then the count) fits.

## Shipped: 0.43.0

Owner's ask: scan the AH for every material while the window is open there, and show the last scan and the price
source. `Scan.lua` (see CODE-OVERVIEW). **Waiting on the owner:** whether the scan finds the materials (the AH mats
window's "x of y listed"); if some known-listed items read "none listed", the item-level key guess is wrong for them
(try the answer's key or a whole-house browse). Also whether the scan's rows in Blizzard's Browse tab bother him.

## Shipped: 0.42.0

Owner's asks: `ESH.send` checks `ESH.outOfMats(msg)` (linked enchants with `Enchants.count` 0) when `db.warnNoMats`
and shows the no-materials box (`ESH.matsBox`, Send anyway / Cancel); `opts.force` skips it, `opts.onSent` lets
`Whisper.whisper` record the check after Send anyway. Settings tick box. The tests turn it off at the start.

## Shipped: 0.41.0

Owner's ask: a thank-you whisper after an enchant. Sent from the hooked `TradeFrameTradeButton` OnClick (the
owner's accept click is the hardware event; `C_ChatInfo.SendChatMessage` cannot go from trade events), once per
trade, when `db.thanksOn` and something was cast (`Given.onAccept`, `thanksFor`). Settings: tick box and Line box.

## Shipped: 0.40.0

Owner: no mark after trades (from 0.34.0 on). His saved variables showed `given` empty and trades after 0.34.0 was
installed (Pelha-Dinho); one possible cause is Given.lua (a new file) not loading on a `/reload`. Added: slot 7's
enchantment (`GetTradeTargetItemInfo`, `Given.readSlot`, `byText`), a closed trade you accepted with no cancel in
`LATE` s counts (`G.closed.assume`, cancels via `ERR_TRADE_CANCELLED` and kin, `TRADE_REQUEST_CANCEL`), and
`/esh tradedebug` (`db.tradeDebug`). **Waiting on the owner:** a trade with debug on, and the grey lines it gave.

## Shipped: 0.39.0

Owner's call: no Gave button; given enchants come from trades (`Given.lua`), with a right-click on the row's
"Gave:" line (`EnchSellerHelperFindGave<n>`, an invisible button) as the hand fallback. A closed trade waits
`Given.LATE` (3 s) for `ERR_TRADE_COMPLETE`; `LE_GAME_ERR_TRADE_COMPLETE` matched too. **Waiting on the owner:** does a
completed trade print "Marked as given to ..."? If not, find which event Forever sends for a finished trade.

## Shipped: 0.38.0

Owner's ask: the main window lists enchants by `Window.shortName` (the part after "Enchant <slot> - "); display only.

## Shipped: 0.37.1

Owner: no Druid in the whisper list's class filter. Cause not seen; likeliest: `GetNumClasses()` on Forever returns
less than 11 (Druid's class ID). The filter now shows `Whisper.FOREVER_CLASSES` (the nine), and `Classes.list` reads
class IDs 1 to 13 whatever `GetNumClasses` says. If Druid is still missing from the Classes window, `GetClassInfo(11)`
itself gives nothing on Forever.

## Shipped: 0.37.0

Owner's asks. `Classes.codesFor(id)` / `codesAfter`: the classes whose `WANTS` include the enchant's stat, as
`Whisper.classCode` in class colours; shown in the main window (`row.codes`, after the count) and both Classes lists.
`LinkTest.lua` is TEMPORARY (`/esh linktest`): whispers yourself the link as sent, without `:0`, without the colour,
without both. **Waiting on the owner:** which versions arrive clickable; then make `Enchants.link` send the shortest
that works and delete `LinkTest.lua`, its `.toc` line, the `linktest` slash branch and its test block.

## Shipped: 0.36.0

Owner's asks. Classes window: `ESH.makeSkill` / `ESH.paintSkill` / `ESH.countText` (Window.lua) put the skill-up
arrow and "[n]" on both enchant lists. Whisper list: class filter (`db.classFilter`, `Whisper.classOK`,
`toggleClass`, `clearClasses`, `CLASS_ORDER`), a button row at y -100 laid out in `Wh.refresh` from `Classes.list()`
(13 in the client data, so buttons may be 20 px wide); unknown class passes; rows 24 px lower. Not tested in game.

## Shipped: 0.35.0

Owner's ask: the class as a three-letter code beside each name on the whisper list (`Whisper.CLASS_CODE`,
`classCode`; mage is "wiz", the owner's example). Name column 28 px narrower. Not tested in game.

## Shipped: 0.34.0

Owner's asks. `Given.lua`: `char.given[key]`, the Gave box (tick boxes, one per enchant, max 20), auto-mark from a
trade (cast of a known enchant spell while `TRADE_SHOW`'s partner is set, committed on `ERR_TRADE_COMPLETE` or both
accepted then `TRADE_CLOSED`). Answers box rows 92 px, box 420 wide: Gave button, a "Gave:" line, up to 3 plain Cast
buttons (`Enchants.cast`; `CraftRecipe` is not restricted, so no secure button) for `F.offered`. `ESH.linkIDs(text)`
reads the enchant ids out of a line's links; whisper records keep `ids`; `CHAT_MSG_WHISPER_INFORM` keeps
`F.toldIDs` (session only), so hand-typed and macro whispers count. The whisper panel's parent is now the main window,
not its body (folding the main window leaves it). Not tested in game.

## Shipped: 0.33.0

UI and usability pass (owner: free hand). `Whisper.people()` keeps the order shown last while
`ui.area:IsMouseOver()` (an invisible frame over the rows), so a whispered person keeps their place and a second
quick click cannot land on whoever slid up; newcomers go after. Whisper next (`EnchSellerHelperWhisperNext`) beside
Clear checks: `nextPerson()` (the usual order, the level filter, no check), through `Wh.whisper`, one per click,
ignoring a second click within `NEXT_GAP` (1 s); the row has a faint green band. Scan zone and Clear checks got
narrower for it (84 and 96). The count line says "Showing a-b, scroll for more" past 16 people. `db.scale`
(0.7 to 1.5, steps of 0.05; Settings' - / number / +, `/esh scale`) on the main window, which holds the whisper
list. `Bindings.xml` (window, whisper list, answers box). The fake client gained `SetScale`, `GetScale`,
`IsMouseOver` (`_mouseOver` set by a test). Not tested in game.

## Shipped: 0.1.0 (the first build)

The owner asked for:

1. A window listing all their enchants. Done: `/esh`, read from the Enchanting window, grouped by slot.
2. Next to each enchant:
   1. Yell a message with the enchant linked and a message of their choosing. Done (Yell; the message box, and
      Msg for a per-enchant message).
   2. Say it. Done.
   3. Trade chat it. Done.
   4. Whisper it, from a list of people nearby; a click whispers them and puts a check beside them; whispering a
      checked person again warns first. Done (the whisper panel, the "Whisper again?" box).

Also copied `docs/WOW-ADDON-QUICKSTART.md` from Item Sniper unchanged (Item Sniper commit
`3d6e200e4ff2970b8a1710de1fb054caeffb19ab`), and set up `CLAUDE.md`, the changelog and the tests the same way.

## Shipped: 0.2.0

The owner's call: people who post in Trade chat are not added to the whisper list (Trade is not "near me"); anyone
who says something (or emotes) near you is. `main` was created from this line and made the repository's default
branch, as the owner asked.

## Shipped: 0.3.0

The owner's call: people who yell are not added to the whisper list either (a yell reaches the zone). The list is
now nameplates, target/mouseover, says and emotes, and Scan zone.

## Shipped: 0.4.0

A minimap button (the owner asked for one): click toggles the window, drag moves it, `/esh minimap on|off`. Built
the same way as Item Sniper's (which looks right in game), starting at 235 degrees so the two buttons do not
overlap. Not checked in game yet: that it sits where expected and is clear of other buttons.

## Shipped: 0.5.0

The owner's call, from their screenshots: the addon sent the yellow recipe link (`C_TradeSkillUI.GetRecipeLink`,
`[Enchanting: Enchant Chest - Inferior Stamina]`); they want the blue spell link their own whisper macro sends,
`C_Spell.GetSpellLink(7420)` → `[Enchant Chest - Inferior Stamina]`, which works with no profession window open.
`Enchants.link` now asks for the spell link first, every time, and keeps it (old saved yellow links are replaced);
the recipe link is the fallback. The name's tooltip uses the same link.

## Shipped: 0.6.0

The owner asked for "a list of them for the messages": a tick box on each enchant row, and the ticked enchants go
out together. Built as a list bar above the rows (Say, Yell, Trade, Whisper, Untick all) that sends one line: the
default message with every ticked link where `{enchant}` is, in the order ticked. Kept to one line (the owner's
no-spam rule): over 255 characters it is refused, shown in red, never split. A spell link is about 60 characters, so
three or so fit; if the owner wants more per post, the honest options are a shorter message or fewer links, not
several lines from one click.

## Shipped: 0.7.0

The owner asked to "make each window minimizeable like item sniper". Item Sniper's windows (its `Windows.lua`,
1.79.0) fold to their title bar with a - / + button beside the close button and stay open while folded; done the same
way here for the main window and the whisper panel, with Item Sniper's look (button and 28 px title bar). Simpler
inside than Item Sniper's: there, a generic sweep hides every part of any window; here each window keeps its body in
one frame. The two popups (an enchant's message box, "Whisper again?") do not fold, as Item Sniper leaves out its
popups that want an answer.

## Shipped: 0.8.0

The owner asked for a macro button for each kind of message: target someone, press the whisper macro, they are
whispered and checked off, with the warning before a second whisper. The Macros window makes `ESH Whisper`,
`ESH Say`, `ESH Yell` and `ESH Trade` (general macros, one `/esh` line each) and puts each on the cursor. They send
the ticked list; with one ticked, that enchant's own message (a change for the list bar too). Built with the owner's
macro notes (`usshadowop/warcraft_macros`, `Macro Info/`): no `/run` (so no custom-script warning), no `/click`
chains, unique names, the game's macro window closed while macros change. The macro calls are as the forever branch's
own macro window uses them; their limits (120 general, 30 per character) are from its `MacroConstantsDocumentation`,
which answers the notes' open question about slot limits on paper (not checked in game).

## Shipped: 0.9.0

The owner asked for each player's level beside their name in the whisper window. Shown where the game has said it:
nameplates, target, mouseover (`UnitLevel`; -1 shows "??") and Scan zone (`/who` results). People only heard in
/say or emotes have none until seen another way (a chat line's GUID gives class, race and name, no level); their
tooltip says how to get it. `Nearby.see` keeps a known level when a later sighting has 0 or -1.

## Shipped: 0.10.0

The owner asked for a settings window with a way to have the whisper window open whenever the addon opens. Done:
`Settings.lua` (Settings button, right-click on the minimap button, `/esh settings`). "Open the whisper list
whenever the window opens" (`db.openWhisper`, off) makes `Window.show` open the panel for `Whisper.recipeID`, else
the ticked list. The window also holds the settings that were slash-only: minimap button, `forgetAfter`,
`nearbyMinutes`, `tradeChannel`. Ideas for it later: a default message box, the minimap button's angle.

## Shipped: 0.11.0

The owner asked whether there is a version number anywhere. There was one, dim grey in the main window's title, plus
`/esh version` and the `/esh help` header. Made it lighter, and added it to the settings window's title and the
minimap button's tooltip. The Whisper and Macros panels sit beside or near the main window and do not repeat it.

## Shipped: 0.12.0

The owner asked whether the settings open from a cog on the main window. They did not (only a "Settings" text
button beside Macros), so the title bar now has one, left of the - / +, so it also works with the window folded. The
icon is the one the forever branch's own UI uses for a settings button (`UIPanelIconDropdownButtonTemplate` in
`SharedUIPanelTemplates.xml`: atlas `questlog-icon-setting`, 15 x 16, the same atlas at 0.4 alpha as its highlight);
the gear item icon `INV_Misc_Gear_01` stands in if `C_Texture.GetAtlasInfo` does not know the atlas. The Settings
text button was kept; it could go if the owner finds the cog enough.

## Shipped: 0.13.0

The owner asked for an options window in the game's own Options, AddOns tab. Done as a canvas panel (`S.panel` in
`Settings.lua`), registered with `Settings.RegisterCanvasLayoutCategory` and `Settings.RegisterAddOnCategory`, as
the forever branch's `Blizzard_Settings.lua` has them and as Item Sniper registers its panel. Item Sniper's panel
only holds a button that opens its own window; this one holds the real settings: the window's controls are built by
one function (`Build`) twice, once for the window and once for the panel, so the two cannot drift apart. The Options
window parents the panel, shows it and calls its `OnRefresh` (`Blizzard_SettingsPanel.lua`, `DisplayLayout`).
No `OnDefault`: the Options window's Defaults button leaves these settings alone, so a "reset all settings" does not
wipe the owner's whisper times or Trade channel. Not opened from the addon (`Settings.OpenToCategory`): the cog and
`/esh settings` keep opening the addon's own window.

## Shipped: 0.29.0

The owner asked for a button that inserts the cut variable and for `{cut}` to be the actual price: "Get {enchant}
now for {cut}" sends "Get [link] now for 20s (25% under AH mat cost)". `{cut}` is now a price word like `{price}`
(needs an enchant and a price; `{cut1}` ... for several), priced at the universal cut, not the enchant's own percent.
A Cut button after All on each main-window line and in the class whisper message. Not tested in game.

## Shipped: 0.28.0

The owner asked for the class whisper window to highlight the stats that matter most to each class. `Classes.lua`:
`C.WANTS` (class -> specs -> stats, most wanted first), `C.statOf` (an enchant's stat from its name), `C.wants`,
`C.wantsText` (the line beside the class name), gold rows with a band. Sources, all for WoW Forever: Timesaver.gg
"WoW Forever Best Enchants for Every Spec", Warcraft Tavern's Forever "Stats & Attributes Guide", Icy Veins' Forever
stat priority pages (Retribution, Balance). Icy Veins calls its Balance list preliminary until level 60 data. Not
tested in game: the look, and whether every enchant name the owner knows maps to the right stat.

## Shipped: 0.27.0

The owner asked for a Settings field for one universal over- or undercut, usable as `[cut]` in any chat line. The
box ("Universal cut") is `db.priceDefault`, the default percent 0.26.0 already had (`/esh pricepct`), so it also
prices enchants with no percent of their own. `{cut}` and `[cut]` both work, any case, and give the size without
the sign ("25%"). Not tested in game: the taller Settings window and the Options panel's new box.

## Shipped: 0.26.0

The owner asked to price each enchant from the auction house averages of his Disenchant Flips addon's scans (repo
`usshadowop/enchant_helper`, folder `DisenchantFlips`, read at its 0.8.0), with a +/- percent per enchant, and to
make a whisper or yell from it: "[enchant] 20s my mats 25% less than raw AH mat cost." Built as `Pricing.lua`: a
price button on each row, the Price box, `{price}` / `{matcost}` / `{diff}` / `{pct}` in any line. Disenchant Flips
is read through its own call, `DisenchantFlips.Prices.price(itemID, house)` (price, "live" / "last" / "tsm", age,
readings) and `DisenchantFlips.House.current()` / `.name()`, guarded by `pcall`; it scans only the 24 dusts,
essences and shards, so other materials come from TSM or a price the owner types in the box. If Disenchant Flips
changes that call, `Pricing.matPrice` is the one place to follow it.

Open for the owner: rounding is to the silver from 1s up (his example was "20s"); the default percent is 0
(`/esh pricepct` only, not in Settings yet); whether a stale "last read" price should be refused rather than used
with its age shown.

## Shipped: 0.25.0

The owner asked for a min / max level filter in the whisper window, enabled by a tick box. Unknown and hidden (`??`)
levels pass the filter (a /say asker has no level yet and is the likeliest buyer); only the panel's list is filtered.

## Shipped: 0.24.0

The owner asked for every enchant to have a variable ("Bracer 1 / 2 / 3") to pick for class whispers, listed in the
Classes window, and a button beside each in the main window for the standard lines; and for Cast left of the tick
boxes. Variables are `{slot}{n}` from the slot heading (lower case, letters and digits: `{2hweapon1}`), numbered A to
Z the first time and then kept per enchant, so a later-learned enchant takes the next number and written lines do not
shift. Asked in the same message what Msg does: answered in chat (an enchant's own message, used by every button
instead of the lines).

## Shipped: 0.23.0

The owner asked for anyone they trade with to be checked off the whisper list ("it's implied we already exchanged
services"). On `TRADE_SHOW` the trade partner (unit "NPC", as Forever's `TradeFrame_Update` names them) gets a check
with `traded`; marked when the trade opens, not when it completes (simpler, and an opened trade already means
contact). Find ignores a trade-only check.

## Shipped: 0.22.0

The owner confirmed the game casts only with the Enchanting window open, and asked for Cast to open it. Cast with it
closed now opens it (`OpenTradeSkill`, as Open Enchanting does), casts once its list is built, and closes it
(`C_TradeSkillUI.CloseTradeSkill`) once the cast is over or the cursor is let go, only if Cast opened it. Unknown:
whether the game takes a `CraftRecipe` that comes from the window's events rather than the click. If not, the addon
asks for one more click (the window is open by then). Also unknown: whether closing the profession window drops an
enchant waiting in the trade window (the addon closes it only after the cast itself is over).

## Shipped: 0.21.0

The owner asked to cast an enchant from the helper window instead of opening the crafting menu. Forever's own
Create button calls `C_TradeSkillUI.CraftRecipe(recipeID, count)` when no item is picked
(`Blizzard_ProfessionsCrafting.lua`, `CreateInternal`); it is not `HasRestrictions`. The trade window's slot 7
takes a waiting spell on a click (`ClickTargetTradeButton`, `TradeFrame.xml`). Not done: calling
`ClickTargetTradeButton(7)` from the addon to skip the item click (undocumented; if protected, the game would block
the addon with a popup). Open question for the owner: does Cast work with Enchanting closed? If not, the addon says
to open it; an automatic open-then-cast could follow once we know.

## Shipped: 0.20.0

The owner asked for whispers tied to classes ("when I select a paladin it sends one set, a warlock another"), with a
nested or dropdown way to set them up. Built as a Classes window (class list on the left, the picked class's
message and enchants on the right), `db.classWhispers`, and `"class:FILE"` as a recipe id. Read "a set of whispers"
as one line per class: the owner's rule is one line per click; ask if they meant several lines (that would need
their say-so against that rule). The class list is the game's (13 in Forever's client data); trimming to the
classes Forever really has waits on the owner.

## Shipped: 0.19.0

The owner asked for an All button beside 1, 2, 3 (every needed `{enchantN}` at the cursor) and for lines that may
leave ticked enchants out, since they will keep several different whispers. `ESH.fill` no longer refuses leftover
links (it counts them; the preview shows "leaves out n"); a number with nothing for it is still refused.

## Shipped: 0.18.0

The owner asked for buttons that put `{enchant1}`, `{enchant2}`, `{enchant3}` in the lines. Done as 1, 2, 3 beside
each line, inserting at the cursor (`EditBox:Insert`, as the game's macro window does for shift-clicked links). Found
on the way: clicking a button leaves an edit box focused in this game (the macro window's link insert depends on
it), so a line kept only on Enter or focus loss would send stale text from a click straight after typing. Lines are
now kept as typed; Escape restores the text from when the box was clicked into.

## Shipped: 0.17.0

The owner asked, one after the other, for a new `{enchant}` per ticked enchant so words can go between them, then for
a line per button and one for all with a tick box. Done together: `{enchant1}`, `{enchant2}` ... in any line
(`ESH.fill` takes a list of links), the number on each ticked row's icon, the All line (`db.message`) with
`db.useAll`, and `db.kindMessages` for Say, Yell, Trade and Whisper (empty: the All line). A line that would drop a
ticked enchant or has a number with nothing for it is refused with the reason, rather than guessed at, since the
addon talks for the owner. Worth asking the owner: whether a row's own button with a line made for two should send
something (say, the enchant where `{enchant1}` is and the rest cut) rather than refuse.

## Shipped: 0.16.0

The owner asked for the level-up arrows and the number they can make beside each enchant. Done as the game's own
Enchanting list does it (forever branch, `Blizzard_Professions`): the same three atlases chosen by
`relativeDifficulty`, the skill-up count beside an orange arrow when over 1, `[n]` only when n > 0 from
`GetCraftableCount`. Recipe data is there only while the Enchanting window is open, so the read keeps the difficulty
and the required materials, and with the window closed the count comes from the bags. Offer to the owner: show
`[0]` as well, if they want to see what they are out of.

## Shipped: 0.15.0

The owner asked for a popup to locate someone who whispers back after an offer, using the "/tar Name, then press
the ping key" trick they saw online, made sure to work on Forever. Checked in the forever branch's own code (a
partial clone of `Gethe/wow-ui-source`, branch `forever`, is the quickest way to search it: `git clone --depth 1
--branch forever --filter=blob:none --no-checkout`, then `git ls-tree` and `git show HEAD:<path>`):

- `/ping` is in `Blizzard_ChatFrameBase/Mainline/SlashCommandsOverrides.lua` (`C_Ping.SendMacroPing`, accepts
  `[@target,exists]` and the numbers 1 to 6 for the ping types). `Blizzard_PingUI` loads for the mainline family,
  which Forever is in (`Blizzard_Professions` is tagged mainline and holds Camelot-only files). Slash commands are
  filtered by game mode; the Standard mode allows all of them, and it must be Forever's, since `/target` works.
- `/targetexact` (`TargetUnit(name, true)`), `/cleartarget` and `/tm` (`!n` never toggles the marker off) are in
  `Shared/SlashCommands.lua`. `TargetUnit` is protected, so an addon needs a secure button: `SecureActionButtonTemplate`
  with type `macro` runs `macrotext` through `C_Macro.RunMacroText`; its `SecureActionButton_OnClick` acts on the
  press or the release by the `ActionButtonUseKeyDown` CVar unless `useOnKeyDown` is set, so the Find buttons set it
  false and take only `LeftButtonUp`.
- The client has no group check for pings: the server answers (`Enum.PingResult`). Whether a ping or a marker works
  solo is the open question for the owner.

Built as `Find.lua`: up to 4 answers, Find (target, star, ping), Reply (`ChatFrameUtil.SendTell`), x. Combat:
nothing touches the box's frames until `PLAYER_REGEN_ENABLED` (the fake client now flags Show, Hide, SetHeight and
SetAttribute on a protected frame, or one holding one, in combat). Ideas if wanted: a "Where?" button doing
`/who n-"Name"` for their zone when Find says not in sight; a log of who answered.

## Shipped: 0.14.0

The owner asked for a / between the enchants when several are ticked: `ESH.LINK_SEP = " / "` joins the ticked
list's links (a space before). Each / costs 3 characters of the 255.

## Shipped: 0.30.0

The owner said Find's ping "sometimes works and sometimes seemingly doesn't", and asked for the ping's status per
person, a re-ping button, or pinging until it succeeds. Found in the forever branch: `/ping` goes through
`PingManager:SendMacroPing` -> `SendPing` (`Blizzard_PingUI/Blizzard_PingManager.lua`), which gets a
`SendPingResult` at once and, when it is not `Success`, calls `C_PingSecure.DisplayError` with the reason
(`Enum.PingResult`: spamming, disabled by leader or settings, out of ping area, squelched, unspecified; `FailedSilent`
shows nothing). `PING_SYSTEM_ERROR` (error text) is in `PingManagerDocumentation.lua` for every addon, and
`C_Ping.GetCooldownInfo` gives `{ startTimeMs, endTimeMs }`. `C_Ping.SendMacroPing` is `HasRestrictions`: no pinging
from a timer, so no "repeat until it succeeds".

Built: the row says "ping was refused: <the game's text>" with the cooldown left when `PING_SYSTEM_ERROR` comes
during a Find click (or 2 seconds after), otherwise "pinged" with a count; a found row's button reads Re-ping.
**Open:** that `DisplayError` is what fires `PING_SYSTEM_ERROR` is an inference (nothing in the Lua shows the link),
and a `FailedSilent` refusal can never be seen. If the owner sees the game's red ping error while the row says
"pinged", the event is not the signal and the status has to go back to "targeted" only. Do not `git grep` the
blobless clone of `wow-ui-source`: it fetches every file one by one; `git show HEAD:<path> | grep` instead.

## Shipped: 0.31.0

The owner asked for a Ping button next to the names on the whisper list, to test pinging without whispering. Built
as a plain button per row that calls `Find.test(person)` (into the answers box, no whisper, no check); the box's
Find does the targeting and pinging. Two clicks on purpose: a `SecureActionButtonTemplate` button inside the whisper
panel would make the panel, `Window.body` and the main window implicitly protected, so none of them could be shown,
hidden or laid out in combat. If the owner wants one click, the way is a separate small secure frame under
`UIParent` (like the answers box), not buttons in the rows. Panel `WIDTH` 300 -> 340.

## Shipped: 0.31.1

**Forever has surnames.** The owner's screenshot: nameplate "Pub Axe", the addon's list "Pub-Axe", Find "Not in
sight" with him beside them. `UnitName(unit)` returns name, surname (`Blizzard_FrameXMLUtil/Camelot/NameUtil.lua`:
`FormatUnitNameForDisplay` joins them with `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR`;
`C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator` exists for links). `Nearby.key` takes the second value as a
realm and keeps "Pub-Axe", which whispers fine (Big-Merco got a check) but `/targetexact Pub-Axe` finds nobody.
`Find.macro` now tries "Pub Axe", then `[noexists]` "Pub-Axe", then `[noexists]` "Pub". **Open:** which form
`TargetUnit` takes is unknown; ask the owner. The "realm" wording all through `Nearby.lua` is really the surname.
The owner also asked whether the addon could set a target marker itself instead of pinging: Find already does `/tm`
(the star), which needs the target too; untried idea: `SetRaidTarget("nameplateN", n)` from a plain click needs no
target and no name (not in the generated API docs, so whether an addon may call it on Forever is unknown).

## Shipped: 0.32.0

The owner's rule: while the main window is open, every whisper goes into the answers box (`Find.why` returns
"whispered you" when `Window.frame` is shown and no offer or post matches). Closed: as before.

## Shipped: 0.32.1

The owner: replies from people they whispered did not show in the answers box (window state and whether the
whispers were typed or the addon's: not said). Two guesses fixed: `Nearby.key` now splits a surname on a hyphen or a
space (the separator is a space, `Shared/SlashCommands.lua` line 1163; what `CHAT_MSG_WHISPER`'s sender looks like
for a surnamed player is still unknown), and `CHAT_MSG_WHISPER_INFORM` records every whisper sent (`Find.told`, 30
minutes). If replies still go missing, the next suspect is the sender being a secret value (`Plain` drops it) or a
third name form; ask the owner for the sender's name as chat shows it.

## Confirmed in game

- **Find reaches people with a surname** (0.31.1; owner: "surname fix works"). Which of the three tries hits is not
  known.
- Pinging and the star work **with no group** (owner, while 0.29.0 was out: "it does work alone").
- The answers box's **Find** (0.15.0): the owner reports it "works perfectly" (said while 0.20.0 was out).
- **Cast** (0.21.0) needs the Enchanting window open: with it closed the game does nothing (owner, while 0.21.0 was
  out). Hence 0.22.0's open-then-cast.

From the owner's screenshots, 0.4.0:

- Reading Enchanting works ("Enchanting read: 10 recipe(s) known").
- **Say** sends the line with a working link (the yellow recipe link then).
- `C_Spell.GetSpellLink(recipeID)` gives the blue enchant link and whispers it fine (the owner's macro).

## Not tested in game yet

Ask the owner to check, in this order:

0. Find on someone with a surname (0.31.1): the row says Found, star and ping on them.
0. Ping on the whisper list (0.31.0): the button at the end of each row, not over the text; it whispers nobody.
0. Ping status (0.30.0): click Re-ping fast several times until the game refuses one; the row should give the
   game's reason and "Again in Ns", not "pinged". "Re-ping" fits on the button.
1. The blue spell link (0.5.0): Say on an enchant shows `[Enchant ...]` in blue, and clicking it in chat opens the
   enchant's tooltip.
2. The ticked list (0.6.0): tick two enchants, Say on the bar: one line with both links, each working. The window
   is 24 pixels taller; check the bar and the tick boxes do not overlap anything.
3. Minimizing (0.7.0): the - beside each window's close button folds it to its title bar and back; the title bar
   stays put; the whisper panel goes and comes back with the main window; after `/reload` each opens as it was left.
4. Macros (0.8.0): Make on each kind puts a macro on the cursor and in /macro (General) with its icon; target a
   player, press ESH Whisper: whispered and checked; again: the box asks. Say / Yell / Trade macros send the ticked
   line. Whether a macro press counts as the click the send needs (it should: the owner's /run whisper macro works).
5. Levels in the whisper list (0.9.0): numbers beside names, lined up, not overlapping the names.
6. Settings (0.10.0): the window opens from its button and a right-click on the minimap button; with "Open the
   whisper list" ticked, `/esh` and the minimap click open both windows; the boxes keep what is typed. The version
   (0.11.0) in the main and settings titles and the minimap tooltip. The cog (0.12.0) left of the main window's -:
   a gear, not overlapping, opens and closes the settings, there when the window is folded. Options, AddOns,
   Ench Seller Helper (0.13.0): listed, its settings shown and kept, nothing overlapping.
   The answers box (0.15.0): Find confirmed by the owner (above). Still worth knowing: whether it behaves in combat
   (nothing should error).
   Arrows and counts (0.16.0): after opening Enchanting once, arrows before the names match the game's list, the
   `[n]` after each name matches the game's while it is open, and changes as you loot or use materials with it
   closed; nothing overlaps on long names.
   The lines (0.17.0): five lines fit, labels not overlapping the boxes, the lengths right of them, the window not
   too tall for the screen; the number on a ticked enchant's icon readable; Say, Yell, Trade and Whisper each send
   their own line, and the All tick box makes them all send All. The 1, 2, 3 (0.18.0): put the text where the
   cursor is; typing then clicking Trade at once sends what the line shows.
   Class whispers (0.20.0): the Classes window fits (13 classes, the right side not overlapping); whisper a Paladin
   from the whisper list and the Whisper target macro: the Paladin line; whether Forever lists classes it lacks.
   Cast (0.21.0): with it open, the trade window's "Will not be traded" slot takes the enchant. With it closed the
   game does nothing (owner, while 0.21.0 was out). Cast opening it (0.22.0): does the cursor wait for the item after
   one click, or does the addon ask for a second? Does the window close after the enchant (and stay closed when you
   cancel), and does the trade still carry the enchant once it has closed? A window opened by hand stays open.
   Trades (0.23.0): opening a trade with someone checks them off the whisper list ("traded ..."), with the chat line
   once; a click on them asks first.
   Variables (0.24.0): the `{bracer1}` buttons fit on the rows (Cast now first), clicking one while typing in a line
   puts it at the cursor; the Classes window's list on the right fits and scrolls with the mouse wheel; a line naming
   enchants sends their links with nothing ticked.
   Level filter (0.25.0): the tick box and two boxes fit under Scan zone; ticked, the list keeps only that range.
   Pricing (0.26.0): with Disenchant Flips enabled and a scan done, each row's price shows (rows still fit, "12g 34s"
   not cut off); the Price box's materials match Disenchant Flips' own `/df prices`; -25 in the box gives the
   expected price; Yell sends "[Enchant] 4s my mats 25% less than raw AH mat cost."; the box's Whisper whispers it
   with a check; the tick makes the row's buttons and the macros send it.
7. **Open Enchanting** opens the window (if it does not, opening it from the spellbook does the same job).
8. **Yell**, and **Trade** in a city. Outside a city Trade should say you are not in the channel.
9. **Whisper**: the panel lists people. With friendly nameplates on, people standing near you should be there;
   otherwise target someone, or wait for someone to /say. Click a name: they get the whisper and a check; click
   again: the box asks first.
10. **Scan zone**: names from your zone appear. Watch for: the results also printing in chat, or the game's Who
   window popping open (the scan sets `SetWhoToUi(true)` for its answer, then back to false).
11. The window layout: rows, buttons and text not overlapping; the whisper panel beside the window.

## Open threads / ideas for later

- The owner said more features are coming. Ideas that fit: a key binding to open the window;
  a timer that reminds (never auto-sends: sends must come from a click) when it is time to post in Trade again;
  prices per enchant (`{price}` in the message); a customer log (who was whispered what, and who answered).
- Whisper checks are per character. If the owner sells from two enchanters, they may want them shared.
- `Nearby.lua` leaves out the other faction only where the game says which faction someone is (units); a /say from
  the other faction (in their language) is still listed.
- Offered to the owner during 0.16.0 to 0.25.0 and not taken up yet (do none of them without a yes): remove the
  redundant "Settings" text button (the cog does the same); show `[0]` counts too; a "Where?" (/who) button on the
  answers box; a row button whose line has two places sending something instead of refusing; several lines per
  class whisper (would clash with the no-spam rule: one line per click); trimming the class list to Forever's
  playable classes (the owner to say which); `ClickTargetTradeButton(7)` to put a cast enchant in the trade slot
  without the item click (undocumented, may be protected).
- Waiting on the owner from the game: whether Cast's automatic open needs a second click ("click Cast again"),
  and whether the trade keeps the enchant after the addon closes Enchanting (0.22.0).
