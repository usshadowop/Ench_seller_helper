--[[
	Ench Seller Helper  -  (0.53.0) Feature explanations: the owner's ask, "a quick write up about how auto works, in
	the settings menu under feature explanation; do write-ups for each feature".

	* A window of its own: the features down the left, one button each, and the picked one's write-up on the right,
	  Auto mode first. Opened from the Feature explanations button in the settings window (and in the game's Options
	  panel, the same controls), or /esh help.
	* Each write-up is short enough to fit the window without scrolling (the tests hold them to H.MAX_CHARS).
	* Plain words, as the owner reads them; the code is the truth: when a feature changes, change its write-up here
	  in the same commit.
	* Nothing here sends or changes a setting.
]]

local ESH = _G.EnchSellerHelper
local H = {}
ESH.Help = H

local G, W = "|cffffd100", "|r" -- gold for a heading or a button's name, and back

H.MAX_CHARS = 1900 -- the most a write-up may hold and still fit the text area (about 33 lines of 82 letters; the auto mode one, the longest, is about 30)

H.TOPICS = {
	{ key = "auto", title = "Auto mode", text =
		"The " .. G .. "Auto" .. W .. " tick sits at the left of the bar above your enchants. With it ticked you no longer tick enchants: " ..
		"each time the bar's Say, Yell, Trade or Whisper, a macro, or a name in the whisper list sends, the addon picks the enchants for that line itself:\n\n" ..
		"1. Only enchants you have the materials for right now (the [n] after each name).\n" ..
		"2. Skill-ups first: orange and yellow together, the cheapest to make first (raw mat cost; ones with no price for a material after the priced ones, orange before yellow on a tie). Then green, then the ones that give no skill.\n" ..
		"3. A whisper to someone whose class is known lists only the enchants their class wants (the same stats that turn enchants gold in the Classes window). " ..
		"Say, Yell, Trade, and a whisper to someone of unknown class, get every enchant.\n" ..
		"4. Only one version of an enchant: the better skill-up, else Lesser over Minor.\n\n" ..
		"As many go in as fit in chat's 255 characters: one that does not fit is skipped and the next is tried.\n\n" ..
		"The words around the enchants come from the " .. G .. "Auto:" .. W .. " line under Whisper, for every button. " ..
		"What {enchant}, {loc} and {cutnote} do, with examples: the next page, " .. G .. "Auto line: words" .. W .. ".\n\n" ..
		G .. "Price" .. W .. " (same row): each enchant's price right after it, \"[Boots - Minor Agility] 22s\". Settings' Price modifier decides whether your cut is on it.\n" ..
		G .. "Cut" .. W .. ": each enchant's price at your universal cut, and the cut once, \"(25% under AH mat cost)\", where {cutnote} is (else after the list).\n" ..
		"An enchant missing a material price goes in without one.\n\n" ..
		"The bar then reads \"Auto: 4 enchants (180/255)\", and the preview under the lines shows the line Say would send.\n\n" ..
		"Auto mode wins over class whispers. An enchant's own Say, Yell, Trade and Whisper still send just that enchant. " ..
		"Nothing goes out by itself: every line is still your click or key press.\n\n" ..
		G .. "Max" .. W .. ": type 30s and dearer enchants are left out. " .. G .. "Skill" .. W .. ": only skill-ups." },

	{ key = "automodes", title = "Auto modes 1, 2, 3", text =
		"The number beside Auto (or /esh auto) opens a menu with three ways to pick the enchants. /esh auto 2 switches at once. " ..
		"All three only offer what you have the materials and the rod for, stay at or under Max, and in a whisper keep to what their class wants.\n\n" ..
		G .. "Auto 1, level ups" .. W .. ": the page before this one. The Skill tick is only for this mode.\n\n" ..
		G .. "Auto 2, making money" .. W .. ": the most profit first, skill-ups ignored. Pick one in the menu:\n" ..
		"- Prices: the whisper shows your prices with the markup. Profit is that price less the mats.\n" ..
		"- Tips: no prices in the whisper. Profit is what people gave per sale less the mats, once an enchant has 3 sales; before that your price less the mats.\n\n" ..
		G .. "Auto 3, extra mats" .. W .. ": uses up what your Restock list does not need, always with the best version you can make.\n" ..
		"- No mats ticked: by the total mat cost of each enchant, cheapest first, or most expensive first with that tick on.\n" ..
		"- Mats ticked: only enchants made of those, and all you have of them may go. The best one for each mat first, those made of several mats after.\n\n" ..
		"Each mode keeps its own Auto line, Max, Price and Cut." },

	{ key = "report", title = "Sales report", text =
		"The Report button at the top of the main window (or /esh report): what each enchant sold and earned, today, in 7 or 30 days, or in all. Click a heading to sort by it; hover a row for its newest buyers.\n\n" ..
		G .. "Gold in" .. W .. ": all the gold in the trades.\n" ..
		G .. "Tips" .. W .. ": what they gave over the price you whispered them in the 2 hours before. With no price in your whisper all of it is a tip.\n" ..
		G .. "Mats" .. W .. ": what the materials were worth when you gave them.\n" ..
		G .. "Profit" .. W .. ": gold in less mats, so free enchants count against it.\n\n" ..
		"Items people give are not counted as gold. The sales in the log from before 0.92.0 are in it, with the mat prices of the day it was filled." },

	-- (0.56.1, the owner's ask: explain the Auto line's words, with examples)
	{ key = "autoline", title = "Auto line: words", text =
		"The " .. G .. "Auto:" .. W .. " line (under Whisper) is what every button sends while Auto is ticked. Type your own words; these words in braces are filled in as it goes out:\n\n" ..
		G .. "{enchant}" .. W .. ": the enchants auto mode picks, \" / \" between them. With Price ticked each has its price after it, \"[Boots - Minor Agility] 22s\". " ..
		"Without {enchant} in the line the list goes in front.\n" ..
		G .. "{loc}" .. W .. ": the code for the city you are in, UC-, TB- or Org-, while Loc is ticked. Nothing when Loc is off or you are elsewhere. " ..
		"With {loc} in the line the code goes there; without it, Loc puts it in front.\n" ..
		G .. "{cutnote}" .. W .. ": your universal cut in brackets, \"(25% under AH mat cost)\", while Cut is ticked. Nothing when Cut is off. " ..
		"Without {cutnote}, Cut puts it right after the list.\n\n" ..
		"The " .. G .. "Loc" .. W .. ", " .. G .. "All" .. W .. " and " .. G .. "Cut" .. W .. " buttons beside the line put {loc}, {enchant} and {cutnote} in where the cursor is. " ..
		"Ticking Loc puts {loc} at the front of the line, ticking Cut puts {cutnote} at the end; unticking takes them out.\n\n" ..
		G .. "Examples" .. W .. " (in Undercity, Loc, Price and Cut ticked):\n" ..
		"{loc}WTS {enchant} {cutnote} pst\n   |cffccccccUC-WTS [Boots - Minor Agility] 22s / [Bracer - Minor Health] 9s (25% under AH mat cost) pst|r\n" ..
		"{loc} Enchanting! {enchant}, your mats or mine {cutnote}\n   |cffccccccUC- Enchanting! [Boots - Minor Agility] 22s / ..., your mats or mine (25% under AH mat cost)|r\n" ..
		"Cheap enchants {cutnote}: {enchant} - at the bank {loc}\n   |cffccccccCheap enchants (25% under AH mat cost): [Boots ...] 22s / ... - at the bank UC-|r\n\n" ..
		"{loc} and {cutnote} work in the other lines too. Untick the box left of the Auto line (or empty the line) and each button keeps its own line: auto mode only picks the enchants for its {enchant}, and that line's $ tick puts prices in. The length beside the line shows what it comes to." },

	{ key = "lines", title = "The message lines", text =
		"The five lines at the top of the main window are what the buttons send.\n\n" ..
		G .. "All" .. W .. ": with the tick box left of it ticked, every button (Say, Yell, Trade, Whisper and the macros) sends the All line. " ..
		"Unticked, each button sends its own line, and an empty one falls back to the All line.\n" ..
		G .. "Say, Yell, Trade, Whisper" .. W .. ": each button's own line. Whisper is what the whisper list, Whisper next and the Whisper target macro send.\n\n" ..
		"A line is kept as you type it, so a button clicked straight after sends what the box shows. Escape puts back what was there.\n\n" ..
		"Right of each line is its length as it would go out now, links included (chat takes 255). Hover the number to see the whole line. " ..
		"Under the lines is a preview of the line you last clicked into; hover it to read all of it.\n\n" ..
		"A line over 255 characters is refused, never split into two. The same line to the same place twice within 2 seconds is dropped, so a double click sends once.\n\n" ..
		"See \"Line buttons\" for the 1, 2, 3, All, Cut, Price and $ beside each line, and \"Words in a line\" for what you can type." },

	{ key = "buttons", title = "Line buttons", text =
		"Beside each message line, from left to right:\n\n" ..
		G .. "1, 2, 3" .. W .. ": put {enchant1}, {enchant2}, {enchant3} where the cursor is: the first, second, third ticked enchant (the number on its icon). " ..
		"Use them to put your own words between enchants.\n" ..
		G .. "All" .. W .. ": puts {enchant}: every ticked enchant, however many, with \" / \" between them.\n" ..
		G .. "Cut" .. W .. ": puts {cut}: the enchant's price at your universal cut (Settings) with the cut in brackets, \"20s (25% under AH mat cost)\". " ..
		"With several enchants it lists each one's price in the same order.\n" ..
		G .. "Price" .. W .. ": puts {price}: the price from the material prices. With Settings' Price modifier ticked your cut is on it, otherwise it is the raw mat cost.\n" ..
		G .. "$" .. W .. " (the tick): that line puts each enchant's price right after its link, \"[Boots - Minor Agility] 22s / [Bracer - Minor Health] 11s\", with no {price} needed. " ..
		"It counts while that button sends its own line; when a button sends the All line, the All row's $ counts. Class whispers follow the Whisper row's $.\n\n" ..
		"All of them only type into the line; nothing is sent until you click a send button." },

	{ key = "words", title = "Words in a line", text =
		"Words in curly brackets are filled in when a line goes out. They work in every line: the five at the top, an enchant's own message, a class whisper and the price line.\n\n" ..
		G .. "{enchant}" .. W .. ": the enchants' links (one enchant, or every ticked one with \" / \" between). Without it the links go in front.\n" ..
		G .. "{enchant1}, {enchant2} ..." .. W .. ": the first, second ... ticked enchant.\n" ..
		G .. "{bracer1}, {boots2} ..." .. W .. ": one enchant by its own word, ticked or not. Each enchant's word is on the button left of its Say; a click on it types it in. " ..
		"A line with only these words needs nothing ticked. A word the addon does not know stops the line from going out.\n" ..
		G .. "{price}" .. W .. ", " .. G .. "{price1}" .. W .. " ...: the price (with your cut when Price modifier is ticked).\n" ..
		G .. "{cut}" .. W .. " or " .. G .. "[cut]" .. W .. ", " .. G .. "{cut1}" .. W .. " ...: the price at your universal cut, then the cut in brackets.\n" ..
		G .. "{matcost}" .. W .. ": the raw material cost. " .. G .. "{diff}" .. W .. ": \"25% less than\", \"10% more than\" or \"the same as\". " ..
		G .. "{pct}" .. W .. ": \"-25%\".\n" ..
		"With several enchants, a word without a number lists each one's figure in the order {enchant} shows them.\n\n" ..
		"If an enchant in the line has a material with no price, a line with a price word is not sent: never a wrong figure in chat.\n\n" ..
		"The thank-you and auto invite whispers have their own two words: {name} (their first name) and {enchant}." },

	{ key = "rows", title = "Enchant rows", text =
		"One row per enchant, grouped by slot. From the left:\n\n" ..
		G .. "Cast" .. W .. ": casts the enchant; the cursor then waits for the item (your bags, or the trade window's bottom slot). It opens Enchanting first if it is shut. Not in combat.\n" ..
		G .. "Tick box" .. W .. ": adds the enchant to the ticked list; the number on its icon is its place.\n" ..
		G .. "Arrow and [n]" .. W .. ": the skill-up colour the game's Enchanting list shows, and how many you can make with what is in your bags.\n" ..
		G .. "Name" .. W .. ": hover for the game's tooltip, shift-click to put its link in your chat box. The three-letter codes after it (rog, hun, pal ...) are the classes that want it.\n" ..
		G .. "Price" .. W .. ": what you would charge. Green when its buttons send the price line. Click it for the Price box.\n" ..
		G .. "{word}" .. W .. ": the enchant's word ({bracer1}); a click types it into the line you last clicked into, or the message you are typing.\n" ..
		G .. "Say, Yell, Trade" .. W .. ": send this enchant now.\n" ..
		G .. "Whisper" .. W .. ": opens the whisper list for this enchant.\n" ..
		G .. "Msg" .. W .. ": a message for this enchant alone, used by its buttons instead of the lines; a gold * means it has one.\n\n" ..
		"Above the rows: " .. G .. "Find" .. W .. " shows only enchants whose name has that text, " .. G .. "All recipes" .. W .. " shows rods, wands and oils too, " ..
		"and " .. G .. "Open Enchanting" .. W .. " opens your profession window. Your enchants are read each time it opens, so open it once after learning a new one." },

	{ key = "ticked", title = "Ticked list and the bar", text =
		"Tick enchants on their rows to build a list. The bar above the rows sends them all in one line, in the order you ticked them.\n\n" ..
		G .. "Say, Yell, Trade" .. W .. ": send the ticked list there, with that button's line.\n" ..
		G .. "Whisper" .. W .. ": opens the whisper list for the ticked list; a click on a name whispers them every ticked enchant in one line.\n" ..
		G .. "Untick all" .. W .. ": empties the list.\n\n" ..
		"One ticked enchant goes out with its own message if it has one (Msg). Enchants' own messages are not used for two or more.\n\n" ..
		"The count on the bar says how many are ticked and whether the line fits.\n\n" ..
		"With Auto ticked, the ticked list is set aside and the bar sends the auto line instead (see Auto mode).\n\n" ..
		G .. "Loc" .. W .. " (beside Cut): every line you send starts with the city you are in, " .. G .. "UC-" .. W .. ", " .. G .. "TB-" .. W .. " or " .. G .. "Org-" .. W .. ", so buyers know where to come. " ..
		"It counts in the 255 characters. Anywhere else nothing goes in front. The thank-you and auto invite's whisper never get it." },

	{ key = "pricing", title = "Pricing and the Price box", text =
		"Each enchant is priced from its materials. A material's price is the first of these there is:\n\n" ..
		"1. A price you typed for it in the Price box.\n" ..
		"2. This addon's own auction house scan, up to 24 hours old.\n" ..
		"3. Disenchant Flips' prices (dusts, essences and shards only), live then its last reading.\n" ..
		"4. An older scan of this addon.\n" ..
		"5. TradeSkillMaster's market value, if TSM is installed.\n\n" ..
		"A slot that takes one of several items uses the cheapest. Prices above 1 silver are rounded to the silver.\n\n" ..
		G .. "Universal cut" .. W .. " (Settings): your percent over (+10) or under (-25) the mat cost for every enchant without its own.\n" ..
		G .. "Price modifier" .. W .. " (Settings): ticked, {price} has your cut on it; unticked, {price} is the raw mat cost. {cut} always uses the universal cut.\n\n" ..
		G .. "The Price box" .. W .. " (click an enchant's price, or /esh price <name>): each material with its price and where it comes from, a box to type your own, " ..
		"this enchant's own percent, the " .. G .. "price line" .. W .. " (to start with \"{enchant} {price} my mats {diff} raw AH mat cost.\"), its preview, " ..
		"Say, Yell, Trade and Whisper to send it, and a tick that makes this enchant's own buttons and the macros send the price line." },

	{ key = "scan", title = "AH mats scan", text =
		"The addon looks up the auction house price of every material your enchants take.\n\n" ..
		G .. "By itself" .. W .. ": with the auction house open and the main window shown, it scans once per visit, when the last scan of that auction house is more than 10 minutes old. " ..
		"It is one quick look, a batch of up to 100 materials at a time.\n" ..
		G .. "By hand" .. W .. ": the AH mats window's Scan now, or /esh scan.\n\n" ..
		G .. "The AH mats window" .. W .. " (the AH mats button, or /esh mats): when the last scan ran and what it is doing now, " ..
		"then every material with its price, where that price comes from, and how many of your recipes use it.\n\n" ..
		"Prices are kept per realm and faction. A material nobody has listed shows as none listed. " ..
		"The scan uses the lowest listed price. A fresh scan comes before Disenchant Flips; a price you typed in a Price box comes before everything." },

	{ key = "restock", title = "Restock", text =
		"Buys the materials for the enchants you want to keep casting.\n\n" ..
		G .. "Open it" .. W .. ": the Restock button on the main window, or /esh restock.\n\n" ..
		G .. "Casts" .. W .. ": type a number beside an enchant. 3 means: hold the materials for 3 of them. " ..
		"Each enchant shows its level-up arrow, [how many you can cast now] and its classes, as in the main window. " ..
		"Find and Only with a number narrow the list; Slot headings groups it by slot; Sort orders it by best level-up or by price (click again to turn it round).\n\n" ..
		G .. "The materials" .. W .. ": Need adds up every enchant's casts. Have is your bags and bank. Mail is what you bought here and have not taken yet. " ..
		"To buy is what is left. Lowest comes from the AH mats scan, which runs by itself when this window is open at the auction house.\n\n" ..
		G .. "Pay at most" .. W .. ": a price you type in the line's box, or, left empty, the usual price plus the percent at the bottom (25 to start with). " ..
		"The usual price is one you typed in a Price box, else TSM's market price, else the lowest listing. Nothing is bought over it.\n\n" ..
		G .. "Buy" .. W .. " (the button, or a key under Key Bindings > AddOns): the window reads the next short material's listings and says what a press would buy. " ..
		"Each press is one purchase, never more, never by itself. If the listings move and the price goes over your most, it is not bought.\n\n" ..
		"It waits while Item Sniper scans, and reads nothing while your mouse is on the game's auction house window. " ..
		"With the window closed, or while paused, it does nothing. /esh restock clear takes every number off; /esh restock mail empties the Mail column." },

	{ key = "whisper", title = "Whisper list", text =
		"The panel beside the main window lists the people around you. It finds them from nameplates (turn on friendly player nameplates in the game's options), " ..
		"your target and mouseover, people who say or emote near you, and Scan zone. Trade chat and yells reach too far to count as near.\n\n" ..
		G .. "Click a name" .. W .. ": whispers them at once and puts a check beside them. Clicking someone with a check asks first (\"Whisper again?\"), so nobody gets two by accident.\n" ..
		G .. "Whisper next" .. W .. ": whispers the first person without a check (the green band), one per click.\n" ..
		G .. "Scan zone" .. W .. ": a /who of your zone, up to 50 names.\n" ..
		G .. "Name box" .. W .. ": whisper anyone by name, with the same check.\n" ..
		G .. "Clear checks" .. W .. ": forgets them all (or /esh clear). Checks also run out after the minutes in Settings.\n" ..
		G .. "Level and class filters" .. W .. ": show only those levels or classes. Unknown levels stay on.\n" ..
		G .. "Ping" .. W .. ": puts that person in the answers box so you can try Find on them.\n\n" ..
		"Each name shows its level and class code. People not yet whispered come first. While your mouse is over the names, the order holds still. " ..
		"Someone you trade with gets a check too. People stay on the list for the minutes set in Settings after last seen." },

	{ key = "classes", title = "Class whispers", text =
		"Give a class a whisper of its own, so a Paladin is offered one thing and a Mage another. Open it with the Classes button or /esh classes.\n\n" ..
		G .. "Left" .. W .. ": the classes. Pick one, tick it on.\n" ..
		G .. "Middle" .. W .. ": that class's message (empty: the main window's Whisper line) with 1, 2, 3 and All as on the main lines, " ..
		"and its enchants (" .. G .. "Use ticked" .. W .. " copies your ticked list).\n" ..
		G .. "Right" .. W .. ": all your enchants with their words; a click puts one in the message.\n\n" ..
		"A line beside the class name says which stats it wants, by spec. Enchants giving those are gold; hover one to see which specs want it.\n\n" ..
		"Whispering someone whose class is known (a click in the whisper list, the Name box, or the Whisper target macro) sends their class whisper " ..
		"instead of the ticked list. An enchant's own Whisper still sends that enchant. Auto mode comes before class whispers." },

	{ key = "find", title = "Answers box (Find)", text =
		"A box pops up when someone answers your offer: a whisper from someone you whispered (check still on), anyone within 10 minutes of a Say, Yell or Trade post, " ..
		"anyone you whispered in the last 30 minutes, or anyone at all while the main window is open. It also opens when someone you whispered trades with you. Turn it off in Settings; /esh find opens it again.\n\n" ..
		G .. "Find" .. W .. ": targets them and pings On My Way over them, plus a star if Settings says so, so you can spot them in a crowd. " ..
		"It only finds someone the game can see. Once found it reads Re-ping. If the game refuses the ping, the row says why and how long the cooldown has left. " ..
		"The click that finds them also whispers them \"On my way to you!\" (once per person; the tick and the line are in Settings). Nobody the whisper list's Ping button put in the box is whispered.\n" ..
		"When someone you whispered invites you to a party, the invite is declined and they go on top of the box: Find then whispers them \"No invite necessary, on my way to you!\" and pings them (Settings has the tick and the line).\n" ..
		G .. "Trade" .. W .. ": targets them and opens a trade (the game's /trade). It lights up green while they are in trade range; grey while they are too far, or when the game cannot see them (target them with Find, or turn on friendly nameplates).\n" ..
		G .. "Reply" .. W .. ": opens your chat box with a whisper to them; nothing is sent until you press Enter.\n" ..
		G .. "Gave" .. W .. ": what you have enchanted for them (see Given). Right-click it to correct it.\n" ..
		G .. "Cast" .. W .. ": up to three buttons for the enchants you offered them by whisper, each with its skill-up arrow (orange, yellow, green) as in the main window. Under each: the mat cost, and how many you can make now. They stay after a sale. When they put an item in the trade window, the ones that go on it turn green.\n\n" ..
		"The main window's Answers button opens or closes it. Up to 4 people, newest on top. In combat the box waits until combat ends to show new rows." },

	{ key = "given", title = "Given and thank-you", text =
		G .. "Given" .. W .. ": when you cast one of your enchants in a trade and the trade completes, the addon notes it against that person. " ..
		"It shows as \"Gave: ...\" in the answers box and the whisper list's tooltip, and is kept between sessions. " ..
		"A cancelled trade marks nothing. Right-click the Gave line to tick or untick by hand. /esh tradedebug prints every trade signal in chat, to check what the game sends.\n\n" ..
		G .. "Thank-you whisper" .. W .. " (Settings): once a trade where you cast an enchant is complete, the person gets your thank-you line as a whisper, once per trade. " ..
		"The game lets addons send chat only from a click, so a small box comes up as the trade completes, to choose from: Send thanks (your line), Any others? (asks if they want another) and, only when they put gold or items in the trade, For the tip. Not now sends nothing. All three lines are in Settings. Each can also do an emote at them with the same click: its box is right of its line in Settings (bow, thank, cheer...; empty: none). A cancelled trade sends nothing. " ..
		"{enchant} is the enchant's link, {name} their first name. An empty line sends nothing.\n\n" ..
		G .. "Replacing an enchant" .. W .. " (Settings): when you click their item with an enchant and it already has one, they are whispered \"Are you sure you want to replace ...?\" with that click, naming both enchants. Wait for their answer, then press Yes or No in the game's own box. " ..
		"The line is yours to change: {old}, {new}, {item}, {name}. Once per trade for each pair of enchants.\n\n" ..
		G .. "No-materials warning" .. W .. " (Settings): before a line goes out with an enchant you cannot make now, a box asks Send anyway or Cancel. A missing rod counts as missing materials." },

	{ key = "invite", title = "Auto invite", text =
		"Off to start with. Turn it on in Settings, the Auto invite window (/esh invite), /esh invite on, or a key binding.\n\n" ..
		"It watches chat for someone asking for one of your enchants and invites them at once. Near spellings and short forms count: \"stamnia\", \"stam\", \"wrist\", \"2h\". " ..
		"An enchant matches when the line names its effect and its slot (or an effect only one slot has, like \"crusader\"). A grade in the line must be the enchant's own. " ..
		"A link to one of your enchants matches outright. Lines that read like another seller (WTS, selling, LF work ...) never match.\n\n" ..
		G .. "Not invited" .. W .. ": you, anyone already in your group, anyone invited in the last few minutes (5 to start with), " ..
		"and nobody while you are in a group and not its leader or while your party is full.\n\n" ..
		G .. "The whisper" .. W .. " (\"I can be of assistance, where are you? I'll come to you.\") cannot go by itself: the game allows chat only from a click or key press. " ..
		"Send it with one key: bind \"Whisper the newest auto-invited buyer\" in Options, Keybindings, AddOns. Or click Whisper on their row, or use /esh invite whisper in a macro. " ..
		"Someone already whispered shows Again on the button.\n\n" ..
		G .. "The window" .. W .. ": which chats to watch (Say, Yell, channels, whispers; guild off), the whisper line ({name}, {enchant}), " ..
		"the minutes before the same person can be invited again, the sound, and the people waiting for their whisper." },

	-- (0.58.0) Requests.lua
	{ key = "requests", title = "Enchant requests", text =
		"On to start with. It counts which of your enchants people ask for, so you can see what sells.\n\n" ..
		G .. "What it listens to" .. W .. ": Say, Yell, every channel (Trade, General, LookingForGroup ...), whispers to you and guild chat, " ..
		"while you are in a capital city (Undercity, Thunder Bluff, Orgrimmar, Stormwind, Ironforge, Darnassus), with every window closed. " ..
		"Settings: " .. G .. "Scan chats for enchant requests" .. W .. " turns it on or off, " .. G .. "... only in capital cities" .. W .. " (also in its window) untick to count everywhere.\n\n" ..
		G .. "What counts" .. W .. ": a line that asks for one of your enchants, read the same way as auto invite (near spellings and short forms, the slot and the effect, a link). " ..
		"Beside each: how many you can make now, or no mats. Lines that asked for another rank of one you have say which you have. " ..
		"Lines that read like another seller (WTS, LF work ...) never count. The same person asking for the same enchant again within 15 minutes is one ask, so Trade spam is not counted over and over.\n\n" ..
		G .. "The window" .. W .. " (/esh requests, or Open... beside its tick in Settings): pick Hour, Day, Week or All. " ..
		"Each enchant shows how many asks, how many different people, and when it was last asked for, most asked first. Hover a row for the newest lines.\n\n" ..
		G .. "Asked for an enchanter, none of my enchants named" .. W .. ": lines like \"LF enchanter for cloak agi\" that ask for an enchant you do not know (or one the addon could not read). " ..
		"Those are the enchants you might learn.\n\n" ..
		G .. "Clear" .. W .. " (click twice) forgets every count. The counts are kept between sessions, for every character. " ..
		"It sends nothing, invites nobody and prints nothing in chat. /esh requests test <line> says how a line would be read." },

	{ key = "macros", title = "Macros and key bindings", text =
		G .. "Macros" .. W .. " (the Macros button, or /esh macros): makes an action-bar macro for Whisper target, Say, Yell or Trade and puts it on your cursor to drop on a bar. " ..
		"Each is one /esh line and sends what the bar would (the ticked list, or the auto line with Auto on). " ..
		"Whisper target whispers your target with the usual check; with Settings' /wave tick it also waves at them in the same press (only this macro, never the whisper list). Making one again rewrites it in place, so it keeps its spot on your bars. " ..
		"Not in combat, and with the game's own macro window closed.\n\n" ..
		G .. "Key bindings" .. W .. " (Options, Keybindings, AddOns, Ench Seller Helper):\n" ..
		"- Open or close the window\n" ..
		"- Open or close the whisper list\n" ..
		"- Open or close the answers box\n" ..
		"- Turn auto invite on or off\n" ..
		"- Whisper the newest auto-invited buyer (the only one that sends)\n\n" ..
		G .. "Slash commands" .. W .. ": /esh opens the window; /esh help opens this window; /esh ? lists every command in chat." },

	{ key = "window", title = "Windows, minimap, settings", text =
		G .. "Minimap button" .. W .. ": left-click opens or closes the main window, right-click the settings; drag it around the minimap's edge. Hide it in Settings or with /esh minimap off.\n\n" ..
		G .. "Title bar" .. W .. ": the cog opens Settings, the - / + folds a window to its title bar (it keeps working), the gold - / + on the main window folds every open window at once (click again to unfold them all; /esh windows minimize | expand), the X closes it. The settings window's title shows the version you are running. " ..
		"Escape closes every window at once; each window remembers where you dragged it, and the one you clicked last is in front. Every option in Settings has a ? icon: hover it for what the option does.\n\n" ..
		G .. "Pause" .. W .. " (first in Settings, /esh pause): the whole addon off until unticked, no /reload: nothing runs (no chat scanning, no auto invite) and no window opens but Settings, the explanations and the log; the minimap button wears a red X and opens Settings.\n\n" ..
		G .. "Hovering" .. W .. ": almost every button and box explains itself when you hold the mouse over it. Hover a line's length or the preview line to see the whole message.\n\n" ..
		G .. "Settings" .. W .. ": open the whisper list with the window, the minimap button, the answers box and its star, how long whisper checks last, " ..
		"how long people stay on the whisper list, the Trade channel, the universal cut, Price modifier, the window's size (70% to 150%), " ..
		"the thank-you whisper, the no-materials warning, and auto invite. The same settings are in Escape, Options, AddOns, Ench Seller Helper.\n\n" ..
		G .. "Rules the addon keeps" .. W .. ": it sends chat only from your click or key press, one line per press, never splits a long line, " ..
		"and always asks before whispering someone it has already whispered." },

	{ key = "log", title = "Log", text =
		"Everything the addon did and saw, one timed line each, so you can check later what went out and what came in.\n\n" ..
		G .. "Open it" .. W .. ": the Log button on the main window, or /esh log. It opens while paused too (it only reads).\n\n" ..
		G .. "What goes in" .. W .. ":\n" ..
		"- Sent: every line the addon sent (Say, Yell, Trade, whispers, the thank-you, auto invite's whisper, the emotes, the zone /who)\n" ..
		"- Whispers: every whisper to you, and the ones you type yourself\n" ..
		"- Invites: who auto invite invited for what, and who it did not and why\n" ..
		"- Requests: enchant requests counted from chat\n" ..
		"- Trades: trades opened, enchants marked as given\n" ..
		"- Gold: every change to your money, with the new total\n" ..
		"- AH scan, Settings (old and new value), Pause, Commands (/esh ...), Messages (what the addon printed) and Errors (lines not sent, and why)\n\n" ..
		G .. "The window" .. W .. ": newest at the bottom. Scroll up with the wheel or the bar; untick a kind to hide it; Find shows only lines with that text; hover a line to read all of it. " ..
		"Another character's lines show their name. Clear (click twice) forgets it all.\n\n" ..
		G .. "Kept" .. W .. ": the newest 3000 lines, for every character, between sessions (in the saved settings file)." },
}

