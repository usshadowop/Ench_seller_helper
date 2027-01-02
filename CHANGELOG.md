# Ench Seller Helper changelog

Newest first. Each entry: what changed, what to watch for, what was not tested in game, whether saved settings
changed. The `Build:` line is the commit to download to go back to that version (see `CLAUDE.md`).

## 0.95.0

Build: newest on main ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/refs/heads/main.zip))

- New (your ask of 2027-01-01, for every addon; the standard is S34): **show and hide the columns of every list**. Click the
  three small yellow bars left of a list, or right-click one of its headings: a menu opens with a tick per column, and "Show
  all columns". The room of a hidden column goes to the name, which always shows.
- Where: the main window's rows (Cast, tick box, skill-up arrow, variable, Price, Say, Yell, Trade, Whisper, Msg), Restock
  (enchants and materials), AH material prices, Sales report, Enchant requests. The Enchant requests list has a heading over
  each column now; the columns stand where they stood.
- A hidden column is only out of sight: what is ticked, typed and bought stays as it is.
- `/esh columns` says what is hidden, `/esh columns reset` shows everything.
- Nothing is hidden to start with. A /reload is enough. Not tested in game. Saved settings: one new table (`columns`).

## 0.94.0

Build: `cca3d13` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/cca3d13a604537bb0b158b411ad550e4a4b84459.zip))

- New (your ask of 2027-01-01, after Restock bought dust for casts you could not see): the Restock window says in orange,
  under the enchants, when enchants that are not on screen have casts: "Not on screen: 4 more enchants with casts, 32
  casts (1 above, 3 below)". Ones that Find leaves out are counted too.
- New: a **Show them** button beside that line. Hover it for their names and numbers. Click it to list only the enchants
  with a number; when more than 10 have one, each click shows the next ones. Untick Only with a number for the full list.
- What is bought, and how, is unchanged. A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.93.1

Build: `a09e820` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/a09e8201710c22f049dfc58be06e5e4d5684e35f.zip))

- Fixed (your screenshot of 2026-12-30): the whisper list said "pick an enchant" and sent nothing although one was ticked. It
  looked at the ticks only when it opened, so one ticked after that did not count. It now follows the ticks.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.93.0

Build: `b2984e1` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/b2984e14895c8d758624d84f79ec56f560d13c4d.zip))

- New (your ask of 2026-12-30): the Enchant requests window has an **I have it** column. "make 5": you have the enchant and
  the materials for 5. "no mats": you have the enchant but not the materials. "not mine": this character does not know it.
- New: a line in the lower list that asked for another rank of an enchant you have says so, such as "[I have Bracer -
  Lesser Strength]" on "LF 9 strength bracers".
- New (your question on slang): more words are understood, for auto invite too: armor or armour (Protection), absorb,
  intelligence, stammy, insite, bp, chestpiece, breastplate, vambraces, armguards, wristguards, cloke, wrsit.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.92.2

Build: `505560a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/505560af508f04482e7e2090af86113410543a1c.zip))

- Fixed (your screenshot of 2026-12-30): options were cut off at the right edge of the Settings window. It is 560 wide now
  (was 440), and the boxes for the whisper lines are longer.
- Fixed: a line longer than its box showed only its end. It now shows from the start.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.92.1

Build: `1b60939` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/1b60939e06195dc0308b2a9013d1ea165f121408.zip))

- New (your ask of 2026-12-30): a **Default** button beside the "replace" question in Settings puts the line back to
  "Are you sure you want to replace {old} on your {item} with {new}?".
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.92.0

Build: `30d4169` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/30d416950e601cce6b39f55397092b901c9b4b8a.zip))

**Three auto modes and a sales report (your asks of 2026-12-30).**

- New: a small number button beside **Auto** opens the Auto modes menu (also `/esh auto`; `/esh auto 2` switches at once).
- **Auto 1, level ups:** what auto mode did before, unchanged, and what it starts on.
- **Auto 2, making money:** the most profit first, skill-ups ignored. Two ticks in the menu: **Prices** shows your prices
  with the markup and goes by price less mats; **Tips** shows no prices and goes by what people really gave per sale less
  mats, once an enchant has 3 sales.
- **Auto 3, extra mats:** uses up what your Restock list does not need, always the best version you can make. By the total
  mat cost of each enchant, cheapest first, or most expensive first with a tick. Tick mats in the menu to use only
  those: then the best enchant for each mat goes first, and those made of several mats last.
- **New: the sales report**, the Report button at the top of the main window (also `/esh report`): sales, paid, gold in,
  tips, mats and profit for each enchant, for today, 7 days, 30 days or all. The sales in your log so far are in it.
- Each mode keeps its own Auto line, Max, Price and Cut. Auto 2 starts with "Can I interest you in an enchant?
  {enchant}" and prices on, Auto 3 with the line you have; both with no Max.
- **Altered (layout):** the Auto line's box is 202 wide (was 220) to make room for the button.
- To watch for: the Auto row's layout, the Report button's place in the title bar, and long mat names in the menu.
- A /reload is enough. Not tested in game. Saved settings: new ones only (`autoMode`, `autoModes`, `autoMatsDear`,
  `reportPeriod`, `reportSort`; per character `autoMats`, `sales`).

## 0.91.0

Build: `fb8ee2e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/fb8ee2e8c558e2d6f87e82cbe5e5277465189002.zip))

**The answers box comes up when someone you whispered trades with you (your ask of 2026-12-30).**

- New: when a trade opens with someone you whispered, they go on top of the answers box even if they never whispered
  back, with a Cast button for each enchant you offered them. The row says "is trading with you".
- It counts anyone you whispered since you logged in or did a /reload, and before that while their check on the
  whisper list has not run out. Someone you never whispered does not bring the box up.
- Someone already in the box moves to the top and keeps what they said.
- It follows the same Settings tick as before (Pop up when someone answers your offer). In combat it waits for the end
  of combat, as the box always does.
- A /reload is enough. Not tested in game. Saved settings: nothing changed.

## 0.90.0

Build: `f760ca7` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/f760ca7ed41d57c70fc73ae7fdcbb983e14276f7.zip))

**Choose the emote each thank-you does (your ask of 2026-12-30).**