-- (0.56.1, the owner's ask: "make the variables yellow") every {word} on the Auto line page in yellow
for _, t in ipairs(H.TOPICS) do
	if t.key == "autoline" then t.text = ESH.yellowWords(t.text) end
end

-------------------------------------------------------------------------------
-- The window
-------------------------------------------------------------------------------

local WIDTH, HEIGHT = 760, 540
local LIST_W, BTN_H = 170, 22

local frame = CreateFrame("Frame", "EnchSellerHelperHelpFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
frame:SetFrameStrata("DIALOG")
frame:SetToplevel(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
frame:Hide()
ESH.backdrop(frame)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperHelpFrame") end
H.frame = frame
frame.pauseExempt = true -- (0.61.0) reachable while paused (/esh help)
local body = CreateFrame("Frame", "EnchSellerHelperHelpFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)

local ui = { buttons = {} }
H.ui = ui

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Ench Seller Helper: feature explanations")
	ui.title = title
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	for i, t in ipairs(H.TOPICS) do
		local b = ESH.button(body, t.title, LIST_W, "EnchSellerHelperHelpTopic" .. i)
		b:SetPoint("TOPLEFT", 12, -34 - (i - 1) * (BTN_H + 2))
		b:SetScript("OnClick", function() H.show(t.key) end)
		ui.buttons[i] = b
	end

	local head = body:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	head:SetPoint("TOPLEFT", LIST_W + 30, -36)
	head:SetPoint("RIGHT", body, "RIGHT", -16, 0)
	head:SetJustifyH("LEFT")
	ui.head = head
	local text = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -10)
	text:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -16, 12)
	text:SetJustifyH("LEFT")
	if text.SetJustifyV then text:SetJustifyV("TOP") end
	text:SetWordWrap(true)
	ui.text = text
end

-- the topic with this key (or number), and its place
function H.topic(key)
	for i, t in ipairs(H.TOPICS) do
		if t.key == key or i == key then return t, i end
	end
end

-- Shows a topic's write-up (by key or number; none: the one shown last, else Auto mode) and opens the window.
function H.show(key)
	local t, i = H.topic(key or H.current or H.TOPICS[1].key)
	if not t then t, i = H.TOPICS[1], 1 end
	H.current = t.key
	ui.head:SetText(t.title)
	ui.text:SetText(t.text)
	for n, b in ipairs(ui.buttons) do
		if n == i then
			if b.LockHighlight then b:LockHighlight() end
		elseif b.UnlockHighlight then
			b:UnlockHighlight()
		end
	end
	if not frame:IsShown() then
		frame:Show()
		ESH.syncCollapsed(frame)
	end
end

function H.open(key) H.show(key) end
function H.close() frame:Hide() end
function H.toggle() if frame:IsShown() then frame:Hide() else H.show() end end

-- /esh help [topic]: the window; a word picks the first topic whose title or key starts with it
function H.slash(rest)
	rest = ESH.trim(rest or ""):lower()
	if rest ~= "" then
		for _, t in ipairs(H.TOPICS) do
			if t.key:sub(1, #rest) == rest or t.title:lower():sub(1, #rest) == rest then H.show(t.key) return end
		end
	end
	if rest == "" and frame:IsShown() then frame:Hide() else H.show() end
end