- New: a small **/** box right of each of the three thank-you lines in Settings (and Options, AddOns). Type any emote
  of the game's without the slash: bow, thank, cheer, wave, salute. Empty: no emote. A word the game has no emote for
  is not kept, and chat says so.
- To start with: Send thanks and For the tip bow, Any others? does nothing, as in 0.89.1.
- **Altered:** these boxes replace 0.89's "... and /bow at them" tick (if you had unticked it, the boxes start empty).
  The three line boxes are narrower to make room; long lines scroll inside them.
- A /reload is enough. Not tested in game. Saved settings: three new ones (`thanksEmote`, `thanksMoreEmote`,
  `thanksTipEmote`), `thanksBow` removed.

## 0.89.1

Build: `1551efc` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/1551efc3007d55680c5a0c8218244428c584cd73.zip))

**No bow with Any others? (your ask of 2026-12-30).**

- **Altered:** Any others? sends its whisper without the /bow. Send thanks and For the tip still bow.
- A /reload is enough. Not tested in game. Saved settings: nothing changed.

## 0.89.0

Build: `c982d51` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/c982d5148c9daaee2f33939263c706cfad8d4231.zip))

**A /bow with the thank-you (your ask of 2026-12-30).**

- New: the click that sends a line from the box after a trade (Send thanks, Any others? or For the tip) also makes you
  /bow at that person, by name, so they need not be your target. Not now does not bow.
- New tick in Settings, under the three thank-you lines: **... and /bow at them**. On to start with. The options below
  it sit one row lower.
- The log window's Sent lines show the bow.
- To watch for: whether the bow names them ("You bow before ...") when they are not your target.
- A /reload is enough. Not tested in game. Saved settings: one new one (`thanksBow`).

## 0.88.0

Build: `516b243` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/516b24330e629487a01c3fae24fec24affafe1e0.zip))

**Auto mode: a Skill tick, only enchants that give a skill-up (your yes of 2026-12-30).**

- New: **Skill**, right of Max on the Auto row. Ticked, auto mode offers only enchants with a skill-up arrow (orange,
  yellow or green) that you have the materials for. One with no arrow (Cloak - Minor Agility in your screenshot) is
  left out even when the line has room. Off to start with: skill-ups first, the others fill the room, as before.
- With Skill ticked and nothing to offer, the button does not send and the preview says why.
- The arrows are read while the Enchanting window is open; an enchant whose arrow has not been read counts as none.
- **Altered (layout):** to make room, the Auto line's box is 220 wide (was 270) and Price, Cut, Loc and Max sit 50
  further left.
- A /reload is enough. Not tested in game. Saved settings: one new one (`autoSkillOnly`).

## 0.87.0

Build: `1f1e491` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/1f1e491dab02e4a1aaa7a848561e62b30d56d325.zip))

**All of auto mode on one row (your "do it" of 2026-12-30).**

- **Altered (where things sit, nothing else):** the Auto, Price, Cut and Loc ticks and the Max box moved from the bar
  above the enchants up onto the **Auto:** line's row, under Whisper. The row now reads, left to right: the Auto tick
  (its word is the row's name), the tick that makes every button send the Auto line, the line, the Loc / All / Cut
  buttons that put words in it, then the Price, Cut and Loc ticks and Max.
- The Auto line's box is shorter (270 wide, was 416) to make room; a long line scrolls in it as you type.
- The bar above the enchants keeps the count ("Ticked: 2", "Auto: 4 enchants"), Say / Yell / Trade / Whisper and
  Untick all; the count now starts at the left edge.
- Watch for: anything overlapping on the Auto row at your UI scale. Loc still counts for every line, not only Auto's.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.86.0

Build: `6553231` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/6553231e34d02c6c25598a9680b1482405a74378.zip))

**Auto mode can fill each button's own line (your ask of 2026-12-30).**

- New: a tick box left of the **Auto:** line, like the one left of All. Ticked (as it starts, and as before): with Auto
  on, every button sends the Auto line. Unticked: Say, Yell, Trade and Whisper each send their own line (an empty one
  the All line), and auto mode only picks the enchants that go where {enchant} is: materials on hand, skill-ups first,
  one version of each, the Max limit, their class for a whisper.
- With the box unticked, {enchant1}, {enchant2} ... in a line are the first, second ... enchant auto mode picks, and a
  line's own $ tick puts each price after its enchant, as Price on the bar does. The Auto line dims and is kept.
- Nothing changes until you untick the box. An empty Auto line still means each button's own line, as before.
- A /reload is enough. Not tested in game. Saved settings: one new one (`autoOwnLines`), the others unchanged.

## 0.85.0

Build: `423b2b3` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/423b2b3e57251000db88e3fc9c9bbd6accc5ab1c.zip))

**No enchant ticked: the preview says nothing goes out (your yes of 2026-12-30).**

- With nothing ticked and Auto off, the bar's buttons, the macros and the whisper list already refused to send. The
  preview under the lines did not say so: it showed the first enchant on your list as if it would go out.
- **Altered:** it now reads "nothing to send, no enchant is ticked". Hover it for an example with one enchant, marked as
  an example; the same on each line's length.
- An enchant's own row buttons still send that enchant, and a line that names its enchants ({bracer1}) still goes out.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.84.0

Build: `48cfab7` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/48cfab75578b85f3f985d199a2be5e92c0bcdfcd.zip))

**With Auto ticked, a click on an enchant's name no longer changes what is whispered (your choice of 2026-12-30).**

- **Altered:** while the whisper list is open, clicking a name in the main window switched the list to that one enchant,
  also in Auto mode. With Auto ticked it now does nothing; shift-click still links the name.
- A row's own Whisper button still picks that one enchant. The Whisper button on the bar goes back to the Auto line; the
  "Sends:" line at the top of the whisper list says which it is.
- With Auto off, nothing changed.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.83.0

Build: `06b29e3` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/06b29e3e019367005a1cb822bd9ae5f87da36b24.zip))

**The thank-you box comes up after every trade (your yes of 2026-12-30).**

- **Altered:** when the buyer accepted first, your Trade click used to send the plain thank-you with no box. Now nothing
  goes with the Trade click: the box comes up as the trade completes, with all the choices, whoever accepted first.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.82.0

Build: `81fe5ac` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/81fe5ac8242c8b1d6f440431a6aa32f27e6c88a4.zip))

**Three thank-yous to choose from in the box after a trade (your ask of 2026-12-30).**

- **Send thanks**: your thank-you line, as before.
- **Any others?**: "Enjoy the [enchant] any others?"
- **For the tip**: "Thank you, that wasn't needed but truly appreciated". Shown only when they put gold or items in the
  trade for you (the item to enchant does not count).
- One click sends the one you pick and closes the box; Not now sends nothing.
- The two new lines are in Settings under the thank-you line. An empty line takes its choice off the box.
- As before, when they accept first your Trade click sends the standard thank-you and no box comes up.
- A /reload is enough. Not tested in game. Saved settings: new only (`thanksMoreLine`, `thanksTipLine`).

## 0.81.0

Build: `3b865ae` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/3b865aeeed10794bfa51f1cae20dc0a881031190.zip))

**Auto mode: skill-ups take priority over the better version (your word of 2026-12-30).**

- **Altered:** when two versions of one enchant pass, the one with the better skill-up goes in (orange, then yellow, then
  green, then none). Only on the same skill-up does the better version win. Still only one of the two.

**The answers box turns the right enchants green (your ask of 2026-12-30).**

- When the person you are trading with puts an item in the "Will not be traded" slot, the Cast buttons on their row
  that go on that item turn green: boots light the boot enchants, bracers the bracer ones, and so on.
- A two-handed weapon lights both the 2H Weapon and the Weapon enchants.
- Taking the item out, changing it or closing the trade puts the colours back. An enchant already given (blue) is
  green too while its item is in.
- Only the enchants you offered them are on the row, so if none of them fits the item, nothing turns green.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.80.0

Build: `d87d23a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/d87d23ab57478259c5030f4c6919b8a7b76957fb.zip))

**Auto mode lists only the best version of an enchant (your ask of 2026-12-30).**

- **Altered:** when two versions of the same enchant for the same slot both pass (materials in your bags, the Max cost,
  the class), only the better goes in: Boots - Lesser Agility in, Boots - Minor Agility out. The room goes to the next
  enchant on the list.
- If you cannot make the better one, or it costs more than your Max, the lesser one is still offered.
- This holds even when the lesser version gives the better skill-up.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.79.0

Build: `a568cdd` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/a568cddeae54c9229504db62eea7588231edb43b.zip))

**Asks the buyer before you replace an enchant (your ask of 2026-12-30).**

- Click their item in the trade window with an enchant, and if it already has one they are whispered: "Are you sure
  you want to replace (the old one) on your (item) with (the new one)?" It goes with that same click.
- The game's own Yes / No box stays up as before: wait for their answer, then press Yes or No.
- Once per trade for each pair of enchants, so clicking again does not ask twice.
- If the game reports it too late for the click, a small box comes up with an Ask them button instead.
- Settings: a tick (on to start with) and the line, with {old}, {new}, {item} and {name}.
- A /reload is enough. Not tested in game. Saved settings: new only (`askReplace`, `askReplaceLine`).

## 0.78.0

Build: `e0195ab` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e0195abc41029b94a15251c5da692b7e76c26bc6.zip))

**The answers box keeps all 3 enchants after a sale (your ask of 2026-12-30).**

- The thank-you whisper links the enchant you just gave, and the box took that for a new offer, so only that one kept
  its Cast button. Now all the enchants you offered stay; the one given still turns blue.
- **Altered:** when you whisper someone another enchant later, it goes first and the earlier ones fill the other
  places, up to 3. Before, the new one replaced them all.
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.77.0

Build: `56b5d2a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/56b5d2a818a04ad5954358357394626869f05220.zip))

**What an enchant costs and how many you can make, in the answers box (your ask of 2026-12-29).**

- Under each **Cast** button in the answers box: the materials for one cast at auction house prices, and how many you
  can make right now, such as "45s 20c, make 5". Red "make 0" when you are out; "no price" when a material has none.
- It is the raw mat cost, what the cast costs you. Hover the button for your price with the cut as well.
- The whisper list shows the same for each enchant in the line: hover a name, or the "Sends:" line at the top.
- Each person's row in the answers box is a little taller (14).
- A /reload is enough. Not tested in game. Saved settings unchanged.

## 0.76.0

Build: `39e7cc1` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/39e7cc1f73869c58078411559080091ddaa39bb4.zip))

**A cost limit for Auto mode (your ask of 2026-12-28).**

- **Max**, a new box on the main window's list bar, right of Loc. Type 30s (or 1g 20s) and press Enter: Auto mode
  leaves out every enchant whose materials for one cast cost more than that. Empty: no limit, as before.
- It goes by the raw auction house mat cost, before your cut (the same figure as {matcost}).
- An enchant with no price for one of its materials stays in: its cost is not known.
- When the limit leaves nothing, the bar reads "nothing to send" and a send says the cost limit is why.
- It applies wherever Auto mode picks: the bar's buttons, the macros, the whisper list.
- The bar's count text ("Auto: 3 enchants") starts further right to make room.
- A /reload is enough. Not tested in game. Saved settings: new only (`autoMaxCost`).

## 0.75.0

Build: `c9a1b7a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/c9a1b7adfaf69d858872dd3bc98857a744636a99.zip))

**The Restock window lists each enchant the way the main window does (your asks of 2026-12-28).**

- Each enchant now shows its **level-up arrow** (orange, yellow, green), its name without the slot, **[n]** for how
  many you can cast right now, and the **class codes**, under the same slot headings (Boots, Bracer ...) as the main
  window.
- **Altered: the "Can cast now" column is gone**; the [n] says it. Casts and Mats for one moved right.
- **Slot headings** tick box (ticked to start with): unticked, it is one list and each name carries its slot
  ("Bracer - Minor Health").
- **Sort: List, Level up, Price.** List is the main window's order. Level up puts the best level-up first (orange,
  then yellow, then green, more points first; no skill last). Price is the materials for one cast, cheapest first
  (no price last). A second click on Level up or Price turns it round. With Slot headings ticked the order sorts
  inside each heading; unticked, over the whole list. Both choices are saved.
- The enchant list shows 10 rows (was 8), so the window is 40 taller.
- A /reload is enough. Not tested in game. Saved settings: new only (`restockSlots`, `restockSort`, `restockSortBack`).

## 0.74.0

Build: `20c6ff6` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/20c6ff601970038ca8e3007cb4ec8c8b5779c258.zip))

**A Restock window: type how many casts of each enchant you want materials for, and buy what is short at the
auction house, one press per purchase (your ask of 2026-12-28).**

- **Open it:** the new **Restock** button on the main window, or `/esh restock`. A /reload is enough.
- **Top list, your enchants:** a **Casts** box beside each. 3 beside Boots - Minor Agility means "hold the
  materials for 3 of them". Find and "Only with a number" narrow the list; the wheel scrolls it. The numbers are kept
  per character.
- **Bottom list, the materials:** Need (all the casts added up), Have (bags and bank), Mail (bought here, not yet
  taken), To buy, Lowest (from the AH mats scan), Pay at most, and a status word.
- **Prices:** with this window open at the auction house the AH mats scan runs by itself (one request), as it
  already did for the main window.
- **Pay at most:** type a price in a line's box (3s 50c), or leave it empty: then it is the usual price plus the
  percent at the bottom (25% to start with). The usual price is a price you typed in a Price box, else TSM's market
  price, else the lowest listing at the last scan. Nothing is ever bought over it. Without TSM and without a typed
  price the most follows the lowest listing, so type one where that matters.
- **Buy:** the Buy button, or a key (Key Bindings > AddOns > Ench Seller Helper > "Restock: buy the next
  material"). The window reads the next short material's listings first and says what a press would buy; the press
  buys the units at or under your most, up to what is still short. One purchase per press, never by itself. A quote
  over units x your most is cancelled. Only stackable materials; anything else is marked "by hand".
- **It stands back:** nothing is sent while Item Sniper scans, while the AH mats scan is out, or (for its own
  reads) while your mouse is on the game's auction house window. Nothing runs with the window closed or while paused.
- Purchases go in the Log under Gold, with a coin sound.
- **Altered, looks only:** to fit the Restock button, the main window's Find box is narrower (70, was 120), "All
  recipes" sits further left, and Macros, Settings, Classes, AH mats and Answers are a little narrower.
- **Not tested in game, none of it.** Built on the fake client from Crafting Buddy's buy step. To watch for: that
  Have counts the bank; that the Mail column empties as you take the mail; button labels cut short on the main window.
- Saved settings: new only (`restock` and `restockMail` per character; `restockCap`, `restockOverPct`). Older builds
  ignore them.

## 0.73.0

Build: `760972b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/760972b1840f74127a40125bf99236dc47ccfa74.zip))

**Each section of the enchant list runs from the lowest enchant to the highest (your ask of 2026-12-26).**

- **Altered: the order inside a section.** It was A to Z by name. It is now by rank: Inferior, Minor, Lesser, no
  rank word, Greater, Superior, Major. Within one rank it is still A to Z. Your Bracer section now reads Inferior
  Stamina; Minor Agility, Deflect, Spirit, Stamina; Lesser Deflection, Intellect, Stamina, Strength.
- The sections themselves stay A to Z. The words ({bracer1} ...) keep the enchants they had.
- The rank comes from the name, not from the skill needed to learn it: the game's recipe list does not give that.
  "Advanced", "Mighty" and "Excellent" are placed by guess (after Greater, after Major, last).
- Not tested in game. Saved settings: unchanged.

## 0.72.0

Build: `1c4d41b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/1c4d41b55fa0886bb20736590f4705bda21cd724.zip))

**A party invite from someone you whispered is declined; one Find click tells them and pings them (your ask of
2026-12-26).**

- **Declined by itself.** When someone you whispered (their check still on, or any whisper from you in the last 30
  minutes) invites you, the invite is declined at once, chat says so, and they go on top of the answers box.
- **The whisper and the ping take one click.** The game lets an addon send chat, target and ping only from a click.
  Click Find on their row: it whispers "No invite necessary, on my way to you!" and targets and pings them. The
  whisper goes even when they are not in sight; the ping needs them in sight. Once per invite.
- Invites from anyone else are left alone, and so is every invite while the addon is paused.
- Settings (and Options > AddOns): "Decline party invites from people I whispered" (on) and its Line.
- Watch for: an invite you wanted from a buyer is declined too; untick the setting for that.
- Not tested in game: that the game lets an addon decline an invite (it is the call the game's own Decline button
  makes), and that the invite pop-up closes. Saved settings: `findInvite` and `findInviteLine` are new.

## 0.71.0

Build: `7c4600b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/7c4600becf1fd281550a49dc55147ad6291a0a1e.zip))

**Find whispers "On my way to you!" to the person it found (your ask of 2026-12-26).**

- **Altered: the answers box's Find button now also whispers.** When the click finds them (targeted, so in sight),
  the same click whispers them "On my way to you!". Not in sight: nothing is sent.
- **Once per person.** Re-ping does not whisper again, and neither does finding them again within 30 minutes.
- **Nobody the whisper list's Ping button put in the box is whispered**: they never wrote to you.
- A refused ping still whispers: they are in sight and targeted.
- Settings (and Options > AddOns): "Find whispers them once it has found them" (on) and its Line. An empty line
  sends nothing.
- Watch for: the settings window gained two rows, so at the default UI scale it now scrolls.
- Not tested in game: that a whisper sent in the Find button's click goes out (the Trade button's thank-you goes
  the same way). Saved settings: `findOmw` and `findOmwLine` are new.

## 0.70.0

Build: `9039def` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/9039defb7f933bce0f73f2e8c2d096d4c6acac74.zip))

**Enchant requests counts only asks for the rank you have, and no adverts (your ask of 2026-12-26: fix the counts).**

- **Altered: the rank must be yours.** "+9 agi to bracers", "excellent stamina to shield" and "Enchant Cloak -
  Agility" were counted as Minor Agility and Minor Stamina. They now go with the lines that name none of your
  enchants. A line that names no rank ("agi to cloak") still counts for the one you have.
- **Altered: other enchanters' adverts are not requests.** "[Enchanting] Fiery / Insight / ...", "free [Enchant ...]",
  "LFW", price lists and the like are not counted at all.
- **The old counts are read again once**, at the first login with this version: adverts are taken out, other ranks
  moved to the lines that name none of yours (that list keeps its newest 40). On a copy of your saved file about
  three in four of the 502 counted lines were one or the other.
- `/esh requests test <line>` says what a line counts as.
- Auto invite is unchanged: it still matches as before, ranks and adverts included.
- What your own rank gives (+1, +3) is read from the game's description of the enchant; where the game gives none, a
  Minor enchant is taken to give at most 3 and a Lesser one at most 5. Not tested in game (the fake client and a copy
  of your saved file only). Saved settings: `requests.ranked` is new.

## 0.69.0

Build: `c17de77` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/c17de77ff6616515e2f0d350c8651096998bdabe.zip))

**Close all windows, and buttons that close what they opened (your two asks of 2026-12-23; shared standards S29 and S30).**

- **Close all**: a gold X on the main window's title bar, left of the gold Minimize all button. One click closes every
  open Ench Seller Helper window, the main one too, exactly as Escape does. Also `/esh windows close`. The answers box
  cannot close in combat: click again after the fight.
- **Altered: a second click closes.** Whisper, Price and Msg (on an enchant's row), Whisper (the ticked list and the
  Price box), More... and Open... (settings) and Open Ench Seller Helper (the Options > AddOns page) now close the
  window they opened; before, the second click did nothing you could see. On another enchant's row the same button
  still switches the window to that enchant. A second click on Msg closes without saving, as Cancel does.
- Ping on the whisper list still pings on every click: it is a job, not an open button.
- Not tested in game (the fake client only; a new test clicks every button twice). Saved settings unchanged.

## 0.68.0

Build: `a28e0c9` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/a28e0c9ede512acebb4909995d0aedaabb733a15.zip))

**A log window, and a red X on the minimap button while paused (shared standards S25 and S23).**

- New **Log** button on the main window (between Answers and Open Enchanting, which got a little narrower), and
  `/esh log`. It lists everything the addon did and saw, one timed line each: lines it sent (Say, Yell, Trade,
  whispers, the thank-you, auto invite's whisper, the /wave, the zone /who), whispers to you and the ones you type,
  auto invites, enchant requests it counted, trades opened and enchants marked given, every change to your gold
  with the new total, AH scans, any setting changed (old and new value), pause, every /esh command, what the addon
  printed in chat, and lines not sent with the reason.
- A tick box per kind, a Find box, Clear (click twice). Newest at the bottom; scroll up with the wheel or the bar
  and it stays where you are while new lines come in. Hover a line to read all of it. It opens while paused too,
  since it only reads.
- Kept between sessions for every character (the newest 3000 lines), so a chat can read it from the WTF file.
- While paused, the minimap button now wears a red X over its icon; it goes when you untick Pause.
- Watch for: the gold line counts every money change, vendor and repairs included. A setting is noticed when the
  addon redraws, so one typed in a box shows up in the log once the window updates.
- Not tested in game. Saved settings: new `log` and `logHide` (older builds ignore them).

## 0.67.0

Build: `43fbb4c` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/43fbb4c697b142246c9fc1f851c4c73dda0d0fbb.zip))

**Auto mode offers the cheapest skill-ups first.**

- Auto mode now treats orange and yellow enchants as one group and puts the cheapest to make first (the raw cost of
  its materials, the same figure the Price window starts from). Before, orange always came before yellow, and
  within a colour the one with more skill points came first.
- An orange or yellow enchant with no price for one of its materials goes after the priced ones. Two at the same
  cost (or both unpriced): orange before yellow, then more skill points, then by name.
- Green, then the ones that give no skill, follow as before. You still need the materials, and a whisper still
  only gets what that class wants.
- Watch for: prices come from your auction house scan, typed prices or TSM, so an enchant can move up or down the
  line after a new scan.
- Not tested in game. Saved settings unchanged.

## 0.66.0

Build: `c135ac3` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/c135ac35e9f75ae35db04ab4c736ba329c009516.zip))

**A missing rod counts as missing materials.**

- An enchant that needs a rod (Runed Copper Rod and the like) now counts as "can make 0" when you do not have the
  rod, the same as when you are out of dust. So auto mode does not pick it, the [n] after its name goes, and Say,
  Yell, Trade or a whisper about it brings up the same no-materials box, which now names the rod:
  "Bracer - Minor Health (no Runed Copper Rod)". Send anyway still works.
- The enchant name's tooltip lists the rod under the materials, red when you have none, and the Cast button's
  tooltip says which rod is missing.
- How it knows: the addon learns which rod each enchant needs when you open Enchanting (so open it once after
  updating). While Enchanting is open it goes by the game's own check; while it is closed, it looks for an item of
  that rod's name in your bags.
- Watch for: if the game lets a better rod stand in for a lower one, the addon notices that the next time you open
  Enchanting and then stops checking that lower rod by name. Whether Forever does that is not known.
- Not tested in game. Saved settings: each enchant now also keeps the rods it needs (older builds ignore it).

## 0.65.0

Build: `612179f` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/612179fa2a2bd499c08e7511b03fa14dd83b3cf0.zip))

**A Trade button in the answers box that lights up in trade range.**

- New: each person in the answers box has a Trade button, left of Find. A click targets them and opens a trade
  (the game's own /trade). It works in combat too, like Find.
- It lights up green (green frame, green text) while they are in trade range, and is grey while they are too far.
  The addon can only measure the range for someone the game "sees": your target, the player under your mouse, or
  one with a nameplate up. So with friendly nameplates off, it lights up once you have targeted them (Find).
- A click while they are too far just gets the game's own "too far away" message.
- Watch for: the green light switching at the right distance (the trade distance index is general knowledge, not
  checked for Forever), and whether the range check still answers in combat (if not, it goes grey in combat).
- Not tested in game. Saved settings: unchanged.

## 0.64.0

Build: `af3a152` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/af3a152244c311bd87d133aac62ddfec4daa0763.zip))

**A /wave after the Whisper target macro.**

- New Settings tick, "/wave at them after the Whisper target macro whispers them" (off to start with). When the
  macro whispers your target, you also wave at them in the same key press.
- Only the macro on your target waves. Clicking names on the whisper list, Whisper next, /esh whisper Name and the
  "Whisper again" box never wave. No wave when the whisper does not go out (already whispered, no materials).
- Watch for: that the wave goes out in the same press as the whisper and is aimed at them (the game's emote call
  is restricted to key presses and clicks, like chat; two in one press is not checked in game).
- Not tested in game. Saved settings: one new setting, `waveOn`.

## 0.63.0

Build: `00cb232` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/00cb232d9207c27e7cd7ed798c08157aa254f60c.zip))

**The answers box: skill-up arrows and room for the Cast buttons; an Answers button; the thank-you after the trade.**

- The answers box ("Answers to your offer") is 100 wider and each Cast button has room of its own, so they no
  longer run into each other. A name too long for its button ends in "..." (the tooltip has the full name).
- Each Cast button shows the skill-up arrow in front of the enchant (orange, yellow, green; the number beside an
  orange one), as the main window does. Its tooltip says which.
- New: an Answers button in the main window, left of AH mats, opens or closes the answers box. With nobody in it the
  box opens anyway and says so.
- The thank-you whisper now goes only once the trade is complete, not when you click Trade after enchanting. The
  game lets an addon send chat only from a click, so: when they have accepted already, your Trade click is the one
  that finishes the trade and the thank-you goes with it. When you accept first, a small box comes up as the trade
  completes, with the line in it: Send thanks (one click) or Not now. A cancelled trade sends nothing.
- Watch for: the box coming up after a trade where you accepted first (it rests on the addon seeing the trade
  complete, the same signal that marks "Gave:"; `/esh tradedebug` shows it), and how the arrows sit in the buttons.
- Not tested in game. Saved settings: unchanged.

## 0.62.0

Build: `488f74b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/488f74b48dab9eb69e8ce46e3ba24e00a4af938b.zip))

**Minimize all (standard S16) and a settings window that scrolls (S17).**

- New: a gold - / + on the main window's title bar, left of its own - / +. One click folds every open Ench Seller
  Helper window (the whisper list too) to its title bar; they stay open and keep working. When all are folded it
  shows + and the next click unfolds them all. `/esh windows minimize` and `/esh windows expand` do the same.
- The settings window never runs off the screen: it is as tall as its options but at most 85% of the screen's
  height, and the options scroll. The Options, AddOns page scrolls the same way.
- Watch for: whether the scroll bar sits nicely at the settings' right edge, and the gold button's look.
- Left as they are: the AH mats window still grows with its rows (your 0.57.0 ask: no scrolling there), and the
  main window at a large Window size can be taller than the screen (it is kept on screen by its title bar).
- Not tested in game. Saved settings: unchanged.

## 0.61.0

Build: `bb5a86d` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/bb5a86d51a28afe9b43f525e70ffa5444af43880.zip))

**The Pause switch (standard S13), with your ask that chat scanning stops while paused.**

- New: "Pause Ench Seller Helper", the first option in Settings and in Options, AddOns, and `/esh pause [on|off]`.
  Ticked, the whole addon is off until you untick it, with no /reload and no AddOns list.
- While paused nothing runs: no chat scanning for enchant requests, no auto invite, no answers box popping up, no
  AH scan (one under way stops), no reading of the Enchanting window, no thank-you whisper on Trade.
- Every window closes when you pause (the settings stay), and none opens while paused. `/esh`, the minimap button
  and the window's key binding open the settings instead, so the tick is always one click away. Other `/esh`
  commands, the action-bar macros included, just say it is paused. Other key bindings do nothing.
- Unpausing brings back the windows that were open.
- It stays paused over a /reload or a relog, and says so in chat when you log in.
- If you pause in combat with the answers box open, the box closes when combat ends (the game locks it).
- Not tested in game. Saved settings: one new value, `paused`.

## 0.60.0

Build: `54447a0` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/54447a03cbfebacddb35e4cc3de7e4022c88e66a.zip))

**Your ask: check the addon against the latest standards in the add-on notes.** This closes the gaps in the ones
it only half followed (S5, S7, S11, S12, S21). Pause, Minimize all and the scrolling settings come next.

- Every option in Settings (and the Options, AddOns page) has a "?" icon right of it: hover it for what the option
  does.
- The cog is now your yellow gear, 4 px clear of the X; the - / + moved 4 px further left with it. Other windows'
  - / + moved 4 px left too, clear of their X.
- **Changed (S7, you OK'd it on the card):** the version shows only in the settings window's title. It is gone
  from the main window's title, the Options, AddOns page and the minimap button's tooltip. `/esh version` still
  prints it.
- The answers box, the Price box and the AH mats window can now be folded to their title bar like the others.
  The answers box will not fold or unfold in combat (the game locks it); it says so.
- Escape now closes the answers box too. In combat it stays (the game locks it), and the next Escape after the
  fight closes it.
- The main window was on a lower layer than every other window, so it could never come in front. Now the window
  you opened or clicked last is always in front, and windows are fully opaque (nothing behind shows through).
- Every window now remembers where you dragged it, also after a reload (only the main window and the answers box
  did before).
- Not tested in game: the gear and "?" icons drawing, the layering, the answers box's Escape. Saved settings: one
  new table, `places` (window positions); nothing older changes.

## 0.59.0

Build: `8d15682` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8d15682c79fde55d461fb20f595a8aecedd393e4.zip))

**Your ask: a checkbox in the options to scan chats in capital cities even when the window is closed.**

- Settings (and the game's Options, AddOns page) now has two ticks for enchant requests: "Scan chats for enchant
  requests" and under it "... only in capital cities". Both are on to start with.
- With them ticked, scanning runs all the time in Undercity, Thunder Bluff, Orgrimmar, Stormwind, Ironforge and
  Darnassus, with every window closed. That was already how 0.58.0 worked, and the ticks now say so. The tooltip
  spells it out.
- The settings window is 28 taller.
- Not tested in game. Saved settings: unchanged. The new tick is the same `requestsCityOnly` the requests window's
  "Only in cities" sets.

## 0.58.0

Build: `af3866e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/af3866ee3c04e5dbd3b469b80c6a63f646313b78.zip))

**Your ask: watch every chat in a city, Trade or otherwise, and track which enchants people are asking for.**

- New: Enchant requests. While you are in a city it reads Say, Yell, every channel (Trade, General, LookingForGroup
  ...), whispers to you and guild chat, and counts each line that asks for one of your enchants. It reads lines the
  same way auto invite does: near spellings, short forms, slot plus effect, links. Other sellers' lines are skipped.
- The same person asking for the same enchant again within 15 minutes counts once, so Trade spam does not pile up.
- The window (`/esh requests`, or Settings' new "Track enchant requests in city chat" tick and its Open... button):
  pick Hour, Day, Week or All; each enchant shows asks, different people and when last asked, most asked first.
  Hover a row to see the newest lines. Below that: lines that asked for an enchanter but named none of your enchants
  ("LF enchanter for cloak agi"), which shows enchants you might want to learn. Clear (two clicks) forgets it all.
- It only counts: it sends nothing, invites nobody and prints nothing in chat. On to start with.
- It can only name enchants your character knows (the ones read from your Enchanting window). Anything else lands in
  the "none of my enchants named" list as the raw line.
- Cities: Undercity, Thunder Bluff and Orgrimmar (as the Loc tick knows them), plus Stormwind City, Ironforge and
  Darnassus by zone name. Untick "Only in cities" to count everywhere.
- Watch for: lines counted that were not really asks, or real asks missed. `/esh requests test <line>` says how a
  line is read.
- Not tested in game. Saved settings: new account-wide `requestsOn`, `requestsCityOnly`, `requestsPeriod` and
  `requests` (the kept asks, the newest 1500). Nothing old changed.

## 0.57.1

Build: `59a9366` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/59a9366ae899b0f4f6dee81e9c01f3d66871005a.zip))

**Your report: the Auto line's tooltip covered the message boxes and made them hard to type in.**

- The tooltips of the six message lines and their buttons (1 / 2 / 3 / All / Cut / Price / $, Loc, the lengths, the
  All tick) now open under the lines, below the preview, lined up with what the mouse is on. They never cover a
  message box.
- Clicking into a message box to type hides its tooltip.
- Not tested in game. Saved settings: unchanged.

## 0.57.0

Build: `4b2f6d2` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/4b2f6d204c571d0779320aed8b5eb654177c428e.zip))

**Your ask: show every material in the AH material prices window at once, with no scrolling.**

- The AH mats window now grows to fit the whole list, one row per material, so nothing is hidden below the bottom.
  The mouse-wheel scrolling is gone. With your 19 materials it is a little taller than before.
- Not tested in game. Saved settings: unchanged.

## 0.56.3

Build: `5d8aa201` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/5d8aa20199a95b81fdcbcba347e29e60ff052cc1.zip))

**Your report: hovering Loc showed no tooltip.**

- Hovering the word beside a bar tick (Auto, Price, Cut, Loc) now shows its tooltip; before, only the little box
  itself did. A click on the word ticks it too. Loc's tooltip also explains `{loc}` and says which code you would
  get where you stand.
- Not tested in game. Saved settings: unchanged.

## 0.56.2

Build: `7e4e5a3` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/7e4e5a33d41fe205bc895cebcde105e88a8a8b5d.zip))

**Your ask: make the words yellow, each with its explanation, one per line.**

- Every `{word}` on the "Auto line: words" page and in the Auto line's tooltip is yellow, examples included; each
  word is on its own line with its explanation after it.
- Saved settings: unchanged.

## 0.56.1

Build: `526dd33` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/526dd33a5f292e06a0ed0ec13839fd6627d4e3ed.zip))

**Your ask: explain the Auto line's words ({cutnote} was explained nowhere), with examples.**

- Feature explanations has a new page, **Auto line: words**, right after Auto mode: what `{enchant}`, `{loc}` and
  `{cutnote}` put in, when each is empty, what the Loc / All / Cut buttons and ticks do, and three example lines with
  what each goes out as.
- The Auto mode page now points to it instead of cramming the words into one sentence.
- The Auto line's tooltip is shorter and easier to scan: what the line does in three short lines, then the three words one per line, then two examples; the Loc and Cut buttons' tooltips each show
  an example.
- Nothing about sending changed. Saved settings: unchanged.

## 0.56.0

Build: `b2da37e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/b2da37e396fc64bbaa02b6ee7242c99bbcac8494.zip))

**Your ask: a "location specific" tick for auto invite: only invite when the line also names the city you are in
(TB, Thunderbluff, Thudnerbluff, tunderbluff... for Thunder Bluff), fuzzy.**

- **New tick in the Auto invite window (`/esh invite`): "Location specific"**, off to start with. Ticked, a request
  is answered only when the same line also names where you are. Beside it the window says where it thinks you are.
- What counts: the short code (TB, UC, Org, also Og / Ogri), the name as one word or two (Thunder Bluff,
  thunderbluff), and misspellings from 7 letters on (tunderbluff, thudnerbluff, undercty, orgrimar). Another city
  does not count ("in UC" while you are in Thunder Bluff). Outside the three cities the zone's own name is used the
  same way ("crossroads" in The Crossroads).
- If the addon cannot tell where you are, nobody is invited while the tick is on, and chat says why once a minute.
- `/esh invite test <line>` now also says whether the line names where you are.
- Your question: **yes, it only invites for enchants you have**: the ones this character has learned (read from
  your Enchanting window), not rods or oils.
- Not tested in game. Saved settings: new `inviteLocOnly`; nothing old changed.

## 0.55.1

Build: `dd1c56c` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/dd1c56ca3f30370adb16daa00fa067af296e14d4.zip))

**Your report: 0.55.0 broke the spacing (the Auto / Price / Cut / Loc ticks and the "Auto: 5 enchants" count sat on
the Find row).**

- Those ticks and the count moved down with the rest of the bar, back beside Say / Yell / Trade / Whisper. Nothing
  else changed. Saved settings: unchanged.

## 0.55.0

Build: `8fc402e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8fc402ebe0014f8d3f36bddc8e9af709d23d4830.zip))

**Your ask: a new Auto line under Whisper, used for everything when Auto is ticked (each button's own line when it
is not), already holding the Loc, enchant and price / cut fields when those are ticked, so you put your words in
between.**

- **A sixth line, "Auto:", under Whisper.** While Auto is ticked on the bar, the bar's Say, Yell, Trade and Whisper,
  the macros and the whisper list all send it, and the other lines are greyed. Auto off: each button sends its own
  line, as before. If you empty it, auto mode goes back to each button's own line.
- **Its fields:** `{enchant}` the enchants auto mode picks, `{loc}` the city code (UC-, TB-, Org-), `{cutnote}` the
  cut in brackets. The Loc, All and Cut buttons beside the line put them in at the cursor. It starts as
  `{enchant}` (with `{loc}` in front if Loc is ticked, `{cutnote}` after if Cut is). Ticking Loc puts `{loc}` in
  front, ticking Cut puts `{cutnote}` at the end; unticking takes them out. Move them and type your own words
  between, e.g. `{loc}WTS {enchant} {cutnote} come to me`.
- **Price** has no field of its own: auto mode's prices go right after each enchant ("[Boots] 22s / ..."), as
  before.
- `{loc}` works in the other lines too: where it is, the code goes there instead of in front.
- An enchant's own row buttons still send that enchant with the button's line, not the Auto line.
- Everything under the lines (preview, Find, the bar, the enchants) is one line lower, so the window is a little
  taller.
- Not tested in game: how the new line and its buttons look. Saved settings: one new one, `autoLine`; older builds
  ignore it.

## 0.54.1

Build: `dba31eb` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/dba31ebe0bf03862702eb0d6889932493e1315bd.zip))

**Your ask: put the code straight onto the line, "UC-restofline".**

- The Loc code no longer has a space after the dash: `UC-WTS ...`, `TB-...`, `Org-...`. Nothing else changed.
- Not tested in game. Saved settings: unchanged.

## 0.54.0

Build: `81f1bb5` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/81f1bb5c8b30fc4e9afaf829dc1e82e2d31938e8.zip))

**Your ask: a tickbox that says Loc; when it is on, messages start with a code for where you are: UC- / TB- / Org-.**

- **A new "Loc" tick on the list bar, right of Cut.** With it ticked, every line the addon sends for you starts with
  the city you are in: `UC- ` in Undercity, `TB- ` in Thunder Bluff, `Org- ` in Orgrimmar (a space after the dash; none from 0.54.1).
  That is the row buttons, the bar's Say / Yell / Trade / Whisper, auto mode, class whispers, the whisper list and
  the price line. Anywhere else nothing is put in front.
- The code counts toward the 255 characters: the lengths and the preview show it, and auto mode leaves room for it.
  A line you typed that already starts with the code does not get it twice.
- Not added: the thank-you whisper and auto invite's whisper (they are replies to one person). Off to start with.
- Not tested in game: that the zone names the game gives are exactly "Undercity", "Thunder Bluff" and "Orgrimmar"
  (hover the tick: it says which code it would use where you stand). Saved settings: one new setting, `locOn`;
  older builds ignore it.

## 0.53.0

Build: `9631d9b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/9631d9b79ee538fdda8a6955abd4466ddbdf9c3a.zip))

**Your ask: a quick write-up of how auto mode works, in the settings under "Feature explanation", and a write-up for
every feature there.**

- **Settings has a new last row, "Feature explanation", with an Open... button** (also in Escape > Options > AddOns >
  Ench Seller Helper). It opens a window with the features down the left and the picked one's write-up on the right,
  starting on Auto mode. `/esh help` opens it too, `/esh help pricing` (or any topic's first word) goes straight to
  one.
- 15 write-ups: Auto mode, the message lines, the line buttons (1 / 2 / 3 / All / Cut / Price / $), the words you
  can put in a line ({enchant}, {bracer1}, {price}, {cut}, {matcost}, ...), enchant rows, the ticked list and bar,
  pricing and the Price box, the AH mats scan, the whisper list, class whispers, the answers box (Find), Given and
  the thank-you, auto invite, macros and key bindings, and windows / minimap / settings.
- `/esh help` used to print the list of commands; that list is now `/esh ?` (any word it does not know, as before).
- Not tested in game: watch for a write-up running past the bottom of its window (each is held to a length that
  should fit; tell me which one if it does not). Saved settings: unchanged.

## 0.52.0

Build: `255ba0e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/255ba0e34fade1fa1b0db4b96d924c9441436721.zip))

**Your ask: auto invite. Watch chat for anyone mentioning an enchant you have (fuzzy matching), invite them at once,
and whisper them "I can be of assistance, where are you? I'll come to you." Speed first.**

- **Off to start with.** Turn it on with the new tick at the bottom of Settings ("Auto invite people who ask in chat
  for my enchants"), `/esh invite on`, or a key binding ("Turn auto invite on or off").
- **The invite is automatic and instant**: it goes out the moment the line arrives, no click. It watches Say, Yell,
  every channel (Trade, General, LFG...), and whispers to you; guild chat is a tick, off to start with.
- **Fuzzy matching**: short forms and misspellings count ("bracer stam", "agi on wrist", "stamnia on my bracre",
  "crusadr", "two-hand impact"), and so does a link to one of your enchants. A bare stat with no slot ("anyone got
  stamina?") does not, nor does a grade you do not have ("greater stam" when you have Lesser). Lines that read like
  another seller (WTS, selling, LF work, your mats, tips) are skipped.
- **Not invited**: anyone invited in the last 5 minutes (a box in the window), anyone already in your group, nobody
  when you are in someone else's group or your party is full (it says why in chat once).
- **The whisper needs one key press.** The game only lets addons send chat from a click or key press, and your rule
  is chat only from a click, so the whisper cannot go by itself. Fastest way: **bind a key to "Whisper the newest
  auto-invited buyer"** (Escape > Options > Keybindings > AddOns > Ench Seller Helper). One press whispers the newest
  person; press again for the next. The Auto invite window that pops up also has a Whisper button per person, and
  `/esh invite whisper` works in a macro. Someone you already whispered shows **Again** on the button.
- The whisper line is editable in the Auto invite window (`/esh invite`, or More... beside the Settings tick):
  `{name}` is their first name, `{enchant}` the link of what they asked for. A sound plays on each invite (the ready
  check sound, never the whisper sound; tick to turn off).
- `/esh invite test <line>` says whether a line would match, to try the matching safely.
- **Not tested in game.** Watch for: whether the invite really goes out from a chat line (the game's API files say
  it is allowed, not seen yet), whether players with surnames get the invite, and false matches in Trade.
- Saved settings: new `inviteOn`, `inviteLine`, `inviteGap`, `inviteSound`, `inviteFrom`; nothing old changed.

## 0.51.0

Build: `e82d9fb` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e82d9fb3fafc729f3641af38b058adf980982604.zip))

**Your ask: an auto mode tick that fills the whispers and messages in by itself, plus include price / include cut
ticks, filling enchants in up to the character limit.**

- **New ticks at the left of the bar above the enchants: Auto, Price, Cut.** With Auto ticked you need not tick
  anything: the bar's Say, Yell, Trade and Whisper, the macros, Whisper next and clicks on the whisper list all send
  an automatic line.
- **What goes in:** only enchants you have the materials for right now (the [n] count beside each enchant), best
  skill-up first (orange, then yellow, then green, more skill points first, then the ones that give none), and as
  many as fit in 255 characters (one that does not fit is skipped and a shorter one tried).
- **Whispers are fitted to the class** when the addon knows it (nameplate, target, /who): only the enchants that
  class wants, from the same stat table as the Classes window (Intellect for mages and priests, Agility for rogues
  ...). Unknown class: everything, like Say. Say, Yell and Trade: everything.
- **Price** puts each enchant's price after it (the same figure as {price}, so Settings' Price modifier counts).
  **Cut** puts each enchant's price at your universal cut after it, and the cut once after the list:
  "... 16s (25% under AH mat cost)".
- The words around the enchants are still the button's line: {enchant} is where they go.
- Auto mode wins over class whispers while it is on. An enchant's own row buttons still send just that enchant.
  Untick Auto and the ticked list works as before.
- Watch for: the skill-up colours only change when your Enchanting window is read (open it once after levelling);
  the material counts come from your bags (not the bank).
- Not tested in game. Saved settings: three new ticks (autoOn, autoPrice, autoCut), all off to start with; older
  builds ignore them.

## 0.50.0

Build: `bf51c08` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/bf51c089b68422df55fd25134a390ce41a894643.zip))

**Your ask: the cog should open our own settings window straight away, not a quick menu; the game's Options >
AddOns keeps our options too.**

- **The cog (still right beside the X) opens the settings window** again; a second click closes it. The drop-down
  menu from 0.49.0 is gone. Its tooltip says "Options".
- Escape > Options > AddOns > Ench Seller Helper still shows the same settings, unchanged.
- The notes repo's OPTIONS-MENUS.md now says this for every addon.
- Not tested in game. Saved settings: nothing changed.

## 0.49.0

Build: `8c27d0d` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8c27d0d0ece13b1aea645e618d07e363ab0fa301.zip))

**Your ask: follow the options-menu standard in the notes repo (OPTIONS-MENUS.md).**

- **The cog now sits right beside the X** (the fold - / + moved to its left), and its tooltip says "Options".
- **Clicking the cog opens a pop-up menu** (the game's own menu style) instead of the settings window: every tick
  setting (minimap button, whisper list with the window, answers box pop-up and star, Price modifier, thank-you
  whisper, no-materials warning), then **Settings window...** for the boxes (cut, minutes, channel, size, thank-you
  line), and **All options...**, which opens Escape > Options > AddOns > Ench Seller Helper.
- A tick changed in the menu shows in the settings window and the Options page at once, and the other way round.
- `/esh settings` and the Settings button in the window still open the settings window.
- **Watch for:** All options... opening the game's Options. The notes say that call may be blocked in combat; if it
  does nothing, try it out of combat and tell me.
- Not tested in game. Saved settings: nothing changed.

## 0.48.1

Build: `85c0712` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/85c0712581210f0cdaa1eacf08da441f305ce26a.zip))

**Your ask: every addon needs a pop-up options window from a cog next to its X, and an options panel under AddOns
in the game's own Options.** This addon already had both: the cog left of the fold and X buttons opens the
settings window, and Options > AddOns > Ench Seller Helper shows the same settings.

- Fix: in the game's Options panel, the "Open Ench Seller Helper" button sat on top of the "Warn before
  advertising..." tick since 0.45.0 added Price modifier. It is under the last setting again, and now moves down by
  itself when settings are added.
- Not tested in game. Saved settings: nothing changed.

## 0.48.0

Build: `546f101` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/546f1017c7635939904e0a86db3b3a92a375d500.zip))

**Your ask: see the whole generated message before clicking; the line under the rows was cut off ("[Encha...").**

- **Hover the line under the rows** (the "Trade, ticked list (237/255): ..." line) and a tooltip shows the whole
  message, wrapped, with its length.
- **Hover a row's length** (the "237/255" at the end of each line row) to see that line's whole message, even when
  it is not the one in the preview.
- The send buttons (the bar's Say / Yell / Trade, and each enchant's) already showed the whole message on hover;
  that is unchanged.
- The line itself still stops at the window's edge; making it wrap would push the list down.
- Not tested in game. Saved settings: nothing changed.

## 0.47.0

Build: `2281b46` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/2281b46873633a2845f0f61d41d13d2830c951f3.zip))

**Your ask: a tick box beside each line (Say, Yell, Trade...) for whether that line puts the price after each
enchant, so some lines have it and others don't.**

- Each line row in the main window (All, Say, Yell, Trade, Whisper) has a small **tick marked $** after its Price
  button. Ticked, that line puts each enchant's price right after it, as 0.46.0 did for every line.
- **The Settings tick from 0.46.0 is gone**; the row ticks replace it. If you had it ticked, every row's tick
  starts ticked.
- **Which tick counts:** the row of the line actually sent. Say with its own line uses the Say tick; Say with an
  empty line (or "All line for every button" ticked) sends the All line, so the All row's tick counts. Class
  whispers follow the Whisper row. The preview under the lines shows the result.
- Price modifier still decides whether your cut is on the price. `{price}` works as before.
- The line boxes are a little narrower again to fit the tick.
- Not tested in game. Saved settings: `priceAfterLink` (0.46.0) becomes `priceAfter`, one tick per row; going back
  to 0.46.0 loses the tick (it starts off there).

## 0.46.0

Build: `3efb0cd` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/3efb0cd060b14132fbadff6bd141af7ee88f4892.zip))

**Your ask: a tick box that puts each enchant's price right after it, so the line reads better, while {price} keeps
working as it does.**

- **Settings, "Price after each enchant in every line"** (under Price modifier). Ticked, wherever an enchant goes
  into a line (`{enchant}`, `{enchant1}`, `{bracer1}`, or in front when the line names none), its price follows it:
  "WTS [Boots - Minor Agility] 22s / [Bracer - Minor Health] 11s".
- The price is the same figure `{price}` gives, so **Price modifier** decides whether your cut is on it.
- An enchant with no price for one of its materials goes in without a price; the line still goes out.
- Not added to the thank-you whisper or the price line (it has `{price}` of its own). `{price}` still works as
  before, so don't use both in one line unless you want the price twice.
- **Watch for:** Trade lines get longer with several enchants ticked; the counter beside the line shows it.
- Not tested in game. Saved settings: one new setting (`priceAfterLink`, off); nothing old changed.

## 0.45.0

Build: `a51c00b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/a51c00b75b2f39e6ba46265a5dee694212ae8f6b.zip))

**Your ask: a Price button in the line editor that puts in {price} (the scanned mat price), and a "Price modifier"
tick under the universal cut: ticked, {price} takes the cut, so 20s of mats at +10% reads 22s. And -25% should read
"25% under AH", +25% "25% over AH".**

- **Price** button beside 1, 2, 3, All, Cut on every line (and in the Classes window): puts `{price}` in at the
  cursor. The line boxes are a little narrower to fit it.
- **Settings, "Price modifier: {price} takes your cut"** (under Universal cut). **Not ticked (the default):**
  `{price}` is the raw mat cost from the scan, 20s. **Ticked:** the cut is put on, 20s at +10% is 22s, at -25% is
  15s. An enchant with its own percent in its Price box uses that instead of the universal cut.
- **This changes what {price} meant before**: until now it always had your percent on it. If you had lines with
  `{price}` and want them as before, tick Price modifier.
- `{matcost}` is always the raw cost, `{cut}` always the price at the universal cut with its note. With the tick off,
  `{diff}` and `{pct}` read "the same as" and "0%" so they agree with `{price}`. The Price box's own figures (the
  price beside each enchant, its tooltip) still show the price with your percent.
- **Over / under:** this already worked: `{cut}` with -25 in the box reads "(25% under AH mat cost)", with +25
  "(25% over AH mat cost)", and the line under the box shows which. Nothing changed there.
- Not tested in game. Saved settings: one new setting (`priceModifier`, off); nothing old changed.

## 0.44.0

Build: `95b602b` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/95b602b0985d426f7560598467d7fd2c2026ebb9.zip))

**Your ask: the All button should always put in one {enchant}, and {enchant} should hold however many enchants are
ticked. For different words between them, you use the 1, 2, 3 buttons.**

- **All** beside every line (Say, Yell, Trade, Whisper, the All line) now always puts in a single `{enchant}`, with
  any number ticked. `{enchant}` was already sent as every ticked enchant with " / " between them; now the button
  matches. The Classes window's All does the same (`{enchant}` there is every enchant of that class).
- **Prices beside a multi-enchant {enchant}:** a bare `{price}`, `{matcost}` or `{cut}` used to stop the line
  ("use {price1}, {price2}") when two or more were ticked. Now it lists each enchant's price in the same order as
  `{enchant}`: "Boots / Bracer for 9s / 41c". `{cut}` gives the prices, then the cut once: "9s / 41c (25% under AH mat
  cost)". `{diff}` and `{pct}` show once when they are the same for all, else listed. `{price1}`, `{cut2}` ... still
  give one enchant's price for your own wording.
- If a line mixes numbers and `{enchant}` (`{enchant1} first, then {enchant}`), the bare price words are for the
  enchants `{enchant}` shows.
- Lines you already saved with `{enchant1} / {enchant2} / ...` in them are left as they are and still work.
- **Watch for:** a long Trade line with several ticked enchants and `{cut}` can pass 255 letters; the line's
  counter shows it before you send, as before.
- Not tested in game. Saved settings: nothing changed.

## 0.43.0

Build: `2cde10d` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/2cde10d147a252874fbedce21783317c1902f9a0.zip))

**Your ask: with the addon's window open at the auction house, pull in the prices of every material your enchants
take, and show when the last scan ran and which prices are being used.**

- **Open the auction house with the Ench Seller Helper window open** and it asks the auction house for the lowest
  price of every material your known recipes take (dusts, essences, shards, vials, orbs, everything): one quick
  request for up to 100 materials. It does this once per visit, when the last scan is over 10 minutes old.
- New **AH mats** button in the main window (left of Classes), also `/esh mats`: a window listing every material,
  its price, where that price comes from, and how many of your recipes use it. At the top: when the last scan ran
  and how many materials were listed. **Scan now** scans again at once (`/esh scan` does too).
- **Which price is used**, in order: a price you typed in the Price box; this scan (up to a day old); Disenchant
  Flips; an older scan; TSM. The Price box now says when the last scan ran, and each material there shows "AH scan
  5 min ago, 120 up" when its price comes from the scan. The main window's bottom line says how old the scan is.
- The scan's answer also shows up in the game's own Browse tab (the game shows any search there), so you will see
  your materials listed there after a scan. That is expected.
- Prices are kept per realm and faction. The neutral auction houses (Booty Bay and the like) are not told apart
  from your faction's.
- **Watch for:** "x of y materials listed" in the AH mats window. If a material you know is up shows "none listed",
  tell me which one: the scan builds each item's search key from its item level, which is how Forever files
  materials as far as Item Sniper found, but this addon has not tried it in game yet.
- Not tested in game. Saved settings: one new table (`ahScan`, the scanned prices); nothing old changed.

## 0.42.0

Build: `f0a7ec38` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/f0a7ec38ca15d7cb522060c5196f226f9ab37c86.zip))

**Your asks: a warning before advertising an enchant you have no materials for, with an option to turn it off.**

- Before Say, Yell, Trade or a whisper sends a line that links an enchant you cannot make right now (the same count
  as the "[n]" in the main window: nothing in your bags for it), a box asks first: "You have no materials for
  Bracer - Minor Health. Send ... anyway?" with **Send anyway** and **Cancel**. A whisper sent anyway gets its
  check as usual. The macros and the price box's buttons go through the same check.
- An enchant whose count is not known yet (Enchanting never opened on this character) is not warned about.
- **Settings** (and Options, AddOns): "Warn before advertising an enchant you have no materials for", on to start.
- Not tested in game. Saved settings: one new (`warnNoMats`, on).

## 0.41.0

Build: `21f4f405` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/21f4f405941e8a125cbe3821cfd88705beba44a6.zip))

**Your ask: a box for an automatic whisper after you apply an enchant, for every customer.**

- **Settings** (and Options, AddOns) has a new tick box, "Whisper a thank-you when you click Trade after
  enchanting", and a **Line** box under it. Starts off, with "Thanks! Enjoy your {enchant}." in the box.
  `{enchant}` is the enchant's link, `{name}` their first name.
- When it is on and you have cast one of your enchants in a trade, the person gets that line as a whisper the
  moment **you click Trade** (accept) in the trade window. Once per trade, to whoever you are trading with.
- Why on your Trade click and not after the trade finishes: the game only lets addons send chat from a click (your
  own rule for this addon too), so it rides on the click you already make. The catch: if they cancel after you
  accept, they still got the thank-you.
- Not tested in game. Saved settings: two new (`thanksOn`, off; `thanksLine`).

## 0.40.0

Build: `e0427045` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e04270452d6992e0c42a079e9333123c85ec1e72.zip))

**Your report: marking what you gave after a trade did not work.**

- Two more ways to catch it, so it no longer rests on one signal:
  - **What you cast:** besides the cast itself, the addon now reads the enchant the trade window shows on their
    item ("Will not be traded" slot) and matches it to your enchants.
  - **The trade finishing:** besides the game's "Trade complete.", a trade you accepted that closes with no
    "Trade cancelled" (or similar) message within 3 seconds counts as finished.
- **`/esh tradedebug`** turns on grey "[trade]" lines in chat for every trade signal the addon sees (trade opened,
  spell cast, the enchant on their item, accepts, game messages, closed, result). Type it again to turn it off.
- A trade check on the whisper list now keeps which enchants the earlier whisper offered.
- Not tested in game. Saved settings: one new switch (`tradeDebug`, off).

## 0.39.0

Build: `e11ddb5e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e11ddb5e43782d8b2d274e982f420791f0289bdd.zip))

**Your ask: detect what you cast on people by itself, instead of a Gave button.**

- **The Gave button is gone** from the answers box. What you gave someone is found from your trades: an enchant
  you cast while a trade window is open with them (from the addon's Cast, the answers box's Cast or the game's own
  Enchanting window) is marked as given to them when the trade completes. A cancelled trade marks nothing.
- Made the detection sturdier: it now also catches the game's "Trade complete." when that comes a moment after the
  trade window closes.
- The "Gave:" line on each row still shows the result. If it ever gets one wrong, **right-click that line** to fix
  it by hand (the same little list as before).
- To test: trade someone, cast an enchant onto their item in the "Will not be traded" slot, both accept. You should
  get a chat line "Marked as given to <name>: ..." and their row in the answers box should read "Gave: ...". If no
  chat line comes, tell me: the game then gives the addon a different signal for a finished trade.
- Not tested in game. Saved settings: unchanged.

## 0.38.0

Build: `c72e387e` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/c72e387e4aab832771d4ddfe530e38a4ad2d6589.zip))

**Your ask: shorter enchant names in the main window.**

- Under each slot heading, enchants now show without "Enchant <slot> -": "Minor Deflection" under Bracer, "Minor
  Agility" under Boots. Rods, oils and wands keep their names. Only the main window's list changed: links, chat,
  tooltips and the other windows keep the full name.
- Not tested in game. Saved settings: unchanged.

## 0.37.1

Build: `8aad23f4` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8aad23f41cd168c8db67b7d20c22a29f2ebcb8a0.zip))

**Your report: no Druid in the whisper window's class picker.**

- The picker took its classes from the game's class list, which on your client seems to stop before Druid (Druid's
  number in that list is 11, after classes Forever does not have). It now always shows Forever's nine classes:
  war, pal, hun, rog, pri, sha, wiz, wlk, dru, each at full width. Classes Forever lacks are gone from it.
- The Class whispers window's class list reads past that point too, so Druid shows there as well.
- Not tested in game. Saved settings: unchanged.

## 0.37.0

Build: `d995cfe4` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/d995cfe4edf955c97934b2351e42ae74776871de.zip))

**Your asks: the classes each enchant is useful for, as the three-letter codes; a temporary window to test shorter
links.**

- **Class codes after each enchant**, in the class colours, in the main window and both lists of the Class
  whispers window: "Minor Agility  rog hun war pal sha dru". They come from the same stat table that highlights
  enchants in gold in the Class whispers window (any spec that wants the stat counts, so Stamina and Health list
  many classes). Enchants with no class stat (resistance, speed, skills) show none. Long names give way to them.
- **Link test (temporary):** `/esh linktest` opens a small window with four versions of one enchant's link (the
  first ticked, else the first listed): as sent now, without ":0", without the colour code, and without both, each
  with its character count and a **Whisper me** button that whispers it to you. Whatever arrives blue and
  clickable is a shorter form the game accepts. Tell me which work and I will make the addon use the shortest, then
  remove the test window (it lives in its own file, `LinkTest.lua`).
- Not tested in game. Saved settings: unchanged.

## 0.36.0

Build: `773f3e82` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/773f3e820155aeae9e00a21d286c023c7fb67b7e.zip))

**Your asks: the level-up arrows and how many you can make in the class whispers window; a class filter in the
whisper window.**

- **Class whispers window:** both enchant lists (the class's own enchants in the middle, your enchants on the
  right) now show the skill-up arrow (orange, yellow, green; the points beside an orange one when over 1) and
  "[n]" after the name, exactly as the main window does. They follow your bags the same way.
- **Class filter in the whisper window**, a row of class buttons under Only levels (war, pal, hun, rog, pri, sha,
  wiz, wlk, dru ...). Click one to show only that class; click more to add them; click a lit one to drop it.
  Right-click a class to show it alone. **All** clears the filter. With nothing picked everyone is listed, as
  before. Someone whose class is not known yet stays on the list. The count line says how many are of other
  classes. Whisper next follows the filter too. The pick is kept between sessions.
- The whisper list's names start 24 pixels lower to fit the row; it still holds 16 names.
- Watch for: the class buttons fitting in one row. Your game lists 13 classes, so if Forever lists all of them the
  buttons get narrower (down to about 20 pixels); tell me if they are too cramped and I will show only the classes
  Forever really has.
- Not tested in game. Saved settings: one new (`classFilter`, empty to start).

## 0.35.0

Build: `5343e944` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/5343e9448388b6873ff8bf626778bc60d4754774.zip))

**Your ask: each person's class as a three-letter code next to their name in the whisper window.**

- Between the level and the name, in the class colour: war, pal, hun, rog, pri, sha, wiz (mage, your word), wlk
  (warlock), dru; and dk, mnk, dh, evo should the game ever list those. Someone whose class is not known yet (only
  heard in chat with no class) shows nothing there.
- Names have 28 pixels less room; a very long name is cut a little sooner.
- Not tested in game. Saved settings: unchanged.

## 0.34.0

Build: `e14a33d0` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e14a33d0d05ca1c649d2f32c4f8ca0c312af584b.zip))

**Your three asks: mark what enchant you gave someone in the reply window; a Cast button there for what you offered
them; the whisper list staying open when the main window is minimized.**

- **Gave, in the answers box** (the "Answers to your offer" box with Find and Reply). Each person has a **Gave**
  button: it opens a little list of your enchants with a tick box each. Tick what you gave them; untick to take it
  off. Their row then reads "Gave: Bracer - Minor Health". The whisper list's tooltip for them says it too.
- **It marks itself after a trade.** An enchant you cast into a trade with someone is marked as given to them once
  the trade completes (a cancelled trade marks nothing), with a line in chat. Not tested in game: if a trade does
  not mark it, tell me, and use the Gave button meanwhile.
- What you gave is kept per character, between sessions, and Clear checks does not erase it.
- **Cast buttons, in the answers box.** Under each person, one Cast button for each enchant (up to 3) your last
  whisper to them linked: the addon's whispers, and ones you typed or sent with a macro. A click casts it exactly
  as Cast in the main window does (opens Enchanting if needed; the cursor waits for the item in the trade window).
  An enchant you already marked as given shows in blue. These are ordinary buttons, so they keep working in combat
  (casting itself still waits for the fight to end, as before).
- **The whisper list stays open when you minimize the main window.** Folding the main window to its title bar
  now leaves the whisper list open and expanded beside it, still working. It folds only with its own - button.
  Closing the main window still closes it.
- The answers box is a bit wider and each row taller, to fit the Gave line and the Cast buttons.
- Not tested in game. Saved settings: one new per-character table (`given`); whisper checks now also keep which
  enchants they linked. Older builds ignore both.

## 0.33.0

Build: `5ee6b6c6` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/5ee6b6c69b0d1f8adc5f8fb355b21ede771e3dae.zip))

**Your ask: a UI and usability pass.** I went by how your saved settings show you use it (three ticked enchants,
the whisper list open with the window, the level filter on), and kept to changes that add and do not take away.

- **The whisper list holds still under your mouse.** Before, the moment you whispered someone they dropped to the
  bottom and the next name slid under your cursor, so a quick second click could whisper someone you did not aim
  at. Now, while the mouse is over the names, everyone keeps their place (the one you whispered just gets their
  check), and newcomers join at the end. Move the mouse off the list and the usual order comes back.
- **Whisper next**, a new button on the whisper list (beside Clear checks): whispers the first person on the list
  you have not whispered yet, whose row has a faint green band. One line per click, with the check, exactly as a
  click on their name. It skips everyone with a check, so it never sends a second whisper to anyone; a double click
  whispers one person, not two. Hover it to see who and what it will send.
- The whisper list says where you are when it holds more than fits ("Showing 1-16, scroll for more").
- "Scan zone (/who)" is now just "Scan zone" (the tooltip still says what it does), to make room.
- **Window size** in Settings (and the Options, AddOns panel): - and + in 5% steps from 70% to 150%; click the
  number to go back to 100%. It sizes the main window and the whisper list together. Also `/esh scale 90`.
- **Key bindings**: Options, Keybindings, AddOns, "Ench Seller Helper": open or close the window, the whisper list,
  or the answers box. None of them is set until you pick a key, and none of them sends anything.
- The settings cog's tooltip now lists everything the settings hold.
- Watch for: the Whisper next button and Clear checks fitting on one line with Scan zone; the green band being
  visible but not loud; the window staying on screen after a size change (it grows from where it is anchored).
- Not tested in game. Saved settings: one new one (`scale`, 100% to start); nothing old changed, and an older
  build simply ignores it.

## 0.32.1

Build: `f5af54ec` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/f5af54ecd2db59f690e6a2f2c460a6c315e650ee.zip))

**Your report: you whispered people, they replied, and they did not show in the answers box.**

Two gaps, both closed. I could not see which one you hit, so please tell me if replies still go missing.

- **People with a surname.** The addon kept "Pub Axe" as "Pub-Axe", but a whisper coming in may name him
  "Pub Axe", with a space, and the two did not match. Both ways of writing a name now count as the same person.
- **Whispers you type yourself.** Only whispers sent with the addon's buttons counted as an offer. Now any whisper
  you send, by hand or with Reply, counts for 30 minutes: when they whisper back, they show in the box as
  "answered your whisper", with the main window open or closed.
- Not tested in game. Saved settings: unchanged. A whisper check made by an older version for someone whose name
  was read with a space will not match until you whisper them again.

## 0.32.0

Build: `7b5ac8de` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/7b5ac8de171a7ac023a6853513e4459b4ee5e89c.zip))

**Your ask: while the Ench Seller Helper window is open, every reply should show in the Answers to your offer box.**

- **With the main window open, anyone who whispers you goes into the answers box**, marked "whispered you". Before,
  only people you had whispered an offer to, or anyone within 10 minutes of a Say, Yell or Trade post, counted.
- With the window closed it works as before, so ordinary whispers while you are not selling do not pop the box up.
- Watch for: friends and guild mates who whisper you while the window is open show in the box too. The x on their row
  takes them off. Whispers through Battle.net do not show (they are not character whispers). A window folded to its
  title bar still counts as open.
- "Pop up when someone answers your offer" in Settings still turns the whole box off.
- Not tested in game. Saved settings: unchanged.

## 0.31.1

Build: `320a7326` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/320a73266672388949877fce16537041448f0065.zip))

**Your report: Find says "Not in sight" for Pub-Axe, who is standing right next to you.**

- **The cause, from your screenshot: people with a surname.** The game shows him as "Pub Axe"; the addon keeps him
  as "Pub-Axe" (the form a whisper takes) and Find asked the game to target "Pub-Axe", which finds nobody. People
  with one name worked, which is why it worked only sometimes.
- **Find now tries "Pub Axe" first, then "Pub-Axe", then "Pub"**, each only while nothing is targeted yet. The star
  and the ping follow as before.
- Not tested in game, and I do not know which of the three the game takes: please try Find on someone with a
  surname and tell me whether the row says Found. If the last try ("Pub") catches a different Pub, chat says who was
  targeted instead.
- Saved settings: unchanged.

## 0.31.0

Build: `04d05152` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/04d051520ddaecb258d200d408202b93aaf92c28.zip))

**Your ask: a Ping button next to the names in the helper, to test the ping without whispering anyone.**

- **Every name on the whisper list has a small Ping button** at the right of its row. It sends no whisper and puts no
  check beside them.
- **It takes two clicks.** Ping puts the person on top of the answers box ("added to test the ping"); **Find** there
  targets and pings them, and the row says whether the game took the ping. Then Re-ping as often as you like.
  Why not one click: a button that targets someone is a locked kind of button, and one inside the main window would
  stop the whole window opening, closing and updating while you are in combat.
- The whisper list is 40 pixels wider to make room. Clicking the name itself still whispers, as before: aim for the
  button.
- Not tested in game. Watch for: the Ping button sitting neatly at the end of each row, not over the "nearby" /
  "whispered 5 min ago" text.
- Saved settings: unchanged.

## 0.30.0

Build: `0eff0fec` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/0eff0fecc4ddd30c1fa026f4ee4bc3b4c1e269b5.zip))

**Your ask: see in the answers box whether each person's ping really went out, and a button to ping them again.**

- **The row now says whether the game took the ping.** Before, "Found: targeted and pinged" only meant the target
  worked. Now, when the game refuses the ping, the row reads "Targeted, but the ping was refused:" with the game's
  own reason (pinging too fast, pings turned off, ...) and, while the ping cooldown runs, "Again in 3s."
- **Find becomes Re-ping** once someone is found. Each click targets and pings them again; the row counts them
  ("pinged 2 times").
- **No automatic repeat.** The game only lets a ping go out from a click, the same rule as chat, so the addon cannot
  keep pinging until one succeeds. One click, one ping.
- Not tested in game, and the part to watch: I read the refusal from the game's `PING_SYSTEM_ERROR` event. The
  game's code shows it reports a refused ping at once, but not for certain that this event carries it for a ping
  from a button. If you ever see the red ping error on screen while the row still says "pinged", tell me.
  Also watch that "Re-ping" fits on the button.
- Saved settings: unchanged.

## 0.29.0

Build: `72d1c737` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/72d1c73768e1aff1b8fbb45d4f8ae0d19bc17a8a.zip))

**Your ask: a button that puts the cut variable in for you, and `{cut}` giving the actual silver price from your
stored AH mat prices: "Get {enchant} now for {cut}" sends "Get [Enchant Shield - Minor Stamina] now for 20s (25%
under AH mat cost)".**

- **`{cut}` (and `[cut]`) now reads as the price**: the enchant's raw AH mat cost with your universal cut from
  Settings, rounded to the silver, then the cut in brackets: "20s (25% under AH mat cost)", "13s (10% over AH mat
  cost)", "12s (at AH mat cost)". In 0.27.0 it was only "25%".
- **A Cut button** after 1, 2, 3 and All on every line of the main window (and in the class whisper message) puts
  `{cut}` where the cursor is.
- Watch for: `{cut}` now needs an enchant and a price, as `{price}` does. With several ticked enchants use `{cut1}`,
  `{cut2}` ..., and a material with no price refuses the line with why, rather than sending a wrong price. `{cut}`
  always uses the universal cut, even for an enchant with its own percent in its Price box (`{price}` uses that).
- The line boxes are 36 pixels narrower to make room for the button. Not tested in game.
- Saved settings: none new. A line that used `{cut}` the 0.27.0 way ("my mats {cut} under AH") now reads
  "my mats 20s (25% under AH mat cost) under AH": change the words around it.

## 0.28.0

Build: `a3acb4d6` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/a3acb4d67b9c5595904d8aa957a7cd95969bc460.zip))

**Your ask: in the class whisper window, highlight the stats that matter most to each class (Intellect for mages
and warlocks ...), from what is online for WoW Forever.**

- **Beside the class's name**, the stats it wants, most wanted first, by spec where the specs differ (Paladin:
  Holy, Protection, Retribution).
- **Its enchants that give one of them are gold with a light gold band**, both in "Its enchants" and in "Your
  enchants" on the right. Hover one to see which spec wants it ("Holy Paladins want Intellect.").
- The stat comes from the enchant's name: Strength, Agility, Stamina, Intellect, Spirit, Stats, Healing, Spell
  Power, Fire/Frost/Shadow/Arcane/Nature Power, Deflection (defense), Block, Health, and weapon damage (Crusader,
  Striking, Impact, Fiery Weapon, Lifestealing, Icy Chill, Unholy, Demonslaying). Speed, resistances, gathering
  skills and the like are no class's stat.
- Sources, all written for WoW Forever: Timesaver.gg's best enchants for every spec, Warcraft Tavern's Forever
  stats guide and Icy Veins' Forever stat priority pages. Classes Forever does not have get no line.
- Not tested in game: how the line and the gold rows look; whether every enchant name in your book is read right.
- Saved settings: none new.

## 0.27.0

Build: `543394b7` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/543394b7624a942c91f00fc4e11b3cf36340a009.zip))

**Your ask: a field in Settings for one universal over- or undercut, and a `[cut]` variable to put it in any chat
line.**

- **Settings has a "Universal cut" box** (also in the game's Options, AddOns tab): type `-25` for 25% under the raw
  AH mat cost or `+10` for 10% over. Empty is 0. It is the same number `/esh pricepct` sets, so it also prices every
  enchant that has no percent of its own in its Price box.
- **`{cut}` or `[cut]`** (any case) in any message or line becomes the size of that number, `25%`. The sign is left
  out, so write under or over yourself: `{enchant} {price}, my mats {cut} under AH`. It needs no price, so it works
  in lines that have no `{price}` too. The line under the box shows what it puts in now.
- Watch for: an enchant with its own percent in its Price box still uses its own for `{price}`, while `{cut}` always
  shows the universal number.
- Not tested in game: the new box and its line in the Settings window (taller now) and in the Options panel.
- Saved settings: none new; the box uses the existing default percent.

## 0.26.0

Build: `b752788a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/b752788a497e9941a6362037dd5787f1e991b0a7.zip))

**Your ask: price each enchant from the live auction house prices of your Disenchant Flips scans, a +/- percent per
enchant, and a whisper or yell made from it ("[enchant] 20s my mats 25% less than raw AH mat cost.").**

- **A price beside every enchant** (left of its variable button), from its materials: need x price for each, at
  Disenchant Flips' live price (the average of its last scan) at the auction house you are at, else at the other
  house, else its last reading (with its age), else TSM's market value. Grey "Price" means a material has no price
  yet. Hover it for the mat cost and your percent.
- **The Price box** (click the price, or `/esh price <name>`): each material, its price each and for the enchant,
  and where that came from (live, last read 10 min ago, TSM, your price); the raw AH mat cost; **Your price**, a
  percent over or under it (`-25`, `+10`; empty: the default, 0%, set by `/esh pricepct -10`); the price line and
  what it sends; and **Say**, **Yell**, **Trade**, **Whisper** (the whisper list, with its checks) to send it.
  Prices are rounded to the silver from 1 silver up.
- **Your own price for a material**: type it beside the material (45c, 1s 20c, 2g). It is used first, for every
  enchant that uses it. This is the way to price what Disenchant Flips does not scan: it reads only the 24 dusts,
  essences and shards, so vials, fangs, orbs and the like come from TSM or from you.
- **The price line** starts as your words: `{enchant} {price} my mats {diff} raw AH mat cost.` Change it in the box
  (Default puts it back). `{price}` is your price, `{matcost}` the raw mat cost, `{diff}` "25% less than" /
  "10% more than" / "the same as", `{pct}` "-25%". They work in every line too (the lines at the top, Msg, class
  whispers); with several ticked enchants use `{price1}`, `{price2}` ...
- **Tick "This enchant's own buttons and the macros send the price line"** in the box and that enchant's row
  buttons, the whisper list and the macros send it (its price shows green). A Msg message of its own still wins.
- A line with a price that cannot be worked out is **not sent** and says which material has no price: never a wrong
  figure in chat.

What to watch for: Disenchant Flips must be enabled for its prices to be there (another addon's saved data loads only
with it). Its prices are as fresh as its last scan: away from the auction house they show as "last read ... ago"
(yellow in the box). The window is 62 pixels wider for the price button; check the rows still fit and the price
text (up to "12g 34s") is not cut off. Open prices refresh every 5 seconds while the window or box is open.

Not tested in game: all of it. Disenchant Flips was read from its own code (0.8.0, `DisenchantFlips.Prices.price`)
and stood in for in the tests. Saved settings: five new ones (`priceLine`, `priceAdjust`, `priceDefault`, `priceOn`,
`matPrices`); older builds ignore them.

## 0.25.0

Build: `8eebbfb5342a5ee7c6b234a21dcf273479da87b5` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8eebbfb5342a5ee7c6b234a21dcf273479da87b5.zip))

- **Level filter in the whisper list.** Under Scan zone: a tick box **Only levels**, then the lowest and highest
  level (1 and 60 to start with). Type the levels (Enter keeps them), tick the box, and the list shows only people in
  that range, so you whisper the ones likely to want your enchants. Untick it to see everyone again.
- Someone whose level is not known yet (only heard in /say, no nameplate or target yet) or hidden from you (`??`)
  stays on the list: they may be in range. Target them or Scan zone to learn it.
- The count line says how many the filter leaves out ("3 outside the levels").
- Only the list is filtered: the Name box and the Whisper target macro whisper whoever you name or target.

What to watch for: the list starts 24 pixels lower to make room; check the boxes and the tick fit on one line.
**Not tested in game yet.** Saved settings: three new ones (`levelFilter`, `levelMin`, `levelMax`); older builds
ignore them.

## 0.24.0

Build: `3e15b6efb6528862e8c27febf1a046b22b53ecf0` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/3e15b6efb6528862e8c27febf1a046b22b53ecf0.zip))

- **Every enchant has a variable of its own**: its slot and a number, like `{bracer1}`, `{bracer2}`, `{boots1}`,
  `{2hweapon1}` (rods and oils: `{other1}` ...). Put one in any line, an enchant's own message (Msg) or a class
  whisper, and that enchant's link goes there, **ticked or not**.
  - The numbers go A to Z within each slot the first time, and then stay put: an enchant you learn later gets the
    next free number of its slot, so lines you have written keep pointing at the same enchants.
  - A line that names its enchants this way needs nothing ticked: the bar's Say / Yell / Trade / Whisper send it.
  - A `{word}` that is none of your enchants (a typo, `{bracer9}`) is not sent; the preview says why in red.
  - If a ticked enchant is also named by its variable, `{enchant}` does not put it in a second time.
- **Main window:** a button with the variable (`{boots2}`) on each enchant's row, left of Say. A click puts it where
  you are typing; when you are not typing anywhere, into the line you last clicked into (the All line while its
  tick box is ticked). Typing in the Classes window's message or an enchant's own message (Msg): it goes there.
- **Classes window:** a list of your enchants on the right with their variables. Click one to put it in the picked
  class's message where the cursor is. A class whose message names enchants this way works without any enchants of
  its own (Use ticked is still there for `{enchant1}` ...).
- **Cast is now at the very left of each row**, before the tick box.

What to watch for: the main window is 66 pixels wider and the Classes window 250 wider; check nothing overlaps (long
names, the variable buttons' text). **Not tested in game yet.** Saved settings: each enchant keeps its variable
(`var`); older builds ignore it.

## 0.23.0

Build: `35d0df702fc1c521c09ab7953ea8d63238f24691` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/35d0df702fc1c521c09ab7953ea8d63238f24691.zip))

- **A trade checks them off the whisper list.** When a trade window opens with someone (you or they started it),
  they get a check on the whisper list as if you had whispered them, since you have already done business. Clicking
  them then asks first ("You already traded with ... Whisper them again?"), like anyone you whispered. The list shows
  "traded 2 min ago" beside them, and their tooltip says so. The first time, chat says "... is checked off the whisper
  list (you are trading with them)".
- The check lasts as long as a whisper check (Settings: how long checks last) and is cleared the same way.
- Someone you only traded with (never whispered an offer) does not pop up the answers box when they whisper you
  ("thanks!" after the trade). Someone you whispered an offer still does.
- The whisper list's count reads "N checked off" instead of "N whispered".

What to watch for: the trade window opening marks them at once, even if the trade is then cancelled. **Not tested in
game yet** (the trade partner's name comes from the game's "NPC" unit, as the trade window's own name does). Saved
settings: a check from a trade carries `traded` (the time); older builds read it as an ordinary check.

## 0.22.0

Build: `e2a257c78db6137b2c3da42e55566dfcff3ef209` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e2a257c78db6137b2c3da42e55566dfcff3ef209.zip))

- **Cast opens Enchanting for you.** You found the game casts only with the Enchanting window open. Now, with it
  closed, **Cast** opens it, waits until its list is loaded (usually a moment), casts, and the cursor waits for the
  item as before.
- **It closes the window again** once the enchant is on, or once you cancel the cursor (right-click or Escape), so
  you are not left with it in the way. A window **you** opened yourself (Open Enchanting, your spellbook) is left
  open.
- If the game does not take a cast that the addon makes once the window has opened (it may want a click of its own
  for it), nothing happens and the addon says "Enchanting is open now: click Cast again for ...". One more click on
  Cast casts it; the window is still closed after the enchant. If Enchanting does not open within 5 seconds, the
  addon says so and casts nothing.

What to watch for: the Enchanting window flashing open while the cursor waits for the item (that is the game's
need, not a bug); whether it closes after the enchant goes on in the trade window, and whether the trade still
carries the enchant after it closes; whether you are asked to click Cast again. **Not tested in game yet.** Saved
settings: none changed.

## 0.21.0

Build: `60371c3cc6c560f142423125666514e805a4f587` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/60371c3cc6c560f142423125666514e805a4f587.zip))

- **Cast** on each enchant's row (left of Say) casts the enchant from the helper window. The cursor then waits for
  the item, as when you cast from the Enchanting window: click the customer's item in the trade window's **"Will not
  be traded"** slot (or an item in your bags), then accept the trade as usual. Right-click or Escape cancels.
  Hovering Cast shows how many you can make.
- It uses the same call as the game's own Enchant button. **The one thing the code cannot tell is whether the game
  allows it with your Enchanting window closed.** If it does not, nothing happens and the addon says, half a second
  later, "... did not start. The game may want your Enchanting window open": then click **Open Enchanting** once,
  leave that window open behind, and Cast works from the helper. **Please tell me which it is.**
- Not in combat (the game does not allow casting enchants then; the addon says so).

What to watch for: the main window is 50 pixels wider to fit the button. **Not tested in game yet.** Saved settings:
none changed.

## 0.20.0

Build: `cc9be3445549ac4d88ec53b3776035a22a8070b0` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/cc9be3445549ac4d88ec53b3776035a22a8070b0.zip))

- **Class whispers.** A new **Classes** button in the main window (or `/esh classes`) opens a window with every
  class on the left. Click one (say Paladin) and give it its own whisper on the right:
  - **Its enchants:** tick the enchants you want for Paladins in the main window, in order, and click **Use
    ticked**. They are listed numbered; **x** takes one off, **Clear** takes them all off.
  - **Its message:** `{enchant1}`, `{enchant2}` ... are its enchants in that order; the 1, 2, 3 and All buttons
    put them in for you. Left empty, it uses your Whisper line from the main window with these enchants.
  - The tick box at the top turns it on or off. Classes with one on have a check in the list. The line at the
    bottom shows exactly what that class is whispered.
- **Who gets it:** anyone whose class the addon knows, when you whisper from the whisper list (click a name, or the
  Name box if they are on the list) or with the **Whisper target** macro. A Paladin gets the Paladin whisper, a
  Warlock the Warlock one, anyone else your ticked list as before. A row's own Whisper button (one enchant picked)
  still sends just that enchant. The whisper list's top line says which classes get their own, and hovering a name
  shows exactly what they would get.
- With a class whisper on, the bar's **Whisper** works even with nothing ticked.
- Still one line per click, and someone already whispered still gets the "Whisper again?" box first.

What to watch for: the class list is the game's own, and Forever's client knows all thirteen modern classes, so the
list may show classes Forever does not have (Death Knight, Monk, Demon Hunter, Evoker): tell me and I will hide them.
Someone's class is known once they have had a nameplate up, been targeted or moused over, spoken near you, or come up
in Scan zone; someone typed into the Name box who is not on the list gets the ticked list. The main window's Find
box is 40 pixels narrower to make room for the button. **Not tested in game yet.** Saved settings: one new,
`classWhispers` (each class's whisper; empty to start).

## 0.19.0

Build: `5e3bea0442e3306737fc824e7b1fcfa43a4e12ef` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/5e3bea0442e3306737fc824e7b1fcfa43a4e12ef.zip))

- **All button** beside the 1, 2, 3 of each line: puts a place for every ticked enchant where your cursor is,
  `{enchant1} / {enchant2} / {enchant3}` for three ticked, so you only type your words between them. With one or
  none ticked it puts `{enchant}`.
- **A line may now leave ticked enchants out.** A line with `{enchant1}` and `{enchant2}` sends those two even
  when three are ticked; the third is simply not in it. The line under the boxes says "(leaves out 1 of the ticked)"
  so you can see it. Before, such a line was refused. A line with a number that has nothing ticked for it
  (`{enchant3}` with two ticked) is still not sent, since it would leave a gap in your sentence.

What to watch for: each line's box is 32 pixels narrower for the All button. **Not tested in game yet.** Saved
settings: none changed.

## 0.18.0

Build: `d19fb874bb413fe3c3d4172ef12f7bcd402439b3` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/d19fb874bb413fe3c3d4172ef12f7bcd402439b3.zip))

- **1, 2 and 3 buttons beside each line** put `{enchant1}`, `{enchant2}` and `{enchant3}` in that line where your
  cursor is, so you don't have to type them. A space is added before or after when it would touch a word, none
  before a comma. Click in the line first to choose where it goes; without that it goes at the end.
- **Lines are kept as you type.** Before, a line was kept only on Enter or when you clicked away, and clicking a
  button in this game does not take you out of a text box, so typing and then clicking Trade straight away sent the
  old line. Now what the line shows is what goes out. **Escape** still puts back what the line was when you clicked
  into it.

What to watch for: each line's box is 82 pixels narrower to make room for the buttons (the text scrolls as
before). For `{enchant4}` and up, type them: three links already fill most of the 255 characters chat takes. **Not
tested in game yet.** Saved settings: none changed.

## 0.17.0

Build: `220056d73ae2709bc6c57beeb5fb655545150db9` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/220056d73ae2709bc6c57beeb5fb655545150db9.zip))

- **A line for each button.** The message box at the top is now five lines: **All**, then **Say**, **Yell**,
  **Trade** and **Whisper**. Each button sends its own line (Whisper: the whisper list and the Whisper target
  macro). A line left empty sends the All line, so nothing changes until you type in one.
- **The tick box left of All**: ticked, every button sends the All line, whatever is in the others (they go dim).
- **A place for each enchant:** `{enchant1}`, `{enchant2}`, `{enchant3}` ... are the first, second, third ticked
  enchant, so you can put words between them: `WTS {enchant1} 5g, {enchant2} 3g, your mats`. Each ticked enchant
  shows its number on its icon (the order you ticked them). `{enchant}` still works: all of them with a / between, or
  with numbers in the line, the ones that have no number. The numbers work in every line.
- Right of each line, its length as it would go out now; under the lines, the line you last clicked into, in full.
- A line that would leave a ticked enchant out (three ticked, places for two) or has a number with nothing for it
  (`{enchant2}` with one enchant, as a row's own Say button sends) **is not sent**: it shows "will not send" in red,
  and says why under the lines and in chat. Add `{enchant3}`, or `{enchant}` for the rest.

What to watch for: an enchant's own message (its **Msg** button) still comes first for that enchant, on every button.
A row's own Say, Yell or Trade sends one enchant, so a line with `{enchant2}` in it will not send from a row; leave
that line with `{enchant}` or `{enchant1}`, or use the bar above the list. The window is 88 pixels taller (four more
lines). **Not tested in game yet.** Saved settings: two new, `kindMessages` (each button's line, empty to start) and
`useAll` (off); your message is kept as the All line.

## 0.16.0

Build: `f7d363513f12f9064c751ce82aaed147ca2b27a5` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/f7d363513f12f9064c751ce82aaed147ca2b27a5.zip))

- **Skill-up arrows** before each enchant's name, the same arrows the game's Enchanting list shows: **orange** (a
  skill point every time you make it), **yellow** (most times), **green** (now and then). Grey enchants have none. On
  orange, a number beside the arrow when making it gives more than one point. Hover the arrow for what it means.
- **How many you can make**, as `[n]` after the name, like the game's list. It shows only when you can make at least
  one (the game also hides 0). While your Enchanting window is open it is the game's own number; when it is closed
  the addon counts from your bags, using the materials it saw the last time Enchanting was open, and the number
  follows your bags as they change. Hover the name to see the materials and how many of each you have.

What to watch for: **open your Enchanting window once after updating**, so the addon can read the arrows and the
materials (an older build did not keep them; until then there are no arrows and no numbers). The arrows are as of
the last time Enchanting was open: they change only when you open it again after a skill-up. The count from bags
does not know about materials in your bank, or about anything the game counts that the addon does not (vellums,
say), so it can differ from the game's number while the window is closed. **Not tested in game yet.** Saved settings:
each enchant kept per character gains `skillUp` and `reagents`; nothing else changed.

## 0.15.0

Build: `e03d0b969c68c3c156f47337b8618ef0adf7753a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e03d0b969c68c3c156f47337b8618ef0adf7753a.zip))

- **A box pops up when someone answers your offer**, so you can find them. It counts as an answer when someone you
  whispered an offer to whispers you back, or when anyone whispers you within 10 minutes of a Say, Yell or Trade post
  from the addon. The box shows their name (in their class colour, with their level when it is known), what they
  answered and when, and what they said.
- **Find** does the "/tar Name, then ping" trick in one click: it targets them, pings them, and puts the **star**
  marker over their head, so you can spot them in a crowd. It only works when they are near enough to be in sight; if
  they are not, nothing is targeted or pinged, and the row says so. Only you and your group see the ping and the star.
- **Reply** opens your chat box with a whisper to them; you type and press Enter as usual. **x** takes someone off
  the box. Up to 4 people are kept, newest on top; someone who whispers again moves back to the top.
- `/esh find` opens the box again after you close it.
- Two new settings (the settings window and Options, AddOns): **Pop up when someone answers your offer** and **Find
  also puts a star over them**. Both are on to start with.
- In combat the game locks buttons like Find, so an answer that comes in during a fight is said in chat and the box
  opens when the fight ends. Find itself still works in combat.

Checked against Forever's own interface code: `/targetexact`, `/ping` and `/tm` (the marker command) are all there
and allowed, and the addon's button can run them as a macro would. **Not tested in game yet**, and one thing the code
cannot tell: whether the game lets you **ping or mark when you are not in a group**. Please try Find solo and tell me
whether the ping and the star show. No sound plays (the game's own whisper sound already does). Saved settings: two
new ones, `findPopup` and `findMark` (both on), plus `findPos` (where you drag the box), in `EnchSellerHelperDB`.

## 0.14.0

Build: `8bc1d14c60a298142a7bb82d42519d936dc72b91` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8bc1d14c60a298142a7bb82d42519d936dc72b91.zip))

- **A / between enchants** when you send several ticked ones in one line: `WTS [Enchant Boots - Minor Agility] /
  [Enchant Bracer - Minor Health] - your mats`. It was a plain space before.
- Each / takes 3 of chat's 255 characters, so a long list reaches the limit a little sooner; the line under the
  message box still shows the length, and a line that is too long is still not sent (never split).
- One ticked enchant, and each row's own buttons, are unchanged.

Not tested in game yet. Saved settings: unchanged.

## 0.13.0

Build: `23bc6b6f0b9e37f4e13b6038de8bc1ce7b484594` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/23bc6b6f0b9e37f4e13b6038de8bc1ce7b484594.zip))

- **Ench Seller Helper is in the game's Options.** Open the game menu (Escape), **Options**, the **AddOns** tab, and
  pick **Ench Seller Helper** in the list on the left.
- It has the same settings as the addon's own settings window: open the whisper list with the window, the minimap
  button, how long whisper checks last, how long people stay on the whisper list, and the Trade channel (with which
  channel that is right now). It also shows the version, and has an **Open Ench Seller Helper** button.
- A change there is kept at once (no need to press anything else), and shows in the addon's settings window too, and
  the other way round. The Options window's **Defaults** button does not reset these settings.
- The cog, the Settings button, a right-click on the minimap button and `/esh settings` still open the addon's own
  settings window.

Watch for: the entry being in the AddOns list, and the settings fitting the right-hand side of the Options window
without overlapping. Not tested in game yet. Saved settings: unchanged.

## 0.12.0

Build: `6354af2dd308e39f7343a0650b2f9d1fca07861a` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/6354af2dd308e39f7343a0650b2f9d1fca07861a.zip))

- **A settings cog on the main window.** It sits in the title bar, just left of the **-** (minimize) button. Click
  it to open the settings; click again to close them. It is the game's own settings icon, the small gear the quest
  log uses.
- It stays in the title bar when the window is minimized, so the settings are one click away then too.
- The **Settings** button beside Macros, a right-click on the minimap button and `/esh settings` all still work.

Watch for: the cog showing as a gear, sitting neatly left of the - without overlapping it. If the game ever lacks
that icon, a small gear item icon shows instead. Not tested in game yet. Saved settings: unchanged.

## 0.11.0

Build: `778525e4ee2bf2ffb487aaf0b2130c7e1a461248` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/778525e4ee2bf2ffb487aaf0b2130c7e1a461248.zip))

- **The version number is easier to find.** It was already at the top of the main window, after "Ench Seller
  Helper", but in a dim grey that was easy to miss; it is lighter now.
- It is also in the **settings window's title**, and on the **minimap button's tooltip** (a "Version 0.11.0" line
  under the name). `/esh version` still prints it, and `/esh help` starts with it.
- The number is the one in the addon's `.toc`, the same one each entry here is headed with, so you can match what is
  running in game against this list.

Not tested in game yet. Saved settings: unchanged.

## 0.10.0

Build: `e2bfa473c80fade64ee960cdc94708815a6c1b61` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e2bfa473c80fade64ee960cdc94708815a6c1b61.zip))

- **A settings window.** Open it with the new **Settings** button in the main window (next to Macros), a
  **right-click on the minimap button**, or `/esh settings`.
- **Open the whisper list whenever the window opens:** tick it and the whisper list opens beside the main window every
  time you open it (with `/esh` or the minimap button). It whispers the enchant you last picked for it, or your ticked
  list if you have not picked one this session. Off to start with.
- The settings you could only change with slash commands are in it too: **Show the minimap button**, how long
  **whisper checks last** (0: until you clear them), how long **people stay on the whisper list** after you last saw
  them, and the **channel the Trade buttons post in** (it shows which channel that is right now).
- The settings window minimizes like the others, and Escape closes it.

Not tested in game yet. Saved settings: one new setting, `openWhisper` (off), in `EnchSellerHelperDB`. Nothing else
changed.

## 0.9.0

Build: `fcf63998450c12ebc6a692a7809ce4b9d9ef8327` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/fcf63998450c12ebc6a692a7809ce4b9d9ef8327.zip))

- **Levels in the whisper list.** Each name now has the player's level just left of it.
- The level is there for anyone whose nameplate you have seen, your target or mouseover, and everyone a **Scan zone**
  found. Someone who only said something or emoted near you shows no level yet: the game does not give an addon the
  level from a chat line. Target them (or mouse over them, or Scan zone) and it fills in. Their tooltip says so.
- A level the game hides from you shows as **??**. A level once known stays, even if a later sighting has none.

Not tested in game yet. Saved settings: unchanged.

## 0.8.0

Build: `8d754e6c842d8bb00a58c33c9774a647ad149688` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/8d754e6c842d8bb00a58c33c9774a647ad149688.zip))

- **Macro buttons for your action bars.** The new **Macros** button (next to Open Enchanting, or `/esh macros`) opens
  a small window with one macro for each kind of message: **Whisper target**, **Say**, **Yell** and **Trade**. Click
  **Make** and the addon creates the macro and puts it on your cursor: click an action bar slot to drop it there.
  (They are also in your game's macro window, under General.)
- **The whisper macro:** target a player and press it. They are whispered your message and get a check in the
  whisper list, exactly as if you had clicked their name. Press it on someone you already whispered and nothing is
  sent: the "Whisper again?" box asks first. It will not whisper an NPC, yourself or the other faction.
- **What the macros send:** your ticked list, the same as the bar above your enchants. With **one** enchant ticked,
  that enchant goes out with its own message (Msg) if it has one; this now also holds for the bar's buttons.
- The macros are plain `/esh` lines (`/esh whisper`, `/esh say`, `/esh yell`, `/esh trade`), not `/run` scripts, so
  the game never shows its "custom script" warning for them. You can type these commands too, and
  `/esh whisper <name>` whispers someone by name with the same check.
- Clicking **Make** again on a macro you already have does not make a second one: it puts the same macro back on your
  cursor (and fixes its line if it was changed).

Watch for: close the game's own macro window before clicking Make (the addon asks you to, as your macro notes advise);
the macro icons (a letter, a note, a battle shout, a coin); and that a macro press sends the line. Not tested in game
yet. Chat can be locked down in combat, so a macro press may not send during a fight. Saved settings: unchanged (the
macros are kept by the game, with your other macros).

## 0.7.0

Build: `51ff84df623cd9824aff23dc3341074532292bcb` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/51ff84df623cd9824aff23dc3341074532292bcb.zip))

- **Every window can be minimized, like Item Sniper's.** The main window and the whisper list each have a **-**
  button beside their close button. Click it and the window shrinks to its title bar; click the **+** to bring it
  back. A minimized window stays open and keeps working (the whisper list keeps collecting the people around you).
- Minimizing the main window also tucks away the whisper list beside it; it comes back when you expand the window.
  The whisper list can also be minimized on its own.
- Each window remembers whether it was minimized, between sessions and when you close and reopen it.
- The title bar stays where it is when you minimize. If you never moved the window, it is now placed by its top-left
  corner instead of its centre, so it stays there from then on.
- The two small boxes that ask for an answer (an enchant's own message, "Whisper again?") do not minimize, as in
  Item Sniper.

Watch for: the - / + button sitting just left of the close button, as in Item Sniper. Not tested in game yet. Saved
settings: one new setting, `collapsed` (which windows are minimized), in `EnchSellerHelperDB`. Nothing else changed.

## 0.6.0

Build: `0d27a05a806b0158977318c1a2407a26a6657697` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/0d27a05a806b0158977318c1a2407a26a6657697.zip))

- **Send several enchants in one line.** Every enchant row now has a **tick box** at its left. Tick the enchants you
  want, and the new bar above the list sends them all in one message: **Say**, **Yell**, **Trade**, or **Whisper**.
  The line is your message box's message, with every ticked link side by side where `{enchant}` is, for example
  `WTS [Enchant Boots - Minor Agility] [Enchant Bracer - Minor Health] - your mats...`. The links go in the order you
  ticked them. An enchant's own message (Msg) is not used for the list.
- The line under the message box shows exactly what the list sends and its length. **Chat takes 255 characters, and
  each link is about 60 of them**, so three or so enchants fit with a short message. A line that is too long shows in
  red and is **not sent** (it is never split into two messages): untick one or shorten the message.
- **Whisper** on the bar opens the whisper list for the ticked list: a click on a name whispers them the whole line
  and gives them a check, and someone already whispered is asked about first, as before. The ticked rows light up.
- **Untick all** empties the list. The ticks are kept per character between sessions.

Watch for: the tick boxes and the new bar fitting the window (it is a little taller), and several links in one line
showing in chat. Not tested in game yet. Saved settings: one new per-character list, `ticked`. Nothing else changed.

## 0.5.0

Build: `2ab734cfa96ba54e177406b6a188f459b734c280` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/2ab734cfa96ba54e177406b6a188f459b734c280.zip))

- **Enchants now go out with the blue spell link**, `[Enchant Chest - Inferior Stamina]`, the same link your whisper
  macro sends (`C_Spell.GetSpellLink`), instead of the yellow recipe link `[Enchanting: Enchant Chest - Inferior
  Stamina]`. This holds for Say, Yell, Trade, whispers, shift-click into chat, and the preview under the message box.
- Enchants already in your list switch over by themselves: no need to open Enchanting again.
- Hovering an enchant's name shows the spell's tooltip.
- If the game ever gives no spell link for an enchant, the yellow recipe link is used as before.

Watch for: the link in chat being blue and opening the enchant's tooltip when clicked. Not tested in game yet with
the addon (your macro shows the call works). Saved settings: unchanged (the kept link is simply replaced).

## 0.4.0

Build: `957bc86dcc588f2596117b916d3fe3085147fe88` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/957bc86dcc588f2596117b916d3fe3085147fe88.zip))

- **A minimap button** with the Enchanting icon. Click it to open or close the window (as `/esh` does). Drag it
  along the edge of the minimap to move it; it stays where you put it. It starts low on the left (west-south-west),
  a little below where Item Sniper's button starts, so the two do not sit on top of each other.
- `/esh minimap off` hides it, `/esh minimap on` shows it again (`/esh minimap` alone switches).

Watch for: the button overlapping another addon's button (drag one of them away), and the icon sitting centred in
its ring (it is built the same way as Item Sniper's, which is right in game). Not tested in game yet.

Saved settings: one new setting, `minimap` (shown or not, and where), in `EnchSellerHelperDB`. Nothing else changed.

## 0.3.0

Build: `e3557b8f48c1af59bddddb3bda184e57c612f747` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/e3557b8f48c1af59bddddb3bda184e57c612f747.zip))

- **The whisper list no longer adds people who yell**: a yell reaches the whole zone, so they are not "around you".
  Who is on the list now: nameplates, your target and mouseover, anyone who says something or emotes near you
  (marked "said"), and Scan zone.
- The Yell *button* is unchanged: it still yells your enchant.

Not tested in game yet: nothing new beyond 0.1.0's list (below). Saved settings: unchanged.

## 0.2.0

Build: `768c1698d4e5717a64e81bf8728f69cb4217e64d` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/768c1698d4e5717a64e81bf8728f69cb4217e64d.zip))

- **The whisper list no longer adds people who post in Trade chat** (or any other channel): Trade reaches far
  beyond where you stand, so they are not "around you". Who is on the list now: nameplates, your target and
  mouseover, anyone who says something or emotes near you (marked "said"), anyone who yells, and Scan zone.
- The Trade *button* is unchanged: it still posts your enchant in Trade chat.

Not tested in game yet: nothing new beyond 0.1.0's list (below). Saved settings: unchanged.

## 0.1.0

Build: `717860ad192bd068f03785215a6268089d708fc7` ([zip](https://github.com/usshadowop/Ench_seller_helper/archive/717860ad192bd068f03785215a6268089d708fc7.zip))

The first build.

- **`/esh`** opens the window: every enchant you know, grouped by slot (Boots, Bracer, ...). The list is read from
  your Enchanting window each time it opens (the **Open Enchanting** button opens it), and kept per character, so
  it is there with the window closed. Rods, wands and oils show only with **All recipes** ticked. **Find** narrows
  the list. Shift-click a name to put its link in your chat box.
- **The message box** at the top is what every button sends. `{enchant}` is where the enchant's link goes; without
  it the link goes in front. The line under it shows exactly what goes out and how long it is (chat takes 255
  characters, the link included; a longer line is not sent).
- **Each enchant's buttons:** **Say**, **Yell** and **Trade** send its line there at once (Trade: the first channel
  you are in whose name starts with "Trade"; `/esh channel <name or number>` changes it). **Msg** gives that enchant
  a message of its own (a gold * shows it has one; **Use default** goes back). **Whisper** opens the whisper panel.
- **The whisper panel:** the people around you, from nameplates, your target and mouseover, who says, yells or posts
  in Trade, and **Scan zone** (a /who of your zone). Click a name: they are whispered the enchant's line and get a
  check. Clicking someone with a check does not whisper: a box asks first, and **Whisper again** sends anyway.
  Checks last 60 min (`/esh forget <minutes>`, 0 = until cleared) and are kept between sessions; **Clear checks**
  forgets them. The **Name** box whispers anyone by name, with the same check.

Not tested in game yet (all of it is new): that enchant links sent from the addon show as links in chat; that
`C_TradeSkillUI` hands over Enchanting's recipes the way it hands over Item Sniper's crafting recipes; that Scan zone's
/who answer arrives (and does not also print in chat or open the Who window); that friendly nameplates list nearby
players; the window layout.

Saved settings: new. `EnchSellerHelperDB` (account: messages, Trade channel, times) and `EnchSellerHelperCharDB`
(per character: the enchant list, whisper checks).
