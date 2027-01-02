-- Ench Seller Helper's headless tests: loads the addon the way the game does (every file the .toc lists, in order,
-- each given the addon's name and namespace) on the fake client (wow_stub.lua), then drives it as the player would:
-- clicks, chat lines, nameplates, a /who answer. `python3 tests/run.py` runs it.

local HARNESS, ADDON = ...
local W = assert(loadfile(HARNESS .. "/wow_stub.lua"))()
local NAME = "EnchSellerHelper"

for line in io.lines(ADDON .. "/" .. NAME .. ".toc") do W.version = W.version or line:match("^## Version:%s*(%S+)") end
local namespace, tocFiles = {}, {}
for line in io.lines(ADDON .. "/" .. NAME .. ".toc") do
	local file = line:match("^%s*([%w_%-]+%.lua)%s*$")
	if file then tocFiles[#tocFiles + 1] = file end
end
assert(tocFiles[1] == NAME .. ".lua", "the .toc lists the core file first")
for _, file in ipairs(tocFiles) do
	local chunk = assert(loadfile(ADDON .. "/" .. file))
	chunk(NAME, namespace)
end

local failures = 0
local function check(cond, msg)
	if cond then print("  ok   " .. msg) else failures = failures + 1; print("  FAIL " .. msg) end
end
local function lastChat(pat)
	for i = #W.chat, 1, -1 do if W.chat[i]:find(pat, 1, true) then return W.chat[i] end end
end
local function lastSent() return W.sent[#W.sent] end

local ESH = EnchSellerHelper

print("== load")
W.fire("ADDON_LOADED", NAME)
W.fire("PLAYER_LOGIN")
check(ESH.db.warnNoMats == true, "(0.42.0) the no-materials warning is on to start with")
ESH.db.warnNoMats = false -- (0.42.0) off for the other tests; its own test turns it on
check(type(EnchSellerHelperDB) == "table" and type(EnchSellerHelperCharDB) == "table", "saved variables initialised")
check(ESH.db.message == ESH.DEFAULT_MESSAGE and ESH.db.message:find("{enchant}", 1, true), "the default message has {enchant} in it")
check(ESH.db.tradeChannel == "Trade" and ESH.db.forgetAfter == 60 and ESH.db.nearbyMinutes == 15, "defaults: Trade channel, checks last 60 min, nearby list 15 min")
check(SendChatMessage == nil, "(the fake client, like Forever, has no global SendChatMessage)")
EnchSellerHelperDB.message = nil
W.fire("ADDON_LOADED", NAME)
check(ESH.db.message == ESH.DEFAULT_MESSAGE, "a setting an older build did not save is filled in")

print("== version: the .toc and the changelog agree")
check(W.version and W.version:match("^%d+%.%d+%.%d+$") ~= nil, "the .toc has a MAJOR.MINOR.PATCH version: " .. tostring(W.version))
local logVersion, logEntries, logNoBuild = nil, {}, {}
local logFile = io.open(ADDON .. "/../CHANGELOG.md")
if logFile then
	for line in logFile:lines() do
		local v = line:match("^## (%d+%.%d+%.%d+)")
		if v then
			logVersion = logVersion or v
			logEntries[#logEntries + 1] = { version = v }
		elseif #logEntries > 0 and line:match("^Build: `%x%x%x%x%x%x%x+`") and line:find("/archive/%x+%.zip") then
			logEntries[#logEntries].build = true
		end
	end
	logFile:close()
end
check(logVersion == W.version, "the newest entry in CHANGELOG.md is that version: " .. tostring(logVersion))
for i = 2, #logEntries do if not logEntries[i].build then logNoBuild[#logNoBuild + 1] = logEntries[i].version end end
check(#logEntries >= 1 and #logNoBuild == 0, "every earlier version in CHANGELOG.md names its build and zip link (missing: " .. table.concat(logNoBuild, ", ") .. ")")
W.chat = {}
W.slash("version")
check(lastChat("version " .. W.version) ~= nil, "/esh version prints it")

print("== the owner's rule: never the whisper sound")
local soundUse = {}
for _, file in ipairs(tocFiles) do
	local f = io.open(ADDON .. "/" .. file)
	local text = f:read("*a")
	f:close()
	if text:find("TELL_MESSAGE", 1, true) then soundUse[#soundUse + 1] = file end
end
check(#soundUse == 0, "no addon file names SOUNDKIT.TELL_MESSAGE (" .. table.concat(soundUse, ", ") .. ")")

-------------------------------------------------------------------------------
print("== the window before anything is read")
W.slash("")
local win = ESH.Window
check(win.isShown(), "/esh opens the window")
check(win.ui.empty:IsShown() and win.ui.empty:GetText():find("Open your Enchanting window", 1, true), "with no enchants yet it says how to get them")
check(#UISpecialFrames >= 1 and UISpecialFrames[1] == "EnchSellerHelperFrame", "Escape closes it")
W.click(EnchSellerHelperOpenButton)
check(W.openedTrade == 333, "Open Enchanting opens skill line 333")

-------------------------------------------------------------------------------
print("== reading Enchanting")
local RECIPES = {
	[7418] = { name = "Enchant Bracer - Minor Health", isEnchantingRecipe = true },
	[7745] = { name = "Enchant 2H Weapon - Minor Impact", isEnchantingRecipe = true },
	[7867] = { name = "Enchant Boots - Minor Agility", isEnchantingRecipe = true },
	[13935] = { name = "Enchant Boots - Agility", isEnchantingRecipe = true },
	[7454] = { name = "Enchant Cloak - Minor Resistance" }, -- (not flagged by the game: an enchant by its name)
	[13846] = { name = "Enchant Bracer - Lesser Spirit", isEnchantingRecipe = true, learned = false },
	[7421] = { name = "Runed Copper Rod" },
	[25124] = { name = "Minor Wizard Oil" },
}
for id, r in pairs(RECIPES) do W.spellNames[id] = r.name end -- every recipe is a spell with its name
local ENCHANTING = { professionID = 333, professionName = "Enchanting", skillLevel = 150, maxSkillLevel = 225 }

W.trade = { prof = { professionID = 197, professionName = "Tailoring", skillLevel = 100, maxSkillLevel = 150 }, recipes = { [3915] = { name = "Brown Linen Shirt" } } }
W.fire("TRADE_SKILL_SHOW")
W.run(1)
check(next(ESH.char.enchants) == nil, "another profession's window is not read")
W.trade = { prof = ENCHANTING, recipes = RECIPES, linked = true }
W.fire("TRADE_SKILL_SHOW")
W.run(3)
check(next(ESH.char.enchants) == nil, "someone else's (linked) Enchanting is not read")
W.trade = { prof = ENCHANTING, recipes = RECIPES, ready = false }
W.fire("TRADE_SKILL_SHOW")
W.run(3)
check(next(ESH.char.enchants) == nil, "a window still loading is not read yet")

W.chat = {}
W.trade = { prof = ENCHANTING, recipes = RECIPES }
W.fire("TRADE_SKILL_SHOW")
W.run(0.3)
check(next(ESH.char.enchants) == nil, "not read at once: the list arrives in pieces")
W.run(3)
local kept = 0
for _ in pairs(ESH.char.enchants) do kept = kept + 1 end
check(kept == 7, "every learned recipe is kept (7), the unlearned one is not: " .. kept)
check(ESH.char.enchants[13846] == nil, "an unlearned recipe is not kept")
check(ESH.char.enchants[7867].link == W.spellLink(7867, "Enchant Boots - Minor Agility"), "the link is the enchant's spell link (blue, as the owner's macro sends)")
check(ESH.char.enchants[7867].slot == "Boots" and ESH.char.enchants[7745].slot == "2H Weapon", "the slot comes from the name")
check(ESH.char.enchants[7454].enchant == true, "an enchant the game does not flag is an enchant by its name")
check(ESH.char.enchants[7421].enchant == false and ESH.char.enchants[25124].enchant == false, "a rod and an oil are recipes, not enchants")
check(ESH.char.skill == 150 and ESH.char.maxSkill == 225, "the skill is kept")
check(lastChat("Enchanting read: 7 recipe(s) known, 7 new") ~= nil, "it says what it read")

local rows, count = ESH.Enchants.rows(false, "")
local headers = {}
for _, r in ipairs(rows) do if r.header then headers[#headers + 1] = r.header end end
check(count == 5 and table.concat(headers, ",") == "2H Weapon,Boots,Bracer,Cloak", "the list: 5 enchants under their slots, A to Z: " .. table.concat(headers, ","))
check(rows[3].header == "Boots" and rows[4].id == 7867 and rows[5].id == 13935, "(0.73.0) enchants of one slot lowest first: Minor Agility before Agility")
do
	local R, got = ESH.Enchants.rank, {}
	local names = { "Enchant Bracer - Lesser Strength", "Enchant Bracer - Minor Stamina", "Enchant Bracer - Greater Stamina", "Enchant Bracer - Inferior Stamina", "Enchant Bracer - Stamina", "Enchant Bracer - Superior Stamina", "Enchant Bracer - Lesser Deflection", "Enchant Bracer - Minor Agility" }
	table.sort(names, function(a, b) if R(a) ~= R(b) then return R(a) < R(b) end return a < b end)
	for i, n in ipairs(names) do got[i] = n:match("%- (.+)$") end
	check(table.concat(got, ", ") == "Inferior Stamina, Minor Agility, Minor Stamina, Lesser Deflection, Lesser Strength, Stamina, Greater Stamina, Superior Stamina", "(0.73.0) Inferior, Minor, Lesser, no rank, Greater, Superior; A to Z within a rank: " .. table.concat(got, ", "))
end
rows, count = ESH.Enchants.rows(true, "")
check(count == 7 and rows[#rows - 2].header == "Other", "All recipes: rods and oils too, under Other, last")
rows, count = ESH.Enchants.rows(false, "agil")
check(count == 2, "Find: only names with the text")

W.trade.recipes = { [7418] = RECIPES[7418] }
W.fire("TRADE_SKILL_LIST_UPDATE")
W.run(3)
check(ESH.char.enchants[7867] ~= nil, "a read never drops a recipe (the window's filters can hide some)")
W.trade.recipes = RECIPES

-- the link when the game gives no spell link
W.noSpellLink = true
ESH.char.enchants = {}
check(ESH.Enchants.read() == 7, "read again")
check(ESH.char.enchants[7867].link == W.recipeLink(7867, "Enchant Boots - Minor Agility"), "without a spell link: the recipe link (yellow)")
check(ESH.Enchants.link(7867) == W.recipeLink(7867, "Enchant Boots - Minor Agility"), "and it goes out with that")
W.noRecipeLink = true
RECIPES[7418].hyperlink = "|cffffd000|Henchant:7418|h[Bracer Health]|h|r"
ESH.char.enchants = {}
check(ESH.Enchants.read() == 7, "read again")
check(ESH.char.enchants[7418].link == RECIPES[7418].hyperlink, "without that either: the recipe info's hyperlink")
check(ESH.Enchants.link(7418) == RECIPES[7418].hyperlink, "and it goes out with that")
check(ESH.Enchants.link(7867) == "[Enchant Boots - Minor Agility]", "with no link at all: the name in brackets")
-- an enchant kept by an older build, with the yellow recipe link
W.noSpellLink, W.noRecipeLink = nil, nil
RECIPES[7418].hyperlink = nil
ESH.char.enchants[7867].link = W.recipeLink(7867, "Enchant Boots - Minor Agility")
check(ESH.Enchants.link(7867) == W.spellLink(7867, "Enchant Boots - Minor Agility"), "an enchant kept with the yellow recipe link (before 0.5.0) goes out with the blue spell link")
check(ESH.char.enchants[7867].link == W.spellLink(7867, "Enchant Boots - Minor Agility"), "and keeps the spell link")
ESH.char.enchants = {}
ESH.Enchants.read()
W.trade = nil
W.fire("TRADE_SKILL_CLOSE")
local BOOTS = W.spellLink(7867, "Enchant Boots - Minor Agility")

-------------------------------------------------------------------------------
print("== messages")
check(ESH.fill("{enchant} - your mats", "[X]") == "[X] - your mats", "{enchant} is where the link goes")
check(ESH.fill("LF customers? {ENCHANT}, 1g", "[X]") == "LF customers? [X], 1g", "{enchant} in any letter case")
check(ESH.fill("your mats, tips welcome", "[X]") == "[X] your mats, tips welcome", "no {enchant}: the link goes in front")
check(ESH.fill("", "[X]") == "[X]", "an empty message is just the link")
check(ESH.buildMessage(7867) == BOOTS .. " - your mats, tips welcome. Whisper me!", "an enchant's line: the default message with its link")
ESH.setTemplate(7867, "  Swift boots! {enchant} 2g  ")
check(ESH.buildMessage(7867) == "Swift boots! " .. BOOTS .. " 2g", "an enchant's own message (trimmed)")
check(select(2, ESH.template(7867)) == true and select(2, ESH.template(7418)) == false, "only that enchant has its own")
ESH.setTemplate(7867, "")
check(ESH.db.messages[7867] == nil and ESH.buildMessage(7867):find("Whisper me!", 1, true), "an empty own message: back to the default")
ESH.setTemplate(7418, string.rep("x", 250))
local tooLong, why = ESH.buildMessage(7418)
check(tooLong == nil and why:find("at most 255", 1, true), "a line over 255 characters with the link is refused: " .. tostring(why))
ESH.setTemplate(7418, nil)
check(ESH.buildMessage(99999) == nil, "an enchant not on the list has no line")

-------------------------------------------------------------------------------
print("== the window: Say, Yell, Trade")
W.slash("") -- (closes)
W.slash("") -- (opens)
local function rowFor(id)
	for _, r in ipairs(win.ui.rows) do if r:IsShown() and r.id == id then return r end end
end
local boots = rowFor(7867)
check(boots ~= nil and boots.name.text:GetText() == "Minor Agility", "the window lists the enchant (0.38.0: without \"Enchant Boots - \", under its Boots heading)")
check(win.shortName({ name = "Enchant 2H Weapon - Minor Impact" }) == "Minor Impact" and win.shortName({ name = "Runed Copper Rod" }) == "Runed Copper Rod", "(0.38.0) the short name: the part after the slot; other names as they are")
W.tooltipLink = nil
boots.name._scripts.OnEnter(boots.name)
check(W.tooltipLink == BOOTS, "hover a name: the game's tooltip for its spell link")
check(win.ui.rows[1].header:GetText() == "2H Weapon" and win.ui.rows[1].header:IsShown() and not win.ui.rows[1].send.SAY:IsShown(), "slot headings are rows without buttons")
check(win.ui.status:GetText():find("5 enchant(s) listed. Enchanting 150/225", 1, true) ~= nil, "the status line: how many, the skill")
check(win.ui.preview:GetText():find("Say: nothing to send, no enchant is ticked", 1, true) and not win.ui.preview:GetText():find("|Hspell:", 1, true), "(0.85.0) nothing ticked: the preview says nothing goes out, and shows no enchant")
do
	local n = #W.sent
	for _, kind in ipairs({ "SAY", "YELL", "TRADE" }) do W.press(function() ESH.send(ESH.LIST, kind) end) end
	W.press(function() ESH.Whisper.whisper("Zed", ESH.LIST) end)
	W.press(function() ESH.Whisper.whisper("Zed", nil) end)
	check(#W.sent == n, "(0.85.0) nothing ticked, Auto off: no button, macro or whisper sends")
	local was = ESH.db.message
	ESH.db.message = "WTS {boots1}"
	win.refresh()
	check(ESH.buildMessage(ESH.LIST, "SAY") ~= nil and win.ui.preview:GetText():find("Say goes out as (", 1, true) == 1, "(0.85.0) a line that names its enchants still goes out, and the preview shows it")
	ESH.db.message = was
	win.refresh()
end
W.tooltipLines = {}
EnchSellerHelperPreviewHover._scripts.OnEnter(EnchSellerHelperPreviewHover)
check(W.tooltipLines[1] and W.tooltipLines[1]:find("With one enchant it would be (", 1, true) and W.tooltipLines[1]:find("|Hspell:", 1, true) ~= nil, "(0.48.0) the mouse over that line: the whole message in a tooltip")
W.tooltipLines = {}
EnchSellerHelperLineLenAll._scripts.OnEnter(EnchSellerHelperLineLenAll)
check(W.tooltipLines[1] and W.tooltipLines[1]:find("With one enchant it would be (", 1, true) and W.tooltipLines[1]:find("|Hspell:", 1, true), "(0.48.0) the mouse over a line's length: that whole line")

W.sent = {}
check(W.click(boots.send.SAY), "click Say")
check(#W.sent == 1 and lastSent().chatType == "SAY" and lastSent().msg == ESH.buildMessage(7867), "Say sends the enchant's line to /say")
W.click(boots.send.SAY)
check(#W.sent == 1, "a double click sends once")
W.run(2.5)
W.click(boots.send.SAY)
check(#W.sent == 2, "a later click sends again")
W.click(boots.send.YELL)
check(lastSent().chatType == "YELL" and lastSent().msg:find(BOOTS, 1, true), "Yell yells it")
W.click(boots.send.TRADE)
check(lastSent().chatType == "CHANNEL" and lastSent().target == 2, "Trade posts it in the Trade channel (2: Trade - City)")
W.sent, W.chat = {}, {}
W.channels[2] = nil
W.run(3)
W.click(boots.send.TRADE)
check(#W.sent == 0 and lastChat("not in the Trade channel here") ~= nil, "not in Trade (outside a city): nothing sent, and it says why")
W.channels[5] = "Trade - City"
W.click(boots.send.TRADE)
check(lastSent() and lastSent().target == 5, "Trade finds the channel by its name, whatever its number")
W.slash("channel 4")
W.run(3)
W.click(boots.send.TRADE)
check(lastSent().target == 4 and ESH.db.tradeChannel == "4", "/esh channel <number> picks another channel")
W.slash("channel Trade")
W.channels[2], W.channels[5] = "Trade - City", nil
check(#W.violations == 0, "every line went out inside a click (C_ChatInfo.SendChatMessage is restricted)")
ESH.send(7867, "SAY")
check(W.violations[1] == "SendChatMessage", "(the fake client catches a send outside a click)")
W.violations = {}

W.sent, W.chat = {}, {}
W.run(3)
ESH.setTemplate(7418, string.rep("x", 250))
W.click(rowFor(7418).send.SAY)
check(#W.sent == 0 and lastChat("Not sent: the message is") ~= nil, "a line too long for chat is not sent, and it says why")
ESH.setTemplate(7418, nil)

print("== the window: Msg, shift-click, Find")
W.click(boots.msg)
check(win.box:IsShown() and win.box.title:GetText() == "Message for Enchant Boots - Minor Agility", "Msg opens the enchant's own message")
W.type(win.box.edit, "Fast feet {enchant} 1g")
check(not win.box:IsShown() and ESH.db.messages[7867] == "Fast feet {enchant} 1g", "Enter saves it")
check(boots.msg:GetText():find("*", 1, true) ~= nil, "Msg shows a * when the enchant has its own message")
W.run(3)
W.click(boots.send.SAY)
check(lastSent().msg == "Fast feet " .. BOOTS .. " 1g", "and the buttons send it")
W.click(boots.msg)
W.click(EnchSellerHelperOwnMessageDefault)
check(ESH.db.messages[7867] == nil and not boots.msg:GetText():find("*", 1, true), "Use default forgets it")

W.shift = true
W.click(boots.name)
W.shift = false
check(W.inserted == BOOTS, "shift-click on a name puts the link in the chat box")

W.type(win.ui.edit, "WTS {enchant} - PST")
check(ESH.db.message == "WTS {enchant} - PST", "the message box sets the default message")
check(ESH.buildMessage(7418) == "WTS " .. W.spellLink(7418, "Enchant Bracer - Minor Health") .. " - PST", "every enchant without its own message uses it")

W.type(win.ui.find_edit, "boots")
check(rowFor(7867) and not rowFor(7418), "Find narrows the list")
W.type(win.ui.find_edit, "")
W.click(EnchSellerHelperAllCheck)
check(ESH.db.showAll == true and rowFor(7421) ~= nil, "All recipes lists the rod too")
W.click(EnchSellerHelperAllCheck)
check(ESH.db.showAll == false and rowFor(7421) == nil, "and off again")
boots = rowFor(7867)

-------------------------------------------------------------------------------
print("== who is around")
local N = ESH.Nearby
W.units.nameplate1 = { name = "Aelinn", player = true, faction = "Alliance", class = "PRIEST", level = 42 }
W.units.nameplate2 = { name = "Gromash", player = true, faction = "Horde", class = "WARRIOR", level = 50 }
W.units.nameplate3 = { name = "Stormwind Guard", player = false, faction = "Alliance" }
W.units.nameplate4 = W.units.player
W.run(1.5)
check(N.people.aelinn and N.people.aelinn.near and N.people.aelinn.class == "PRIEST", "a player of your faction with a nameplate up is near")
check(N.people.gromash == nil, "the other faction is left out (they cannot be whispered)")
check(N.people["stormwind guard"] == nil and N.people.tester == nil, "no NPCs, and never you")
W.guids["Player-1-B"] = { class = "WARRIOR" }
W.fire("CHAT_MSG_SAY", "anyone enchant?", "Bryn-Forever", "Common", "", "Bryn", "", 0, 0, "", 0, 1, "Player-1-B")
check(N.people.bryn and N.people.bryn.name == "Bryn" and N.people.bryn.seen.say and N.people.bryn.class == "WARRIOR", "someone who says something, of your realm: Bryn (class from the line)")
W.fire("CHAT_MSG_SAY", "hi", "Cass-Other Realm")
check(N.people["cass-otherrealm"] and N.people["cass-otherrealm"].name == "Cass-OtherRealm", "another realm's player keeps the realm: Cass-OtherRealm")
W.fire("CHAT_MSG_YELL", "WTB boots enchant!", "Nell")
check(N.people.nell == nil, "(0.3.0) not someone who yells: a yell reaches the whole zone")
W.fire("CHAT_MSG_CHANNEL", "LF enchanter boots", "Dorn", "Common", "2. Trade - City", "Dorn", "", 0, 2, "Trade - City")
check(N.people.dorn == nil, "(0.2.0) not someone posting in Trade: Trade reaches far beyond where you stand")
W.fire("CHAT_MSG_CHANNEL", "hello", "Eve", "Common", "1. General - Stormwind City", "Eve", "", 0, 1, "General - Stormwind City")
check(N.people.eve == nil, "not someone in General")
W.fire("CHAT_MSG_EMOTE", "waves", "Lio")
W.fire("CHAT_MSG_TEXT_EMOTE", "Mara waves at you.", "Mara")
check(N.people.lio and N.people.lio.seen.say and N.people.mara and N.people.mara.seen.say, "someone who emotes around you counts as saying")
W.fire("CHAT_MSG_SAY", "WTS enchants", "Tester-Forever")
check(N.people.tester == nil, "not you, saying your own line")
W.secret = "Hidden"
W.fire("CHAT_MSG_SAY", "x", "Hidden")
check(N.people.hidden == nil, "a name the game keeps secret is left out")
W.secret = nil
W.units.target = { name = "Fara", player = true, faction = "Alliance", class = "MAGE" }
W.fire("PLAYER_TARGET_CHANGED")
check(N.people.fara and N.people.fara.seen.near, "your target")
W.units.nameplate1 = nil
W.run(1.5)
check(N.people.aelinn and N.people.aelinn.near == false, "a nameplate gone: no longer near, still on the list")

print("== zone scan (/who)")
W.chat = {}
W.slash("") -- (closes; the panel opens with the window)
ESH.Whisper.open(7867)
local wh = ESH.Whisper
check(win.isShown() and wh.isOpen() and wh.recipeID == 7867, "Whisper opens the panel for that enchant (and the window)")
W.click(EnchSellerHelperScanButton)
check(#W.who.sent == 1 and W.who.sent[1].filter == 'z-"Stormwind City"' and W.who.sent[1].origin == 1, "Scan zone sends /who z-\"Stormwind City\"")
check(W.who.sent[1].toUi == true and #W.violations == 0, "with the answer going to the who list, from the click")
W.run(0.5)
check(not EnchSellerHelperScanButton:IsEnabled(), "the button waits while the server answers")
W.press(function() N.scanZone() end)
check(#W.who.sent == 1 and lastChat("One zone scan every") ~= nil, "a second scan right away does not go out")
W.answerWho({
	{ fullName = "Gale", level = 38, filename = "MAGE", area = "Stormwind City", fullGuildName = "Knights" },
	{ fullName = "Tester", level = 60, filename = "MAGE", area = "Stormwind City", fullGuildName = "" },
	{ fullName = "Hollis-Other Realm", level = 20, filename = "WARRIOR", area = "Stormwind City", fullGuildName = "" },
}, 72)
check(N.people.gale and N.people.gale.seen.who and N.people.gale.guild == "Knights", "who answered is on the list")
check(N.people["hollis-otherrealm"] ~= nil and N.people.tester == nil, "another realm's too; never you")
check(W.who.toUi == false and N.whoPending == nil, "the game's /who goes back to its usual way")
check(lastChat("Zone scan: 2 player(s) in Stormwind City (the game lists 3 of 72)") ~= nil, "it says how many (and that the game lists only some)")
W.answerWho({ { fullName = "Ivo", level = 10, filename = "MAGE", area = "Goldshire", fullGuildName = "" } })
check(N.people.ivo == nil, "someone else's /who is not taken as who is around")
W.run(6)
W.click(EnchSellerHelperScanButton)
W.run(7)
check(N.whoPending == nil and W.who.toUi == false and lastChat("no answer from the server") ~= nil, "a scan with no answer gives up")

-------------------------------------------------------------------------------
print("== whispering")
local function personRow(name)
	for _, r in ipairs(wh.ui.rows) do if r:IsShown() and r.person and r.person.name == name then return r end end
end
local function personIndex(name)
	for i, p in ipairs(wh.people()) do if p.name == name then return i end end
end
W.sent, W.chat = {}, {}
wh.refresh()
check(personRow("Aelinn") and personRow("Gale") and personRow("Cass-OtherRealm"), "the panel lists them")
check(personRow("Bryn") and personRow("Bryn").info:GetText():find("said", 1, true), "someone who said something is on the panel, marked \"said\"")
check(personRow("Aelinn").levelText:GetText() == "42", "(0.9.0) beside each name, its level: Aelinn 42, from her nameplate")
check(personRow("Gale").levelText:GetText() == "38", "Gale 38, from the zone scan")
check(personRow("Bryn").levelText:GetText() == "", "someone who only spoke near you: no level yet (a chat line carries none)")
W.tooltipLines = {}
personRow("Bryn")._scripts.OnEnter(personRow("Bryn"))
check(table.concat(W.tooltipLines, "|"):find("Level not known yet", 1, true) ~= nil, "and the tooltip says how to get it")
W.units.target = { name = "Bryn", player = true, faction = "Alliance", class = "WARRIOR", level = -1 }
W.fire("PLAYER_TARGET_CHANGED")
wh.refresh()
check(personRow("Bryn").levelText:GetText() == "??", "targeted, a level the game hides from you shows ??")
W.units.target = { name = "Bryn", player = true, faction = "Alliance", class = "WARRIOR", level = 27 }
W.fire("PLAYER_TARGET_CHANGED")
wh.refresh()
check(personRow("Bryn").levelText:GetText() == "27", "and a level it shows, as soon as you target them")
W.units.target = { name = "Bryn", player = true, faction = "Alliance", class = "WARRIOR" }
W.fire("PLAYER_TARGET_CHANGED")
W.units.target.level = -1
W.fire("PLAYER_TARGET_CHANGED")
wh.refresh()
check(personRow("Bryn").levelText:GetText() == "27", "a later sighting with no level, or a hidden one, keeps the level known")
W.units.target = nil
check(personRow("Dorn") == nil and personRow("Nell") == nil, "the Trade poster and the yeller are not")
check(not personRow("Aelinn").check:IsShown(), "no check before a whisper")
check(W.click(personRow("Aelinn")), "click Aelinn")
check(#W.sent == 1 and lastSent().chatType == "WHISPER" and lastSent().target == "Aelinn" and lastSent().msg == ESH.buildMessage(7867), "Aelinn is whispered the enchant's line")
local rec = ESH.char.whispered.aelinn
check(rec and rec.n == 1 and rec.enchant == "Enchant Boots - Minor Agility" and rec.name == "Aelinn", "the whisper is kept (who, which enchant)")
wh.refresh()
check(personRow("Aelinn").check:IsShown() and personRow("Aelinn").info:GetText():find("whispered", 1, true), "a check beside Aelinn")
check(personIndex("Aelinn") == #wh.people(), "whispered people go to the bottom")

W.run(3)
W.chat = {}
W.click(personRow("Aelinn"))
check(#W.sent == 1, "clicking Aelinn again does not whisper")
check(wh.askFrame:IsShown() and wh.askFrame.text:GetText():find("You already whispered |cffffd100Aelinn|r", 1, true), "it asks first")
check(lastChat("You already whispered Aelinn") ~= nil, "and says so in chat")
W.click(EnchSellerHelperAskCancel)
check(not wh.askFrame:IsShown() and #W.sent == 1, "Cancel: nothing sent")
W.click(personRow("Aelinn"))
W.click(EnchSellerHelperAskAgain)
check(#W.sent == 2 and lastSent().target == "Aelinn" and ESH.char.whispered.aelinn.n == 2, "Whisper again sends, and counts it")
check(not wh.askFrame:IsShown(), "the box closes")

W.run(3)
W.type(wh.ui.name, "aelinn")
check(#W.sent == 2 and wh.askFrame:IsShown(), "a typed name is the same person, whatever the letter case: it asks")
W.click(EnchSellerHelperAskCancel)
W.type(wh.ui.name, "Jory")
check(lastSent().target == "Jory" and ESH.char.whispered.jory ~= nil and wh.ui.name:GetText() == "", "the Name box whispers anyone by name")
W.click(personRow("Cass-OtherRealm"))
check(lastSent().target == "Cass-OtherRealm", "another realm's player is whispered Name-Realm")
check(#W.violations == 0, "every whisper went out inside a click")

-- another enchant: the check is for the person, whatever the enchant
W.click(rowFor(7418).whisper)
check(wh.recipeID == 7418 and rowFor(7418).sel:IsShown() and not rowFor(7867).sel:IsShown(), "another enchant's Whisper button switches the panel to it")
W.run(3)
local before = #W.sent
W.click(personRow("Gale"))
check(#W.sent == before + 1 and lastSent().msg:find("Minor Health", 1, true), "Gale is whispered the bracer enchant")
W.click(personRow("Aelinn"))
check(#W.sent == before + 1 and wh.askFrame:IsShown(), "Aelinn, already whispered about boots, is asked about first")
W.click(EnchSellerHelperAskCancel)

print("== checks run out, and clear")
W.run(61 * 60, 1)
check(wh.checked("aelinn") == nil, "after 60 min a check is gone")
W.units.nameplate1 = { name = "Aelinn", player = true, faction = "Alliance", class = "PRIEST", level = 42 }
W.run(1.5)
before = #W.sent
W.click(personRow("Aelinn"))
check(#W.sent == before + 1 and not wh.askFrame:IsShown(), "so Aelinn is whispered again without asking")
W.slash("forget 0")
W.run(5 * 3600, 5)
check(wh.checked("aelinn") ~= nil and ESH.db.forgetAfter == 0, "/esh forget 0: checks last until cleared")
check(N.people.gale == nil and N.people.aelinn ~= nil, "people not seen for the nearby time drop off; a nameplate still up keeps Aelinn")
W.click(EnchSellerHelperClearButton)
check(next(ESH.char.whispered) == nil and lastChat("Every whisper check is cleared") ~= nil, "Clear checks forgets every check")
W.slash("forget 60")
ESH.char.whispered.old = { t = time() - 2 * 3600, name = "Old", n = 1 }
W.fire("ADDON_LOADED", NAME)
check(ESH.char.whispered.old == nil, "checks that ran out are dropped at login")

wh.recipeID = nil
W.chat = {}
W.type(wh.ui.name, "Kale")
check(lastChat("Pick an enchant first") ~= nil, "no enchant picked: it says so")
wh.recipeID = 7867

print("== the ticked list (0.6.0)")
W.sent, W.chat = {}, {}
win.refresh()
check(rowFor(7867).tick:IsShown() and not rowFor(7867).tick:GetChecked(), "every enchant row has a tick box, unticked to start with")
check(not win.ui.rows[1].tick:IsShown(), "slot headings have none")
check(W.click(EnchSellerHelperListSay) == false and not EnchSellerHelperListWhisper:IsEnabled() and #W.sent == 0, "nothing ticked: the list's buttons are off")
check(win.ui.tickCount:GetText():find("Tick enchants to send several in one line", 1, true), "and the bar says what ticking is for")
W.click(rowFor(7867).tick)
W.click(rowFor(7418).tick)
check(#ESH.char.ticked == 2 and ESH.char.ticked[1] == 7867 and ESH.char.ticked[2] == 7418, "ticked enchants are kept, in the order ticked")
local BRACER = W.spellLink(7418, "Enchant Bracer - Minor Health")
local LINE = "WTS " .. BOOTS .. " / " .. BRACER .. " - PST"
check(ESH.buildMessage(ESH.LIST) == LINE, "the line: the default message with every ticked link where {enchant} is, (0.14.0) a / between them")
ESH.setTemplate(7418, "Bracers! {enchant}")
check(ESH.buildMessage(ESH.LIST) == LINE, "an enchant's own message does not change the list's line")
ESH.setTemplate(7418, nil)
check(win.ui.tickCount:GetText():find("Ticked: 2", 1, true) and win.ui.tickCount:GetText():find("(" .. #LINE .. "/255)", 1, true), "the bar counts them, with the line's length")
check(win.ui.preview:GetText() == ("All, ticked list (%d/255): %s"):format(#LINE, LINE), "the line under the lines shows the list's line, for the line last typed in (All)")
check(rowFor(7867).tick:GetChecked() and rowFor(7418).tick:GetChecked() and not rowFor(13935).tick:GetChecked(), "the ticks show on their rows")
W.click(EnchSellerHelperListSay)
check(#W.sent == 1 and lastSent().chatType == "SAY" and lastSent().msg == LINE, "the list's Say sends every ticked enchant in one line")
W.click(EnchSellerHelperListSay)
check(#W.sent == 1, "a double click sends once")
W.click(EnchSellerHelperListYell)
check(#W.sent == 2 and lastSent().chatType == "YELL" and lastSent().msg == LINE, "Yell yells it")
W.click(EnchSellerHelperListTrade)
check(#W.sent == 3 and lastSent().chatType == "CHANNEL" and lastSent().target == 2 and lastSent().msg == LINE, "Trade posts it in the Trade channel")
check(#W.violations == 0, "all inside the clicks")

W.click(EnchSellerHelperListWhisper)
check(wh.isOpen() and wh.recipeID == ESH.LIST, "the list's Whisper opens the panel for the list")
check(rowFor(7867).sel:IsShown() and rowFor(7418).sel:IsShown() and not rowFor(13935).sel:IsShown(), "the ticked rows light up")
check(wh.ui.enchant.text:GetText() == "Sends: your 2 ticked enchants", "the panel says what it sends")
W.run(3)
local sentBefore = #W.sent
W.click(personRow("Aelinn"))
check(#W.sent == sentBefore + 1 and lastSent().chatType == "WHISPER" and lastSent().target == "Aelinn" and lastSent().msg == LINE, "a click on a name whispers them the list's line")
check(ESH.char.whispered.aelinn.enchant == "your 2 ticked enchants", "the check says it was the list")
W.run(3)
W.click(personRow("Aelinn"))
check(#W.sent == sentBefore + 1 and wh.askFrame:IsShown() and wh.askFrame.text:GetText():find("Whisper them your 2 ticked enchants again?", 1, true), "whispering them again asks first, as for one enchant")
W.click(EnchSellerHelperAskAgain)
check(#W.sent == sentBefore + 2 and lastSent().msg == LINE, "Whisper again sends the list's line")

-- too long for one line
for _, id in ipairs({ 13935, 7745, 7454 }) do W.click(rowFor(id).tick) end
local long = ESH.messageFor(ESH.LIST)
check(#ESH.char.ticked == 5 and #long > 255, "five links do not fit in one chat line: " .. #long)
check(win.ui.tickCount:GetText():find("too long", 1, true) and win.ui.preview:GetText():find("|cffff6060" .. #long .. "/255", 1, true), "the bar and the preview say it is too long")
W.run(3)
W.chat = {}
sentBefore = #W.sent
W.click(EnchSellerHelperListSay)
check(#W.sent == sentBefore and lastChat("Not sent: the line is " .. #long .. " characters with the links") ~= nil, "a line too long is not sent (never split in two): it says why")
W.click(personRow("Gale") or personRow("Aelinn"))
check(#W.sent == sentBefore and not wh.askFrame:IsShown(), "nor whispered, and nobody is asked about")

W.click(rowFor(7867).tick)
check(not ESH.Enchants.isTicked(7867) and #ESH.char.ticked == 4 and ESH.char.ticked[1] == 7418, "a click on a ticked box unticks it")
W.click(rowFor(7867).tick)
check(ESH.char.ticked[5] == 7867, "ticked again, it goes at the end of the line")
W.click(EnchSellerHelperUntickButton)
check(#ESH.char.ticked == 0 and not rowFor(7418).tick:GetChecked() and not EnchSellerHelperListSay:IsEnabled(), "Untick all empties the list")
check(win.ui.preview:GetText():find("All: nothing to send", 1, true) ~= nil, "(0.85.0) and the line under the lines says nothing goes out")
W.click(rowFor(7418).tick)
ESH.char.ticked[#ESH.char.ticked + 1] = 99999
check(#ESH.Enchants.tickedIDs() == 1, "a ticked enchant no longer on the list is left out")
wh.recipeID = 7867

print("== folding windows (0.7.0)")
local frame = win.frame
local fold, wfold = EnchSellerHelperFrameCollapseButton, EnchSellerHelperWhisperFrameCollapseButton
wh.open(7867)
W.run(1)
check(fold ~= nil and wfold ~= nil, "the main window and the whisper panel each have a - / + button")
check(fold._normal:find("UI-MinusButton-Up", 1, true) and wfold._normal:find("UI-MinusButton-Up", 1, true), "it shows - while the window is open in full")
check(EnchSellerHelperOwnMessageFrameCollapseButton == nil and EnchSellerHelperAskFrameCollapseButton == nil, "popups that want an answer do not fold (as in Item Sniper)")
local aRow = personRow("Aelinn")
check(aRow ~= nil, "(the panel lists Aelinn)")
-- the window is placed by its centre: folded, its title bar stays where it is
frame.GetLeft, frame.GetTop = function() return 300 end, function() return 700 end
W.click(fold)
check(frame.isCollapsed and frame:GetHeight() == 28 and not win.body:IsShown(), "a click folds the main window to its title bar")
check(win.isShown() and fold:IsVisible() and fold._normal:find("UI-PlusButton-Up", 1, true), "it stays open, with its title bar, and the button shows +")
local p, rel, rp, x, y = frame:GetPoint(1)
check(p == "TOPLEFT" and rel == UIParent and rp == "BOTTOMLEFT" and x == 300 and y == 700, "placed by its top left corner now, where that was")
check(ESH.db.pos[1] == "TOPLEFT" and ESH.db.pos[3] == 300 and ESH.db.pos[4] == 700, "and that place is kept")
check(ESH.db.collapsed.EnchSellerHelperFrame == true, "the fold is kept for next time")
check(not W.click(rowFor(7867).send.SAY) and not W.click(EnchSellerHelperListSay) and not W.click(EnchSellerHelperOpenButton), "the enchants and their buttons are put away")
-- (0.34.0) the owner's ask: the whisper list stays open and unfolded while the main window is folded
check(wh.isOpen() and wh.panel:IsVisible() and wh.body:IsShown() and not wh.panel.isCollapsed, "(0.34.0) the whisper list stays open and unfolded beside the folded window")
W.run(3)
local sentBefore = #W.sent
W.click(aRow)
check(#W.sent == sentBefore + 1 or wh.askFrame:IsShown(), "and its names still work")
if wh.askFrame:IsShown() then W.click(EnchSellerHelperAskCancel) end
W.units.nameplate5 = { name = "Pell", player = true, faction = "Alliance", class = "MAGE", level = 30 }
W.run(1.5)
check(N.people.pell ~= nil, "folded, the addon keeps working: who comes by is still listed")
W.click(fold)
check(not frame.isCollapsed and frame:GetHeight() == win.HEIGHT and win.body:IsShown() and ESH.db.collapsed.EnchSellerHelperFrame == nil, "a second click unfolds it")
check(fold._normal:find("UI-MinusButton-Up", 1, true), "and the button shows - again")
W.run(1)
check(wh.panel:IsVisible() and personRow("Pell") ~= nil, "the whisper panel is back, with whoever came by meanwhile")

W.click(wfold)
check(wh.panel.isCollapsed and wh.panel:GetHeight() == 28 and not wh.body:IsShown() and wh.isOpen(), "the whisper panel folds on its own, and stays open")
check(not frame.isCollapsed and win.body:IsShown(), "the main window stays as it is")
check(not W.click(personRow("Aelinn")), "its names are put away")
local pp, prel = wh.panel:GetPoint(1)
check(pp == "TOPLEFT" and prel == frame, "it stays beside the main window")
check(ESH.db.collapsed.EnchSellerHelperWhisperFrame == true, "its fold is kept too")
W.click(wfold)
check(not wh.panel.isCollapsed and wh.body:IsShown() and wh.panel:GetHeight() == win.HEIGHT and ESH.db.collapsed.EnchSellerHelperWhisperFrame == nil, "and it unfolds")

-- the next session (or the next time it opens): each window opens the way it was left
W.slash("")
ESH.db.collapsed = { EnchSellerHelperFrame = true, EnchSellerHelperWhisperFrame = true }
W.slash("")
check(win.isShown() and frame.isCollapsed and not win.body:IsShown(), "the main window opens folded, as it was left")
W.click(fold)
wh.open(7867)
check(wh.panel.isCollapsed and not wh.body:IsShown(), "the whisper panel opens folded, as it was left")
W.click(wfold)
check(not frame.isCollapsed and not wh.panel.isCollapsed and next(ESH.db.collapsed) == nil, "both unfolded again")
frame.GetLeft, frame.GetTop = nil, nil
check(#W.violations == 0, "no restricted call along the way")

print("== macros for the action bars (0.8.0)")
local MM = ESH.Macros
W.sent, W.chat = {}, {}
W.click(EnchSellerHelperMacrosButton)
check(MM.frame:IsShown(), "the Macros button opens the Macros window")
check(EnchSellerHelperMacroFrameCollapseButton ~= nil, "it minimizes like the other windows")
check(EnchSellerHelperMacroWHISPER:GetText() == "Make" and MM.ui.rows[1].status:GetText():find("not made yet", 1, true), "no macro made yet")
W.iconIDs["Interface\\Icons\\INV_Letter_15"] = 133468
W.click(EnchSellerHelperMacroWHISPER)
local wi = MM.find("ESH Whisper")
check(wi ~= nil and W.macros[wi].body == "/esh whisper" and W.macros[wi].icon == 133468, "Make makes the macro: one /esh line, the icon as a file ID")
check(wi <= 120, "a general macro (every character)")
check(W.cursor == wi, "and puts it on the cursor, to drop on an action bar")
check(lastChat('Macro "ESH Whisper" made') ~= nil, "it says so")
check(EnchSellerHelperMacroWHISPER:GetText() == "Pick up" and MM.ui.rows[1].status:GetText():find("made", 1, true), "the window shows it made")
W.macros[wi].body, W.cursor = "/esh old", nil
W.click(EnchSellerHelperMacroWHISPER)
local copies = 0
for _, m in pairs(W.macros) do if m.name == "ESH Whisper" then copies = copies + 1 end end
check(copies == 1 and MM.find("ESH Whisper") == wi and W.macros[wi].body == "/esh whisper" and W.cursor == wi, "clicked again: the same macro (never two), its line put right, on the cursor again")
for _, k in ipairs({ "SAY", "YELL", "TRADE" }) do W.click(_G["EnchSellerHelperMacro" .. k]) end
check(MM.find("ESH Say") and MM.find("ESH Yell") and MM.find("ESH Trade") and W.macros[MM.find("ESH Trade")].body == "/esh trade", "one for each kind: Say, Yell, Trade, each its /esh line")
check(W.macros[MM.find("ESH Say")].icon == "Interface\\Icons\\INV_Misc_Note_01", "(an icon the client gives no file ID for goes by its path)")

MacroFrame = { IsShown = function() return true end }
W.chat = {}
W.macros[wi].body = "/esh old"
W.click(EnchSellerHelperMacroWHISPER)
check(W.macros[wi].body == "/esh old" and lastChat("Close the game's macro window first") ~= nil, "with the game's macro window open it changes nothing and says to close it (the owner's macro notes)")
MacroFrame = nil
W.combat = true
W.chat = {}
W.click(EnchSellerHelperMacroWHISPER)
check(W.macros[wi].body == "/esh old" and lastChat("not made in combat") ~= nil, "not in combat")
W.combat = nil
W.click(EnchSellerHelperMacroWHISPER)
local keep = W.macros
W.macros = {}
for i = 1, 120 do W.macros[i] = { name = "M" .. i, body = "" } end
W.click(EnchSellerHelperMacroSAY)
check(MM.find("ESH Say") ~= nil and MM.find("ESH Say") > 120, "the general macros full: made for this character")
for i = 121, 150 do W.macros[i] = W.macros[i] or { name = "C" .. i, body = "" } end
W.chat = {}
W.click(EnchSellerHelperMacroYELL)
check(MM.find("ESH Yell") == nil and lastChat("Your macros are full") ~= nil, "all full: nothing made, and it says so")
W.macros = keep

-- pressing them: the ticked list goes out
W.run(3)
ESH.Enchants.untickAll()
W.sent, W.chat = {}, {}
W.macro("ESH Say")
check(#W.sent == 0 and lastChat("Not sent: nothing is ticked") ~= nil, "nothing ticked: a macro sends nothing, and says why")
W.click(rowFor(7867).tick)
ESH.setTemplate(7867, "Fast feet: {enchant}")
check(MM.ui.sends:GetText() == "Sends now: Enchant Boots - Minor Agility", "the window says what the macros send")
W.macro("ESH Say")
check(#W.sent == 1 and lastSent().chatType == "SAY" and lastSent().msg == "Fast feet: " .. BOOTS, "the Say macro says the ticked enchant (one ticked: its own message)")
W.macro("ESH Yell")
check(#W.sent == 2 and lastSent().chatType == "YELL", "the Yell macro yells it")
W.macro("ESH Trade")
check(#W.sent == 3 and lastSent().chatType == "CHANNEL" and lastSent().target == 2, "the Trade macro posts it in Trade")
check(#W.violations == 0, "each inside the macro's press")
W.run(3)
W.press(function() W.slash("say") end)
check(#W.sent == 4, "typed, /esh say sends too (its Enter is a key press)")

W.click(rowFor(7418).tick)
local LINE2 = "WTS " .. BOOTS .. " / " .. W.spellLink(7418, "Enchant Bracer - Minor Health") .. " - PST"
local before = #W.sent
W.units.target = nil
W.chat = {}
W.macro("ESH Whisper")
check(#W.sent == before and lastChat("Target a player first") ~= nil, "the whisper macro with no target: nothing sent, it says to target a player")
W.units.target = { name = "Stormwind Guard", player = false, faction = "Alliance" }
W.macro("ESH Whisper")
check(#W.sent == before, "not an NPC")
W.units.target = W.units.player
W.chat = {}
W.macro("ESH Whisper")
check(#W.sent == before and lastChat("That is you") ~= nil, "not you")
W.units.target = { name = "Gromash", player = true, faction = "Horde", class = "WARRIOR" }
W.chat = {}
W.macro("ESH Whisper")
check(#W.sent == before and lastChat("the other faction") ~= nil, "not the other faction (they cannot be whispered)")
W.units.target = { name = "Quill", player = true, faction = "Alliance", class = "PALADIN", level = 40 }
W.macro("ESH Whisper")
check(#W.sent == before + 1 and lastSent().chatType == "WHISPER" and lastSent().target == "Quill" and lastSent().msg == LINE2, "target a player, press the whisper macro: they are whispered the ticked list")
check(ESH.char.whispered.quill and ESH.char.whispered.quill.enchant == "your 2 ticked enchants", "and checked off")
check(N.people.quill ~= nil, "and on the whisper list")
W.run(3)
W.chat = {}
W.macro("ESH Whisper")
check(#W.sent == before + 1 and wh.askFrame:IsShown() and lastChat("You already whispered Quill") ~= nil, "pressed again: nothing sent, the \"Whisper again?\" box warns first")
W.click(EnchSellerHelperAskAgain)
check(#W.sent == before + 2 and lastSent().target == "Quill" and ESH.char.whispered.quill.n == 2, "Whisper again, in the box, sends it")
W.units.target = { name = "Rook", realm = "OtherRealm", player = true, faction = "Alliance" }
W.macro("ESH Whisper")
check(lastSent().target == "Rook-OtherRealm" and ESH.char.whispered["rook-otherrealm"] ~= nil, "a target from another realm is whispered Name-Realm")
W.run(3)
W.press(function() W.slash("whisper Sable") end)
check(lastSent().target == "Sable" and ESH.char.whispered.sable ~= nil, "/esh whisper <name> whispers that name, with the check")
check(#W.violations == 0, "every whisper inside a press")
-- (0.64.0, the owner's ask) the /wave tick: a wave at your target after the macro's whisper, never from the list
check(ESH.db.waveOn == false and #W.emotes == 0, "(0.64.0) off to start with: no wave")
ESH.Settings.open()
W.click(EnchSellerHelperSettingsWave)
ESH.Settings.close()
check(ESH.db.waveOn == true, "(0.64.0) the Settings tick turns it on")
W.units.target = { name = "Wren", player = true, faction = "Alliance", class = "MAGE", level = 30 }
local sentW = #W.sent
W.macro("ESH Whisper")
check(#W.sent == sentW + 1 and lastSent().target == "Wren" and #W.emotes == 1 and W.emotes[1].emote == "WAVE", "(0.64.0) the macro whispers the target, then waves")
W.run(3)
W.macro("ESH Whisper")
check(#W.emotes == 1, "(0.64.0) no wave when the whisper does not go out (already whispered: the box asks)")
W.click(EnchSellerHelperAskCancel)
W.press(function() wh.whisper("Lark", ESH.LIST) end)
check(#W.emotes == 1, "(0.64.0) never from the whisper list")
check(#W.violations == 0, "(0.64.0) the wave inside the press")
ESH.db.waveOn = false
W.units.target = nil
ESH.setTemplate(7867, nil)
W.slash("macros")
check(not MM.frame:IsShown(), "/esh macros closes it again")

print("== settings (0.10.0)")
local S = ESH.Settings
W.slash("settings")
check(S.frame:IsShown(), "/esh settings opens the settings window")
check(S.ui.title:GetText() == "Ench Seller Helper settings  |cffccccccv" .. W.version .. "|r", "(0.11.0) its title shows the version")
check(win.ui.title:GetText() == "Ench Seller Helper", "(0.60.0, S7) the main window's title does not: the version is in the settings window only")
check(EnchSellerHelperSettingsFrameCollapseButton ~= nil, "it minimizes like the other windows")
W.slash("settings")
check(not S.frame:IsShown(), "and closes it")
local cog = EnchSellerHelperSettingsCog
check(cog ~= nil and cog:GetParent() == win.frame and cog.icon._texture == "Interface\\AddOns\\EnchSellerHelper\\media\\Gear.tga", "(0.12.0) a settings cog in the main window's title bar; (0.60.0, S5) the owner's yellow gear")
local gear = io.open(ADDON .. "/media/Gear.tga", "rb")
check(gear ~= nil, "(0.60.0) the gear is in the addon's media folder")
if gear then gear:close() end
-- (0.49.0) the owner's standard (wow_addon_notes OPTIONS-MENUS.md): the cog right beside the X opens a pop-up menu
local _, cx = cog:GetPoint() -- (the stub's GetPoint gives back SetPoint's arguments as passed)
local _, fx = win.frame.collapseButton:GetPoint()
check(cx == -34 and fx == -54, "(0.60.0, S5) the cog sits 4 px clear of the X, the - / + 4 px left of it")
local _, sx = EnchSellerHelperSettingsFrameCollapseButton:GetPoint()
check(sx == -34, "a window with no cog has its - / + 4 px clear of the X")
check(#S.ui.helps >= #S.ui.checks + #S.ui.boxes and #S.panelUI.helps == #S.ui.helps, "(0.60.0, S5) a \"?\" help icon by every option, in both places")
local helpOK = true
for _, c in ipairs(S.ui.checks) do if not (c.help and c.help.text and c.help.text ~= "") then helpOK = false end end
for _, e in ipairs(S.ui.boxes) do if not (e.help and e.help.text and e.help.text ~= "") then helpOK = false end end
check(helpOK, "each with its words")
W.tooltipLines = {}
EnchSellerHelperSettingsMinimap.help._scripts.OnEnter(EnchSellerHelperSettingsMinimap.help)
check(W.tooltipLines[1] == "Show the minimap button" and W.tooltipLines[2]:find("minimap", 1, true), "hover: the option's name, then what it does")
W.menu = nil
W.click(cog)
check(S.frame:IsShown() and W.menu == nil, "(0.50.0, the owner's call) a click on the cog opens the settings window, no menu")
W.click(cog)
check(not S.frame:IsShown(), "a second click closes it")
ESH.setCollapsed(win.frame, true)
check(cog:IsVisible(), "the cog stays on the folded window")
W.click(cog)
check(S.frame:IsShown(), "and still opens the settings window")
ESH.setCollapsed(win.frame, false)
S.close()
W.click(EnchSellerHelperSettingsButton)
check(S.frame:IsShown(), "the Settings button in the main window opens it")
check(not EnchSellerHelperSettingsOpenWhisper:GetChecked() and ESH.db.openWhisper == false, "the whisper list does not open with the window to start with")
wh.close()
W.slash("")
W.slash("")
check(win.isShown() and not wh.isOpen(), "(the window opens alone)")

W.click(EnchSellerHelperSettingsOpenWhisper)
check(ESH.db.openWhisper == true, "ticked: the whisper list opens with the window (kept)")
W.slash("")
check(not win.isShown() and not wh.isOpen(), "(both closed)")
W.slash("")
check(win.isShown() and wh.isOpen(), "/esh: the window opens, and the whisper list with it")
W.slash("")
W.click(EnchSellerHelperMinimapButton)
check(win.isShown() and wh.isOpen(), "the minimap button too")
wh.recipeID = nil
ESH.Enchants.untickAll()
W.click(rowFor(7867).tick)
W.slash("")
W.slash("")
check(wh.isOpen() and wh.picked() == ESH.LIST and wh.ui.enchant.text:GetText():find("Enchant Boots - Minor Agility", 1, true), "with no enchant picked for it yet, it whispers the ticked list")
W.click(rowFor(7418).whisper)
W.slash("")
W.slash("")
check(wh.isOpen() and wh.recipeID == 7418, "after an enchant's Whisper button, that enchant, as it was left")
ESH.Enchants.untickAll()
W.click(EnchSellerHelperSettingsOpenWhisper)
check(ESH.db.openWhisper == false, "unticked")
W.slash("")
W.slash("")
check(win.isShown() and not wh.isOpen(), "the window opens alone again")

W.click(EnchSellerHelperSettingsMinimap)
check(ESH.db.minimap.show == false and not EnchSellerHelperMinimapButton:IsShown(), "Show the minimap button, unticked: the button goes")
W.click(EnchSellerHelperSettingsMinimap)
check(ESH.db.minimap.show == true and EnchSellerHelperMinimapButton:IsShown(), "ticked: it comes back")

W.type(EnchSellerHelperSettingsForget, "30")
check(ESH.db.forgetAfter == 30, "Whisper checks last: 30 minutes")
W.type(EnchSellerHelperSettingsForget, "0")
check(ESH.db.forgetAfter == 0, "0: until you clear them")
W.type(EnchSellerHelperSettingsForget, "x")
check(ESH.db.forgetAfter == 0 and EnchSellerHelperSettingsForget:GetText() == "0", "something not a number is not kept: the box shows the saved value")
W.type(EnchSellerHelperSettingsNearby, "5")
check(ESH.db.nearbyMinutes == 5, "People stay on the whisper list: 5 minutes")
W.type(EnchSellerHelperSettingsNearby, "0")
check(ESH.db.nearbyMinutes == 5 and EnchSellerHelperSettingsNearby:GetText() == "5", "at least 1 minute")
W.slash("forget 60")
check(EnchSellerHelperSettingsForget:GetText() == "60", "a slash command's change shows in the window")
W.slash("nearby 15")
W.type(EnchSellerHelperSettingsChannel, "General")
check(ESH.db.tradeChannel == "General" and S.ui.channelStatus:GetText():find("channel 1", 1, true), "the Trade buttons' channel: General, now channel 1")
W.type(EnchSellerHelperSettingsChannel, "")
check(ESH.db.tradeChannel == "General", "an empty channel is not kept")
W.type(EnchSellerHelperSettingsChannel, "Trade")
check(ESH.db.tradeChannel == "Trade" and S.ui.channelStatus:GetText():find("channel 2, Trade - City", 1, true), "back to Trade: channel 2, Trade - City")

print("== in the game's Options, AddOns tab (0.13.0)")
local cat = W.addonCategories[1]
check(#W.addonCategories == 1 and cat.name == "Ench Seller Helper" and cat.frame == S.panel and S.category == cat, "listed in Options, AddOns, as Ench Seller Helper")
check(not S.panel:IsShown(), "its panel waits for the Options window to show it")
W.showOptions(cat)
check(S.panelUI.version == nil, "(0.60.0, S7) it does not show the version")
check(EnchSellerHelperOptionsOpenWhisper:GetChecked() == (ESH.db.openWhisper and true or false) and EnchSellerHelperOptionsMinimap:GetChecked() == true, "its tick boxes show the saved settings")
check(EnchSellerHelperOptionsForget:GetText() == "60" and EnchSellerHelperOptionsNearby:GetText() == "15" and EnchSellerHelperOptionsChannel:GetText() == "Trade", "and its boxes")
check(S.panelUI.channelStatus:GetText():find("channel 2, Trade - City", 1, true), "and which channel Trade is")
local before = ESH.db.openWhisper and true or false
W.click(EnchSellerHelperOptionsOpenWhisper)
check(ESH.db.openWhisper == not before and EnchSellerHelperSettingsOpenWhisper:GetChecked() == ESH.db.openWhisper, "a tick there is kept at once, and shows in the settings window")
W.click(EnchSellerHelperOptionsOpenWhisper)
check(ESH.db.openWhisper == before, "(unticked again)")
W.type(EnchSellerHelperOptionsForget, "45")
check(ESH.db.forgetAfter == 45 and EnchSellerHelperSettingsForget:GetText() == "45", "a box there too")
W.type(EnchSellerHelperOptionsForget, "x")
check(ESH.db.forgetAfter == 45 and EnchSellerHelperOptionsForget:GetText() == "45", "with the same checks on what is typed")
W.type(EnchSellerHelperSettingsNearby, "20")
check(EnchSellerHelperOptionsNearby:GetText() == "20", "a change in the settings window shows there")
W.slash("forget 60")
W.slash("nearby 15")
check(EnchSellerHelperOptionsForget:GetText() == "60" and EnchSellerHelperOptionsNearby:GetText() == "15", "as does a slash command's")
W.click(EnchSellerHelperOptionsMinimap)
check(ESH.db.minimap.show == false and not EnchSellerHelperMinimapButton:IsShown(), "the minimap button can go from there")
W.click(EnchSellerHelperOptionsMinimap)
check(ESH.db.minimap.show == true and EnchSellerHelperMinimapButton:IsShown(), "and come back")
if win.isShown() then W.slash("") end
W.click(EnchSellerHelperOptionsOpenWindow)
check(win.isShown(), "its Open Ench Seller Helper button opens the addon's window")
W.hideOptions(cat)
W.slash("forget 30")
check(EnchSellerHelperOptionsForget:GetText() == "60", "hidden, the panel is left alone")
W.showOptions(cat)
check(EnchSellerHelperOptionsForget:GetText() == "30", "and is up to date when the Options window shows it again")
W.slash("forget 60")
W.hideOptions(cat)

S.close()
local wasShown = win.isShown()
W.click(EnchSellerHelperMinimapButton, "RightButton")
check(S.frame:IsShown() and win.isShown() == wasShown, "a right-click on the minimap button opens the settings (the main window stays as it is)")
W.click(EnchSellerHelperMinimapButton, "RightButton")
check(not S.frame:IsShown(), "and closes them")
check(#W.violations == 0, "no restricted call along the way")

print("== skill-up arrows and how many you can make (0.16.0)")
do
	local E = ESH.Enchants
	if not win.isShown() then W.slash("") end
	ESH.db.showAll, win.ui.find = false, ""
	win.refresh()
	check(E.skillUp(7867) == nil and E.count(7867) == nil and not rowFor(7867).skill:IsShown() and not rowFor(7867).count:IsShown(),
		"read by a build that kept neither: no arrow, no count yet")
	W.itemNames[10940], W.itemNames[10938] = "Strange Dust", "Lesser Magic Essence"
	W.bags = { [10940] = 13, [10938] = 3 }
	local R = {
		[7418] = { name = "Enchant Bracer - Minor Health", isEnchantingRecipe = true, difficulty = 2, reagents = { { item = 10940, need = 1 } } },
		[7745] = { name = "Enchant 2H Weapon - Minor Impact", isEnchantingRecipe = true, difficulty = 3, reagents = { { item = 10940, need = 4 } } },
		[7867] = { name = "Enchant Boots - Minor Agility", isEnchantingRecipe = true, difficulty = 0, ups = 2, reagents = { { item = 10940, need = 6 }, { item = 10938, need = 2 } } },
		[13935] = { name = "Enchant Boots - Agility", isEnchantingRecipe = true, difficulty = 1, reagents = { { item = 10938, need = 4 } } },
		[7454] = { name = "Enchant Cloak - Minor Resistance" },
	}
	W.trade = { prof = { professionID = 333, professionName = "Enchanting", skillLevel = 160, maxSkillLevel = 225 }, recipes = R }
	W.fire("TRADE_SKILL_SHOW")
	W.run(3)
	local boots, agility, bracer, impact, cloak = rowFor(7867), rowFor(13935), rowFor(7418), rowFor(7745), rowFor(7454)
	check(boots.skill:IsShown() and boots.skill.icon:GetAtlas() == "Professions-Icon-Skill-High", "orange: the game's orange arrow")
	check(boots.skill.text:IsShown() and boots.skill.text:GetText() == "2", "with its 2 skill points beside it, as the game shows over 1 on orange")
	check(agility.skill.icon:GetAtlas() == "Professions-Icon-Skill-Medium" and not agility.skill.text:IsShown(), "yellow: the yellow arrow, no number")
	check(bracer.skill.icon:GetAtlas() == "Professions-Icon-Skill-Low", "green: the green arrow")
	check(not impact.skill:IsShown() and not cloak.skill:IsShown(), "grey, or no skill-up given: no arrow")
	check(boots.count:IsShown() and boots.count:GetText() == "[1]" and boots.name.text:GetText() == "Minor Agility", "how many you can make after the name: [1] (3 essences, 2 each)")
	check(bracer.count:GetText() == "[13]" and impact.count:GetText() == "[3]", "[13] bracers from 13 dust, [3] of the 4-dust one")
	check(not agility.count:IsShown() and not cloak.count:IsShown(), "none: no number, as in the game's list")
	check(select(2, E.count(7867)) == "window", "while Enchanting is open it is the window's own number")
	R[7418].craftable = 20
	W.fire("BAG_UPDATE_DELAYED")
	check(bracer.count:GetText() == "[20]", "even when the window counts more than your bags")
	W.tooltipLines = {}
	boots.skill._scripts.OnEnter(boots.skill)
	local tip = table.concat(W.tooltipLines, "|")
	check(tip:find("Orange", 1, true) and tip:find("2 skill points each time", 1, true), "the arrow's tooltip says what it means")

	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")
	check(bracer.count:GetText() == "[13]" and select(2, E.count(7418)) == "bags", "Enchanting closed: counted from your bags and the kept materials")
	check(boots.skill:IsShown() and boots.skill.icon:GetAtlas() == "Professions-Icon-Skill-High", "the arrows stay, as of the last time it was open")
	W.bags[10938] = 8
	W.fire("BAG_UPDATE_DELAYED")
	check(boots.count:GetText() == "[2]" and agility.count:IsShown() and agility.count:GetText() == "[2]", "more essences in your bags: the counts follow")
	W.tooltipLines = {}
	boots.name._scripts.OnEnter(boots.name)
	tip = table.concat(W.tooltipLines, "|")
	check(tip:find("You can make 2 with what is in your bags", 1, true) and tip:find("6 x Strange Dust  (you have 13)", 1, true)
		and tip:find("2 x Lesser Magic Essence  (you have 8)", 1, true), "the name's tooltip: how many, and from which materials")
	W.bags = {}
	W.fire("BAG_UPDATE_DELAYED")
	check(not boots.count:IsShown() and not bracer.count:IsShown(), "empty bags: no numbers")

	R[7867].difficulty = 3
	W.trade = { prof = { professionID = 333, professionName = "Enchanting", skillLevel = 200, maxSkillLevel = 225 }, recipes = R }
	W.fire("TRADE_SKILL_SHOW")
	W.run(3)
	check(not rowFor(7867).skill:IsShown(), "gone grey at a higher skill: its arrow goes at the next read")
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")
end

print("== the answers box: find whoever answers (0.15.0)")
local Fd = ESH.Find
local function whisperIn(text, sender) W.fire("CHAT_MSG_WHISPER", text, sender, "", "", sender, "", 0, 0, "", 0, 1, nil) end
check(ESH.db.findPopup == true and ESH.db.findMark == true, "on to start with, with the star")
-- (0.63.0, the owner's ask) the main window's Answers button opens the box, empty too, and closes it
check(#Fd.list == 0 and not Fd.frame:IsShown(), "(nobody yet, the box closed)")
W.click(EnchSellerHelperAnswersButton)
check(Fd.frame:IsShown() and Fd.ui.empty:IsShown(), "(0.63.0) Answers opens the box, saying nobody has answered yet")
W.click(EnchSellerHelperAnswersButton)
check(not Fd.frame:IsShown(), "(0.63.0) and a second click closes it")
W.now = W.now + 3 * 3600 -- earlier posts and whisper checks are long gone
ESH.Whisper.prune()
ESH.Window.hide()
whisperIn("hi there", "Stranger-Forever")
check(not Fd.frame:IsShown() and #Fd.list == 0, "a whisper from someone you made no offer to is not an answer (the main window closed)")
-- (0.32.1) a whisper typed by hand, and a surname written with a space
check(ESH.Nearby.key("Pub Axe") == "pub-axe" and ESH.Nearby.key("Pub-Axe") == "pub-axe" and ESH.Nearby.key("Pub", "Axe") == "pub-axe", "(0.32.1) Pub Axe, Pub-Axe and (Pub, Axe) are one person")
W.fire("CHAT_MSG_WHISPER_INFORM", "want an enchant?", "Mira Vale", "", "", "Mira Vale", "", 0, 0, "", 0, 1, nil)
whisperIn("sure", "Mira-Vale")
check(#Fd.list == 1 and Fd.ui.rows[1].answer.name == "Mira-Vale" and Fd.ui.rows[1].why:GetText():find("answered your whisper", 1, true), "(0.32.1) someone you whispered by hand answers: in the box, the window closed, whichever way the game writes her surname")
Fd.dismiss(Fd.list[1])
W.now = W.now + 31 * 60
whisperIn("still there?", "Mira Vale")
check(#Fd.list == 0, "(0.32.1) not 31 minutes after your whisper")
ESH.Window.show()
whisperIn("hi there", "Stranger-Forever")
check(Fd.frame:IsShown() and #Fd.list == 1 and Fd.ui.rows[1].answer.name == "Stranger" and Fd.ui.rows[1].why:GetText():find("whispered you", 1, true), "(0.32.0) with the main window open, every whisper goes into the box")
ESH.db.findPopup = false
whisperIn("again", "Other-Forever")
check(#Fd.list == 1, "(0.32.0) not with Pop up when someone answers unticked")
ESH.db.findPopup = true
ESH.Window.hide()
Fd.dismiss(Fd.list[1])
check(not Fd.frame:IsShown() and #Fd.list == 0, "(0.32.0) (the box emptied again)")
W.units.nameplate5 = { name = "Corwin", player = true, faction = "Alliance", class = "PALADIN", level = 24 }
ESH.Enchants.untickAll()
ESH.Enchants.tick(7867, true)
W.press(function() ESH.Whisper.whisper("Corwin", ESH.LIST) end)
check(ESH.Whisper.checked("corwin") ~= nil, "(Corwin is whispered an offer)")
whisperIn("how much for boots?", "Corwin-Forever")
local r1 = Fd.ui.rows[1]
check(Fd.frame:IsShown() and #Fd.list == 1 and r1:IsShown() and not Fd.ui.rows[2]:IsShown(), "Corwin answers: the box pops up with him")
check(r1.name:GetText():find("Corwin", 1, true) and r1.why:GetText():find("answered your whisper (Enchant Boots - Minor Agility)", 1, true) and r1.said:GetText() == '"how much for boots?"', "who, why it counts, what he said")
check(EnchSellerHelperFind1:GetAttribute("macrotext") == "/cleartarget\n/targetexact Corwin\n/tm [@target,exists] !1\n/ping [@target,exists] 3", "its Find runs /cleartarget, /targetexact Corwin, the star, the ping")
check(EnchSellerHelperFind1:IsProtected() and EnchSellerHelperFind1:GetAttribute("type") == "macro" and EnchSellerHelperFind1:GetAttribute("useOnKeyDown") == false, "as a secure macro button, acting on the release")
local sentBefore, pingsBefore = #W.sent, #W.pings
W.units.target = nil
W.click(EnchSellerHelperFind1)
check(W.units.target ~= nil and W.units.target.name == "Corwin", "Find targets him")
check(#W.pings == pingsBefore + 1 and W.pings[#W.pings].name == "Corwin" and W.marks.Corwin == 1, "pings him and puts the star over him")
check(r1.why:GetText():find("Found", 1, true) and r1.name:GetText():find("Level 24", 1, true), "the row says he was found, with his level")
check(EnchSellerHelperFind1:GetText() == "Re-ping", "(0.30.0) once found, his button reads Re-ping")
check(#W.sent == sentBefore + 1 and lastSent().chatType == "WHISPER" and lastSent().target == "Corwin" and lastSent().msg == "On my way to you!", "(0.71.0) the click that finds him whispers him On my way to you!")
sentBefore = sentBefore + 1
W.click(EnchSellerHelperFind1)
check(#W.sent == sentBefore, "(0.71.0) Re-ping does not whisper him again")
check(#W.pings == pingsBefore + 2 and r1.why:GetText():find("pinged 2 times", 1, true), "(0.30.0) a second click pings again, and the row counts it")
W.pingError, W.pingCooldownEnd = "You are pinging too quickly.", GetTime() + 4
W.click(EnchSellerHelperFind1)
check(#W.pings == pingsBefore + 2 and r1.why:GetText():find("ping was refused: You are pinging too quickly. Again in 4s.", 1, true) and not r1.why:GetText():find("Found", 1, true),
	"(0.30.0) the game refuses a ping (PING_SYSTEM_ERROR): the row gives its reason and the cooldown, not 'pinged'")
check(W.units.target ~= nil and W.units.target.name == "Corwin", "(0.30.0) he is still targeted")
W.pingError, W.pingCooldownEnd = nil, nil
local runsBefore = W.macroRuns
W.run(5)
check(W.macroRuns == runsBefore and #W.pings == pingsBefore + 2, "(0.30.0) nothing pings again by itself: every ping is a click")
W.click(EnchSellerHelperFind1)
check(#W.pings == pingsBefore + 3 and r1.why:GetText():find("pinged 3 times", 1, true), "(0.30.0) Re-ping after the refusal goes through, and the row says pinged again")
W.pingError = nil
W.fire("PING_SYSTEM_ERROR", "The server said no.")
check(r1.why:GetText():find("ping was refused: The server said no. Click Re-ping.", 1, true), "(0.30.0) a refusal that comes a moment after the click still shows on the row")
W.click(EnchSellerHelperFind1)
check(#W.pings == pingsBefore + 4 and r1.why:GetText():find("pinged 3 times", 1, true), "(0.30.0) and that ping is not counted: the next one is the third")
W.run(3)
W.fire("PING_SYSTEM_ERROR", "Some other ping failed.")
check(r1.why:GetText():find("pinged 3 times", 1, true), "(0.30.0) a ping error long after the click (your own ping key) does not touch the row")
W.click(EnchSellerHelperFindReply1)
check(W.tellTo == "Corwin" and #W.sent == sentBefore, "Reply opens a whisper to him in the chat box; nothing is sent to chat")
-- (0.65.0, the owner's ask) Trade: targets him and opens a trade; lit green only in trade range
check(EnchSellerHelperFindTrade1:IsProtected() and EnchSellerHelperFindTrade1:GetAttribute("macrotext") == "/cleartarget\n/targetexact Corwin\n/trade", "(0.65.0) Trade is a secure macro: target him, then /trade (no star, no ping)")
W.units.nameplate5.tradeRange = false
W.run(1)
check(r1.inRange == false and not r1.tradeGlow:IsShown(), "(0.65.0) in sight but too far: Trade is not lit")
W.units.nameplate5.tradeRange = true
W.units.target.tradeRange = true
W.run(1)
check(r1.inRange == true and r1.tradeGlow:IsShown(), "(0.65.0) in trade range: Trade lights up")
local opened = #W.tradesOpened
W.click(EnchSellerHelperFindTrade1)
check(#W.tradesOpened == opened + 1 and W.tradesOpened[#W.tradesOpened] == "Corwin" and #W.sent == sentBefore, "(0.65.0) a click opens a trade with him; nothing said in chat")
W.units.nameplate5.tradeRange, W.units.target.tradeRange = nil, nil
local savedT, savedP = W.units.target, W.units.nameplate5
W.units.target, W.units.nameplate5 = nil, nil
W.run(1)
check(r1.inRange == nil and not r1.tradeGlow:IsShown(), "(0.65.0) not in sight: not lit, range unknown")
W.units.target, W.units.nameplate5 = savedT, savedP
check(#W.violations == 0, "(0.65.0) no restricted call")

W.press(function() ESH.Whisper.whisper("Dalia", ESH.LIST) end)
whisperIn("where are you?", "Dalia-Forever")
check(#Fd.list == 2 and Fd.ui.rows[1].answer.name == "Dalia" and Fd.ui.rows[2].answer.name == "Corwin" and Fd.ui.rows[2]:IsShown(), "a second answer goes on top")
pingsBefore = #W.pings
W.click(EnchSellerHelperFind1)
check(W.units.target == nil and #W.pings == pingsBefore and W.marks.Dalia == nil, "Dalia is not near: no target, nobody pinged or starred")
check(Fd.ui.rows[1].why:GetText():find("Not in sight", 1, true) and lastChat("Dalia is not in sight") ~= nil, "the row and chat say she is not in sight")
check(EnchSellerHelperFind1:GetText() == "Find" and EnchSellerHelperFind2:GetText() == "Re-ping", "(0.30.0) her button stays Find; Corwin's, a row down, is still Re-ping")
whisperIn("ok coming", "Corwin-Forever")
check(#Fd.list == 2 and Fd.ui.rows[1].answer.name == "Corwin" and Fd.ui.rows[1].said:GetText() == '"ok coming"', "Corwin again: back on top with his newest line, not twice")
check(EnchSellerHelperFind1:GetAttribute("macrotext"):find("/targetexact Corwin", 1, true) and EnchSellerHelperFind2:GetAttribute("macrotext"):find("/targetexact Dalia", 1, true), "each row's Find follows its person")

W.press(function() ESH.send(ESH.LIST, "TRADE") end)
whisperIn("need boots ench", "Erin-Forever")
check(Fd.ui.rows[1].answer.name == "Erin" and Fd.ui.rows[1].why:GetText():find("answered your Trade post", 1, true), "anyone whispering soon after a Trade post answers it")
W.now = W.now + 11 * 60
whisperIn("hey", "Gale-Forever")
check(Fd.ui.rows[1].answer.name == "Erin" and #Fd.list == 3, "11 minutes after the post, not any more")
W.press(function() ESH.send(ESH.LIST, "SAY") end)
whisperIn("me too", "Hal-Forever")
whisperIn("and me", "Ivo-Forever")
check(#Fd.list == 4 and Fd.ui.rows[1].answer.name == "Ivo" and Fd.ui.rows[4].answer.name == "Corwin" and Fd.ui.rows[1].why:GetText():find("your /say post", 1, true), "four at most: the oldest (Dalia) goes")
W.click(EnchSellerHelperFindDismiss1)
check(#Fd.list == 3 and Fd.ui.rows[1].answer.name == "Hal" and not Fd.ui.rows[4]:IsShown(), "x takes one off")

-- (0.71.0) Find's whisper: not to someone out of sight, not twice within Find.OMW_MINUTES, the tick and the line
do
	local n = #W.sent
	whisperIn("where are you?", "Nobodynear-Forever")
	W.units.target = nil
	W.click(EnchSellerHelperFind1)
	check(Fd.ui.rows[1].answer.name == "Nobodynear" and not Fd.ui.rows[1].answer.found and #W.sent == n, "(0.71.0) someone not in sight is not whispered")
	W.click(EnchSellerHelperFindDismiss1)
	check(Fd.omw["corwin"] ~= nil, "(0.71.0) who was told is kept")
	check(Fd.onMyWay({ key = "corwin", name = "Corwin" }) == false and #W.sent == n, "(0.71.0) someone told already who answers again is not told twice")
	S.open()
	check(ESH.db.findOmw == true and ESH.db.findOmwLine == "On my way to you!", "(0.71.0) on to start with, with the owner's line")
	W.click(EnchSellerHelperSettingsFindOmw)
	check(ESH.db.findOmw == false and Fd.onMyWay({ key = "zed", name = "Zed" }) == false and #W.sent == n, "(0.71.0) unticked: Find whispers nobody")
	W.click(EnchSellerHelperSettingsFindOmw)
	check(ESH.db.findOmw == true, "(0.71.0) ticked again")
	check(EnchSellerHelperOptionsFindOmw ~= nil and EnchSellerHelperOptionsFindOmwLine ~= nil and EnchSellerHelperSettingsFindOmwLine ~= nil, "(0.71.0) the tick and its line are in both options places")
	ESH.db.findOmwLine = "  "
	check(Fd.onMyWay({ key = "zed", name = "Zed" }) == false and #W.sent == n, "(0.71.0) an empty line sends nothing")
	ESH.db.findOmwLine = "On my way to you!"
	S.close()
end

-- (0.72.0) a party invite from someone you whispered: declined, then one Find click tells them and pings
do
	local function invite(who) W.fire("PARTY_INVITE_REQUEST", who, false, false, true, true, false, false, nil, false) end
	local n, d, pings = #W.sent, W.declined, #W.pings
	invite("Stranger-Forever")
	check(W.declined == d and #W.sent == n and Fd.ui.rows[1].answer.name ~= "Stranger", "(0.72.0) an invite from someone you never whispered is left alone")
	check(Fd.whispered("corwin") == true, "(0.72.0) Corwin was whispered")
	invite("Corwin-Forever")
	check(W.declined == d + 1 and W.popupsHidden[#W.popupsHidden] == "PARTY_INVITE", "(0.72.0) Corwin's invite is declined and its pop-up hidden")
	check(#W.sent == n and #W.pings == pings, "(0.72.0) nothing is whispered or pinged without a click")
	local a = Fd.ui.rows[1].answer
	check(a.name == "Corwin" and a.invite == true and Fd.ui.rows[1].why:GetText():find("invited you: declined", 1, true) and lastChat("Declined Corwin's party invite") ~= nil, "(0.72.0) he goes on top of the answers box, and chat says so")
	W.click(EnchSellerHelperFind1)
	check(#W.sent == n + 1 and lastSent().chatType == "WHISPER" and lastSent().target == "Corwin" and lastSent().msg == "No invite necessary, on my way to you!", "(0.72.0) the Find click whispers him No invite necessary, on my way to you!")
	check(#W.pings == pings + 1 and W.pings[#W.pings].name == "Corwin", "(0.72.0) and pings him")
	W.click(EnchSellerHelperFind1)
	check(#W.sent == n + 1, "(0.72.0) Re-ping does not whisper again")
	S.open()
	check(EnchSellerHelperOptionsFindInvite ~= nil and EnchSellerHelperOptionsFindInviteLine ~= nil and EnchSellerHelperSettingsFindInviteLine ~= nil, "(0.72.0) the tick and its line are in both options places")
	W.click(EnchSellerHelperSettingsFindInvite)
	invite("Corwin-Forever")
	check(ESH.db.findInvite == false and W.declined == d + 1, "(0.72.0) unticked: invites are left alone")
	W.click(EnchSellerHelperSettingsFindInvite)
	ESH.paused = true
	invite("Corwin-Forever")
	ESH.paused = false
	check(ESH.db.findInvite == true and W.declined == d + 1, "(0.72.0) paused: invites are left alone")
	S.close()
	table.insert(Fd.list, table.remove(Fd.list, 1)) -- Corwin back to the bottom, where the checks below expect him
	Fd.layout()
end

S.open()
W.click(EnchSellerHelperSettingsFindMark)
check(ESH.db.findMark == false and not EnchSellerHelperFind1:GetAttribute("macrotext"):find("/tm", 1, true), "Find also puts a star: unticked, no star")
W.click(EnchSellerHelperSettingsFindMark)
check(ESH.db.findMark == true and EnchSellerHelperFind1:GetAttribute("macrotext"):find("/tm [@target,exists] !1", 1, true), "ticked again")
W.click(EnchSellerHelperSettingsFindPopup)
whisperIn("hello again", "Dalia-Forever")
check(ESH.db.findPopup == false and #Fd.list == 3 and Fd.ui.rows[1].answer.name == "Hal", "Pop up when someone answers: unticked, nothing pops up")
W.click(EnchSellerHelperSettingsFindPopup)
check(ESH.db.findPopup == true, "ticked again")
S.close()

local violationsBefore = #W.violations
W.press(function() ESH.Whisper.whisper("Jory", ESH.LIST) end)
W.combat = true
whisperIn("can you do bracers?", "Jory-Forever")
check(#W.violations == violationsBefore and Fd.ui.rows[1].answer.name == "Hal" and lastChat("Jory answered your whisper") ~= nil, "in combat the box is locked: Jory is said in chat, the box waits")
W.click(EnchSellerHelperFindClose)
check(Fd.frame:IsShown() and #W.violations == violationsBefore and lastChat("closes when combat ends") ~= nil, "closing waits for the end of combat too")
W.units.nameplate6 = { name = "Hal", player = true, faction = "Alliance", class = "ROGUE", level = 31 }
W.click(EnchSellerHelperFind1)
check(W.units.target ~= nil and W.units.target.name == "Hal" and #W.violations == violationsBefore, "Find still works in combat (a secure button)")
W.combat = false
W.fire("PLAYER_REGEN_ENABLED")
check(Fd.frame:IsShown() and Fd.ui.rows[1].answer.name == "Jory" and EnchSellerHelperFind1:GetAttribute("macrotext"):find("/targetexact Jory", 1, true), "out of combat: Jory on top, the box stays open (a new answer beats the close)")
W.click(EnchSellerHelperFindClose)
check(not Fd.frame:IsShown(), "x closes it")
W.slash("find")
check(Fd.frame:IsShown() and #Fd.list == 4, "/esh find opens it again, with the answers kept")
W.slash("find")
check(not Fd.frame:IsShown(), "and closes it")
-- (0.31.0) the whisper list's Ping button
W.units.nameplate7 = { name = "Tessa", player = true, faction = "Alliance", class = "MAGE", level = 12 }
W.fire("NAME_PLATE_UNIT_ADDED", "nameplate7")
ESH.Whisper.open(ESH.LIST)
local pingRow
for _, row in ipairs(ESH.Whisper.ui.rows) do if row.person and row.person.name == "Tessa" then pingRow = row end end
check(pingRow ~= nil and pingRow.ping:IsVisible() and pingRow.ping:GetText() == "Ping", "(0.31.0) each name on the whisper list has a Ping button")
local sentT, pingsT = #W.sent, #W.pings
W.click(pingRow.ping)
check(#W.sent == sentT and ESH.Whisper.checked("tessa") == nil, "(0.31.0) Ping whispers nobody and puts no check beside them")
check(Fd.frame:IsShown() and Fd.ui.rows[1].answer.name == "Tessa" and Fd.ui.rows[1].why:GetText():find("added to test the ping", 1, true) and Fd.ui.rows[1].said:GetText() == "", "(0.31.0) it puts them on top of the answers box, as a test")
check(#W.pings == pingsT and EnchSellerHelperFind1:GetText() == "Find", "(0.31.0) nothing is pinged yet: that takes the Find click")
W.click(EnchSellerHelperFind1)
check(#W.pings == pingsT + 1 and W.pings[#W.pings].name == "Tessa" and Fd.ui.rows[1].why:GetText():find("Found: targeted and pinged", 1, true) and #W.sent == sentT, "(0.31.0) Find there targets and pings them, still with no whisper")
Fd.close()
-- (0.31.1) someone with a surname
W.units.nameplate8 = { name = "Pub", realm = "Axe", player = true, faction = "Alliance", class = "WARRIOR", level = 25 }
W.fire("NAME_PLATE_UNIT_ADDED", "nameplate8")
check(ESH.Nearby.people["pub-axe"] ~= nil and ESH.Nearby.people["pub-axe"].name == "Pub-Axe", "(0.31.1) (Pub Axe, name and surname, is kept as Pub-Axe)")
Fd.test(ESH.Nearby.people["pub-axe"])
check(EnchSellerHelperFind1:GetAttribute("macrotext") == "/cleartarget\n/targetexact Pub Axe\n/targetexact [noexists] Pub-Axe\n/targetexact [noexists] Pub\n/tm [@target,exists] !1\n/ping [@target,exists] 3",
	"(0.31.1) Find tries a surnamed name as 'Pub Axe', then 'Pub-Axe', then 'Pub', each only while nothing is targeted")
pingsT = #W.pings
W.click(EnchSellerHelperFind1)
check(W.units.target == W.units.nameplate8 and #W.pings == pingsT + 1 and Fd.ui.rows[1].why:GetText():find("Found: targeted and pinged", 1, true), "(0.31.1) and finds them: targeted, pinged once, the row says found")
Fd.close()
check(#W.violations == violationsBefore, "nothing done to a locked frame in combat")

print("== a line per button, and a place per enchant (0.17.0)")
do
	local A, B, C = "[A]", "[B]", "[C]"
	check(ESH.fill("WTS {enchant1} 2g, {enchant2} 3g", { A, B }) == "WTS [A] 2g, [B] 3g", "{enchant1}, {enchant2}: the first and second enchant, words between them")
	check(ESH.fill("{Enchant2} then {ENCHANT1}", { A, B }) == "[B] then [A]", "in any order, in any letter case")
	check(ESH.fill("{enchant1} 2g, and {enchant}", { A, B, C }) == "[A] 2g, and [B] / [C]", "{enchant} is the rest, a / between them")
	check(ESH.fill("{enchant} - your mats", { A, B }) == "[A] / [B] - your mats", "{enchant} alone: all of them, as before")
	check(ESH.fill("your mats", { A, B }) == "[A] / [B] your mats", "no place at all: in front, as before")
	check(ESH.fill("{enchant1} for 2g", A) == "[A] for 2g", "one enchant: {enchant1} is it")
	local out, why, left = ESH.fill("{enchant1} 2g, {enchant2} 3g", { A, B, C })
	check(out == "[A] 2g, [B] 3g" and left == 1, "(0.19.0) an enchant with no place is left out, and counted")
	check(select(3, ESH.fill("{enchant1}, the rest {enchant}", { A, B, C })) == 0, "with {enchant} for the rest, none is")
	out, why = ESH.fill("{enchant1} 2g, {enchant3} 3g", { A, B })
	check(out == nil and why:find("the line has {enchant3}, but 2 enchants are ticked", 1, true), "a number with no enchant: not sent, and why")
	out, why = ESH.fill("{enchant1} 2g, {enchant2} 3g", A)
	check(out == nil and why:find("this is one enchant", 1, true), "one enchant in a line made for two: not sent, and why")

	W.slash("")
	if not win.isShown() then W.slash("") end
	local ui, L = win.ui, win.ui.lines
	ESH.Enchants.untickAll()
	W.type(ui.edit, "WTS {enchant} - PST")
	check(L.ALL and L.SAY and L.YELL and L.TRADE and L.WHISPER and L.ALL.edit == EnchSellerHelperMessageEdit and L.SAY.edit == EnchSellerHelperMessageEditSay,
		"the lines: All, then Say, Yell, Trade and Whisper")
	check(ui.useAll and not ui.useAll:GetChecked() and ESH.db.useAll == false, "All's tick box, unticked to start with")
	check(L.SAY.hint:IsShown() and L.TRADE.hint:IsShown() and not L.ALL.hint:IsShown(), "an empty line says it sends the All line")
	W.type(L.SAY.edit, "  Say: {enchant1} 5g, {enchant2} 3g  ")
	check(ESH.db.kindMessages.SAY == "Say: {enchant1} 5g, {enchant2} 3g" and not L.SAY.hint:IsShown(), "Enter keeps Say's line (trimmed)")
	local BOOTS2, BRACER2 = W.spellLink(7867, "Enchant Boots - Minor Agility"), W.spellLink(7418, "Enchant Bracer - Minor Health")
	W.click(rowFor(7867).tick)
	W.click(rowFor(7418).tick)
	check(rowFor(7867).order:IsShown() and rowFor(7867).order:GetText() == "1" and rowFor(7418).order:GetText() == "2", "each ticked enchant shows its number on its icon")
	check(not rowFor(13935).order:IsShown(), "an unticked one none")
	check(L.SAY.len:GetText() == ("%d/255"):format(#("Say: " .. BOOTS2 .. " 5g, " .. BRACER2 .. " 3g")), "right of each line: its length as it goes out now")
	W.sent = {}
	W.click(EnchSellerHelperListSay)
	check(#W.sent == 1 and lastSent().msg == "Say: " .. BOOTS2 .. " 5g, " .. BRACER2 .. " 3g", "the bar's Say sends Say's line, each enchant in its place")
	W.click(EnchSellerHelperListYell)
	check(#W.sent == 2 and lastSent().chatType == "YELL" and lastSent().msg == "WTS " .. BOOTS2 .. " / " .. BRACER2 .. " - PST", "Yell's line is empty: Yell sends the All line")
	W.chat = {}
	W.click(rowFor(13935).send.SAY)
	check(#W.sent == 2 and lastChat("Not sent: the line has {enchant2}, but this is one enchant") ~= nil, "a row's Say with a line made for two: not sent, and it says why")
	W.click(rowFor(13935).tick)
	check(not L.SAY.len:GetText():find("will not send", 1, true) and not ui.tickCount:GetText():find("will not send", 1, true), "(0.19.0) three ticked for Say's two places: it still sends")
	L.SAY.edit:SetFocus()
	check(ui.preview:GetText():find("Say, ticked list (", 1, true) == 1 and ui.preview:GetText():find("(leaves out 1 of the ticked)", 1, true), "click into it: the preview says one is left out")
	W.sent = {}
	W.run(3) -- past the double-click guard: the same line went to Say a moment ago
	W.click(EnchSellerHelperListSay)
	check(#W.sent == 1 and lastSent().msg == "Say: " .. BOOTS2 .. " 5g, " .. BRACER2 .. " 3g", "and Say sends the first two")
	L.SAY.edit:ClearFocus()
	W.click(rowFor(13935).tick)

	W.click(ui.useAll)
	check(ESH.db.useAll == true and ui.useAll:GetChecked(), "tick All: kept")
	W.click(EnchSellerHelperListSay)
	check(lastSent().chatType == "SAY" and lastSent().msg == "WTS " .. BOOTS2 .. " / " .. BRACER2 .. " - PST", "every button now sends the All line, Say too")
	check(L.SAY.len:GetText() == "" and ui.preview:GetText():find("Every button, ticked list (", 1, true) == 1, "the other lines are not counted; the preview says every button")
	W.click(ui.useAll)
	check(ESH.db.useAll == false and ESH.buildMessage(ESH.LIST, "SAY"):find("^Say: "), "untick it: each button's own line again")

	W.type(L.WHISPER.edit, "Hi! {enchant1} and {enchant2}, your mats")
	W.sent = {}
	W.press(function() wh.whisper("Zeltan", ESH.LIST) end)
	check(#W.sent == 1 and lastSent().chatType == "WHISPER" and lastSent().msg == "Hi! " .. BOOTS2 .. " and " .. BRACER2 .. ", your mats", "a whisper sends Whisper's line")
	ESH.char.whispered.zeltan = nil

	ESH.setTemplate(7867, "Boots! {enchant} 1g")
	W.click(EnchSellerHelperUntickButton)
	W.click(rowFor(7867).send.SAY)
	check(lastSent().msg == "Boots! " .. BOOTS2 .. " 1g", "an enchant's own message still comes first, for every button")
	ESH.setTemplate(7867, nil)

	L.SAY.edit:SetFocus()
	L.SAY.edit:SetText("changed my mind")
	W.press(function() L.SAY.edit._scripts.OnEscapePressed(L.SAY.edit) end)
	check(L.SAY.edit:GetText() == ESH.db.kindMessages.SAY, "Escape puts back what was kept")
	for _, kind in ipairs(ESH.LINE_KINDS) do W.type(L[kind].edit, "") end
	check(next(ESH.db.kindMessages) == nil and L.SAY.hint:IsShown(), "an emptied line is forgotten: it sends the All line again")
end

print("== 1, 2, 3: put {enchant1} ... in a line (0.18.0)")
do
	if not win.isShown() then W.slash("") end
	local L = win.ui.lines
	check(EnchSellerHelperSlotSay1 and EnchSellerHelperSlotSay3 and EnchSellerHelperSlotAll2 and EnchSellerHelperSlotWhisper1, "every line has its 1, 2 and 3")
	local trade = L.TRADE.edit
	W.click(EnchSellerHelperSlotTrade1)
	check(trade:GetText() == "{enchant1}" and trade:HasFocus() and ESH.db.kindMessages.TRADE == "{enchant1}", "1 on an empty line: {enchant1}, kept at once, the cursor left in it")
	W.keys(trade, " 5g")
	check(ESH.db.kindMessages.TRADE == "{enchant1} 5g", "typing is kept as you type")
	W.click(EnchSellerHelperSlotTrade2)
	check(trade:GetText() == "{enchant1} 5g {enchant2}", "2: {enchant2} where the cursor is, a space before it")
	trade:ClearFocus()
	trade:SetFocus()
	trade:SetText("WTS, your mats")
	trade:SetCursorPosition(3)
	W.click(EnchSellerHelperSlotTrade3)
	check(trade:GetText() == "WTS {enchant3}, your mats" and ESH.db.kindMessages.TRADE == "WTS {enchant3}, your mats", "in the middle: a space after the word, none before the comma")
	trade:SetCursorPosition(0)
	W.click(EnchSellerHelperSlotTrade1)
	check(trade:GetText() == "{enchant1} WTS {enchant3}, your mats", "at the start: a space after it")

	-- what the line shows is what goes out, Enter or not
	trade:SetText("")
	trade:ClearFocus()
	check(ESH.db.kindMessages.TRADE == nil, "emptied and clicked away from: forgotten")
	W.keys(trade, "Trade: ")
	W.click(EnchSellerHelperSlotTrade1)
	W.keys(trade, " and ")
	W.click(EnchSellerHelperSlotTrade2)
	W.click(rowFor(7867).tick)
	W.click(rowFor(7418).tick)
	W.sent = {}
	W.channels = W.channels or {}
	local BOOTS3, BRACER3 = W.spellLink(7867, "Enchant Boots - Minor Agility"), W.spellLink(7418, "Enchant Bracer - Minor Health")
	check(trade:HasFocus() and ESH.buildMessage(ESH.LIST, "TRADE") == "Trade: " .. BOOTS3 .. " and " .. BRACER3, "no Enter: the bar's Trade would send the line as it shows")
	W.press(function() trade._scripts.OnEscapePressed(trade) end)
	check(trade:GetText() == "" and ESH.db.kindMessages.TRADE == nil and not trade:HasFocus(), "Escape puts back what was there when you clicked in (empty here)")
	W.click(EnchSellerHelperUntickButton)

	-- (0.19.0) All: a place for every ticked enchant
	check(EnchSellerHelperSlotTradeAll and EnchSellerHelperSlotWhisperAll and EnchSellerHelperSlotAllAll, "every line has an All beside its 1, 2, 3")
	trade:SetText("")
	trade:ClearFocus()
	W.click(EnchSellerHelperSlotTradeAll)
	check(trade:GetText() == "{enchant}", "nothing ticked: {enchant}")
	trade:SetText("")
	for _, id in ipairs({ 7867, 7418, 13935 }) do W.click(rowFor(id).tick) end
	W.keys(trade, "WTS")
	W.click(EnchSellerHelperSlotTradeAll)
	check(trade:GetText() == "WTS {enchant}" and ESH.db.kindMessages.TRADE == trade:GetText(), "(0.44.0) three ticked: still one {enchant} at the cursor, kept")
	check(ESH.buildMessage(ESH.LIST, "TRADE") == "WTS " .. table.concat(ESH.tickedLinks(), " / "), "{enchant} holds all three ticked enchants")
	trade:SetText("")
	trade:ClearFocus()
	W.click(EnchSellerHelperUntickButton)
end

print("== class whispers (0.20.0)")
do
	local Cl = ESH.Classes
	if not win.isShown() then W.slash("") end
	ESH.Enchants.untickAll()
	ESH.char.whispered = {}
	W.type(win.ui.edit, "WTS {enchant} - PST")
	local list = Cl.list()
	check(#list == 13 and list[2].file == "PALADIN" and list[9].file == "WARLOCK" and Cl.name("DEMONHUNTER") == "Demon Hunter", "the classes are the game's own list")
	check(not EnchSellerHelperListWhisper:IsEnabled(), "nothing ticked, no class whispers: the bar's Whisper is off")
	W.click(EnchSellerHelperClassesButton)
	check(Cl.frame:IsShown() and Cl.selected == "WARRIOR", "Classes opens the window, on the first class")
	W.slash("classes")
	check(not Cl.frame:IsShown(), "/esh classes closes it")
	W.slash("classes")

	W.click(EnchSellerHelperClassPALADIN)
	check(Cl.selected == "PALADIN" and Cl.ui.name:GetText() == "Paladin" and EnchSellerHelperClassPALADIN.sel:IsShown(), "a click on Paladin picks it")
	W.chat = {}
	W.click(EnchSellerHelperClassUseTicked)
	check(lastChat("Tick the enchants for Paladin in the main window first") ~= nil and ESH.db.classWhispers.PALADIN == nil, "Use ticked with nothing ticked: it says what to do")
	W.click(rowFor(7867).tick)
	W.click(rowFor(7418).tick)
	W.click(EnchSellerHelperClassUseTicked)
	local set = ESH.db.classWhispers.PALADIN
	check(set and set.on and set.enchants[1] == 7867 and set.enchants[2] == 7418 and #set.enchants == 2, "Use ticked: the ticked enchants, in order, and it is on")
	check(Cl.ui.enchants[1]:IsShown() and Cl.ui.enchants[1].text:GetText():find("^Enchant Boots %- Minor Agility") and not Cl.ui.enchants[3]:IsShown(), "listed under it, numbered")
	check(EnchSellerHelperClassPALADIN.check:IsShown() and not EnchSellerHelperClassMAGE.check:IsShown(), "Paladin has a check in the list")
	W.keys(EnchSellerHelperClassMessage, "Light be with you! ")
	W.click(EnchSellerHelperClassSlotAll)
	check(set.message == "Light be with you! {enchant}", "the message, kept as typed; All puts {enchant}, which holds all its enchants")
	W.keys(EnchSellerHelperClassMessage, ", your mats")
	EnchSellerHelperClassMessage:ClearFocus()
	local BOOTS4, BRACER4 = W.spellLink(7867, "Enchant Boots - Minor Agility"), W.spellLink(7418, "Enchant Bracer - Minor Health")
	local PAL = "Light be with you! " .. BOOTS4 .. " / " .. BRACER4 .. ", your mats"
	check(ESH.buildMessage("class:PALADIN") == PAL and Cl.ui.preview:GetText():find(PAL, 1, true), "the line, and the window shows it")
	W.click(EnchSellerHelperUntickButton)
	check(EnchSellerHelperListWhisper:IsEnabled(), "with a class whisper on, the bar's Whisper works with nothing ticked")

	-- a warlock: its own enchant, no message of its own (the Whisper line)
	W.click(EnchSellerHelperClassWARLOCK)
	check(EnchSellerHelperClassMessage:GetText() == "" and Cl.ui.hint:IsShown(), "another class: its own, empty, message")
	W.click(rowFor(13935).tick)
	W.click(EnchSellerHelperClassUseTicked)
	W.click(EnchSellerHelperUntickButton)
	local AGI = W.spellLink(13935, "Enchant Boots - Agility")
	check(ESH.buildMessage("class:WARLOCK") == "WTS " .. AGI .. " - PST", "no message: the Whisper line, with the class's enchant")

	N.see("Lightbringer", nil, "near", { class = "PALADIN" })
	N.see("Shadowbolt", nil, "near", { class = "WARLOCK" })
	N.see("Frostbolt", nil, "near", { class = "MAGE" })
	W.click(EnchSellerHelperListWhisper)
	check(wh.isOpen() and wh.recipeID == ESH.LIST and wh.ui.enchant.text:GetText():find("Paladin, Warlock: their own", 1, true), "the whisper list says which classes get their own")
	W.sent, W.chat = {}, {}
	W.press(function() wh.whisper("Lightbringer") end)
	check(#W.sent == 1 and lastSent().target == "Lightbringer" and lastSent().msg == PAL, "a Paladin is whispered the Paladin line")
	check(ESH.char.whispered.lightbringer and ESH.char.whispered.lightbringer.enchant == "your Paladin whisper", "and checked: \"your Paladin whisper\"")
	W.press(function() wh.whisper("Shadowbolt") end)
	check(#W.sent == 2 and lastSent().msg == "WTS " .. AGI .. " - PST", "a Warlock the Warlock line")
	W.press(function() wh.whisper("Frostbolt") end)
	check(#W.sent == 2 and lastChat("nothing is ticked") ~= nil and lastChat("their class has no class whisper") ~= nil, "a Mage, nothing ticked: not sent, and it says why")
	W.press(function() wh.whisper("Lightbringer") end)
	check(#W.sent == 2 and wh.askFrame:IsShown() and wh.askFrame.text:GetText():find("your Paladin whisper", 1, true), "the Paladin again: the box asks first")
	W.run(3)
	W.click(EnchSellerHelperAskAgain)
	check(#W.sent == 3 and lastSent().msg == PAL, "Whisper again sends the Paladin line")
	W.press(function() wh.whisper("Lightbringer", 13935, true) end)
	check(#W.sent == 4 and lastSent().msg == ESH.buildMessage(13935, "WHISPER"), "one enchant picked (a row's Whisper): that enchant, not the class's")

	W.units.target = { name = "Felbinder", player = true, faction = "Alliance", class = "WARLOCK" }
	W.macro("ESH Whisper")
	check(#W.sent == 5 and lastSent().target == "Felbinder" and lastSent().msg == "WTS " .. AGI .. " - PST", "the Whisper target macro on a Warlock: the Warlock line")
	W.units.target = nil

	W.click(EnchSellerHelperClassPALADIN)
	set.message = "Light be with you! {enchant1} / {enchant2}, your mats" -- (0.44.0: All puts {enchant}; numbers typed)
	W.click(EnchSellerHelperClassRemove1)
	check(#set.enchants == 1 and set.enchants[1] == 7418, "x takes an enchant off; the next moves up")
	check(Cl.ui.preview:GetText():find("the message has {enchant2}, but Paladin has 1 enchant: add more with Use ticked", 1, true)
		and ESH.buildMessage("class:PALADIN") == nil, "its message still has {enchant2}: it says so, in the class's words, and is not sent")
	EnchSellerHelperClassMessage:SetFocus()
	EnchSellerHelperClassMessage:SetText("")
	W.keys(EnchSellerHelperClassMessage, "{enchant1} for Paladins")
	EnchSellerHelperClassMessage:ClearFocus()
	W.click(Cl.ui.on)
	check(set.on == false and Cl.whisperFor("PALADIN") == nil and Cl.ui.preview:GetText():find("(off", 1, true), "untick it: Paladins get the ticked list again")

	ESH.db.classWhispers, ESH.char.whispered = {}, {}
	for _, k in ipairs({ "lightbringer", "shadowbolt", "frostbolt", "felbinder" }) do N.people[k] = nil end
	Cl.close()
	wh.close()
end

print("== Cast an enchant from the window (0.21.0)")
do
	if not win.isShown() then W.slash("") end
	local row = rowFor(7867)
	check(row.cast:IsShown() and row.cast:GetText() == "Cast", "every enchant row has Cast")
	check(not win.ui.rows[1].cast:IsShown(), "slot headings have none")
	W.tooltipLines = {}
	row.cast._scripts.OnEnter(row.cast)
	check(table.concat(W.tooltipLines, "|"):find("\"Will not be traded\" slot", 1, true), "its tooltip says where to click next")

	-- Enchanting open (an empty list, so nothing is read over)
	W.trade = { prof = { professionID = 333, professionName = "Enchanting", skillLevel = 150, maxSkillLevel = 225 }, recipes = {} }
	W.fire("TRADE_SKILL_SHOW")
	W.crafted, W.targeting, W.chat = {}, nil, {}
	W.click(row.cast)
	check(#W.crafted == 1 and W.crafted[1].id == 7867 and W.crafted[1].n == 1 and W.crafted[1].hw, "Cast asks the game to cast it (CraftRecipe, once), from the click")
	check(SpellIsTargeting(), "the cursor waits for the item")
	W.run(1)
	check(lastChat("did not start") == nil, "and nothing more is said")
	SpellStopTargeting()
	W.run(1)
	check(W.closedTrade == nil, "the cursor let go: a window you opened yourself stays open")
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")
end

print("== Cast opens Enchanting for you, and closes it again (0.22.0)")
do
	local ENCH = { prof = { professionID = 333, professionName = "Enchanting", skillLevel = 150, maxSkillLevel = 225 }, recipes = {} }
	local function opens() -- the game opens the window (the list built a moment later)
		W.trade = ENCH
		W.fire("TRADE_SKILL_SHOW")
		W.fire("TRADE_SKILL_LIST_UPDATE")
	end
	W.crafted, W.targeting, W.chat, W.openedTrade, W.closedTrade = {}, nil, {}, nil, nil
	W.click(rowFor(7867).cast)
	check(W.openedTrade == 333 and #W.crafted == 0, "closed: Cast opens Enchanting first, and does not cast yet")
	opens()
	check(#W.crafted == 1 and W.crafted[1].id == 7867 and SpellIsTargeting(), "open and its list built: it casts, and the cursor waits for the item")
	W.run(1)
	check(lastChat("did not start") == nil and lastChat("Cast again") == nil and W.closedTrade == nil, "nothing said, and the window stays while the cursor waits")
	W.targeting = nil
	W.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-GUID", 7867)
	W.castingSpell = "Enchant Boots - Minor Agility"
	W.run(2)
	check(W.closedTrade == nil, "the item clicked, the cast bar going: still open")
	W.castingSpell = nil
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-GUID", 7867)
	W.run(0.2)
	check(W.closedTrade == 1 and W.trade == nil and not ESH.Enchants.windowOpen(), "the enchant on: the window Cast opened is closed again")

	-- the cursor let go (right-click, Escape) without an item
	W.chat = {}
	W.click(rowFor(7867).cast)
	opens()
	check(#W.crafted == 2 and SpellIsTargeting(), "again: opened, and cast")
	SpellStopTargeting()
	W.run(1)
	check(W.closedTrade == 2, "the cursor let go: closed again")
	check(lastChat("did not start") == nil, "and nothing said")

	-- the list still being rebuilt: it waits for it
	W.sourceChanging = true
	W.click(rowFor(7867).cast)
	opens()
	check(#W.crafted == 2, "the list still being built: it waits")
	W.sourceChanging = false
	W.run(0.2)
	check(#W.crafted == 3 and SpellIsTargeting(), "then casts")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-GUID", 7867)
	SpellStopTargeting()
	W.run(0.2)
	check(W.closedTrade == 3, "and closes it after")

	-- the game wanted a click of its own for the cast that waited
	W.craftNeedsClick, W.chat = true, {}
	W.click(rowFor(7867).cast)
	opens()
	check(#W.crafted == 4 and not SpellIsTargeting(), "the game ignores the cast that waited (it was not a click)")
	W.run(1)
	check(lastChat("Enchanting is open now: click Cast again for Enchant Boots - Minor Agility") ~= nil, "it asks for one more click")
	check(ESH.Enchants.windowOpen() and W.closedTrade == 3, "and leaves the window open for it")
	W.chat = {}
	W.click(rowFor(7867).cast)
	check(#W.crafted == 5 and W.crafted[5].hw and SpellIsTargeting(), "that click casts it")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-GUID", 7867)
	SpellStopTargeting()
	W.run(0.2)
	check(W.closedTrade == 4, "and the window Cast opened is still closed after")
	W.craftNeedsClick = nil

	-- the window never opens
	W.chat = {}
	W.click(rowFor(7867).cast)
	W.run(6)
	check(#W.crafted == 5 and lastChat("Enchanting did not open, so Enchant Boots - Minor Agility was not cast") ~= nil, "Enchanting never opened: nothing cast, and it says so")
	opens()
	check(#W.crafted == 5, "opening it later does not cast out of the blue")
	W.run(1)
	check(W.closedTrade == 4 and ESH.Enchants.windowOpen(), "and it is yours: left open")

	-- open, nothing happens: the game said no (materials, say)
	W.craftNeedsClick, W.chat = true, {}
	W.hw = false
	ESH.Enchants.cast(7867)
	W.run(1)
	check(lastChat("Enchant Boots - Minor Agility did not start (the game says why in red") ~= nil, "open, and nothing started: it says the game will have said why")
	W.craftNeedsClick = nil
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")

	-- you close the window while Cast waits for it
	W.chat = {}
	local n = #W.crafted
	W.click(rowFor(7867).cast)
	W.sourceChanging = true
	W.trade = ENCH
	W.fire("TRADE_SKILL_SHOW")
	W.run(0.2)
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")
	W.sourceChanging = false
	W.run(6)
	check(#W.crafted == n and lastChat("did not open") == nil, "closed before it was ready: the cast is dropped, quietly")

	W.combat, W.chat = true, {}
	local n = #W.crafted
	W.click(rowFor(7867).cast)
	check(#W.crafted == n and lastChat("Not in combat") ~= nil, "in combat: not asked, and it says so")
	W.combat = false
end

print("== a trade checks them off the whisper list (0.23.0)")
do
	W.now = W.now + 3 * 3600 -- earlier posts and checks are long gone
	ESH.Whisper.prune()
	if not win.isShown() then W.slash("") end
	ESH.Enchants.untickAll()
	ESH.Enchants.tick(7867, true)
	wh.open(ESH.LIST)
	W.chat = {}
	W.units.NPC = { name = "Thessa", player = true, faction = "Alliance", class = "PRIEST", level = 33 }
	W.fire("TRADE_SHOW")
	local rec = wh.checked("thessa")
	check(rec and rec.traded and rec.n == 0, "Thessa opens a trade with you: she gets a check (traded, never whispered)")
	check(lastChat("Thessa is checked off the whisper list (you are trading with them)") ~= nil, "and it says so")
	wh.refresh()
	local row = personRow("Thessa")
	check(row and row.check:IsShown() and row.info:GetText():find("^traded "), "she is on the list (from the trade), checked: \"traded ...\"")
	check(row.levelText:GetText() == "33", "with her level")
	W.tooltipLines = {}
	row._scripts.OnEnter(row)
	check(table.concat(W.tooltipLines, "|"):find("Traded with them", 1, true) ~= nil, "her tooltip says you traded")
	local n = #W.sent
	W.click(row)
	check(#W.sent == n and wh.askFrame:IsShown() and wh.askFrame.text:GetText():find("You already traded with |cffffd100Thessa|r", 1, true), "a click on her asks first, and nothing is sent")
	check(lastChat("You already traded with Thessa") ~= nil, "and says why in chat")
	wh.askFrame.cancel:Click()
	W.chat = {}
	W.fire("TRADE_SHOW")
	check(lastChat("checked off") == nil, "a second trade: the check is renewed, nothing said")

	-- someone you whispered, then traded with
	W.units.nameplate6 = { name = "Orrin", player = true, faction = "Alliance", class = "ROGUE", level = 40 }
	W.fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
	W.press(function() wh.whisper("Orrin", ESH.LIST) end)
	check(wh.checked("orrin") and wh.checked("orrin").n == 1, "(Orrin is whispered)")
	W.units.NPC = W.units.nameplate6
	W.chat = {}
	W.fire("TRADE_SHOW")
	rec = wh.checked("orrin")
	check(rec.traded and rec.n == 1 and rec.enchant ~= nil, "Orrin trades with you: marked traded, his whisper count and enchant kept")
	check(lastChat("checked off") == nil, "nothing said (he had a check)")
	check(wh.what(rec, "Orrin"):find("traded with Orrin .* %(whispered 1 time before%)") ~= nil, "the box would say both")

	-- the answers box: a trade alone is no offer
	local Fd = ESH.Find
	local function listed(key) for _, a in ipairs(Fd.list) do if a.key == key then return true end end end
	local wasOpen = ESH.Window.frame:IsShown()
	ESH.Window.hide() -- (0.32.0) with the main window open every whisper counts
	W.fire("CHAT_MSG_WHISPER", "thanks!", "Thessa-Forever", "", "", "Thessa-Forever", "", 0, 0, "", 0, 1, nil)
	check(not listed("thessa"), "Thessa whispers after the trade: not an answer to an offer (she was never whispered one)")
	if wasOpen then ESH.Window.show() end
	W.fire("CHAT_MSG_WHISPER", "ty", "Orrin-Forever", "", "", "Orrin-Forever", "", 0, 0, "", 0, 1, nil)
	check(Fd.list[1] and Fd.list[1].key == "orrin", "Orrin, who was whispered an offer: still an answer")
	Fd.frame:Hide()

	-- no name: nothing
	W.units.NPC = nil
	W.chat = {}
	W.fire("TRADE_SHOW")
	check(#W.chat == 0, "no trade partner the game names: nothing happens")
	wh.close()
end

print("== a variable for each enchant: {bracer1}, {boots2} ... (0.24.0)")
do
	local E, Cl = ESH.Enchants, ESH.Classes
	local L = function(id) return W.spellLink(id, RECIPES[id].name) end
	if not win.isShown() then W.slash("") end
	ESH.Enchants.untickAll()
	ESH.db.useAll, ESH.db.kindMessages = false, {}
	W.type(win.ui.edit, "WTS {enchant} - PST")
	check(E.var(7745) == "2hweapon1" and E.var(7418) == "bracer1" and E.var(7454) == "cloak1", "every enchant has one: its slot and a number")
	check(E.var(13935) == "boots1" and E.var(7867) == "boots2", "numbered A to Z within the slot (Agility before Minor Agility)")
	check(E.var(25124) == "other1" and E.var(7421) == "other2", "recipes with no slot (oils, rods): other1, other2")
	check(E.byVar("{Boots2}") == 7867 and E.byVar("bracer9") == nil, "and back: the enchant a variable stands for, any case")

	-- learned later: the next number, the others unchanged
	RECIPES[13622] = { name = "Enchant Bracer - Lesser Intellect", isEnchantingRecipe = true }
	W.spellNames[13622] = RECIPES[13622].name
	W.trade = { prof = ENCHANTING, recipes = RECIPES }
	W.fire("TRADE_SKILL_SHOW")
	W.run(3)
	check(E.var(13622) == "bracer2" and E.var(7418) == "bracer1" and E.var(7867) == "boots2", "an enchant learned later gets the next number of its slot; the rest keep theirs (lines keep working)")
	check(ESH.char.enchants[7418].var == "bracer1", "kept with the enchant (saved)")
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")

	-- in a line
	local out, why, left = ESH.fill("Selling {bracer1} and {Boots2}!", {})
	check(out == ("Selling %s and %s!"):format(L(7418), L(7867)), "a line with {bracer1} and {Boots2}: those links, there")
	out, why = ESH.fill("Selling {bracer9}", {})
	check(out == nil and why:find("{bracer9}, which is none of your enchants", 1, true), "a {word} that is no enchant of yours: not sent, and it says why")
	out, why, left = ESH.fill("{boots2} first, then {enchant}", { L(7867), L(7418) })
	check(out == ("%s first, then %s"):format(L(7867), L(7418)) and left == 0, "a ticked enchant named by its variable is not put in again for {enchant}")
	out = ESH.fill("{enchant1} and {cloak1}", { L(7867) })
	check(out == ("%s and %s"):format(L(7867), L(7454)), "with {enchant1}: both")

	-- the main window: Cast at the left, the variable left of Say
	local row = rowFor(7867)
	local tp, tr, trp, tx = row.tick:GetPoint() -- (0.95.0: anchored to Cast, 44 wide, so that it moves up when Cast is hidden)
	local cp, cx = row.cast:GetPoint()
	check(tp == "LEFT" and tr == row.cast and trp == "RIGHT" and tx == 4 and row.cast:GetWidth() == 44 and cp == "LEFT" and cx == 0, "Cast is at the very left of the row, the tick box after it")
	check(row.var:IsShown() and row.var:GetText() == "{boots2}", "the row's variable button: {boots2}")
	check(not win.ui.rows[1].var:IsShown(), "slot headings have none")
	W.tooltipLines = {}
	row.var._scripts.OnEnter(row.var)
	check(table.concat(W.tooltipLines, "|"):find("{boots2} is Enchant Boots - Minor Agility", 1, true) ~= nil, "its tooltip says what it is")

	local say = win.ui.lines.SAY.edit
	say:SetFocus()
	say:SetText("")
	W.keys(say, "Selling ")
	W.click(row.var)
	check(say:GetText() == "Selling {boots2}" and ESH.db.kindMessages.SAY == "Selling {boots2}", "clicked while typing in the Say line: put there, at the cursor, and kept")
	W.keys(say, " and ")
	W.click(rowFor(7418).var)
	check(ESH.db.kindMessages.SAY == "Selling {boots2} and {bracer1}", "another: after it")
	say:ClearFocus()
	W.click(rowFor(7454).var)
	check(ESH.db.kindMessages.SAY == "Selling {boots2} and {bracer1} {cloak1}", "not typing anywhere: into the line last clicked into (Say), with a space")
	ESH.db.useAll = true
	ESH.refresh()
	W.click(rowFor(7454).var)
	check(win.ui.edit:GetText():find("{cloak1}", 1, true) and ESH.db.message:find("{cloak1}", 1, true), "All used for every button: into the All line")
	win.ui.edit:ClearFocus()
	ESH.db.useAll = false
	ESH.refresh()

	-- nothing ticked: a line that names its enchants still goes out from the bar
	ESH.Enchants.untickAll()
	ESH.setLine("SAY", "Selling {boots2} and {bracer1}, pst")
	ESH.refresh()
	check(win.ui.listSend.SAY:IsEnabled() and not win.ui.listSend.YELL:IsEnabled(), "nothing ticked: the bar's Say is on (its line names its enchants), Yell is not")
	W.sent = {}
	W.click(win.ui.listSend.SAY)
	check(#W.sent == 1 and lastSent().msg == ("Selling %s and %s, pst"):format(L(7867), L(7418)) and lastSent().chatType == "SAY", "and sends that line, with both links")
	W.run(3)

	-- an enchant's own message
	win.editMessage(7867)
	check(win.box:IsShown() and win.box.edit:HasFocus(), "(Msg on Boots: its own message, the cursor in it)")
	W.keys(win.box.edit, "Also ")
	W.click(rowFor(13935).var)
	check(win.box.edit:GetText() == "Also {boots1}" and ESH.db.kindMessages.SAY == "Selling {boots2} and {bracer1}, pst", "while typing an own message: the variable goes there, not in a line")
	EnchSellerHelperOwnMessageCancel:Click()

	-- the Classes window: the list on the right
	Cl.open()
	W.click(EnchSellerHelperClassPALADIN)
	check(EnchSellerHelperClassVar1:IsShown() and EnchSellerHelperClassVar1.var:GetText() == "{2hweapon1}" and EnchSellerHelperClassVar1.name:GetText():find("^2H Weapon %- Minor Impact") ~= nil, "Classes lists your enchants on the right: variable and name")
	local bracer
	for i = 1, 16 do local b = _G["EnchSellerHelperClassVar" .. i]; if b:IsShown() and b.id == 7418 then bracer = b end end
	check(bracer and bracer.var:GetText() == "{bracer1}", "Bracer - Minor Health is {bracer1} there")
	EnchSellerHelperClassMessage:SetFocus()
	EnchSellerHelperClassMessage:SetText("")
	W.keys(EnchSellerHelperClassMessage, "For you: ")
	W.click(bracer)
	local set = ESH.db.classWhispers.PALADIN
	check(set and set.message == "For you: {bracer1}", "a click puts it in the class's message, kept")
	W.click(rowFor(7867).var)
	check(set.message == "For you: {bracer1} {boots2}", "the main window's button, while typing in the class message: there too")
	EnchSellerHelperClassMessage:ClearFocus()
	check(#set.enchants == 0 and Cl.whisperFor("PALADIN") == "class:PALADIN", "no enchants of its own, but its message names some: Paladins get it")
	check(ESH.buildMessage("class:PALADIN") == ("For you: %s %s"):format(L(7418), L(7867)), "with those links")
	check(Cl.ui.preview:GetText():find("Paladin are whispered", 1, true) ~= nil, "and the preview shows it")
	W.click(EnchSellerHelperClassClear)
	set.message = ""
	check(Cl.whisperFor("PALADIN") == nil, "no enchants and an empty message: off again")
	ESH.db.classWhispers = {}
	Cl.close()
	ESH.db.kindMessages = {}
	ESH.refresh()
end

print("== the whisper list's level filter (0.25.0)")
do
	if not win.isShown() then W.slash("") end
	wh.open(ESH.LIST)
	W.units.nameplate7 = { name = "Lowbie", player = true, faction = "Alliance", class = "MAGE", level = 12 }
	W.units.nameplate8 = { name = "Midling", player = true, faction = "Alliance", class = "HUNTER", level = 35 }
	W.units.nameplate9 = { name = "Veteran", player = true, faction = "Alliance", class = "WARRIOR", level = 60 }
	for i = 7, 9 do W.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
	W.fire("CHAT_MSG_SAY", "need enchants", "Chatty-Forever", "Common", "", "Chatty", "", 0, 0, "", 0, 1, nil)
	wh.refresh()
	local lf, lmin, lmax = EnchSellerHelperLevelFilter, EnchSellerHelperLevelMin, EnchSellerHelperLevelMax
	check(lf and not lf:GetChecked() and ESH.db.levelFilter == false and lmin:GetText() == "1" and lmax:GetText() == "60", "off to start with, levels 1 to 60")
	check(personRow("Lowbie") and personRow("Midling") and personRow("Veteran") and personRow("Chatty"), "off: everyone is listed")
	W.type(lmin, "30")
	W.type(lmax, "59")
	check(ESH.db.levelMin == 30 and ESH.db.levelMax == 59, "the levels typed are kept")
	check(personRow("Lowbie") ~= nil, "typing them does not turn the filter on")
	W.click(lf)
	check(ESH.db.levelFilter == true, "the tick box turns it on (kept)")
	check(personRow("Midling") and not personRow("Lowbie") and not personRow("Veteran"), "on: only levels 30 to 59 (Midling 35); Lowbie 12 and Veteran 60 are not listed")
	check(personRow("Chatty") ~= nil, "someone whose level is not known yet stays on the list")
	local _, outside = wh.people()
	check(outside >= 2 and wh.ui.count:GetText():find(outside .. " outside the levels", 1, true) ~= nil, "the count says how many are left out")
	check(wh.levelOK({ level = -1 }) and wh.levelOK({}) and not wh.levelOK({ level = 29 }) and wh.levelOK({ level = 59 }), "a hidden level (??) stays too; 29 is out, 59 is in")
	W.type(lmin, "0")
	check(ESH.db.levelMin == 30 and lmin:GetText() == "30", "0 or nothing: the level stays as it was")
	W.type(lmax, "")
	check(ESH.db.levelMax == 59 and lmax:GetText() == "59", "(the highest too)")
	W.click(lf)
	check(ESH.db.levelFilter == false and personRow("Lowbie") and personRow("Veteran"), "untick: everyone again")
	wh.close()
end

print("== the whisper list: its order held under the mouse, Whisper next (0.33.0)")
do
	if not win.isShown() then W.slash("") end
	wh.open(7418)
	wh.clear()
	ESH.db.levelFilter = false
	for i, n in ipairs({ "Nexta", "Nextb", "Nextc", "Nextd" }) do
		W.units["nameplate" .. (10 + i)] = { name = n, player = true, faction = "Alliance", class = "ROGUE", level = 20 + i }
		W.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. (10 + i))
	end
	W.run(3)
	wh.refresh()
	local first = wh.nextPerson()
	check(first ~= nil and not wh.checked(first.key), "Whisper next has someone without a check")
	check(personRow(first.name) and personRow(first.name).nextBand:IsShown(), "their row has the green band")
	local banded = 0
	for _, r in ipairs(wh.ui.rows) do if r:IsShown() and r.nextBand:IsShown() then banded = banded + 1 end end
	check(banded == 1, "and only theirs")
	local before = #W.sent
	W.click(EnchSellerHelperWhisperNext)
	check(#W.sent == before + 1 and lastSent().target == first.name and wh.checked(first.key) ~= nil, "Whisper next whispers them, with the check")
	check(lastSent().msg:find("Minor Health", 1, true) ~= nil, "the line of what the panel is for")
	W.click(EnchSellerHelperWhisperNext)
	check(#W.sent == before + 1, "a second click straight after (a double click) whispers nobody")
	W.run(wh.NEXT_GAP + 0.1)
	local second = wh.nextPerson()
	W.click(EnchSellerHelperWhisperNext)
	check(#W.sent == before + 2 and second and lastSent().target == second.name and second.name ~= first.name, "a later click whispers the next one")
	check(#W.violations == 0, "inside the clicks")

	-- the order holds while the mouse is over the names
	wh.ui.area._mouseOver = true
	wh.refresh()
	local top = wh.ui.list[1]
	check(top and not wh.checked(top.key), "the top of the list is someone not whispered")
	W.run(3)
	W.click(personRow(top.name))
	wh.refresh()
	check(wh.checked(top.key) ~= nil and personIndex(top.name) == 1, "whispered with the mouse over the names: they keep their place")
	W.units.nameplate15 = { name = "Newcomer", player = true, faction = "Alliance", class = "MAGE", level = 30 }
	W.fire("NAME_PLATE_UNIT_ADDED", "nameplate15")
	wh.refresh()
	check(personIndex("Newcomer") == #wh.ui.list, "someone new joins at the end meanwhile")
	wh.ui.area._mouseOver = false
	wh.refresh()
	check(personIndex(top.name) > 1 and personIndex("Newcomer") < personIndex(top.name), "the mouse gone: the usual order, whispered people at the bottom")

	-- everyone checked: nothing to do
	for _, p in ipairs(wh.people(true)) do ESH.char.whispered[p.key] = { t = time(), name = p.name, n = 1 } end
	wh.refresh()
	W.run(2)
	before = #W.sent
	W.click(EnchSellerHelperWhisperNext)
	check(#W.sent == before and not EnchSellerHelperWhisperNext:IsEnabled(), "with everyone checked, Whisper next is off and sends nothing")
	wh.clear()

	-- the key binding's toggle
	wh.toggle()
	check(not wh.isOpen(), "the whisper list's toggle closes it")
	wh.toggle()
	check(wh.isOpen() and wh.recipeID == 7418, "and opens it again, for the same enchant")
	wh.close()
end

print("== the window's size, and the key bindings (0.33.0)")
do
	if not win.isShown() then W.slash("") end
	check(ESH.db.scale == 1 and win.frame:GetScale() == 1, "100% to start with")
	W.slash("scale 120")
	check(math.abs(ESH.db.scale - 1.2) < 0.001 and math.abs(win.frame:GetScale() - 1.2) < 0.001, "/esh scale 120: the window is 120%")
	ESH.Settings.open()
	W.click(EnchSellerHelperSettingsScaleDown)
	check(math.abs(win.frame:GetScale() - 1.15) < 0.001 and EnchSellerHelperSettingsScaleReset:GetText() == "115%", "Settings' -: 5% smaller, and it says so")
	W.slash("scale 400")
	check(math.abs(ESH.db.scale - 1.5) < 0.001 and not EnchSellerHelperSettingsScaleUp:IsEnabled(), "held at 150%, + is off there")
	W.slash("scale 10")
	check(math.abs(ESH.db.scale - 0.7) < 0.001 and not EnchSellerHelperSettingsScaleDown:IsEnabled(), "held at 70%, - is off there")
	W.click(EnchSellerHelperSettingsScaleReset)
	check(ESH.db.scale == 1 and win.frame:GetScale() == 1, "a click on the number: back to 100%")
	ESH.db.scale = 0.85
	win.hide(); win.show()
	check(math.abs(win.frame:GetScale() - 0.85) < 0.001, "the saved size is used when the window opens")
	ESH.db.scale = "junk"
	check(ESH.scale() == 1, "a broken saved size reads as 100%")
	ESH.setScale(1)
	ESH.Settings.close()

	-- Bindings.xml: loaded by the game by itself (not in the .toc); each binding opens or closes a window or (0.52.0)
	-- toggles auto invite; INVITE_WHISPER whispers only someone auto invited (nobody here yet)
	local f = io.open(ADDON .. "/Bindings.xml")
	check(f ~= nil, "Bindings.xml is there")
	local xml = f and f:read("*a") or ""
	if f then f:close() end
	for _, file in ipairs(tocFiles) do check(not file:find("Bindings", 1, true), "it is not listed in the .toc") end
	local n = 0
	for name, code in xml:gmatch('<Binding name="([%w_]+)"[^>]*>(.-)</Binding>') do
		n = n + 1
		check(type(_G["BINDING_NAME_" .. name]) == "string", name .. " has its text")
		local fn = loadstring(code)
		local sent = #W.sent
		check(fn ~= nil and pcall(fn) and pcall(fn), name .. " runs (twice: open and close)")
		check(#W.sent == sent, name .. " sends nothing")
	end
	check(n == 6 and type(BINDING_HEADER_ENCHSELLERHELPER) == "string", "six bindings under the addon's header (0.52.0: two for auto invite; 0.74.0: Restock's Buy)")
end

print("== the class code beside each name (0.35.0)")
do
	if not win.isShown() then W.slash("") end
	wh.open(7418)
	W.units.nameplate16 = { name = "Codey", player = true, faction = "Alliance", class = "PALADIN", level = 25 }
	W.fire("NAME_PLATE_UNIT_ADDED", "nameplate16")
	W.run(1.5)
	wh.refresh()
	local r = personRow("Codey")
	check(r and r.classText:GetText() == "pal", "a paladin shows pal")
	check(wh.classCode("MAGE") == "wiz" and wh.classCode("WARLOCK") == "wlk" and wh.classCode(nil) == "" and wh.classCode("NEWCLASS") == "new", "mage is wiz, warlock wlk; unknown: nothing; a new class: its first three letters")
	wh.close()
end

print("== the whisper list's class filter (0.36.0)")
do
	if not win.isShown() then W.slash("") end
	wh.open(7418)
	W.units.nameplate17 = { name = "Rogy", player = true, faction = "Alliance", class = "ROGUE", level = 25 }
	W.units.nameplate18 = { name = "Magey", player = true, faction = "Alliance", class = "MAGE", level = 25 }
	W.fire("NAME_PLATE_UNIT_ADDED", "nameplate17")
	W.fire("NAME_PLATE_UNIT_ADDED", "nameplate18")
	W.run(1.5)
	wh.refresh()
	check(personRow("Rogy") and personRow("Magey") and not wh.classFilterOn(), "no class picked: everyone")
	check(EnchSellerHelperClassFilterROGUE:IsShown() and EnchSellerHelperClassFilterROGUE:GetText():find("rog", 1, true) and not EnchSellerHelperClassFilterAll:IsEnabled(), "a button per class with its code; All is off")
	W.click(EnchSellerHelperClassFilterROGUE)
	check(ESH.db.classFilter.ROGUE and personRow("Rogy") and not personRow("Magey"), "rog: only rogues")
	check(wh.ui.count:GetText():find("other classes", 1, true) ~= nil, "the count says how many are of other classes")
	W.click(EnchSellerHelperClassFilterMAGE)
	check(personRow("Rogy") and personRow("Magey"), "wiz too: rogues and mages")
	W.click(EnchSellerHelperClassFilterMAGE, "RightButton")
	check(not ESH.db.classFilter.ROGUE and ESH.db.classFilter.MAGE and personRow("Magey") and not personRow("Rogy"), "right-click: only that class")
	check(wh.classOK({ key = "x" }), "someone whose class is not known stays")
	W.click(EnchSellerHelperClassFilterAll)
	check(not wh.classFilterOn() and personRow("Rogy") and personRow("Magey"), "All: everyone again")
	-- (0.37.1) the owner saw no Druid: the buttons are Forever's nine classes, whatever the game's class list says
	local oldNum = GetNumClasses
	GetNumClasses = function() return 10 end
	ESH.Classes.cached = nil
	wh.refresh()
	check(EnchSellerHelperClassFilterDRUID:IsShown() and not EnchSellerHelperClassFilterDEATHKNIGHT:IsShown() and not EnchSellerHelperClassFilterEVOKER:IsShown(), "(0.37.1) dru is there; classes Forever lacks are not")
	local hasDruid = false
	for _, c in ipairs(ESH.Classes.list()) do if c.file == "DRUID" then hasDruid = true end end
	check(hasDruid, "(0.37.1) the Classes window lists Druid even when the game counts fewer classes")
	GetNumClasses = oldNum
	ESH.Classes.cached = nil
	wh.close()
end

print("== class codes after each enchant, and the temporary link test (0.37.0)")
do
	if not win.isShown() then W.slash("") end
	local C = ESH.Classes
	local codes, n = C.codesFor(7867)
	check(n > 0 and codes:find("rog", 1, true) and codes:find("hun", 1, true) and not codes:find("wiz", 1, true), "Minor Agility: rog, hun ..., not wiz")
	check(C.codesFor(7454) == "", "Minor Resistance: no class")
	win.refresh()
	local r = rowFor(7867)
	check(r and r.codes:IsShown() and r.codes:GetText():find("rog", 1, true) ~= nil, "the main window shows them after the name")
	local LT = ESH.LinkTest
	local v = LT.variants("|cff71d5ff|Hspell:7420:0|h[Enchant Chest - Inferior Stamina]|h|r")
	check(v[2][2] == "|cff71d5ff|Hspell:7420|h[Enchant Chest - Inferior Stamina]|h|r" and v[3][2] == "|Hspell:7420:0|h[Enchant Chest - Inferior Stamina]|h" and v[4][2] == "|Hspell:7420|h[Enchant Chest - Inferior Stamina]|h", "the four versions")
	W.slash("linktest")
	check(LT.frame:IsShown() and EnchSellerHelperLinkTest4:IsEnabled(), "/esh linktest opens the test window")
	W.run(3)
	local before = #W.sent
	W.click(EnchSellerHelperLinkTest4)
	check(#W.sent == before + 1 and lastSent().msg:find("Link test 4", 1, true) and not lastSent().msg:find("|c", 1, true), "Whisper me: one line, to you")
	check(#W.violations == 0, "from the click")
	W.slash("linktest")
	check(not LT.frame:IsShown(), "and closes it again")
end

print("== a missing rod counts as missing materials (0.66.0)")
do
	if not win.isShown() then W.slash("") end
	local E = ESH.Enchants
	W.itemNames[10940], W.itemNames[6218], W.itemNames[16207] = "Strange Dust", "Runed Copper Rod", "Runed Arcanite Rod"
	W.bags = { [10940] = 13 }
	local R = {
		[7418] = { name = "Enchant Bracer - Minor Health", isEnchantingRecipe = true, reagents = { { item = 10940, need = 1 } }, tools = { "Runed Copper Rod" } },
		[7745] = { name = "Enchant 2H Weapon - Minor Impact", isEnchantingRecipe = true, reagents = { { item = 10940, need = 4 } } },
	}
	W.trade = { prof = { professionID = 333, professionName = "Enchanting", skillLevel = 160, maxSkillLevel = 225 }, recipes = R }
	W.fire("TRADE_SKILL_SHOW")
	W.run(3)
	check(E.get(7418).tools and E.get(7418).tools[1] == "Runed Copper Rod" and #E.get(7745).tools == 0, "a read keeps the rod a recipe needs")
	check(E.count(7418) == 0 and E.missingTool(7418) == "Runed Copper Rod" and E.count(7745) == 3, "Enchanting open, no rod: 0, as the game says (the other enchant is not touched)")
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")
	check(E.count(7418) == 0 and select(2, E.count(7418)) == "bags" and not rowFor(7418).count:IsShown(), "closed, no rod in your bags: 0, no [n]")
	W.tooltipLines = {}
	rowFor(7418).name._scripts.OnEnter(rowFor(7418).name)
	check(table.concat(W.tooltipLines, "|"):find("Runed Copper Rod  (you have none)", 1, true), "the name's tooltip names the rod, red")
	-- the no-materials box, for Say and for a whisper
	ESH.db.warnNoMats = true
	W.run(3)
	local before = #W.sent
	W.click(rowFor(7418).send.SAY)
	check(#W.sent == before and ESH.matsBox:IsShown() and ESH.matsBox.text:GetText():find("Bracer - Minor Health (no Runed Copper Rod)", 1, true), "Say: the same no-materials box, naming the rod")
	W.click(EnchSellerHelperNoMatsCancel)
	wh.open(7418)
	ESH.char.whispered.rodless = nil
	W.run(3)
	W.press(function() wh.whisper("Rodless", 7418) end)
	check(#W.sent == before and ESH.matsBox:IsShown() and ESH.char.whispered.rodless == nil, "a whisper waits for the box too")
	W.click(EnchSellerHelperNoMatsCancel)
	wh.close()
	-- with the rod
	W.bags[6218] = 1
	W.fire("BAG_UPDATE_DELAYED")
	check(E.count(7418) == 13 and E.missingTool(7418) == nil and rowFor(7418).count:GetText() == "[13]", "the rod in your bags: [13] again")
	W.run(3)
	W.click(rowFor(7418).send.SAY)
	check(#W.sent == before + 1 and not ESH.matsBox:IsShown(), "and it sends with no box")
	-- the game takes another item for the rod (a better rod, say): learned at a read, not said missing when closed
	W.bags = { [10940] = 13, [16207] = 1 }
	W.toolMet["Runed Copper Rod"] = true
	W.trade = { prof = { professionID = 333, professionName = "Enchanting", skillLevel = 160, maxSkillLevel = 225 }, recipes = R }
	W.fire("TRADE_SKILL_SHOW")
	W.run(3)
	check(E.count(7418) == 13 and ESH.char.toolStandIn["Runed Copper Rod"], "open: the game says met with no Copper Rod in the bags, and that is kept")
	W.trade = nil
	W.fire("TRADE_SKILL_CLOSE")
	check(E.count(7418) == 13, "closed: not said missing")
	W.toolMet, ESH.char.toolStandIn = {}, nil
	W.bags = {}
	W.fire("BAG_UPDATE_DELAYED")
	check(#W.violations == 0, "(every send from a click)")
end

print("== a warning before advertising an enchant you have no materials for (0.42.0)")
do
	if not win.isShown() then W.slash("") end
	local E = ESH.Enchants
	local oldCount = E.count
	E.count = function(id) if id == 7418 then return 0 end return 3 end
	ESH.db.warnNoMats = true
	W.run(3)
	local before = #W.sent
	W.click(rowFor(7418).send.SAY)
	check(#W.sent == before and ESH.matsBox and ESH.matsBox:IsShown() and ESH.matsBox.text:GetText():find("Bracer - Minor Health", 1, true), "no materials: nothing sent, the box names the enchant")
	W.click(EnchSellerHelperNoMatsCancel)
	check(#W.sent == before and not ESH.matsBox:IsShown(), "Cancel: nothing sent")
	W.click(rowFor(7418).send.SAY)
	W.click(EnchSellerHelperNoMatsSend)
	check(#W.sent == before + 1 and lastSent().msg:find("Minor Health", 1, true), "Send anyway: sent, from its click")
	W.run(3)
	W.click(rowFor(7867).send.SAY)
	check(#W.sent == before + 2, "an enchant you have materials for: no box")
	-- a whisper: the check is made when Send anyway sends it
	wh.open(7418)
	ESH.char.whispered.mats = nil
	W.run(3)
	W.press(function() wh.whisper("Mats", 7418) end)
	check(ESH.char.whispered.mats == nil and ESH.matsBox:IsShown(), "a whisper waits for the box, with no check yet")
	W.click(EnchSellerHelperNoMatsSend)
	check(lastSent().target == "Mats" and ESH.char.whispered.mats ~= nil, "Send anyway whispers them and checks them off")
	-- the Settings tick box
	ESH.Settings.open()
	W.click(EnchSellerHelperSettingsWarnNoMats)
	check(ESH.db.warnNoMats == false, "Settings: the tick box turns it off")
	ESH.Settings.close()
	W.run(3)
	before = #W.sent
	W.click(rowFor(7418).send.SAY)
	check(#W.sent == before + 1 and not ESH.matsBox:IsShown(), "off: sent with no box")
	check(#W.violations == 0, "(every send from a click)")
	E.count = oldCount
	wh.close()
end

print("== the answers box: what you gave them, and Cast for what you offered (0.34.0)")
do
	local F, G = ESH.Find, ESH.Given
	local L = function(id) return ESH.Enchants.link(id) end
	check(ESH.char.given ~= nil, "a place for what you gave whom")
	local ids = ESH.linkIDs("try " .. L(7418) .. " or " .. L(7867) .. " or " .. L(7418) .. " |cffffffff|Hitem:123|h[Rock]|h|r")
	check(#ids == 2 and ids[1] == 7418 and ids[2] == 7867, "linkIDs: your enchants linked in a line, once each, in order")
	ESH.db.findPopup = true
	-- an addon whisper keeps what it offered
	W.run(3)
	W.press(function() wh.whisper("Zed", 7418) end)
	check(ESH.char.whispered.zed and ESH.char.whispered.zed.ids and ESH.char.whispered.zed.ids[1] == 7418, "a whisper from the addon keeps which enchants it linked")
	W.fire("CHAT_MSG_WHISPER", "yes please", "Zed", "", "", "Zed", "", 0, 0, "", 0, 1, nil)
	local row
	for _, r in ipairs(F.ui.rows) do if r.answer and r.answer.key == "zed" then row = r end end
	check(row ~= nil and F.frame:IsShown(), "Zed's answer is in the box")
	check(row.casts[1]:IsShown() and row.casts[1].id == 7418 and row.casts[1]:GetText():find("Bracer - Minor Health", 1, true) and row.casts[2].id == 7454 and not row.casts[3]:IsShown(), "a Cast button for each enchant the whisper linked (the line names the cloak one too)")
	check(row.gaveText:GetText():find("nothing yet", 1, true) ~= nil and EnchSellerHelperFindGave1._kind == "Button" and EnchSellerHelperFindGave1:GetText() == "", "nothing given yet; (0.39.0) no Gave button, the line itself takes a right-click")
	-- a whisper typed by hand (or a macro) with a link: that is what was offered now
	W.fire("CHAT_MSG_WHISPER_INFORM", "how about " .. L(7867) .. "?", "Zed")
	F.paint()
	check(row.casts[1].id == 7867 and row.casts[2].id == 7418 and row.casts[3].id == 7454 and row.casts[3]:IsShown(), "(0.78.0) a new offer goes first, the earlier ones stay after it")
	-- (0.78.0, the owner's ask) the thank-you links what was given: the others stay
	do
		local function now() return table.concat({ row.casts[1].id or 0, row.casts[2].id or 0, row.casts[3].id or 0 }, ",") end
		W.fire("CHAT_MSG_WHISPER_INFORM", L(7418) .. " Thanks! Enjoy.", "Zed")
		F.paint()
		check(now() == "7867,7418,7454", "(0.78.0) after a sale all three stay, in their places: " .. now())
		local oldLine, oldOn = ESH.db.thanksLine, ESH.db.thanksOn
		ESH.db.thanksOn, ESH.db.thanksLine = true, "Thanks! {enchant}"
		local n = #W.sent
		W.press(function() G.sendThanks({ name = "Zed", cast = { [13935] = true } }) end)
		check(#W.sent == n + 1 and F.thanksAt.zed ~= nil, "(0.78.0) the thank-you is marked as one")
		W.fire("CHAT_MSG_WHISPER_INFORM", L(13935) .. " Thanks!", "Zed")
		F.paint()
		check(now() == "7867,7418,7454" and F.thanksAt.zed == nil, "(0.78.0) a thank-you for another enchant pushes none out: " .. now())
		ESH.db.thanksOn, ESH.db.thanksLine = oldOn, oldLine
		-- from the saved whisper check alone (after a /reload)
		F.toldIDs.zed = nil
		W.fire("CHAT_MSG_WHISPER_INFORM", L(7454) .. " Thanks! Enjoy.", "Zed")
		F.paint()
		check(row.casts[1].id == 7418 and row.casts[2].id == 7454, "(0.78.0) the same after a /reload, from the whisper check")
		F.offer("zed", { 7867 })
		F.paint()
	end
	W.fire("CHAT_MSG_WHISPER_INFORM", "on my way", "Zed")
	F.paint()
	check(row.casts[1].id == 7867, "a whisper with no link keeps what was offered")
	-- (0.63.0, the owner's ask) the skill-up arrow on each Cast button, and buttons that do not run into each other
	do
		local E = ESH.Enchants
		local oldSkill = E.skillUp
		E.skillUp = function(id) if id == 7867 then return 0, 2 end end
		F.paint()
		check(row.casts[1].skill:IsShown() and row.casts[1].skill.text:GetText() == "2", "(0.63.0) Cast shows the orange skill-up arrow, with its 2")
		W.tooltipLines = {}
		row.casts[1]:GetScript("OnEnter")(row.casts[1])
		check(table.concat(W.tooltipLines, "\n"):find("Orange: a skill-up every time", 1, true) ~= nil, "(0.63.0) and its tooltip says so")
		E.skillUp = function() return nil end
		F.paint()
		check(not row.casts[1].skill:IsShown(), "(0.63.0) no arrow when it gives no skill-up")
		E.skillUp = oldSkill
		F.paint()
		check(F.CAST_X + F.CASTS * F.CAST_W + (F.CASTS - 1) * F.CAST_GAP <= row:GetWidth(), "(0.63.0) three Cast buttons fit side by side in a row, with gaps")
	end
	-- (0.77.0, the owner's ask) the mat cost and how many you can make, under each Cast button
	do
		local E, P = ESH.Enchants, ESH.Pricing
		local oldCount, oldMat = E.count, P.matPrice
		local n = 5
		E.count = function() return n end
		P.matPrice = function() return 1000, "own" end
		F.paint()
		local c = row.casts[1]
		local want = P.money(P.cost(7867))
		check(c.cost:IsShown() and c.cost:GetText():find(want, 1, true) and c.cost:GetText():find("make 5", 1, true), "(0.77.0) under Cast: the mat cost and how many you can make: " .. tostring(c.cost:GetText()))
		F.toldIDs.zed = { 7867 }
		F.paint()
		check(not row.casts[2].cost:IsShown(), "(0.77.0) nothing under a hidden Cast button")
		W.tooltipLines = {}
		c:GetScript("OnEnter")(c)
		local tip = table.concat(W.tooltipLines, "\n")
		check(tip:find("Materials for one cost " .. want, 1, true) and tip:find("You can make 5 now", 1, true), "(0.77.0) and its tooltip has both, with your price")
		local lines = wh.costLines("try " .. L(7418) .. " or " .. L(7867))
		check(#lines == 2 and lines[2]:find(want, 1, true) and lines[2]:find("make 5", 1, true), "(0.77.0) the whisper list's tooltip lists each enchant the line links")
		n = 0
		P.matPrice = function() return nil end
		F.paint()
		check(c.cost:GetText():find("no price", 1, true) and c.cost:GetText():find("make 0", 1, true), "(0.77.0) no price and none to make are said")
		c:GetScript("OnEnter")(c)
		n = nil
		F.paint()
		check(c.cost:GetText():find("make ?", 1, true), "(0.77.0) a count that is not known is a ?")
		c:GetScript("OnEnter")(c)
		E.count, P.matPrice = oldCount, oldMat
		F.paint()
	end
	-- (0.81.0, the owner's ask) the enchants for the item they put in the trade window turn green
	do
		F.toldIDs.zed = { 7418, 7867, 7454 } -- bracer, boots, cloak
		local function green()
			local out = {}
			for i, b in ipairs(row.casts) do
				local on = b:GetText():find("|cff40ff40", 1, true) ~= nil
				check(on == (b.fitGlow:IsShown() and true or false), "(0.81.0) the green text and edge go together")
				if on then out[#out + 1] = b.id end
			end
			return table.concat(out, ",")
		end
		F.paint()
		check(green() == "", "(0.81.0) no trade: nothing is green")
		W.units.NPC = { name = "Zed", player = true, faction = "Alliance", class = "PRIEST", level = 30 }
		W.fire("TRADE_SHOW")
		local function put(equip) W.tradeTarget[7] = equip and { name = "Thing", equip = equip } or nil; W.fire("TRADE_TARGET_ITEM_CHANGED", 7) return green() end
		local boots
		for id, e in pairs(ESH.char.enchants) do if id == 7867 then boots = ESH.Enchants.slotOf(e.name) end end
		check(boots == "Boots" and put("INVTYPE_FEET") == "7867", "(0.81.0) boots in: the boot enchant turns green")
		W.tooltipLines = {}
		row.casts[2]:GetScript("OnEnter")(row.casts[2])
		check(table.concat(W.tooltipLines, "\n"):find("goes on the item they put in", 1, true) ~= nil, "(0.81.0) its tooltip says so")
		check(put("INVTYPE_WRIST") == "7418" and put("INVTYPE_CLOAK") == "7454", "(0.81.0) bracers and a cloak light theirs")
		check(put("INVTYPE_HEAD") == "" and put(nil) == "", "(0.81.0) a helmet or no item: none")
		put("INVTYPE_FEET")
		check(G.itemSlots("someoneelse") == nil, "(0.81.0) only on the row of the person you trade with")
		check(G.fits(G.FITS.INVTYPE_2HWEAPON, 7745) and not G.fits(G.FITS.INVTYPE_WEAPON, 7745), "(0.81.0) a 2H enchant goes on a two-hander only")
		W.fire("TRADE_REQUEST_CANCEL")
		W.fire("TRADE_CLOSED")
		check(green() == "", "(0.81.0) the trade closed: the colours are back")
		W.tradeTarget, W.units.NPC = {}, nil
		F.toldIDs.zed = { 7867 }
		F.paint()
	end
	W.crafted = {}
	W.click(row.casts[1])
	check((#W.crafted > 0 and W.crafted[#W.crafted].id == 7867) or (ESH.Enchants.pending and ESH.Enchants.pending.id == 7867), "Cast casts it, as the main window's Cast")
	ESH.Enchants.pending, ESH.Enchants.casting, ESH.Enchants.openedByCast = nil, nil, nil
	check(#W.violations == 0, "(no restricted call)")

	-- Gave, by hand
	W.click(row.gave, "RightButton")
	check(G.box:IsShown() and G.box.key == "zed" and G.box.title:GetText():find("Zed", 1, true), "Gave opens the box for them")
	local box
	for _, c in ipairs(G.box.checks) do if c:IsShown() and c.id == 7418 then box = c end end
	check(box ~= nil and not box:GetChecked(), "it lists your enchants, unticked")
	W.click(box)
	check(G.has("zed", 7418) and row.gaveText:GetText():find("Gave: Bracer - Minor Health", 1, true) ~= nil, "ticked: marked as given, shown on their row")
	W.click(box)
	check(not G.has("zed", 7418) and ESH.char.given.zed == nil, "unticked: the mark is gone")
	W.click(box)
	W.click(row.gave, "RightButton")
	check(not G.box:IsShown(), "a second right-click closes the box")

	-- (0.91.0, the owner's ask) someone you whispered trades without answering: the box comes up with what you offered
	do
		local list, npc, told = F.list, W.units.NPC, F.told
		F.list, F.told = {}, {}
		F.close()
		W.units.NPC = { name = "Quiet", player = true, faction = "Alliance", class = "MAGE", level = 30 }
		W.fire("TRADE_SHOW")
		W.fire("TRADE_CLOSED")
		check(not F.frame:IsShown() and #F.list == 0, "(0.91.0) never whispered: a trade brings no box")
		W.fire("TRADE_SHOW")
		W.fire("TRADE_CLOSED")
		check(#F.list == 0, "(0.91.0) nor a second one (the trade's own check is no whisper)")
		W.fire("CHAT_MSG_WHISPER_INFORM", "Enchants: " .. L(7867) .. " " .. L(7418), "Quiet")
		check(#F.list == 0, "(0.91.0) your whisper alone brings no box")
		ESH.db.findPopup = false
		W.fire("TRADE_SHOW")
		check(#F.list == 0, "(0.91.0) not with the pop-up tick off")
		W.fire("TRADE_CLOSED")
		ESH.db.findPopup = true
		W.fire("TRADE_SHOW")
		check(F.frame:IsShown() and F.list[1] and F.list[1].key == "quiet" and row.why:GetText():find("is trading with you", 1, true) ~= nil, "(0.91.0) whispered, no answer, trades: the box opens with them")
		check(row.casts[1].id == 7867 and row.casts[2].id == 7418 and row.casts[1]:IsShown(), "(0.91.0) with a Cast button for each enchant offered")
		W.fire("TRADE_CLOSED")
		F.list[1].text, F.list[1].found = "omw", true
		F.add("other", "Other", "hi", "whispered you")
		W.fire("TRADE_SHOW")
		check(#F.list == 2 and F.list[1].key == "quiet" and F.list[1].text == "omw" and F.list[1].found == true and row.find:GetText() == "Re-ping", "(0.91.0) already in the box: to the top, keeping what they said")
		W.fire("TRADE_CLOSED")
		-- (kept from before a /reload: the whisper check alone)
		F.list, F.told, F.toldIDs.quiet = {}, {}, nil
		ESH.char.whispered.quiet = { t = time(), name = "Quiet", n = 1, ids = { 7418 } }
		W.fire("TRADE_SHOW")
		check(F.list[1] and F.list[1].key == "quiet" and row.casts[1].id == 7418, "(0.91.0) a whisper from before a /reload counts too")
		W.fire("TRADE_CLOSED")
		check(#W.violations == 0, "(0.91.0) no restricted call")
		ESH.char.whispered.quiet = nil
		F.list, F.told, W.units.NPC = list, told, npc
		F.open()
	end

	-- by itself, from a trade
	W.units.NPC = { name = "Zed", player = true, faction = "Alliance", class = "PRIEST", level = 30 }
	W.fire("TRADE_SHOW")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 7867)
	W.fire("TRADE_CLOSED")
	check(not G.has("zed", 7867), "a trade closed without both accepting marks nothing")
	W.fire("TRADE_SHOW")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 7867)
	W.fire("TRADE_ACCEPT_UPDATE", 1, 1)
	W.fire("TRADE_CLOSED")
	check(G.has("zed", 7867) and G.has("zed", 7418), "an enchant cast into a trade both accepted is marked given")
	check(G.text("zed"):find("Boots - Minor Agility", 1, true) ~= nil, "and named")
	G.mark("zed", "Zed", 7867, false)
	ERR_TRADE_COMPLETE = "Trade complete."
	W.fire("TRADE_SHOW")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "x", 7867)
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 7867)
	W.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
	check(G.has("zed", 7867), "the game's \"Trade complete.\" marks it too")
	W.fire("TRADE_CLOSED")
	-- (0.39.0) "Trade complete." after the close
	G.mark("zed", "Zed", 7867, false)
	W.fire("TRADE_SHOW")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 7867)
	W.fire("TRADE_ACCEPT_UPDATE", 1, 0)
	W.fire("TRADE_CLOSED")
	check(not G.has("zed", 7867), "(0.39.0) closed with only you accepting: not yet")
	W.run(1)
	W.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
	check(G.has("zed", 7867), "(0.39.0) a \"Trade complete.\" just after the close marks it")
	G.mark("zed", "Zed", 7867, false)
	W.fire("TRADE_SHOW")
	W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "x", 7867)
	W.fire("TRADE_CLOSED")
	W.run(5)
	W.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
	check(not G.has("zed", 7867), "(0.39.0) but not one long after (another trade)")
	-- (0.40.0) the enchant seen on their item in slot 7, and a trade you accepted that closes with no cancel
	W.slash("tradedebug")
	check(ESH.db.tradeDebug == true, "(0.40.0) /esh tradedebug turns the trade lines on")
	W.chat = {}
	W.fire("TRADE_SHOW")
	W.tradeTarget[7] = { name = "Cape", enchantment = "Minor Agility" }
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	check(G.trade and G.trade.cast[7867], "(0.40.0) the enchant shown on their item counts as cast, with no spell event")
	check(lastChat("[trade]") ~= nil, "(0.40.0) and the debug line says so")
	W.fire("TRADE_ACCEPT_UPDATE", 1, 0)
	W.fire("TRADE_CLOSED")
	check(not G.has("zed", 7867), "(0.40.0) you accepted and it closed: not at once")
	W.run(4)
	check(G.has("zed", 7867), "(0.40.0) no cancel within 3 s: marked as given")
	G.mark("zed", "Zed", 7867, false)
	W.fire("TRADE_SHOW")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	W.fire("TRADE_ACCEPT_UPDATE", 1, 0)
	W.fire("TRADE_CLOSED")
	ERR_TRADE_CANCELLED = "Trade cancelled."
	W.fire("UI_ERROR_MESSAGE", 0, "Trade cancelled.")
	W.run(4)
	check(not G.has("zed", 7867), "(0.40.0) a cancel message: nothing marked")
	W.fire("TRADE_SHOW")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	W.fire("TRADE_CLOSED")
	W.run(4)
	check(not G.has("zed", 7867), "(0.40.0) closed before you accepted: nothing marked")
	-- (0.41.0) the thank-you whisper goes with your click on the trade window's Trade button
	ESH.db.thanksOn = false
	W.fire("TRADE_SHOW")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	W.run(3)
	local sent0 = #W.sent
	W.click(TradeFrameTradeButton)
	check(#W.sent == sent0, "(0.41.0) off to start with: no thank-you")
	W.fire("TRADE_CLOSED")
	W.run(4)
	ESH.Settings.open()
	W.click(EnchSellerHelperSettingsThanks)
	check(ESH.db.thanksOn == true, "(0.41.0) the Settings tick box turns it on")
	W.type(EnchSellerHelperSettingsThanksLine, "Thanks {name}! Enjoy {enchant}.")
	check(ESH.db.thanksLine == "Thanks {name}! Enjoy {enchant}.", "(0.41.0) the line is kept")
	ESH.Settings.close()
	W.fire("TRADE_SHOW")
	W.run(3)
	sent0 = #W.sent
	W.click(TradeFrameTradeButton)
	check(#W.sent == sent0, "(0.41.0) nothing cast in this trade: no thank-you")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	-- (0.63.0) the owner's ask: only once the trade is complete. You accept first: nothing goes yet
	W.click(TradeFrameTradeButton)
	check(#W.sent == sent0 and not G.ask:IsShown(), "(0.63.0) you accept first: no thank-you on the click, and no box yet")
	W.fire("TRADE_ACCEPT_UPDATE", 1, 1)
	W.fire("TRADE_CLOSED")
	check(#W.sent == sent0 and G.ask:IsShown() and G.ask.line:GetText():find("Thanks Zed! Enjoy ", 1, true), "(0.63.0) the trade completes: a box asks, with the line, and nothing is sent by the event")
	W.click(EnchSellerHelperThanksSend)
	check(#W.sent == sent0 + 1 and lastSent().target == "Zed" and lastSent().msg:find("Thanks Zed! Enjoy ", 1, true) and lastSent().msg:find("Minor Agility", 1, true), "(0.41.0) with an enchant cast: one thank-you to them, with its link")
	check(not G.ask:IsShown(), "(0.63.0) and the box closes")
	W.click(EnchSellerHelperThanksSend)
	check(#W.sent == sent0 + 1, "(0.41.0) once per trade")
	check(#W.violations == 0, "(0.41.0) from the click")
	W.run(4)
	-- (0.83.0) they accepted first: nothing goes with your Trade click, the box comes up all the same
	W.fire("TRADE_SHOW")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	W.fire("TRADE_ACCEPT_UPDATE", 0, 1)
	W.click(TradeFrameTradeButton)
	check(#W.sent == sent0 + 1 and not G.ask:IsShown(), "(0.83.0) they had accepted: the Trade click sends nothing")
	W.fire("TRADE_ACCEPT_UPDATE", 1, 1)
	W.fire("TRADE_CLOSED")
	check(#W.sent == sent0 + 1 and G.ask:IsShown(), "(0.83.0) the box comes up as the trade completes")
	W.click(EnchSellerHelperThanksSend)
	check(#W.sent == sent0 + 2 and lastSent().target == "Zed" and not G.ask:IsShown(), "(0.83.0) and its click sends the line")
	W.run(4)
	-- (0.63.0) a cancelled trade: no thank-you and no box
	W.fire("TRADE_SHOW")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	W.click(TradeFrameTradeButton)
	W.fire("TRADE_REQUEST_CANCEL")
	W.fire("TRADE_CLOSED")
	W.run(4)
	check(#W.sent == sent0 + 2 and not G.ask:IsShown(), "(0.63.0) cancelled: nothing sent, no box")
	-- (0.63.0) Not now sends nothing
	W.fire("TRADE_SHOW")
	W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
	W.fire("TRADE_ACCEPT_UPDATE", 1, 1)
	W.fire("TRADE_CLOSED")
	check(G.ask:IsShown(), "(0.63.0) the box again")
	W.click(EnchSellerHelperThanksNo)
	W.click(EnchSellerHelperThanksSend)
	check(#W.sent == sent0 + 2 and not G.ask:IsShown(), "(0.63.0) Not now: nothing sent")
	W.run(4)
	-- (0.82.0, the owner's ask) three thank-yous to choose from
	do
		local more, tip = EnchSellerHelperThanksMore, EnchSellerHelperThanksTip
		local function trade(during, late)
			W.fire("TRADE_SHOW")
			W.fire("TRADE_TARGET_ITEM_CHANGED", 7)
			if during then during() end
			W.fire("TRADE_ACCEPT_UPDATE", 1, 0)
			if late then late() end
			W.fire("TRADE_ACCEPT_UPDATE", 1, 1)
			W.fire("TRADE_CLOSED")
		end
		W.run(3)
		local n, bows = #W.sent, #W.emotes
		check(ESH.db.thanksEmote == "bow" and ESH.db.thanksMoreEmote == "" and ESH.db.thanksTipEmote == "bow" and ESH.db.thanksBow == nil, "(0.90.0) to start with: bow, none, bow")
		trade()
		check(#W.emotes == bows, "(0.89.0) no bow from the trade's events")
		check(G.ask:IsShown() and EnchSellerHelperThanksSend:IsShown() and more:IsShown() and not tip:IsShown(), "(0.82.0) nothing offered: the thank-you and Any others?, no tip line")
		W.click(more)
		check(#W.sent == n + 1 and lastSent().target == "Zed" and lastSent().msg == "Enjoy the " .. L(7867) .. " any others?" and not G.ask:IsShown(), "(0.82.0) Any others? sends its line: " .. tostring(lastSent().msg))
		W.click(EnchSellerHelperThanksSend)
		check(#W.sent == n + 1, "(0.82.0) one of them per trade")
		check(#W.emotes == bows, "(0.89.1) no bow with Any others?")
		W.run(4)
		trade(function() W.tradeMoney = 5000 W.fire("TRADE_MONEY_CHANGED") end, function() W.tradeMoney = 0 W.fire("TRADE_MONEY_CHANGED") end)
		check(tip:IsShown(), "(0.82.0) gold in the trade: the tip line is there, also when the window empties as it completes")
		W.click(tip)
		check(#W.sent == n + 2 and lastSent().msg == "Thank you, that wasn't needed but truly appreciated", "(0.82.0) For the tip sends exactly its line, no link in front")
		W.run(4)
		trade(function() W.tradeTarget[1] = { name = "Linen Cloth" } W.fire("TRADE_TARGET_ITEM_CHANGED", 1) end)
		check(tip:IsShown(), "(0.82.0) an item in the trade counts too")
		W.click(EnchSellerHelperThanksNo)
		W.run(4)
		trade(function() W.fire("TRADE_ACCEPT_UPDATE", 0, 1) W.tradeTarget[1] = nil W.fire("TRADE_TARGET_ITEM_CHANGED", 1) W.fire("TRADE_ACCEPT_UPDATE", 0, 0) end)
		check(not tip:IsShown(), "(0.82.0) taken back before the accept: no tip line")
		W.click(EnchSellerHelperThanksNo)
		W.run(4)
		ESH.Settings.open()
		W.type(EnchSellerHelperSettingsThanksMoreLine, "")
		W.type(EnchSellerHelperSettingsThanksEmote, "/TY")
		W.type(EnchSellerHelperSettingsThanksTipEmote, "")
		W.type(EnchSellerHelperSettingsThanksMoreEmote, "blorp")
		check(ESH.db.thanksEmote == "ty" and ESH.db.thanksTipEmote == "" and ESH.db.thanksMoreEmote == "", "(0.90.0) each emote is typed in Settings; one the game lacks is not kept")
		W.type(EnchSellerHelperSettingsThanksTipLine, "Cheers {name}")
		ESH.Settings.close()
		check(ESH.db.thanksMoreLine == "" and ESH.db.thanksTipLine == "Cheers {name}", "(0.82.0) both lines are in Settings")
		trade(function() W.tradeMoney = 1 end)
		check(not more:IsShown() and tip:IsShown() and tip.line:GetText() == "Cheers Zed", "(0.82.0) an empty line takes its choice off")
		W.click(EnchSellerHelperThanksNo)
		check(#W.sent == n + 2 and #W.violations == 0, "(0.82.0) nothing else was sent, and all from clicks")
		check(#W.emotes == bows + 1 and W.emotes[#W.emotes].emote == "BOW" and W.emotes[#W.emotes].target == "Zed", "(0.89.0) the tip line bowed, at them by name; Not now never does")
		W.run(4)
		trade()
		W.click(EnchSellerHelperThanksSend)
		check(#W.sent == n + 3 and #W.emotes == bows + 2 and W.emotes[#W.emotes].emote == "THANK", "(0.90.0) Send thanks does the emote chosen for it")
		ESH.db.thanksEmote = ""
		W.run(4)
		trade()
		W.click(EnchSellerHelperThanksSend)
		check(#W.sent == n + 4 and #W.emotes == bows + 2 and #W.violations == 0, "(0.90.0) an empty box: the whisper goes, no emote")
		ESH.db.thanksEmote, ESH.db.thanksTipEmote = "bow", "bow"
		W.tradeMoney = nil
		W.run(4)
	end
	ESH.db.thanksOn = false
	-- (0.79.0) their item already has an enchant: they are asked with the click that would replace it
	do
		local slot = TradeRecipientItem7ItemButton
		check(G.replaceHooked and ESH.db.askReplace == true, "(0.79.0) their item's slot is hooked, on to start with")
		W.tradeTarget[7] = { name = "Cape" }
		W.fire("TRADE_SHOW")
		W.run(3)
		local n = #W.sent
		W.click(slot)
		check(#W.sent == n, "(0.79.0) no enchant on it: nothing is asked")
		W.replaceEnchant = { "|cff00ff00Agility +1|r", "Agility +3" }
		W.click(slot)
		check(#W.sent == n + 1 and lastSent().target == "Zed" and lastSent().chatType == "WHISPER" and lastSent().msg == "Are you sure you want to replace Agility +1 on your Cape with Agility +3?", "(0.79.0) the click asks them: " .. tostring(lastSent().msg))
		W.run(1)
		check(not G.replaceBox:IsShown(), "(0.79.0) and no box after it")
		W.click(slot)
		W.run(1)
		check(#W.sent == n + 1 and not G.replaceBox:IsShown(), "(0.79.0) the same pair is asked once per trade")
		-- the event comes after the click: a box, and its click asks
		W.fire("TRADE_REPLACE_ENCHANT", "Agility +1", "Stamina +5")
		check(#W.sent == n + 1, "(0.79.0) the event itself sends nothing")
		W.run(1)
		check(G.replaceBox:IsShown() and G.replaceBox.line:GetText():find("Stamina +5", 1, true), "(0.79.0) outside a click a box asks for one")
		W.click(EnchSellerHelperReplaceSend)
		check(#W.sent == n + 2 and lastSent().msg:find("Stamina +5", 1, true) and not G.replaceBox:IsShown(), "(0.79.0) Ask them sends it")
		W.fire("TRADE_REPLACE_ENCHANT", "Agility +1", "Spirit +3")
		W.run(1)
		W.click(EnchSellerHelperReplaceNo)
		check(#W.sent == n + 2 and not G.replaceBox:IsShown(), "(0.79.0) Not now sends nothing")
		W.fire("TRADE_REPLACE_ENCHANT", "Agility +1", "Spirit +3")
		W.run(1)
		W.fire("TRADE_REQUEST_CANCEL")
		W.fire("TRADE_CLOSED")
		check(not G.replaceBox:IsShown(), "(0.79.0) the box closes with the trade")
		W.fire("TRADE_SHOW")
		W.click(slot)
		check(#W.sent == n + 3, "(0.79.0) a new trade asks again")
		ESH.Settings.open()
		W.type(EnchSellerHelperSettingsAskReplaceLine, "{name}, {old} to {new}?")
		check(ESH.db.askReplaceLine == "{name}, {old} to {new}?", "(0.79.0) the line is kept")
		W.click(EnchSellerHelperSettingsAskReplaceDefault)
		check(ESH.db.askReplaceLine == "Are you sure you want to replace {old} on your {item} with {new}?" and EnchSellerHelperSettingsAskReplaceLine:GetText() == ESH.db.askReplaceLine, "(0.92.1) Default puts the question back")
		W.type(EnchSellerHelperSettingsAskReplaceLine, "{name}, {old} to {new}?")
		W.click(EnchSellerHelperSettingsAskReplace)
		check(ESH.db.askReplace == false, "(0.79.0) the Settings tick turns it off")
		ESH.Settings.close()
		W.replaceEnchant = { "A", "B" }
		W.click(slot)
		W.run(1)
		check(#W.sent == n + 3 and not G.replaceBox:IsShown(), "(0.79.0) off: nothing")
		ESH.db.askReplace = true
		W.click(slot)
		check(lastSent().msg == "Zed, A to B?", "(0.79.0) your own line, with the names in it")
		check(#W.violations == 0, "(0.79.0) every one from a click")
		W.replaceEnchant = nil
		W.fire("TRADE_REQUEST_CANCEL")
		W.fire("TRADE_CLOSED")
		W.run(4)
	end
	W.tradeTarget = {}
	W.slash("tradedebug")
	check(not ESH.db.tradeDebug, "(0.40.0) and off again")
	G.mark("zed", "Zed", 7867, true)
	W.units.NPC = nil
	W.click(EnchSellerHelperClearButton)
	check(G.has("zed", 7418), "Clear checks does not forget what you gave")
	W.tooltipLines = {}
	F.dismiss(row.answer)
	G.close()
end

print("== pricing from the auction house: the Price box and {price} (0.26.0)")
do
	local Pr = ESH.Pricing
	local L = function(id) return ESH.Enchants.link(id) end
	ESH.db.priceModifier = true -- (0.45.0) these tests are of {price} with the cut on it
	if not win.isShown() then W.slash("") end
	ESH.db.showAll, win.ui.find = false, ""
	ESH.Enchants.untickAll()
	ESH.db.kindMessages, ESH.db.messages, ESH.db.useAll = {}, {}, false
	ESH.char.enchants[7418].reagents = { { items = { 10940 }, need = 1 } }
	ESH.char.enchants[7867].reagents = { { items = { 10940 }, need = 6 }, { items = { 10938 }, need = 2 } }
	ESH.char.enchants[7454].reagents = nil
	win.refresh()

	-- money and percent as typed and as shown
	check(Pr.money(0) == "0c" and Pr.money(45) == "45c" and Pr.money(2000) == "20s" and Pr.money(12345) == "1g 23s 45c" and Pr.money(10005) == "1g 5c", "money reads as chat writes it: 45c, 20s, 1g 23s 45c")
	check(Pr.parseMoney("1g 20s") == 12000 and Pr.parseMoney("25s") == 2500 and Pr.parseMoney("250") == 250 and Pr.parseMoney("1g20s5c") == 12005 and Pr.parseMoney(" 2S ") == 200,
		"a typed price: 1g 20s, 25s, 250 (copper), 1g20s5c")
	check(Pr.parseMoney("abc") == nil and Pr.parseMoney("5x") == nil and Pr.parseMoney("") == nil, "not money: nil")
	check(Pr.parsePct("+10") == 10 and Pr.parsePct("-25%") == -25 and Pr.parsePct(" 7.5 ") == 7.5 and Pr.parsePct("-100") == nil and Pr.parsePct("lots") == nil, "a percent: +10, -25%, 7.5; not -100 or words")
	check(Pr.diffText(-25) == "25% less than" and Pr.diffText(10) == "10% more than" and Pr.diffText(0) == "the same as" and Pr.pctText(-25) == "-25%" and Pr.pctText(10) == "+10%",
		"{diff}: 25% less than, 10% more than, the same as")

	-- nothing to price with yet
	check(_G.DisenchantFlips == nil and _G.TSM_API == nil, "(neither Disenchant Flips nor TSM is loaded yet)")
	local p, why = Pr.price(7867)
	check(p == nil and why:find("no price for Strange Dust, Lesser Magic Essence", 1, true) ~= nil, "with no prices anywhere: no price, and it names the materials")
	check(rowFor(7867).price:IsShown() and rowFor(7867).price:GetText():find("Price", 1, true) ~= nil, "the row's price button says Price (grey) until there is one")
	p, why = Pr.price(7454)
	check(p == nil and why:find("open your Enchanting window once", 1, true) ~= nil, "an enchant whose materials are not known: open Enchanting once")

	-- Disenchant Flips as its 0.8.0 shows itself: DisenchantFlips.Prices.price(itemID, house) -> price, kind, age, readings;
	-- DisenchantFlips.House.current() / .name(house) (usshadowop/enchant_helper, DisenchantFlips/Prices.lua, House.lua)
	local DFP = { faction = { [10940] = { 45, "live", 20, 5 } }, neutral = { [10938] = { 150, "last", 600, 1 } } }
	_G.DisenchantFlips = {
		House = { current = function() return "faction" end, name = function(h) return h == "neutral" and "neutral auction house" or "Horde auction house" end },
		Prices = { price = function(id, house) local r = DFP[house][id]; if r then return r[1], r[2], r[3], r[4] end end },
		Data = { MATS = { [10940] = "Strange Dust", [10938] = "Lesser Magic Essence" } },
	}
	local each, kind, info = Pr.matPrice(10940)
	check(each == 45 and kind == "live" and info.n == 5, "a material's price: Disenchant Flips' live average (45c, 5 readings)")
	each, kind, info = Pr.matPrice(10938)
	check(each == 150 and kind == "last" and info.other and Pr.sourceText(kind, info) == "last read 10 min ago at the neutral auction house", "none at this house: the other house's, with its age")
	DFP.neutral[10938] = { 150, "live", 5, 3 }
	DFP.faction[10938] = { 160, "last", 3600, 1 }
	each, kind = Pr.matPrice(10938)
	check(each == 150 and kind == "live", "a live price at the other house beats an old one here")
	DFP.faction[10938], DFP.neutral[10938] = nil, { 150, "last", 600, 1 }
	local price, cost, pct, parts = Pr.price(7867)
	check(cost == 6 * 45 + 2 * 150 and pct == 0 and price == 600 and #parts == 2, "Boots - Minor Agility: 6 dust x 45c + 2 essences x 1s 50c = 5s 70c, sold at 6s (rounded to the silver)")
	win.refresh()
	check(rowFor(7867).price:GetText() == "6s", "the row shows it")
	W.tooltipLines = {}
	rowFor(7867).price._scripts.OnEnter(rowFor(7867).price)
	check(table.concat(W.tooltipLines, "|"):find("Raw mat cost 5s 70c", 1, true) ~= nil, "its tooltip: the mat cost and the percent")

	-- the Price box
	W.click(rowFor(7867).price)
	local box = Pr.frame
	check(box:IsShown() and Pr.id == 7867 and Pr.ui.title:GetText() == "Price: Enchant Boots - Minor Agility", "a click on it opens the Price box for that enchant")
	check(Pr.ui.mats[1].name:GetText() == "6 x Strange Dust" and Pr.ui.mats[1].value:GetText():find("45c = 2s 70c", 1, true) and Pr.ui.mats[1].value:GetText():find("live, 5 readings", 1, true),
		"each material: how many, each, for the enchant, and from where")
	check(Pr.ui.mats[2].value:GetText():find("1s 50c = 3s", 1, true) and Pr.ui.mats[2].value:GetText():find("last read 10 min ago", 1, true), "(the essence: last read, its age)")
	check(not Pr.ui.mats[3].name:IsShown() and not EnchSellerHelperPriceMat3:IsShown(), "no more rows than materials")
	check(Pr.ui.cost:GetText():find("5s 70c", 1, true) ~= nil, "the raw AH mat cost")
	W.keys(EnchSellerHelperPricePct, "-25")
	check(ESH.db.priceAdjust[7867] == -25 and Pr.price(7867) == 400, "typing -25 in the percent box: kept, and the price is 4s (5s 70c less 25%, to the silver)")
	check(Pr.ui.pctAfter:GetText():find("4s", 1, true) and Pr.ui.pctAfter:GetText():find("25% less than the mat cost", 1, true), "beside it: the price and what it is")
	local LINE = L(7867) .. " 4s my mats 25% less than raw AH mat cost."
	check(ESH.buildMessage("price:7867", "YELL") == LINE, "the price line, in the owner's words: [enchant] 4s my mats 25% less than raw AH mat cost.")
	check(Pr.ui.preview:GetText():find(LINE, 1, true) ~= nil, "the box previews it, with its length")
	W.sent = {}
	W.click(EnchSellerHelperPriceYell)
	check(#W.sent == 1 and lastSent().msg == LINE and lastSent().chatType == "YELL", "Yell sends it, once")
	W.click(EnchSellerHelperPriceSay)
	check(#W.sent == 2 and lastSent().chatType == "SAY", "Say too")

	-- whispering it, with the usual check
	W.click(EnchSellerHelperPriceWhisper)
	check(wh.isOpen() and wh.recipeID == "price:7867" and wh.ui.enchant.text:GetText():find("(price line)", 1, true), "Whisper opens the whisper list with the price line")
	W.units.nameplate7 = { name = "Pricey", player = true, faction = "Alliance", class = "MAGE", level = 30 }
	W.fire("NAME_PLATE_UNIT_ADDED", "nameplate7")
	wh.refresh()
	local sentOK
	W.press(function() sentOK = wh.whisper("Pricey") end)
	check(sentOK and lastSent().msg == LINE and lastSent().chatType == "WHISPER", "a click on a name whispers them the price line")
	check(wh.checked("pricey") and wh.checked("pricey").enchant == "Enchant Boots - Minor Agility (price line)", "and checks them off")
	local again
	W.press(function() again = select(2, wh.whisper("Pricey")) end)
	check(again == "already whispered", "a second time asks first")
	EnchSellerHelperAskFrame:Hide()
	wh.close()

	-- a price you type for a material
	W.keys(EnchSellerHelperPriceMat2, "1s")
	check(ESH.db.matPrices[10938] == 100 and select(2, Pr.matPrice(10938)) == "yours", "a price typed beside a material is kept and used first")
	check(select(2, Pr.price(7867)) == 6 * 45 + 2 * 100, "the mat cost follows: 4s 70c")
	EnchSellerHelperPriceMat2:SetText("")
	EnchSellerHelperPriceMat2:ClearFocus()
	check(ESH.db.matPrices[10938] == nil and select(2, Pr.matPrice(10938)) == "last", "emptied: the market's price again")
	W.keys(EnchSellerHelperPriceMat1, "lots")
	check(ESH.db.matPrices[10940] == nil, "words that are not money are not kept")
	EnchSellerHelperPriceMat1:ClearFocus()
	check(EnchSellerHelperPriceMat1:GetText() == "", "and the box goes back to what is kept")

	-- the price line, edited
	W.type(EnchSellerHelperPriceLine, "{enchant} for {price} (mats {matcost}, {pct})")
	check(ESH.db.priceLine == "{enchant} for {price} (mats {matcost}, {pct})", "the price line is kept")
	check(ESH.buildMessage("price:7867", "SAY") == L(7867) .. " for 4s (mats 5s 70c, -25%)", "{matcost} and {pct}")
	W.click(EnchSellerHelperPriceLineDefault)
	check(ESH.db.priceLine == nil and Pr.line() == Pr.DEFAULT_LINE, "Default: the starting line again")

	-- this enchant's own buttons send it
	W.click(EnchSellerHelperPriceOn)
	check(Pr.isOn(7867) and select(3, ESH.template(7867, "SAY")) == "price", "ticked: this enchant's buttons send the price line")
	win.refresh()
	check(rowFor(7867).price:GetText():find("4s", 1, true) and rowFor(7867).price:GetText():find("ff40ff40", 1, true), "its price shows green")
	W.run(3)
	W.click(rowFor(7867).send.TRADE)
	check(lastSent().msg == LINE and lastSent().chatType == "CHANNEL", "the row's Trade sends the price line")
	ESH.setTemplate(7867, "Boots {enchant}")
	check(ESH.buildMessage(7867, "SAY") == "Boots " .. L(7867), "a message of its own (Msg) still comes first")
	ESH.setTemplate(7867, nil)
	W.click(EnchSellerHelperPriceOn)
	check(not Pr.isOn(7867) and ESH.buildMessage(7867, "SAY") == ESH.fill((ESH.lineFor("SAY")), L(7867)), "unticked: the usual line again")

	-- {price} in any line
	ESH.db.kindMessages.SAY = "{enchant} only {price}"
	check(ESH.buildMessage(7418, "SAY") == L(7418) .. " only 45c", "{price} in the Say line: each enchant's own price (Bracer: 1 dust, the default 0%)")
	W.slash("pricepct -10")
	check(ESH.db.priceDefault == -10 and ESH.buildMessage(7418, "SAY") == L(7418) .. " only 41c", "/esh pricepct -10: enchants without their own percent are 10% under")
	check(Pr.price(7867) == 400, "an enchant with its own keeps it")
	ESH.Enchants.tick(7418, true)
	ESH.Enchants.tick(7867, true)
	local out, why2 = ESH.buildMessage(ESH.LIST, "SAY")
	check(out == ("%s / %s only 41c / 4s"):format(L(7418), L(7867)), "(0.44.0) two ticked and a bare {price}: each one's price, in the order {enchant} shows them: " .. tostring(out or why2))
	ESH.db.kindMessages.SAY = "{enchant} for {price} ({pct})"
	check(ESH.buildMessage(ESH.LIST, "SAY") == ("%s / %s for 41c / 4s (-10%% / %s)"):format(L(7418), L(7867), Pr.pctText(Pr.pct(7867))), "{pct} differs between them: listed too")
	ESH.db.kindMessages.SAY = "{enchant1} first, then {enchant} at {price}"
	check(ESH.buildMessage(ESH.LIST, "SAY") == ("%s first, then %s at 4s"):format(L(7418), L(7867)), "{enchant1} and {enchant}: a bare {price} is for what {enchant} shows")
	ESH.db.kindMessages.SAY = "{enchant1} {price1}, {enchant2} {price2}"
	check(ESH.buildMessage(ESH.LIST, "SAY") == ("%s 41c, %s 4s"):format(L(7418), L(7867)), "{price1}, {price2}: each ticked enchant's price")
	ESH.Enchants.untickAll()
	ESH.db.kindMessages.SAY = "{bracer1} for {price}"
	check(ESH.buildMessage(ESH.LIST, "SAY") == L(7418) .. " for 41c", "a line that names its one enchant: {price} is that one's")
	DFP.faction[10940] = nil
	out, why2 = ESH.buildMessage(7418, "SAY")
	check(out == nil and why2:find("no price for Enchant Bracer - Minor Health", 1, true) ~= nil, "no price for a material: the line is not sent (never a wrong figure)")
	W.sent = {}
	W.click(rowFor(7418).send.SAY)
	check(#W.sent == 0, "the row's Say sends nothing")

	-- TSM when Disenchant Flips has nothing; Disenchant Flips failing is not an error
	_G.TSM_API = { GetCustomPriceValue = function(src, item) if src == "DBMarket" and item == "i:10940" then return 50 end end }
	each, kind = Pr.matPrice(10940)
	check(each == 50 and kind == "tsm", "no Disenchant Flips price: TSM's DBMarket")
	_G.DisenchantFlips.Prices.price = function() error("boom") end
	each, kind = Pr.matPrice(10940)
	check(each == 50 and kind == "tsm", "an error in Disenchant Flips does not break pricing")
	_G.DisenchantFlips, _G.TSM_API = nil, nil
	Pr.paint()
	check(Pr.ui.source:GetText():find("Disenchant Flips is not loaded", 1, true) ~= nil, "without Disenchant Flips the box says so")

	-- /esh price
	box:Hide()
	W.chat = {}
	W.slash("price minor health")
	check(box:IsShown() and Pr.id == 7418 and lastChat("Enchant Bracer - Minor Health: no price yet") ~= nil, "/esh price <name> opens the box for it and says the price")
	box:Hide()
	ESH.db.kindMessages, ESH.db.priceDefault, ESH.db.priceAdjust = {}, 0, {}
	W.units.nameplate7 = nil
	win.refresh()
end

print("== the auction house scan of every material (0.43.0)")
do
	local Pr, S = ESH.Pricing, ESH.Scan
	if not win.isShown() then W.slash("") end
	ESH.db.matPrices, ESH.db.ahScan = {}, {}
	ESH.char.enchants[7418].reagents = { { items = { 10940 }, need = 1 } }
	ESH.char.enchants[7867].reagents = { { items = { 10940 }, need = 6 }, { items = { 10938 }, need = 2 } }
	ESH.char.enchants[7454].reagents = { { items = { 3371 }, need = 1 }, { items = { 10938 }, need = 1 } } -- an empty vial: Disenchant Flips never prices it
	for id, e in pairs(ESH.char.enchants) do if id ~= 7418 and id ~= 7867 and id ~= 7454 then e.reagents = nil end end
	W.itemNames[3371] = "Empty Vial"
	local ids, uses = S.mats()
	check(#ids == 3 and uses[10940] == 2 and uses[10938] == 2 and uses[3371] == 1, "the materials of every recipe on the list, each once, with how many recipes use it")

	W.ah.searches = {}
	W.run(1)
	check(#W.ah.searches == 0, "no scan while the auction house is closed")
	S.open()
	check(S.ui.summary:GetText():find("No AH scan yet", 1, true) ~= nil and not EnchSellerHelperMatsScan:IsEnabled(), "the AH mats window: no scan yet, Scan now off away from the auction house")

	-- the auction house opens with the window open; the vial's item data is not loaded yet
	W.itemLevels = { [10940] = 15, [10938] = 20 }
	W.ah.listed = { [10940] = { level = 15, minPrice = 40, totalQuantity = 300 }, [3371] = { level = 5, minPrice = 4, totalQuantity = 80 } }
	W.fire("AUCTION_HOUSE_SHOW")
	W.run(1)
	check(#W.ah.searches == 0 and S.busy() and S.state == "loading" and #W.loadRequests > 0, "first the item data the game has not loaded is asked for and waited for")
	W.itemLevels[3371] = 5
	W.run(1)
	local q = W.ah.searches[1]
	check(#W.ah.searches == 1 and q and #q.keys == 3 and not q.hw, "then one SearchForItemKeys for all three, from no click (it is not restricted)")
	local levels = {}
	for _, k in ipairs(q and q.keys or {}) do levels[k.itemID] = k.itemLevel end
	check(levels[10940] == 15 and levels[3371] == 5, "each key carries the item's level (Forever files commodities so)")
	check(S.ui.summary:GetText():find("asked for 3 materials", 1, true) ~= nil, "the window says it is asking")
	W.answerAH()
	check(not S.busy(), "the answer ends the scan")
	local each, kind, info = Pr.matPrice(3371)
	check(each == 4 and kind == "ah" and info.n == 80 and Pr.sourceText(kind, info) == "AH scan 0 s ago, 80 up", "the vial now has a price: the lowest listed, from the scan")
	check(Pr.matPrice(10938) == nil, "the essence is not listed: still no price")
	local h = S.house()
	check(h.at and h.found == 2 and h.asked == 3 and h.prices[10938].n == 0, "kept: when, 2 of 3 listed, the essence as none listed")
	check(S.ui.summary:GetText():find("Last AH scan 0 s ago: 2 of 3 materials listed", 1, true) ~= nil, "the window: when the last scan ran, and how many were listed")
	local seen = {}
	for _, r in ipairs(S.ui.rows) do if r.name:IsShown() then seen[r.name:GetText()] = r end end
	check(seen["Empty Vial"] and seen["Empty Vial"].each:GetText() == "4c" and seen["Empty Vial"].from:GetText():find("AH scan", 1, true)
		and seen["Lesser Magic Essence"] and seen["Lesser Magic Essence"].from:GetText():find("none listed at the last scan", 1, true),
		"each material's row: its price and where it comes from, or none listed")
	check(win.ui.status:GetText():find("AH scan 0 s ago", 1, true) ~= nil, "the main window's status line names the last scan")

	-- once per visit, and not again within ten minutes
	W.run(5)
	check(#W.ah.searches == 1, "one scan per visit")
	W.fire("AUCTION_HOUSE_CLOSED")
	W.fire("AUCTION_HOUSE_SHOW")
	W.run(1)
	check(#W.ah.searches == 1, "back at the auction house within 10 minutes: no new scan by itself")
	-- Scan now: asks again; a closed gate waits for it
	W.ah.ready = false
	check(EnchSellerHelperMatsScan:IsEnabled(), "Scan now is on at the auction house")
	W.click(EnchSellerHelperMatsScan)
	W.run(1)
	check(#W.ah.searches == 1 and S.state == "waiting", "Scan now waits while the auction house's gate is closed")
	W.ah.ready = true
	W.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
	check(#W.ah.searches == 2, "and asks when it opens")
	W.ah.listed[10938] = { level = 20, minPrice = 130, totalQuantity = 12 }
	W.answerAH()
	each, kind = Pr.matPrice(10938)
	check(each == 130 and kind == "ah", "a material listed since is priced")

	-- the Price box names the scan and uses it; a typed price still wins; Disenchant Flips comes after a fresh scan
	Pr.open(7454)
	check(Pr.ui.source:GetText():find("Last AH scan", 1, true) ~= nil, "the Price box says when the last scan ran")
	check(Pr.ui.mats[1].value:GetText():find("4c = 4c", 1, true) and Pr.ui.mats[1].value:GetText():find("AH scan", 1, true), "and shows each material's scanned price and its source")
	local cost = Pr.cost(7454)
	check(cost == 134, "the enchant's mat cost comes from the scan: 4c + 1s 30c")
	ESH.db.matPrices[3371] = 10
	check(select(2, Pr.matPrice(3371)) == "yours", "a typed price still comes first")
	ESH.db.matPrices = {}
	_G.DisenchantFlips = { House = { current = function() return "faction" end, name = function() return "auction house" end },
		Prices = { price = function(id) if id == 10938 then return 150, "live", 5, 3 end end } }
	check(select(2, Pr.matPrice(10938)) == "ah", "a scan less than a day old comes before Disenchant Flips")
	W.now = W.now + 25 * 3600
	check(select(2, Pr.matPrice(10938)) == "live" and select(2, Pr.matPrice(3371)) == "ah", "a day later Disenchant Flips comes first; the old scan still prices what it does not read")
	_G.DisenchantFlips = nil

	-- the auction house closing mid-scan gives up quietly
	W.click(EnchSellerHelperMatsScan)
	W.fire("AUCTION_HOUSE_CLOSED")
	check(not S.busy() and S.ui.summary:GetText():find("closed before the scan finished", 1, true) ~= nil, "closing the auction house mid-scan stops it, and says so")
	W.run(1)
	-- /esh mats
	S.close()
	W.slash("mats")
	check(S.isOpen(), "/esh mats opens the window")
	-- (0.57.0) every material on one list, the window as tall as it needs, no scrolling
	local many = {}
	for i = 1, 30 do many[#many + 1] = { items = { 50000 + i }, need = 1 } end
	ESH.char.enchants[7454].reagents = many
	S.paint()
	local shown = 0
	for _, r in ipairs(S.ui.rows) do if r.name:IsShown() then shown = shown + 1 end end
	check(shown == #S.mats() and shown >= 30 and S.frame:GetHeight() == 120 + shown * S.ROW_H, "(0.57.0) all the materials show at once, the window sized to fit")
	check(not S.ui.count:GetText():find("scroll", 1, true), "(0.57.0) nothing to scroll")
	ESH.char.enchants[7454].reagents = nil
	S.paint()
	W.click(EnchSellerHelperMatsCloseButton)
	check(not S.isOpen(), "Close closes it")
	check(#W.violations == 0, "no restricted call along the way")
	Pr.close()
	ESH.char.enchants[7454].reagents = nil
	ESH.db.ahScan = {}
end

print("== the Restock window (0.74.0)")
do
	local Pr, S, R = ESH.Pricing, ESH.Scan, ESH.Restock
	local function matRow(name) for _, r in ipairs(R.ui.mats) do if r.name:IsShown() and r.name:GetText() == name then return r end end end
	-- the row of an enchant, scrolled to when it is further down (slot headings take rows too)
	local function enchRow(id)
		for offset = 0, 60 do
			if offset > 0 then
				if #R.enchantRows() <= offset + R.ENCH_ROWS - 1 then break end
				R.ui.enchOffset = offset; R.paint()
			end
			for _, r in ipairs(R.ui.ench) do if r.name:IsShown() and r.id == id then return r end end
			if offset == 0 and R.ui.enchOffset ~= 0 then R.ui.enchOffset = 0; R.paint() end
		end
		R.ui.enchOffset = 0; R.paint()
		for _, r in ipairs(R.ui.ench) do if r.name:IsShown() and r.id == id then return r end end
	end
	local function lineOf(id) for _, l in ipairs(R.lines()) do if l.id == id then return l end end end
	-- 7418: 1 Strange Dust; 7867: 6 Strange Dust + 2 Lesser Magic Essence; 7454: 1 Empty Vial + 1 Lesser Magic Essence
	W.fire("AUCTION_HOUSE_CLOSED")
	win.frame:Hide(); S.close()
	local kept = {}
	for id, e in pairs(ESH.char.enchants) do kept[id] = e.reagents end
	ESH.char.enchants[7418].reagents = { { items = { 10940 }, need = 1 } }
	ESH.char.enchants[7867].reagents = { { items = { 10940 }, need = 6 }, { items = { 10938 }, need = 2 } }
	ESH.char.enchants[7454].reagents = { { items = { 3371 }, need = 1 }, { items = { 10938 }, need = 1 } }
	W.itemNames[3371] = "Empty Vial"
	ESH.db.matPrices, ESH.db.ahScan, ESH.db.restockCap, ESH.db.restockOverPct = {}, {}, nil, nil
	ESH.char.restock, ESH.char.restockMail = nil, nil
	_G.TSM_API = nil
	W.bags = { [10940] = 5 }
	W.money = 100000
	W.itemLevels = { [10940] = 15, [10938] = 20, [3371] = 5 }
	W.ah.searches, W.ah.queries, W.ah.started, W.ah.confirmed, W.ah.cancelled = {}, {}, {}, {}, 0

	check(type(EnchSellerHelperRestockButton) == "table" and not R.isOpen(), "the main window has a Restock button; the window starts closed")
	W.slash("restock")
	check(R.isOpen(), "/esh restock opens it")
	check(R.ui.matEmpty:GetText():find("Type a number of casts", 1, true) ~= nil and #R.lines() == 0, "no numbers yet: no materials, and it says what to do")
	check(enchRow(7418) and enchRow(7867) and enchRow(7454) and enchRow(7418).casts:GetText() == "", "every enchant on the list has a Casts box, empty to start with")
	do -- (0.75.0) drawn as the main window draws an enchant
		local r, headers = enchRow(7418), 0
		for _, x in ipairs(R.ui.ench) do if x.header:IsShown() and x.header:GetText() ~= "" then headers = headers + 1; check(not x.casts:IsShown() and not x.skill:IsShown(), "a slot heading has no Casts box and no arrow: " .. x.header:GetText()) end end
		check(headers >= 1, "(0.75.0) the enchants sit under their slot headings, as in the main window")
		check(r.name:GetText():find(win.shortName(ESH.char.enchants[7418]), 1, true) == 1, "an enchant shows its name without the slot: " .. tostring(r.name:GetText()))
		local n = ESH.Enchants.count(7418)
		check(r.name:GetText():find(ESH.countText(7418), 1, true) ~= nil and (not (n and n > 0) or r.name:GetText():find("[" .. n .. "]", 1, true) ~= nil), "with [n], how many you can cast now, when any: " .. tostring(n))
		local codes = ESH.Classes.codesAfter(7418)
		check(codes == "" or r.name:GetText():find(codes, 1, true) ~= nil, "and the class codes the main window shows")
		check(r.can == nil, "the Can cast now column is gone")
		local d = ESH.Enchants.skillUp(7418)
		check((d ~= nil) == (r.skill:IsShown() and true or false), "the skill-up arrow shows when the enchant gives skill")
	end

	-- type the casts: 3 of 7418, 2 of 7867
	W.type(enchRow(7418).casts, "3")
	W.type(enchRow(7867).casts, "2")
	check(R.casts(7418) == 3 and R.casts(7867) == 2 and ESH.char.restock[7454] == nil, "a typed number is kept per character")
	local dust, ess = lineOf(10940), lineOf(10938)
	check(#R.lines() == 2 and dust.need == 15 and dust.have == 5 and dust.left == 10, "Strange Dust: 3 x 1 + 2 x 6 = 15 needed, 5 held, 10 to buy")
	check(ess.need == 4 and ess.have == 0 and ess.left == 4, "Lesser Magic Essence: 2 x 2 = 4 to buy")
	check(dust.status == "nocap" and matRow("Strange Dust").status:GetText():find("type a most", 1, true) ~= nil, "no price anywhere yet: the line asks for a most")
	check(R.ui.next:GetText():find("Open the auction house", 1, true) ~= nil and not EnchSellerHelperRestockBuy:IsEnabled(), "away from the auction house: Buy is off and the window says why")
	W.click(EnchSellerHelperRestockOnly)
	check(enchRow(7454) == nil and enchRow(7418) ~= nil, "Only with a number: the others leave the list")
	W.click(EnchSellerHelperRestockOnly)

	-- the auction house opens with only this window open: the materials are scanned (priced out)
	W.ah.listed = { [10940] = { level = 15, minPrice = 40, totalQuantity = 300 }, [10938] = { level = 20, minPrice = 130, totalQuantity = 12 } }
	W.ah.rows = { [10940] = { level = 15, { 40, 6 }, { 45, 100 }, { 80, 200 } }, [10938] = { level = 20, { 130, 12 } } }
	W.fire("AUCTION_HOUSE_SHOW")
	W.run(1)
	check(#W.ah.searches == 1 and not W.ah.searches[1].hw and #W.ah.queries == 0, "open at the auction house: the AH mats scan runs by itself, and no listing is read while it is out")
	W.answerAH()
	dust = lineOf(10940)
	check(dust.low == 40 and dust.cap == 50 and dust.typed == false and dust.status == "buy", "the scan prices it: lowest 40c, pay at most 25% over that (50c), buy")
	check(matRow("Strange Dust").low:GetText() == "40c" and matRow("Strange Dust").cap:GetText() == "50c", "the row shows the lowest price and the most")
	check(R.ui.total:GetText():find("To buy: 14 units of 2 materials, about 9s 20c", 1, true) ~= nil, "the total: 10 x 40c + 4 x 1s 30c: " .. tostring(R.ui.total:GetText()))

	-- the next line's listings are read before any press
	W.run(1)
	local q = W.ah.queries[1]
	check(#W.ah.queries == 1 and q.id == 10938 and q.level == 20 and not q.refresh and not q.hw, "then the first line still short (by name) has its listings read: one search, with the item's level")
	check(R.ui.next:GetText():find("Reading the listings of Lesser Magic Essence", 1, true) ~= nil, "the window says what it is reading")
	W.press(function() R.press() end)
	check(#W.ah.started == 0 and lastChat("still reading the listings") ~= nil, "a press while the read is out buys nothing and says so")
	W.answerRows()
	check(R.prep and R.prep.id == 10938 and R.prep.qty == 4 and R.prep.maxTotal == 4 * 162, "the rows decide: 4 essences, at most 4 x 1s 62c")
	check(R.ui.next:GetText():find("4 Lesser Magic Essence for about 5s 20c", 1, true) ~= nil, "and the window says what a press would buy: " .. tostring(R.ui.next:GetText()))
	W.run(2)
	check(#W.ah.queries == 1, "a ready decision is not read again at once")

	-- the press: one purchase, inside the click, confirmed on its quote
	W.click(EnchSellerHelperRestockBuy)
	local p = W.ah.started[1]
	check(#W.ah.started == 1 and p.id == 10938 and p.qty == 4 and p.hw, "Buy: one StartCommoditiesPurchase for 4, inside the click")
	check(#W.ah.confirmed == 0, "nothing is confirmed before the quote")
	W.click(EnchSellerHelperRestockBuy)
	check(#W.ah.started == 1, "a second click while it is on its way buys nothing")
	W.run(1)
	check(#W.ah.queries == 1, "and nothing is read while a purchase is on its way")
	W.quote()
	check(#W.ah.confirmed == 1 and W.ah.confirmed[1].qty == 4 and W.ah.cancelled == 0, "the quote is within the most: confirmed")
	W.purchased(true)
	check(ESH.char.restockMail[10938] == 4 and lineOf(10938).left == 0 and lineOf(10938).status == "mail", "bought: 4 in the mail, nothing left to buy of it")
	check(lastChat("bought 4 Lesser Magic Essence for 5s 20c (1s 30c each)") ~= nil, "chat says what was bought and for how much")
	local logged = false
	for _, e in ipairs(ESH.db.log) do if e.k == "gold" and e.m:find("bought 4 Lesser Magic Essence", 1, true) then logged = true end end
	check(logged, "and the log has it (Gold)")

	-- the next line: only the units at or under the most, and 90% of them when that is all there is
	W.run(1)
	check(#W.ah.queries == 2 and W.ah.queries[2].id == 10940, "the next line is read: Strange Dust")
	W.answerRows()
	check(R.prep.id == 10940 and R.prep.qty == 10 and R.prep.expect == 6 * 40 + 4 * 45, "10 dust: 6 at 40c and 4 at 45c; the 80c ones are over the most")
	W.ah.rows[10940] = { level = 15, { 40, 6 }, { 80, 200 } }
	R.prep = nil
	W.run(1)
	check(W.ah.queries[#W.ah.queries].id == 10940 and W.ah.queries[#W.ah.queries].refresh, "read again: a refresh, since the client holds its rows")
	W.answerRows()
	check(R.prep.qty == 5, "only 6 under the most and 10 wanted: 5 asked for (90%: a purchase is all or nothing)")
	-- the listings move before the quote: over the most, so it is cancelled
	W.click(EnchSellerHelperRestockBuy)
	W.ah.rows[10940] = { level = 15, { 80, 200 } }
	W.quote()
	check(#W.ah.confirmed == 1 and W.ah.cancelled == 1 and R.inflight == nil, "a quote over units x the most is cancelled, not confirmed")
	check(lastChat("not bought") ~= nil and (ESH.char.restockMail[10940] or 0) == 0, "and it says so; nothing counted as bought")
	W.run(1)
	W.answerRows()
	check(R.prep == nil and lineOf(10940).low == 80 and lineOf(10940).status == "over", "read again: 80c now, over the most, so the line waits")
	check(R.ui.next:GetText():find("Nothing listed at or under what you pay at most", 1, true) ~= nil, "the window says nothing is cheap enough")
	local reads = #W.ah.queries
	W.run(10)
	check(#W.ah.queries == reads, "a line over its most is not read over and over")
	W.click(EnchSellerHelperRestockBuy)
	check(#W.ah.started == 2 and lastChat("nothing listed at or under") ~= nil, "Buy then buys nothing and says why")

	-- a most typed in the line's box
	local row = matRow("Strange Dust")
	row.cap:SetFocus()
	W.type(row.cap, "1s")
	row.cap._scripts.OnEnterPressed(row.cap)
	check(ESH.db.restockCap[10940] == 100 and lineOf(10940).cap == 100 and lineOf(10940).typed and lineOf(10940).status == "buy", "Pay at most typed (1s): kept, and the line buys again")
	W.run(1)
	W.answerRows()
	check(R.prep and R.prep.qty == 10 and R.prep.maxTotal == 1000, "10 at up to 1s each")
	-- a failed purchase: errors for a moment, then again
	W.click(EnchSellerHelperRestockBuy)
	W.quote()
	W.purchased(false)
	check(R.inflight == nil and lastChat("failed") ~= nil and (ESH.char.restockMail[10940] or 0) == 0, "the purchase failed: said, nothing counted")
	check(R.busy(true) == "ours", "right after a failure nothing goes out (the house answers errors for about 0.3 s)")
	W.run(1)
	W.answerRows()
	W.click(EnchSellerHelperRestockBuy)
	W.quote()
	W.purchased(true)
	check(ESH.char.restockMail[10940] == 10 and R.total() == 0, "bought on the next press: 10 in the mail, nothing left to buy")
	check(R.ui.next:GetText() == "Nothing left to buy.", "the window says so")
	local bought = #W.ah.started
	W.click(EnchSellerHelperRestockBuy)
	check(#W.ah.started == bought and lastChat("nothing left to buy") ~= nil, "Buy with nothing left buys nothing")

	-- the gate: closed, Item Sniper scanning, the mouse on the game's window
	W.type(enchRow(7418).casts, "20")
	check(lineOf(10940).left == 17, "more casts wanted: 32 needed, 5 held, 10 in the mail, 17 to buy")
	reads = #W.ah.queries
	W.ah.ready = false
	W.run(1)
	check(#W.ah.queries == reads and R.ui.next:GetText():find("the auction house is busy", 1, true) ~= nil, "the gate closed: no read, and the window says it waits")
	W.ah.ready = true
	_G.ItemSniper = { IsScanning = function() return true end }
	W.run(1)
	check(#W.ah.queries == reads and R.busy(true) == "itemsniper", "Item Sniper scanning: nothing goes out, not for a press either")
	W.click(EnchSellerHelperRestockBuy)
	check(#W.ah.queries == reads and lastChat("Item Sniper is scanning") ~= nil, "the press says who it waits for")
	_G.ItemSniper = nil
	_G.AuctionHouseFrame = CreateFrame("Frame", nil, UIParent)
	local inside = CreateFrame("Frame", nil, AuctionHouseFrame)
	function GetMouseFoci() return { inside } end
	W.run(1)
	check(#W.ah.queries == reads and R.busy(false) == "hand" and R.busy(true) == nil, "the mouse on the game's auction house window: no read of its own, a press still goes")
	GetMouseFoci = nil
	_G.AuctionHouseFrame = nil
	W.run(1)
	check(#W.ah.queries == reads + 1, "then it reads")
	W.answerRows()

	-- an item that does not stack is left to the player
	W.ah.gear = { [3371] = true }
	W.type(enchRow(7454).casts, "1")
	R.prep = nil
	ESH.db.restockCap[10940] = 1
	ESH.db.restockCap[3371] = 100
	W.ah.listed[3371] = { level = 5, minPrice = 4, totalQuantity = 80 }
	W.click(EnchSellerHelperRestockScan)
	W.run(1)
	W.answerAH()
	reads = #W.ah.queries
	W.run(1)
	local vialReads = 0
	for i = reads + 1, #W.ah.queries do if W.ah.queries[i].id == 3371 then vialReads = vialReads + 1 end end
	check(lineOf(3371).status == "hand" and vialReads == 0 and W.ah.queries[#W.ah.queries].id == 10938, "a material that does not stack: not read, marked to buy by hand, and the next line is read instead")
	W.answerRows()
	W.ah.gear = nil
	R.notStackable = {}

	-- the mail: taken units leave the Mail column
	check(lineOf(10938).mail == 4, "(4 essences are in the mail)")
	W.fire("MAIL_SHOW")
	W.bags[10938] = 3
	W.fire("BAG_UPDATE_DELAYED")
	check(ESH.char.restockMail[10938] == 1 and lineOf(10938).have == 3 and lineOf(10938).left == 1, "3 taken from the mail: 1 still in it; 5 needed now, so 1 to buy")
	W.bags[10938] = 4
	W.fire("BAG_UPDATE_DELAYED")
	W.fire("MAIL_CLOSED")
	check(ESH.char.restockMail[10938] == nil, "all taken: the Mail column is empty for it")
	W.bags[10940] = 9
	W.fire("BAG_UPDATE_DELAYED")
	check(ESH.char.restockMail[10940] == 10, "bags changing away from the mailbox do not touch it")
	W.click(EnchSellerHelperRestockMailTaken)
	check(next(ESH.char.restockMail) == nil, "Mail taken empties the column by hand")

	-- the percent
	ESH.db.restockCap = {}
	R.ui.pct:SetFocus()
	W.type(R.ui.pct, "50")
	R.ui.pct._scripts.OnEnterPressed(R.ui.pct)
	check(R.overPct() == 50 and lineOf(10938).cap == 195, "the percent box: 50% over 1s 30c is 1s 95c")
	_G.TSM_API = { GetCustomPriceValue = function(_, item) if item == "i:10938" then return 100 end end }
	check(lineOf(10938).cap == 150, "TSM's market price comes before the scan's lowest as the usual price")
	ESH.db.matPrices[10938] = 80
	check(lineOf(10938).cap == 120, "and a price you typed in a Price box before both")
	ESH.db.matPrices, _G.TSM_API = {}, nil
	ESH.db.restockOverPct = nil

	-- the key, the window closed, paused
	local started = #W.ah.started
	R.prep = nil
	W.run(1); W.answerRows()
	W.press(function() EnchSellerHelper_RestockBuy("up") end)
	check(#W.ah.started == started, "the key: nothing on the key going up")
	if R.prep then
		W.press(function() EnchSellerHelper_RestockBuy("down") end)
		check(#W.ah.started == started + 1, "the key buys as the button does")
		W.quote(); W.purchased(true)
	end
	R.close()
	reads, started = #W.ah.queries, #W.ah.started
	W.run(30)
	W.press(function() EnchSellerHelper_RestockBuy("down") end)
	check(#W.ah.queries == reads and #W.ah.started == started, "with the window closed nothing is read and the key does nothing")
	R.open()
	ESH.setPaused(true, true)
	check(not R.isOpen(), "paused: the window closes")
	W.run(30)
	W.press(function() R.press() end)
	check(#W.ah.queries == reads and #W.ah.started == started, "paused: nothing is read or bought")
	ESH.setPaused(false, true)
	check(R.isOpen(), "resumed: it is back")

	-- (0.75.0) Slot headings off, and the orders
	do
		local function ids() local t = {}; for _, r in ipairs((R.enchantRows())) do if r.id then t[#t + 1] = r.id end end return t end
		local function headers() local n = 0; for _, r in ipairs((R.enchantRows())) do if r.header then n = n + 1 end end return n end
		local function isSorted(t, key, back)
			local seenNil = false
			for i = 1, #t do
				local k = key(t[i])
				if k == nil then seenNil = true
				elseif seenNil then return false
				elseif i > 1 and key(t[i - 1]) ~= nil and ((not back and key(t[i - 1]) > k) or (back and key(t[i - 1]) < k)) then return false end
			end
			return true
		end
		ESH.db.restockSlots, ESH.db.restockSort, ESH.db.restockSortBack = nil, nil, nil
		R.ui.find, R.ui.only = "", false
		R.paint()
		local all = #ids()
		check(R.slotsOn() and headers() >= 2 and EnchSellerHelperRestockSlots:GetChecked(), "Slot headings is ticked to start with")
		W.click(EnchSellerHelperRestockSlots)
		check(ESH.db.restockSlots == false and headers() == 0 and #ids() == all, "unticked: one list, no headings, every enchant still there")
		local r = enchRow(7418)
		check(r and r.name:GetText():find(" - ", 1, true) ~= nil and r.name:GetText():find("^Enchant ") == nil, "and each name carries its slot: " .. tostring(r and r.name:GetText()))
		ESH.db.matPrices = { [10940] = 10, [10938] = 100, [3371] = 5 }
		W.click(EnchSellerHelperRestockSort_price)
		local cost = function(id) return (Pr.cost(id)) end
		check(R.sort() == "price" and isSorted(ids(), cost, false) and ids()[1] == 7418, "Price: the cheapest materials first (1 dust), unpriced last")
		W.click(EnchSellerHelperRestockSort_price)
		check(select(2, R.sort()) == true and isSorted(ids(), cost, true), "Price again: dearest first, unpriced still last")
		ESH.char.enchants[7418].skillUp, ESH.char.enchants[7867].skillUp, ESH.char.enchants[7454].skillUp = { d = 2, n = 1 }, { d = 0, n = 3 }, { d = 1, n = 1 }
		W.click(EnchSellerHelperRestockSort_skill)
		local skill = function(id) return R.sortKey("skill", id) end
		local order = ids()
		local at = {}
		for i, id in ipairs(order) do at[id] = i end
		check(R.sort() == "skill" and isSorted(order, skill, false) and at[7867] < at[7454] and at[7454] < at[7418], "Level up: orange before yellow before green, none last")
		W.click(EnchSellerHelperRestockSlots)
		check(R.slotsOn() and headers() >= 2 and #ids() == all, "Slot headings back on: the order sorts inside each heading")
		W.click(EnchSellerHelperRestockSort_list)
		check(R.sort() == "list", "List: the main window's order again")
		ESH.db.matPrices = {}
	end

	-- (0.94.0) casts on enchants that are not on screen
	do
		local kept, keptRestock = ESH.char.enchants, ESH.char.restock
		ESH.char.enchants, ESH.char.restock = {}, {}
		for i = 1, 30 do
			ESH.char.enchants[i] = { name = ("Enchant Boots - Test %02d"):format(i), slot = "Boots", enchant = true, reagents = { { items = { 10940 }, need = 1 } } }
		end
		ESH.db.restockSlots = false
		R.ui.find, R.ui.only, R.ui.enchOffset = "", false, 0
		local text = function() return R.ui.off:GetText() or "" end
		local wheel = function(d) R.ui.enchArea:GetScript("OnMouseWheel")(R.ui.enchArea, d) end
		R.setCasts((R.enchantRows())[1].id, 3)
		R.paint()
		check(text() == "" and not R.ui.offButton:IsShown(), "casts on screen only: no line, no button")
		local ids = {}
		for i, r in ipairs((R.enchantRows())) do ids[i] = r.id end
		R.setCasts(ids[R.ENCH_ROWS], 1)
		R.paint()
		check(text() == "", "the last row on screen counts as seen")
		R.setCasts(ids[R.ENCH_ROWS + 1], 5)
		R.setCasts(ids[30], 2)
		R.paint()
		check(text():find("2 more enchants with casts, 7 casts (2 below)", 1, true) ~= nil and R.ui.offButton:IsShown(), "casts further down: said, with how many: " .. text())
		for _ = 1, 20 do wheel(-1) end
		check(text():find("3 more enchants with casts, 9 casts (3 above)", 1, true) ~= nil, "scrolled to the end: the ones above are said: " .. text())
		W.type(EnchSellerHelperRestockFind, "Test 30")
		check(text():find("3 left out by Find", 1, true) ~= nil, "Find leaves some out: said: " .. text())
		W.tooltipLines = {}
		R.ui.offButton:GetScript("OnEnter")(R.ui.offButton)
		check(#W.tooltipLines == 4 and table.concat(W.tooltipLines, "|"):find("5 x Boots - Test", 1, true) ~= nil, "the button's tooltip names them")
		W.click(EnchSellerHelperRestockShowThem)
		check(R.ui.only and R.ui.find == "" and EnchSellerHelperRestockOnly:GetChecked() and #R.enchantRows() == 4 and text() == "", "Show them: Find emptied, only the 4 with a number, all on screen")
		for i = 1, 30 do R.setCasts(i, 1) end
		R.paint()
		check(R.ui.offButton:GetText() == "Next ones" and text():find("(20 below)", 1, true) ~= nil, "more than fit: " .. text())
		W.click(EnchSellerHelperRestockShowThem)
		check(text():find("(10 above, 10 below)", 1, true) ~= nil, "a click shows the next ten: " .. text())
		W.click(EnchSellerHelperRestockShowThem)
		W.click(EnchSellerHelperRestockShowThem)
		check(R.ui.enchOffset == 0, "after the last ones, the first again")
		ESH.char.enchants, ESH.char.restock = kept, keptRestock
		R.ui.only, ESH.db.restockSlots = false, nil
		R.paint()
	end

	-- Clear casts, and the slash words
	W.click(EnchSellerHelperRestockClear)
	check(next(ESH.char.restock) == nil and #R.lines() == 0, "Clear casts takes every number off")
	R.setCasts(7418, 2)
	W.slash("restock clear")
	check(R.casts(7418) == 0, "/esh restock clear does the same")
	W.fire("AUCTION_HOUSE_CLOSED")
	R.close()
	S.close()
	W.bags, W.itemLevels = {}, { [10940] = 15, [10938] = 20 }
	for id, e in pairs(ESH.char.enchants) do e.reagents = kept[id] end
	ESH.db.ahScan, ESH.db.restockCap = {}, {}
	W.ah.searches = {}
	check(#W.violations == 0, "no purchase was ever started outside a click")
end

print("== the universal cut in Settings, {cut} / [cut] and the Cut button (0.27.0, 0.29.0)")
do
	local Pr = ESH.Pricing
	local S = ESH.Settings
	local L = function(id) return ESH.Enchants.link(id) end
	-- Minor Agility: 6 x 1s + 2 x 3s = 12s raw mat cost
	ESH.char.enchants[7867].reagents = { { items = { 10940 }, need = 6 }, { items = { 10938 }, need = 2 } }
	ESH.db.matPrices = { [10940] = 100, [10938] = 300 }
	ESH.db.priceAdjust = {}
	S.open()
	check(EnchSellerHelperSettingsCut ~= nil and EnchSellerHelperSettingsCut:GetText() == "0%", "Settings has a Universal cut box, 0% to start with")
	W.type(EnchSellerHelperSettingsCut, "-25")
	check(ESH.db.priceDefault == -25 and EnchSellerHelperSettingsCut:GetText() == "-25%", "-25 is kept as a 25% undercut")
	check(S.ui.cutHint:GetText():find("(25% under AH mat cost)", 1, true) ~= nil, "the line under it says what {cut} puts in now")
	check(Pr.pct(7418) == -25, "an enchant without its own percent is priced with the universal cut")
	local out, why = ESH.fill("Get {enchant} now for {cut}", L(7867), { 7867 })
	check(out == "Get " .. L(7867) .. " now for 9s (25% under AH mat cost)", "{cut}: the price at the cut, then the cut: " .. tostring(out or why))
	out, why = ESH.fill("Get {enchant} now for [CUT], [Cut]", L(7867), { 7867 })
	check(out == "Get " .. L(7867) .. " now for 9s (25% under AH mat cost), 9s (25% under AH mat cost)", "[cut], any case, is {cut}: " .. tostring(out or why))
	ESH.db.priceAdjust[7867] = 50
	check(ESH.fill("{cut}", L(7867), { 7867 }) == L(7867) .. " 9s (25% under AH mat cost)", "{cut} is always the universal cut, whatever the enchant's own percent")
	ESH.db.priceAdjust = {}
	out, why = ESH.fill("{enchant1} {cut1}, {enchant2} {cut2}", { L(7867), L(7867) }, { 7867, 7867 })
	check(out ~= nil and select(2, out:gsub("9s %(25%% under", "")) == 2, "{cut1}, {cut2} for several enchants")
	out, why = ESH.fill("{enchant} for {cut}", { L(7867), L(7418) }, { 7867, 7418 })
	check(out ~= nil and out:find("^" .. L(7867):gsub("%p", "%%%0") .. " / ") and out:match(" for %S+ / %S+ %(25%% under AH mat cost%)$") ~= nil, "(0.44.0) a bare {cut} with several enchants: each price in order, then the cut once: " .. tostring(out or why))
	ESH.char.enchants[7418].reagents = { { items = { 99999 }, need = 1 } }
	out, why = ESH.fill("{cut}", L(7418), { 7418 })
	check(out == nil and why:find("no price", 1, true) ~= nil, "no price for a material: the line is refused, with why")
	check(ESH.fill("{cut]", L(7867), { 7867 }) == L(7867) .. " {cut]", "a mismatched bracket is left as typed")
	check(not ESH.hasNamed("{cut} off") and not ESH.hasNamed("{cut2}"), "{cut} is not taken for an enchant's own variable")
	W.type(EnchSellerHelperSettingsCut, "x")
	check(ESH.db.priceDefault == -25 and EnchSellerHelperSettingsCut:GetText() == "-25%", "something not a percent is not kept")
	W.type(EnchSellerHelperSettingsCut, "+10%")
	check(ESH.db.priceDefault == 10 and ESH.fill("{cut}", L(7867), { 7867 }) == L(7867) .. " 13s (10% over AH mat cost)", "+10%: over")
	W.slash("pricepct -5")
	check(EnchSellerHelperSettingsCut:GetText() == "-5%", "/esh pricepct sets the same number")
	W.type(EnchSellerHelperSettingsCut, "")
	check(ESH.db.priceDefault == 0 and EnchSellerHelperSettingsCut:GetText() == "0%" and ESH.fill("{cut}", L(7867), { 7867 }) == L(7867) .. " 12s (at AH mat cost)", "empty: 0, at AH mat cost")
	check(EnchSellerHelperOptionsCut ~= nil, "the same box is in the game's Options panel")
	S.close()

	-- the Cut button beside each line puts {cut} in where the cursor is, and keeps it
	if not win.isShown() then W.slash("") end
	local say = EnchSellerHelperMessageEditSay
	local keptSay = ESH.db.kindMessages.SAY
	say:SetText("Get {enchant} now for ")
	say:SetCursorPosition(#say:GetText())
	W.click(EnchSellerHelperSlotSayCut)
	check(ESH.db.kindMessages.SAY == "Get {enchant} now for {cut}", "Cut puts {cut} in the Say line and keeps it: " .. tostring(ESH.db.kindMessages.SAY))
	ESH.db.kindMessages.SAY = keptSay
	check(EnchSellerHelperSlotAllCut ~= nil and EnchSellerHelperClassSlotCut ~= nil, "every line has one, and so has the class whisper message")

	-- (0.45.0) the Price button and Settings' Price modifier
	check(EnchSellerHelperSlotSayPrice ~= nil and EnchSellerHelperSlotAllPrice ~= nil and EnchSellerHelperClassSlotPrice ~= nil, "every line has a Price button, and so has the class whisper message")
	say:SetText("Only ")
	say:SetCursorPosition(#say:GetText())
	W.click(EnchSellerHelperSlotSayPrice)
	check(ESH.db.kindMessages.SAY == "Only {price}", "Price puts {price} in the Say line and keeps it: " .. tostring(ESH.db.kindMessages.SAY))
	ESH.db.kindMessages.SAY = keptSay
	ESH.db.priceAdjust[7867] = nil
	ESH.db.priceDefault = 10
	local cost = Pr.cost(7867)
	ESH.db.priceModifier = false
	check(ESH.fill("{price} ({pct})", L(7867), { 7867 }) == ("%s %s (0%%)"):format(L(7867), Pr.money(Pr.round(cost))), "Price modifier off: {price} is the raw mat cost, {pct} 0%")
	ESH.Settings.open()
	check(not EnchSellerHelperSettingsPriceModifier:GetChecked(), "Settings shows Price modifier not ticked")
	W.click(EnchSellerHelperSettingsPriceModifier)
	ESH.Settings.close()
	check(ESH.db.priceModifier == true, "ticking Price modifier keeps it")
	check(ESH.fill("{price} ({pct})", L(7867), { 7867 }) == ("%s %s (+10%%)"):format(L(7867), Pr.money(Pr.round(cost * 1.1))), "Price modifier on, +10% cut: {price} is 10% over the mat cost")
	check(ESH.fill("{matcost}", L(7867), { 7867 }) == L(7867) .. " " .. Pr.money(cost), "{matcost} stays the raw cost")
	ESH.db.priceAdjust[7867] = -50
	check(ESH.fill("{price}", L(7867), { 7867 }) == L(7867) .. " " .. Pr.money(Pr.round(cost * 0.5)), "an enchant's own percent comes before the universal cut")
	ESH.db.priceAdjust[7867], ESH.db.priceDefault = nil, 0

	-- (0.46.0, 0.47.0) the price tick on each line's row: each enchant's price right after its link
	check(EnchSellerHelperPriceAfterAll and EnchSellerHelperPriceAfterSay and EnchSellerHelperPriceAfterWhisper, "every line row has a price tick")
	win.refresh()
	check(not EnchSellerHelperPriceAfterTrade:GetChecked(), "off to start with")
	local p1 = Pr.words(7867).price
	check(Pr.priceAfter(7418) == nil, "(the Bracer has no price for a material here)")
	check(ESH.fill("WTS {enchant}", { L(7867), L(7418) }, { 7867, 7418 }, true) == ("WTS %s %s / %s"):format(L(7867), p1, L(7418)), "{enchant}: each link with its price after it; one with no price goes in alone")
	check(ESH.fill("{enchant2} and {enchant1}", { L(7867), L(7418) }, { 7867, 7418 }, true) == ("%s and %s %s"):format(L(7418), L(7867), p1), "{enchant1}, {enchant2}: the same")
	check(ESH.fill("cheap", L(7867), { 7867 }, true) == ("%s %s cheap"):format(L(7867), p1), "no {enchant}: in front, with its price")
	check(ESH.fill("{enchant} for {price}", L(7867), { 7867 }, true) == ("%s %s for %s"):format(L(7867), p1, p1), "{price} still works as before")
	check(ESH.fill("Enjoy {enchant}", L(7867), { 7867 }) == "Enjoy " .. L(7867), "without it: the link alone")
	local keptUse, keptKinds = ESH.db.useAll, { SAY = ESH.db.kindMessages.SAY, TRADE = ESH.db.kindMessages.TRADE }
	ESH.db.useAll = false
	ESH.db.kindMessages.SAY, ESH.db.kindMessages.TRADE = "Say {enchant}", "Trade {enchant}"
	W.click(EnchSellerHelperPriceAfterTrade)
	check(ESH.db.priceAfter.TRADE == true and not ESH.priceAfterOn("SAY"), "the Trade row's tick: only Trade")
	check(ESH.buildMessage(7867, "TRADE") == ("Trade %s %s"):format(L(7867), p1) and ESH.buildMessage(7867, "SAY") == "Say " .. L(7867), "Trade has the price after the enchant, Say does not")
	ESH.db.kindMessages.SAY = nil
	check(ESH.buildMessage(7867, "SAY") == ESH.fill(ESH.db.message, L(7867), { 7867 }), "Say sending the All line follows the All row's tick (off)")
	W.click(EnchSellerHelperPriceAfterAll)
	check(ESH.buildMessage(7867, "SAY") == ESH.fill(ESH.db.message, L(7867), { 7867 }, true), "the All row ticked: Say's All line has the price")
	ESH.db.priceModifier = false
	check(ESH.buildMessage(7867, "TRADE") == ("Trade %s %s"):format(L(7867), Pr.money(Pr.round(Pr.cost(7867)))), "it follows Price modifier")
	ESH.Pricing.setOn(7867, true)
	check(not ESH.buildMessage(7867, "TRADE"):find(L(7867) .. " " .. Pr.money(Pr.round(Pr.cost(7867))) .. " " .. Pr.money(Pr.round(Pr.cost(7867))), 1, true), "not added to the price line")
	ESH.Pricing.setOn(7867, false)
	ESH.db.priceModifier, ESH.db.priceAfter, ESH.db.useAll = true, {}, keptUse
	ESH.db.kindMessages.SAY, ESH.db.kindMessages.TRADE = keptKinds.SAY, keptKinds.TRADE
	-- 0.46.0's one Settings tick becomes every row's
	ESH.db.priceAfterLink = true
	W.fire("ADDON_LOADED", ESH.name)
	check(ESH.db.priceAfterLink == nil and ESH.priceAfterOn("ALL") and ESH.priceAfterOn("WHISPER"), "0.46.0's Settings tick turns on every row's")
	ESH.db.priceAfter = {}
	win.refresh()
	ESH.db.matPrices, ESH.char.enchants[7418].reagents = {}, nil
	win.refresh()
end

print("== the stats each class wants, in the class whispers (0.28.0)")
do
	local C = ESH.Classes
	check(C.statOf(7867) == "AGI" and C.statOf(13622) == "INT" and C.statOf(7418) == "HEALTH" and C.statOf(7745) == "WEAPON", "an enchant's stat from its name: Agility, Intellect, Health, Impact (weapon damage)")
	check(C.statOf(7454) == nil, "resistance is no class's stat")
	check(C.wants("MAGE", 13622) ~= nil and C.wants("WARLOCK", 13622) ~= nil and C.wants("ROGUE", 13622) == nil, "Intellect: mages and warlocks, not rogues")
	check(C.wants("ROGUE", 7867)[1] == true and C.wants("MAGE", 7867) == nil, "Agility: rogues, not mages")
	local holy = C.wants("PALADIN", 13622)
	check(#holy == 1 and holy[1] == "Holy" and C.wantsTip("PALADIN", 13622) == "Holy Paladins want Intellect.", "a hybrid says which spec wants it")
	check(C.wantsText("MAGE"):find("Intellect, Spell power", 1, true) ~= nil and C.wantsText("PALADIN"):find("Retribution:", 1, true) ~= nil, "the line under the name: by spec where the specs differ")
	check(C.wantsText("DEATHKNIGHT") == "" and C.wants("DEATHKNIGHT", 7867) == nil, "a class Forever does not have: no line, no highlights")

	C.open()
	C.select("MAGE")
	local function varRow(id) for _, b in ipairs(C.ui.vars) do if b:IsShown() and b.id == id then return b end end end
	local int, agi = varRow(13622), varRow(7867)
	check(int and agi, "both enchants are in the list on the right")
	check(EnchSellerHelperClassWants:GetText():find("Intellect", 1, true) ~= nil, "Mage: the line says Intellect")
	check(int.band:IsShown() and select(2, int.name:GetTextColor()) < 0.9 and not agi.band:IsShown(), "Mage: Lesser Intellect is gold with a band, Minor Agility is not")
	C.select("ROGUE")
	check(not int.band:IsShown() and agi.band:IsShown(), "Rogue: the other way round")
	-- (0.36.0) the skill-up arrow and how many you can make, as in the main window
	local E = ESH.Enchants
	local oldSkill, oldCount = E.skillUp, E.count
	E.skillUp = function(id) if id == 7867 then return 0, 2 end end
	E.count = function(id) if id == 7867 then return 4, "bags" end return 0 end
	ESH.refresh()
	check(agi.skill:IsShown() and agi.skill.text:GetText() == "2" and agi.skill.text:IsShown() and agi.name:GetText():find("[4]", 1, true) ~= nil, "(0.36.0) the list on the right: orange arrow with 2, and [4]")
	check(not int.skill:IsShown() and not int.name:GetText():find("[", 1, true), "no arrow and no [0] where there is none")
	local set = C.get("ROGUE", true)
	set.enchants = { 7867 }
	ESH.refresh()
	local row = C.ui.enchants[1]
	check(row:IsShown() and row.skill:IsShown() and row.text:GetText():find("[4]", 1, true) ~= nil, "(0.36.0) the class's own enchants: the arrow and [4] too")
	E.skillUp, E.count = oldSkill, oldCount
	set.enchants = {}
	ESH.refresh()
	C.close()
end

print("== auto mode: the line picks its own enchants (0.51.0)")
do
	local E, A = ESH.Enchants, ESH.Auto
	local oldSkill, oldCount, oldWords = E.skillUp, E.count, ESH.Pricing.words
	local oldTicked, oldAll, oldWhisper = { unpack(ESH.char.ticked) }, ESH.db.useAll, ESH.db.kindMessages.WHISPER
	ESH.db.useAll = false
	ESH.db.message = "WTS {enchant} - your mats"
	ESH.db.kindMessages.WHISPER = nil
	-- Minor Agility orange 2, Lesser Intellect orange 1, Minor Health yellow, Minor Impact none; no mats for Resistance
	local SKILL = { [7867] = { 0, 2 }, [13622] = { 0, 1 }, [7418] = { 1, 1 } }
	local COUNT = { [7867] = 3, [13622] = 1, [7418] = 5, [7745] = 2, [7454] = 0 }
	E.skillUp = function(id) local s = SKILL[id] if s then return s[1], s[2] end end
	E.count = function(id) return COUNT[id] or 0, "bags" end
	ESH.Pricing.words = function(id) return { price = "2" .. id .. "c", cutMoney = "1" .. id .. "c" } end
	local L = function(id) return E.link(id) end

	check(ESH.db.autoOn == false and ESH.db.autoPrice == false and ESH.db.autoCut == false, "auto mode, Price and Cut are off to start with")
	check(ESH.db.autoLine == "{enchant}" and EnchSellerHelperMessageEditAuto, "(0.55.0) the Auto line is there, {enchant} to start with")
	ESH.db.autoLine = "" -- blank: auto mode fills each button's own line (0.51.0), as the tests below expect
	check(EnchSellerHelperAutoCheck and EnchSellerHelperAutoPrice and EnchSellerHelperAutoCut, "the three ticks are there")
	do -- (0.87.0) all of auto mode on the Auto line's row, left to right, nothing on top of another
		local function Left(f) return (select(2, f:GetPoint())) end -- the stub keeps SetPoint's own arguments: "TOPLEFT", x, y
		local y = select(3, EnchSellerHelperMessageEditAuto:GetPoint())
		local row = { EnchSellerHelperAutoCheck, EnchSellerHelperUseAutoLineCheck, EnchSellerHelperMessageEditAuto, EnchSellerHelperAutoPrice, EnchSellerHelperAutoCut, EnchSellerHelperLocCheck, EnchSellerHelperAutoMax }
		local ok = true
		for i, f in ipairs(row) do
			local fy = select(3, f:GetPoint())
			if math.abs(fy - y) > 1 then ok = false end
			if i > 1 and Left(f) <= Left(row[i - 1]) then ok = false end
		end
		check(ok, "(0.87.0) the Auto ticks and Max are on the Auto line's row, in order")
		check(Left(EnchSellerHelperMessageEditAuto) + EnchSellerHelperMessageEditAuto:GetWidth() + 6 + 34 + 2 + 30 + 2 + 34 <= Left(EnchSellerHelperAutoPrice), "the line and its three buttons end before Price")
		check(Left(EnchSellerHelperAutoMax) + EnchSellerHelperAutoMax:GetWidth() <= Left(EnchSellerHelperAutoSkill) and Left(EnchSellerHelperAutoSkill) + 20 + 30 <= 724, "Max, then Skill, end before the line's length")
	end
	E.untickAll()
	W.click(EnchSellerHelperAutoCheck)
	check(ESH.db.autoOn == true and EnchSellerHelperAutoCheck:GetChecked(), "a click turns auto mode on")
	local order = L(7867) .. " / " .. L(13622) .. " / " .. L(7418)
	check(ESH.buildMessage(ESH.LIST, "SAY") == "WTS " .. order .. " - your mats", "Say: what you have mats for, best skill-up first (orange 2, orange 1, yellow), none without mats; Minor Impact (no skill-up) would go past 255")
	check(EnchSellerHelperListSay:IsEnabled() and EnchSellerHelperListWhisper:IsEnabled(), "nothing ticked, yet the bar's buttons work")
	check(win.ui.tickCount:GetText():find("Auto: 3 enchants", 1, true) ~= nil and win.ui.preview:GetText():find(L(7418), 1, true) ~= nil, "the bar and the preview show the auto line")
	W.sent = {}
	W.click(EnchSellerHelperListYell)
	check(lastSent() and lastSent().chatType == "YELL" and lastSent().msg == "WTS " .. order .. " - your mats", "the bar's Yell sends it, from the click")
	check(ESH.label(ESH.LIST) == "your auto line", "it is called your auto line")

	-- (0.67.0) orange and yellow together, the cheapest first; unpriced after the priced ones
	local oldCost = ESH.Pricing.cost
	local COST = { [7418] = 500, [13622] = 900 } -- yellow Minor Health cheapest, then orange Lesser Intellect; Minor Agility unpriced
	ESH.Pricing.cost = function(id) return COST[id] end
	local cheap = L(7418) .. " / " .. L(13622) .. " / " .. L(7867)
	check(ESH.buildMessage(ESH.LIST, "SAY") == "WTS " .. cheap .. " - your mats", "cheapest skill-up first, yellow or orange; an unpriced one after the priced")
	COST[7867] = 900
	check(ESH.buildMessage(ESH.LIST, "SAY") == "WTS " .. L(7418) .. " / " .. L(7867) .. " / " .. L(13622) .. " - your mats", "same cost: more skill points first")
	SKILL[7745] = { 2, 1 }
	COST[7745] = 1 -- green, however cheap, comes after orange and yellow
	check(A.candidates(nil)[4] == 7745, "green after orange and yellow, cheap or not")
	SKILL[7745], COST[7745] = nil, nil
	ESH.Pricing.cost = oldCost

	-- a whisper keeps what the class wants
	check(ESH.buildMessage("auto:MAGE", "WHISPER") == "WTS " .. L(13622) .. " - your mats", "a mage: only Intellect")
	check(ESH.buildMessage("auto:ROGUE", "WHISPER") == "WTS " .. L(7867) .. " / " .. L(7745) .. " - your mats", "a rogue: Agility and the weapon enchant, best skill-up first")
	ESH.Nearby.see("Lightbringer", nil, "near", { class = "PALADIN" })
	check(ESH.Whisper.idFor("lightbringer", ESH.LIST) == "auto:PALADIN" and ESH.Whisper.idFor("nobody-known", nil) == "auto", "the whisper list asks for their class's auto line (unknown: all of it)")
	COUNT[13622] = 0
	local none, why = ESH.buildMessage("auto:MAGE", "WHISPER")
	check(none == nil and why:find("a Mage wants", 1, true) ~= nil, "no Intellect mats: a mage gets nothing, and why: " .. tostring(why))
	COUNT[13622] = 1

	-- (0.84.0) a click on an enchant's name leaves the open whisper list on the auto line
	do
		local was = wh.recipeID
		wh.open(ESH.LIST)
		W.click(rowFor(7418).name)
		check(wh.recipeID == ESH.LIST, "(0.84.0) auto mode: a click on a name does not switch the whisper list")
		W.click(rowFor(7418).whisper)
		check(wh.recipeID == 7418, "(0.84.0) the row's Whisper button still does")
		W.click(EnchSellerHelperListWhisper)
		check(wh.isOpen() and wh.recipeID == ESH.LIST and wh.ui.enchant.text:GetText():find("your auto line", 1, true), "(0.84.0) and the bar's Whisper goes back to the auto line")
		ESH.db.autoOn = false
		W.click(rowFor(7418).name)
		check(wh.recipeID == 7418, "(0.84.0) Auto off: a click on a name picks it, as before")
		ESH.db.autoOn = true
		wh.recipeID = was
		wh.close()
	end

	-- Price and Cut
	W.click(EnchSellerHelperAutoPrice)
	check(ESH.buildMessage("auto:MAGE", "WHISPER") == "WTS " .. L(13622) .. " 213622c - your mats", "Price: the price right after each enchant")
	W.click(EnchSellerHelperAutoCut)
	check(ESH.buildMessage("auto:MAGE", "WHISPER") == "WTS " .. L(13622) .. " 113622c (" .. ESH.Pricing.cutNote() .. ") - your mats", "Cut: the price at the cut, and the cut once after the list")
	W.click(EnchSellerHelperAutoPrice)
	W.click(EnchSellerHelperAutoCut)

	-- as many as fit in 255
	ESH.db.message = string.rep("x", 255 - 20 - #L(7867) - #L(7745)) .. " {enchant}"
	local msg, _, ids = A.build(ESH.db.message, nil)
	check(msg and #msg <= 255 and #ids >= 1 and ids[1] == 7867, "a long line: as many as fit, the best first (" .. tostring(ids and #ids) .. ", " .. tostring(msg and #msg) .. " chars)")
	ESH.db.message = string.rep("x", 254)
	local long, why2 = ESH.buildMessage(ESH.LIST, "SAY")
	check(long == nil and why2:find("too long", 1, true) ~= nil, "a line with no room for even one: refused, and why")
	ESH.db.message = "WTS {enchant} - your mats"

	-- (0.54.0) Loc: the city code in front, and auto mode leaves room for it
	check(ESH.db.locOn == false and EnchSellerHelperLocCheck, "the Loc tick is on the bar, off to start with")
	W.zone = "Undercity"
	check(ESH.buildMessage(ESH.LIST, "SAY") == "WTS " .. order .. " - your mats", "Loc off: nothing in front")
	W.click(EnchSellerHelperLocCheck)
	check(ESH.db.locOn == true and EnchSellerHelperLocCheck:GetChecked(), "a click turns Loc on")
	check(ESH.buildMessage(ESH.LIST, "SAY") == "UC-WTS " .. order .. " - your mats", "Undercity: UC- in front")
	check(win.ui.preview:GetText():find("UC-WTS", 1, true) ~= nil, "the preview shows it")
	W.zone = "Thunder Bluff"
	check(ESH.buildMessage("auto:MAGE", "WHISPER") == "TB-WTS " .. L(13622) .. " - your mats", "Thunder Bluff: TB-, whispers too")
	W.zone = "Orgrimmar"
	W.sent = {}
	W.click(EnchSellerHelperListYell)
	check(lastSent() and lastSent().msg == "Org-WTS " .. order .. " - your mats", "Orgrimmar: Org-, on what is sent")
	ESH.db.message = "Org-WTS {enchant} - your mats"
	check(ESH.buildMessage("auto:MAGE", "WHISPER") == "Org-WTS " .. L(13622) .. " - your mats", "a line already starting with the code does not get it twice")
	ESH.db.message = string.rep("x", 255 - 20 - #L(7867) - #L(7745)) .. " {enchant}"
	local lm = ESH.buildMessage(ESH.LIST, "SAY")
	check(lm and #lm <= 255 and lm:sub(1, 4) == "Org-", "auto mode leaves room for the code (" .. tostring(lm and #lm) .. " chars)")
	ESH.db.message = "WTS {enchant} - your mats"
	W.zone = "Durotar"
	check(ESH.buildMessage(ESH.LIST, "SAY") == "WTS " .. order .. " - your mats", "another zone: nothing in front")
	W.click(EnchSellerHelperLocCheck)
	W.zone = "Stormwind City"

	-- (0.55.0) the Auto line: every button's while Auto is ticked; Loc and Cut put their words in
	ESH.db.autoLine = "{enchant}"
	check(ESH.buildMessage(ESH.LIST, "SAY") == order and ESH.buildMessage(ESH.LIST, "TRADE") == order, "the Auto line is every button's")
	W.zone = "Undercity"
	W.click(EnchSellerHelperLocCheck)
	check(ESH.db.autoLine == "{loc}{enchant}", "ticking Loc puts {loc} in front: " .. ESH.db.autoLine)
	ESH.db.autoLine = "WTS {enchant} {loc} come see me"
	check(ESH.buildMessage(ESH.LIST, "YELL") == "WTS " .. order .. " UC- come see me", "{loc} where you put it, and not again in front")
	W.click(EnchSellerHelperAutoCut)
	check(ESH.db.autoLine == "WTS {enchant} {loc} come see me {cutnote}", "ticking Cut puts {cutnote} at the end: " .. ESH.db.autoLine)
	ESH.db.autoLine = "WTS {enchant} {cutnote} {loc}"
	local cm = ESH.buildMessage("auto:MAGE", "WHISPER")
	check(cm == "WTS " .. L(13622) .. " 113622c (" .. ESH.Pricing.cutNote() .. ") UC-", "the cut where {cutnote} is: " .. tostring(cm))
	W.click(EnchSellerHelperAutoCut)
	W.click(EnchSellerHelperLocCheck)
	check(ESH.db.autoLine == "WTS {enchant}", "unticking takes the words out: " .. ESH.db.autoLine)
	-- (0.86.0) the Auto row's tick: off, each button keeps its own line and auto mode only picks the enchants
	local box = EnchSellerHelperUseAutoLineCheck
	check(box and box:GetChecked() and ESH.db.autoOwnLines == false, "(0.86.0) the Auto row's tick box, ticked to start with")
	local oldKinds, oldAfter = ESH.db.kindMessages, ESH.db.priceAfter
	ESH.db.kindMessages, ESH.db.priceAfter = { SAY = "Say: {enchant} here", YELL = "First {enchant1}!" }, {}
	check(ESH.buildMessage(ESH.LIST, "SAY") == "WTS " .. order, "ticked: Say sends the Auto line")
	W.click(box)
	check(ESH.db.autoOwnLines == true and not box:GetChecked(), "untick it: kept")
	check(ESH.db.autoLine == "WTS {enchant}", "the Auto line itself is kept for later")
	check(ESH.buildMessage(ESH.LIST, "SAY") == "Say: " .. order .. " here", "unticked: Say's own words around auto's enchants: " .. tostring(ESH.buildMessage(ESH.LIST, "SAY")))
	check(ESH.buildMessage(ESH.LIST, "TRADE") == "WTS " .. order .. " - your mats", "an empty line: the All line's words")
	local y1 = ESH.buildMessage(ESH.LIST, "YELL")
	check(y1 and y1:find("^First |c") and y1:sub(-1) == "!" and order:sub(1, #y1 - 7) == y1:sub(7, -2), "{enchant1} is the first enchant auto mode picks: " .. tostring(y1))
	local wm = ESH.buildMessage("auto:MAGE", "WHISPER")
	check(wm == "WTS " .. L(13622) .. " - your mats", "a whisper still keeps only what their class wants: " .. tostring(wm))
	ESH.db.priceAfter.SAY = true
	local pm = ESH.buildMessage("auto:MAGE", "SAY")
	check(pm == "Say: " .. L(13622) .. " " .. tostring(ESH.Pricing.words(13622).price) .. " here", "Say's $ tick puts the price in: " .. tostring(pm))
	check(ESH.buildMessage("auto:MAGE", "WHISPER") == wm, "and not in a line whose $ is off")
	ESH.Window.paintLines()
	check(tostring(ESH.Window.ui.lines.AUTO.full):find("not used"), "the Auto line says it is resting")
	W.click(box)
	check(ESH.db.autoOwnLines == false and ESH.buildMessage("auto:MAGE", "SAY") == "WTS " .. L(13622), "tick it again: the Auto line, and the $ tick no longer counts")
	ESH.db.kindMessages, ESH.db.priceAfter = oldKinds, oldAfter
	ESH.db.autoLine = ""
	W.zone = "Stormwind City"

	W.click(EnchSellerHelperAutoCheck)
	check(ESH.db.autoOn == false and ESH.Whisper.idFor("nobody-known", ESH.LIST) == ESH.LIST, "off again: the ticked list as before")
	E.skillUp, E.count, ESH.Pricing.words = oldSkill, oldCount, oldWords
	for _, id in ipairs(oldTicked) do E.tick(id, true) end
	ESH.db.useAll, ESH.db.kindMessages.WHISPER = oldAll, oldWhisper
	ESH.refresh()
end

print("== auto mode: only the best version of an enchant (0.80.0)")
do
	local E, A, Pr = ESH.Enchants, ESH.Auto, ESH.Pricing
	check(E.family("Enchant Boots - Minor Agility") == E.family("Enchant Boots - Lesser Agility") and E.family("Enchant Bracer - Stamina") == E.family("Enchant Bracer - Inferior Stamina"), "versions of one enchant are one family, with or without a rank word")
	check(E.family("Enchant Boots - Minor Agility") ~= E.family("Enchant Cloak - Minor Agility") and E.family("Enchant Cloak - Lesser Fire Resistance") ~= E.family("Enchant Cloak - Minor Resistance"), "another slot or another effect is not")
	check(E.family("Enchant Bracer - Minor Deflect") == E.family("Enchant Bracer - Lesser Deflection"), "Minor Deflect is the lesser Lesser Deflection")
	local oldList, oldSkill, oldCount, oldCost, oldMax = ESH.char.enchants, E.skillUp, E.count, Pr.cost, ESH.db.autoMaxCost
	local function ench(name, slot) return { name = name, slot = slot, enchant = true } end
	ESH.char.enchants = { [1] = ench("Enchant Boots - Minor Agility", "Boots"), [2] = ench("Enchant Boots - Lesser Agility", "Boots"),
		[3] = ench("Enchant Cloak - Minor Agility", "Cloak"), [4] = ench("Enchant Boots - Minor Stamina", "Boots") }
	local COST, COUNT, SKILL = { 100, 2000, 300, 400 }, { 5, 5, 5, 5 }, { 0, 2, 1, 1 }
	Pr.cost = function(id) return COST[id] end
	E.count = function(id) return COUNT[id], "bags" end
	E.skillUp = function(id) return SKILL[id], 1 end
	ESH.db.autoMaxCost = nil
	local function ids(class) return table.concat((A.candidates(class)), ",") end
	check(ids() == "1,3,4", "(0.81.0) skill-ups first: orange Minor Agility beats green Lesser Agility: " .. ids())
	SKILL[2] = 0
	check(ids() == "3,4,2", "both orange: Lesser Agility in, so Minor Agility on boots is out; the cloak's stays: " .. ids())
	SKILL[1], SKILL[2] = nil, nil
	check(ids() == "3,4,2", "(0.81.0) neither gives a skill-up: the better version")
	SKILL[1], SKILL[2] = 1, 0
	check(ids() == "3,4,2", "(0.81.0) the better version orange, the lesser yellow: the better")
	check(ids("ROGUE") == "3,2", "a whisper to a rogue the same: " .. ids("ROGUE"))
	ESH.db.autoMaxCost = 1000
	check(ids() == "1,3,4", "the better one over the cost limit: the lesser is offered: " .. ids())
	ESH.db.autoMaxCost = nil
	COUNT[2] = 0
	check(ids() == "1,3,4", "no materials for the better one: the lesser is offered")
	ESH.char.enchants, E.skillUp, E.count, Pr.cost, ESH.db.autoMaxCost = oldList, oldSkill, oldCount, oldCost, oldMax
	ESH.refresh()
end

print("== auto mode's cost limit (0.76.0)")
do
	local E, A, Pr = ESH.Enchants, ESH.Auto, ESH.Pricing
	local oldSkill, oldCount, oldCost, oldOn, oldLine = E.skillUp, E.count, Pr.cost, ESH.db.autoOn, ESH.db.autoLine
	local COST = { [7867] = 2500, [13622] = 3000, [7418] = 3100 } -- 7745 has no price
	E.skillUp = function() return nil end
	E.count = function(id) return (COST[id] or id == 7745) and 2 or 0, "bags" end
	Pr.cost = function(id) return COST[id] end
	ESH.db.autoOn = true
	if not win.isShown() then W.slash("") end
	local function has(list, id) for _, x in ipairs(list) do if x == id then return true end end return false end
	check(A.maxCost() == nil and EnchSellerHelperAutoMax and EnchSellerHelperAutoMax:GetText() == "", "no cost limit to start with: the Max box is empty")
	local all = A.candidates()
	check(has(all, 7867) and has(all, 13622) and has(all, 7418) and has(all, 7745), "without a limit every enchant you have materials for may go in")
	-- (0.88.0) the Skill tick: only enchants that give a skill-up
	check(EnchSellerHelperAutoSkill and not EnchSellerHelperAutoSkill:GetChecked() and ESH.db.autoSkillOnly == false, "(0.88.0) the Skill tick, off to start with")
	E.skillUp = function(id) if id == 7867 then return 1, 1 elseif id == 7745 then return 2, 1 end end
	W.click(EnchSellerHelperAutoSkill)
	local up = A.candidates()
	check(ESH.db.autoSkillOnly == true and #up == 2 and up[1] == 7867 and up[2] == 7745, "Skill ticked: only the two with an arrow, yellow before green")
	E.skillUp = function() return nil end
	local none, whyNone = A.candidates()
	check(#none == 0 and tostring(whyNone):find("skill-up", 1, true), "none gives a skill-up: nothing, and it says why: " .. tostring(whyNone))
	check(ESH.buildMessage(ESH.LIST, "SAY") == nil, "and the bar's Say sends nothing")
	W.click(EnchSellerHelperAutoSkill)
	check(ESH.db.autoSkillOnly == false and #A.candidates() == 4, "unticked: every enchant again")
	W.type(EnchSellerHelperAutoMax, "30s")
	check(A.maxCost() == 3000 and ESH.db.autoMaxCost == 3000 and EnchSellerHelperAutoMax:GetText() == "30s", "30s typed: kept as the limit")
	local list = A.candidates()
	check(has(list, 7867) and has(list, 13622), "an enchant at or under 30s stays (25s, and 30s exactly)")
	check(not has(list, 7418), "one over it (31s) is left out")
	check(has(list, 7745), "one with no price stays: its cost is not known")
	W.type(EnchSellerHelperAutoMax, "10c")
	COST[7745] = 5000
	local none, why = A.candidates()
	check(#none == 0 and tostring(why):find("cost limit of 10c", 1, true) ~= nil, "everything over the limit: nothing to send, and the reason names the limit")
	W.type(EnchSellerHelperAutoMax, "")
	check(A.maxCost() == nil and #A.candidates() == 4, "the box emptied: no limit again")
	W.type(EnchSellerHelperAutoMax, "cheap")
	check(A.maxCost() == nil and EnchSellerHelperAutoMax:GetText() == "", "text that is no amount changes nothing")
	E.skillUp, E.count, Pr.cost, ESH.db.autoOn, ESH.db.autoLine, ESH.db.autoMaxCost = oldSkill, oldCount, oldCost, oldOn, oldLine, nil
	ESH.refresh()
end

print("== the whisper list follows the ticks (0.93.1)")
do
	local Wh, db, char = ESH.Whisper, ESH.db, ESH.char
	local old = { Wh.recipeID, char.ticked, db.autoOn, db.warnNoMats, db.classWhispers }
	Wh.close()
	Wh.recipeID, char.ticked, db.autoOn, db.warnNoMats, db.classWhispers = nil, {}, false, false, {}
	Wh.open()
	local n = #W.sent
	Wh.whisper("Tickless")
	check(#W.sent == n and Wh.ui.enchant.text:GetText():find("pick an enchant", 1, true), "nothing ticked or picked: it says so and sends nothing")
	local id for i, e in pairs(char.enchants) do if e.enchant then id = i break end end
	ESH.Enchants.tick(id, true)
	ESH.refresh()
	check(not Wh.ui.enchant.text:GetText():find("pick an enchant", 1, true), "ticked while it is open: " .. Wh.ui.enchant.text:GetText())
	W.press(function() Wh.whisper("Ticker") end)
	check(#W.sent == n + 1 and #W.violations == 0, "and a click on a name whispers it")
	Wh.recipeID, char.ticked, db.autoOn, db.warnNoMats, db.classWhispers = unpack(old, 1, 5)
	ESH.refresh()
end

print("== the three auto modes (0.92.0)")
do
	local E, A, Pr, R = ESH.Enchants, ESH.Auto, ESH.Pricing, ESH.Restock
	local db, char = ESH.db, ESH.char
	local old = { E.skillUp, E.count, Pr.cost, Pr.matPrice, char.enchants, char.restock, W.bags, db.priceDefault, db.autoOn, db.autoLine, char.sales, db.log }
	local function ench(name, slot, ...) -- item, need, item, need ...
		local r, a = {}, { ... }
		for i = 1, #a, 2 do r[#r + 1] = { items = { a[i] }, need = a[i + 1] } end
		return { name = "Enchant " .. slot .. " - " .. name, slot = slot, enchant = true, reagents = r }
	end
	local SOUL, ASTRAL, MYSTIC = 11083, 10998, 11134
	char.enchants = {
		[1] = ench("Greater Stamina", "Chest", SOUL, 2), [2] = ench("Lesser Stamina", "Boots", SOUL, 2), [3] = ench("Lesser Agility", "Boots", SOUL, 1),
		[4] = ench("Lesser Strength", "Bracer", SOUL, 1), [5] = ench("Lesser Stamina", "Bracer", SOUL, 1), [6] = ench("Minor Agility", "Cloak", ASTRAL, 1),
		[7] = ench("Lesser Deflection", "Bracer", MYSTIC, 1, SOUL, 1), [8] = ench("Minor Agility", "Boots", ASTRAL, 1), [9] = ench("Lesser Spirit", "Shield", ASTRAL, 1, SOUL, 1),
	}
	W.bags = { [SOUL] = 12, [ASTRAL] = 8, [MYSTIC] = 2 }
	local PRICE = { [SOUL] = 700, [ASTRAL] = 1500, [MYSTIC] = 1480 }
	Pr.matPrice = function(i) return PRICE[i], "ah", {} end
	E.count = function(id)
		local n = 99
		for _, s in ipairs(char.enchants[id].reagents) do n = math.min(n, math.floor((W.bags[s.items[1]] or 0) / s.need)) end
		return n, "bags"
	end
	E.skillUp = function() return nil end
	char.restock, db.priceDefault, db.autoOn, db.autoLine, char.paid = {}, 10, true, "One {enchant}", {}
	local function ids(class) local l, why = A.candidates(class) return #l > 0 and table.concat(l, ",") or tostring(why) end
	if not win.isShown() then W.slash("") end

	check(A.mode() == 1 and EnchSellerHelperAutoModeButton:GetText() == "1", "Auto 1 to start with")
	local one = ids("WARRIOR")
	W.click(EnchSellerHelperAutoModeButton)
	check(A.frame:IsShown() and EnchSellerHelperAutoMode1:GetChecked() and not EnchSellerHelperAutoMode2:GetChecked(), "the number opens the menu")

	-- each mode its own line, Max, Price and Cut
	W.type(EnchSellerHelperAutoMax, "50s")
	W.click(EnchSellerHelperAutoMode3)
	check(A.mode() == 3 and db.autoLine == "One {enchant}" and A.maxCost() == nil and EnchSellerHelperAutoModeButton:GetText() == "3", "Auto 3: the line you have, no Max")
	W.type(EnchSellerHelperMessageEditAuto, "Three {enchant}")
	W.click(EnchSellerHelperAutoMode2)
	check(A.mode() == 2 and db.autoLine:find("interest you", 1, true) and A.priceOn() and A.maxCost() == nil, "Auto 2: its own line, prices on, no Max")
	W.click(EnchSellerHelperAutoMode1)
	check(db.autoLine == "One {enchant}" and A.maxCost() == 5000 and not A.priceOn() and ids("WARRIOR") == one, "back to Auto 1: its line, Max and picks")
	W.type(EnchSellerHelperAutoMax, "")

	-- Auto 2
	W.slash("auto 2")
	check(A.mode() == 2, "/esh auto 2 switches")
	PRICE[MYSTIC] = nil
	check(ids("WARRIOR") == "8,6,2,5,4,1", "by your price: the dearest mats earn most at 10% over, one with no price is out: " .. ids("WARRIOR"))
	local function sale(id, n, each) for _ = 1, n do char.sales[#char.sales + 1] = { t = time(), id = id, who = "X", paid = each, tip = each, cost = 100 } end ESH.Sales.averages = nil end
	sale(4, 3, 3000) sale(6, 5, 500) sale(1, 2, 45000)
	check(ids("WARRIOR") == "8,6,2,5,4,1", "Prices: what people paid does not count")
	check(EnchSellerHelperAutoPrices:GetChecked() and not EnchSellerHelperAutoTips:GetChecked(), "the menu shows Prices")
	local function plain() return (ESH.buildMessage("auto:WARRIOR", "WHISPER"):gsub("|c.-|r", "")) end
	check(plain():find("%d+s"), "Prices: the whisper shows them: " .. plain())
	W.click(EnchSellerHelperAutoTips)
	check(A.tips() and not A.priceOn() and EnchSellerHelperAutoTips:GetChecked() and not plain():find("%d+[gsc]"), "Tips: no prices in the whisper: " .. plain())
	check(ids("WARRIOR"):sub(1, 2) == "4," and not ("," .. ids("WARRIOR") .. ","):find(",6,", 1, true), "Tips: 3 sales count, a loss is out, 2 sales do not count yet: " .. ids("WARRIOR"))
	W.slash("auto 1")
	W.click(EnchSellerHelperAutoPrices)
	check(not A.priceOn() and not A.tips(), "picked from another mode: that mode's own Price stays")
	W.slash("auto 2")
	check(A.priceOn(), "and Auto 2 has it")
	db.priceDefault = -25
	check(ids():find("makes money", 1, true), "a price under the mats: nothing, and it says why")
	db.priceDefault = 10
	PRICE[MYSTIC] = 1480

	-- the sales report
	local S = ESH.Sales
	char.sales, db.log = {}, {}
	local LINK = "|cff71d5ff|Hspell:%d:0|h[Enchant X]|h|r"
	db.log[1] = { t = time(), k = "sent", m = "Whisper to Ann-Smith: Hi " .. LINK:format(4) .. " 7s 70c, " .. LINK:format(5) .. " 8s", c = "x" }
	check(S.quoted("Ann-Smith", 4, time()) == 770 and S.quoted("Ann Smith", 5, time()) == 800 and S.quoted("Bob", 4, time()) == nil, "the price whispered is read from the log")
	S.sold({ name = "Ann-Smith", cast = { [4] = true, [5] = true }, paid = 2570, offered = true })
	S.sold({ name = "Bob", cast = { [6] = true }, paid = 5000, offered = true })
	S.sold({ name = "Cat", cast = { [6] = true }, paid = 0, offered = true })
	local rows, total = S.tally(nil, "profit")
	check(#rows == 3 and rows[1].id == 6 and rows[1].n == 2 and rows[1].paying == 1 and rows[1].items == 1 and rows[1].profit == 2000, "an enchant's sales, paid ones and profit")
	check(total.n == 4 and total.paid == 7570 and total.tip == 6000 and total.cost == 4400 and total.profit == 3170, "the totals: over the whispered prices is a tip, no price is all tip: " .. total.tip)
	S.sold({ name = "Ann-Smith", cast = { [4] = true, [5] = true }, paid = 785 })
	check(math.abs(char.sales[5].paid + char.sales[6].paid - 785) < 0.01 and char.sales[5].tip == 0, "paid under the price: no tip, and it adds up")
	char.sales[1].t = time() - 10 * 86400
	check(select(2, S.tally(time() - 7 * 86400, "n")).n == 5, "a period leaves the older ones out")
	W.click(EnchSellerHelperReportButton)
	check(S.frame:IsShown() and S.ui.rows[1]:IsShown() and S.ui.total:GetText():find("6 sales", 1, true), "Report opens it: " .. tostring(S.ui.total:GetText()))
	W.click(EnchSellerHelperReportHead2)
	W.click(EnchSellerHelperReportPeriod2)
	check(db.reportSort == "n" and db.reportPeriod == "week" and S.ui.total:GetText():find("5 sales", 1, true), "sorting and the period")
	W.click(EnchSellerHelperReportButton)
	check(not S.frame:IsShown(), "a second click closes it")
	-- from the log, once
	char.sales = nil
	local me = ESH.Log.me()
	db.log = { { t = 100, k = "gold", m = "+1s 50c (now 3g)", c = me }, { t = 101, k = "trade", m = "Marked as given to Bob-Smith: Bracer - Lesser Strength.", c = me },
		{ t = 200, k = "trade", m = "Marked as given to Al: Bracer - Lesser Strength, Cloak - Minor Agility.", c = me }, { t = 202, k = "gold", m = "+2g (now 5g)", c = me } }
	local n, each = S.average(4)
	check(#S.list() == 3 and n == 2 and each == 5075 and S.list()[1].who == "Bob-Smith", "the sales in the log are counted in once")
	char.sales, db.log = {}, {}

	-- Auto 3
	W.click(EnchSellerHelperAutoMode3)
	check(ids("WARRIOR") == "3,5,4,2,1,6,7", "by total mat cost, cheapest first, the best version of each: " .. ids("WARRIOR"))
	check(ids() == "3,5,4,2,1,6,7,9", "no class: every enchant: " .. ids())
	W.click(EnchSellerHelperAutoMatsDear)
	check(db.autoMatsDear and ids() == "9,7,6,2,1,3,5,4", "most expensive first: " .. ids())
	W.click(EnchSellerHelperAutoMatsDear)
	-- the Restock list's mats are not spare
	char.restock = { [3] = 11 }
	check(ids("WARRIOR") == "3,5,4,6,7", "Restock keeps 11 Soul Dust: only 1 is spare: " .. ids("WARRIOR"))
	ESH.refresh()
	-- mats ticked in the menu
	local soul
	for _, b in ipairs(A.menu.mats) do if b:IsShown() and b.item == SOUL then soul = b end end
	check(soul and soul.label:GetText():find("12", 1, true) and soul.label:GetText():find("1 spare", 1, true), "the menu lists the mats with how many are spare")
	W.click(soul)
	check(char.autoMats[SOUL] and ids("WARRIOR") == "1,2,3,4,5", "Soul Dust ticked: only enchants of nothing else, all you have of it: " .. ids("WARRIOR"))
	char.autoMats[ASTRAL] = true
	check(ids("WARRIOR") == "1,6,2,3,4,5" and ids():sub(-2) == ",9", "a second mat: the best of each first, several mats last: " .. ids())
	char.autoMats[ASTRAL] = nil
	W.bags[SOUL] = 0
	check(ids("WARRIOR"):find("mats you ticked", 1, true), "none left of it: nothing, and it says why")
	W.bags[SOUL] = 12
	W.click(EnchSellerHelperAutoMatsNone)
	check(next(char.autoMats) == nil, "None unticks them")
	char.restock = {}
	W.type(EnchSellerHelperAutoMax, "10s")
	check(ids("WARRIOR") == "3,5,4", "Max counts in every mode: " .. ids("WARRIOR"))
	W.type(EnchSellerHelperAutoMax, "")
	check(ESH.buildMessage("auto:WARRIOR", "WHISPER"):sub(1, 6) == "Three ", "the whisper goes out with Auto 3's own line")
	W.click(EnchSellerHelperAutoModeButton)
	check(not A.frame:IsShown(), "a second click closes the menu")
	W.slash("auto 1")
	check(#W.violations == 0, "no restricted call")

	E.skillUp, E.count, Pr.cost, Pr.matPrice, char.enchants, char.restock, W.bags, db.priceDefault, db.autoOn, db.autoLine, char.sales, db.log = unpack(old, 1, 12)
	db.autoModes = {}
	ESH.refresh()
end

print("== auto invite (0.52.0)")
do
	local I = ESH.Invite
	local saved = ESH.char.enchants
	ESH.char.enchants = {
		[7779] = { name = "Enchant Bracer - Minor Agility", slot = "Bracer", enchant = true },
		[7457] = { name = "Enchant Bracer - Minor Stamina", slot = "Bracer", enchant = true },
		[13644] = { name = "Enchant Boots - Lesser Stamina", slot = "Boots", enchant = true },
		[20034] = { name = "Enchant Weapon - Crusader", slot = "Weapon", enchant = true },
		[13529] = { name = "Enchant 2H Weapon - Lesser Impact", slot = "2H Weapon", enchant = true },
		[7421] = { name = "Runed Copper Rod", enchant = false },
	}
	I.build()
	local function m(text) local id = I.match(text) return id end
	check(m("LF enchanter bracer stam") == 7457, "\"bracer stam\" is Minor Stamina on bracers")
	check(m("anyone do +3 agi on wrist?") == 7779, "\"agi on wrist\": aliases for the stat and the slot")
	check(m("WTB stamnia on my bracre pls") == 7457, "misspellings one letter off still match")
	check(m("need crusadr") == 20034, "an effect word no other slot has needs no slot (Crusader)")
	check(m("LF enchant two-hand impact") == 13529, "two-hand is the 2H weapon")
	check(m("anyone got stamina?") == nil, "a common stat with no slot is not enough")
	check(m("boots greater stamina") == nil, "a grade that is not the enchant's own does not match")
	check(m("lesser stam boots") == 13644, "the grade it has matches")
	check(m("WTS bracer stam, your mats, tips") == nil, "another seller's line never matches")
	check(m("anyone selling crusader") == nil, "\"selling\" reads as a seller")
	check(m("LF |cff71d5ff|Hspell:20034:0|h[Enchant Weapon - Crusader]|h|r") == 20034, "a link to one of your enchants matches")
	check(m("I'll be back with my hands full") == nil, "slot words alone are not a request")
	check(m("Runed Copper Rod") == nil, "rods and oils are not watched")

	-- off to start with
	W.invites, W.chat = {}, {}
	check(ESH.db.inviteOn == false and ESH.db.inviteFrom.SAY == true and ESH.db.inviteFrom.GUILD == false and ESH.db.inviteGap == 5,
		"defaults: off; Say, Yell, channels and whispers watched, guild not; 5 min between invites")
	check(ESH.db.inviteLine == "I can be of assistance, where are you? I'll come to you.", "the whisper line is the owner's wording")
	W.fire("CHAT_MSG_SAY", "LF bracer stam", "Buyer", "", "", "Buyer")
	check(#W.invites == 0, "off: nobody is invited")

	W.click(EnchSellerHelperSettingsAutoInvite) -- the Settings tick (the window is shown?)
	if not ESH.db.inviteOn then ESH.Settings.open(); W.click(EnchSellerHelperSettingsAutoInvite); ESH.Settings.close() end
	check(ESH.db.inviteOn == true, "Settings' tick turns it on")
	local sends = #W.sent
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter bracer stam", "Buyer", "", "2. Trade - City", "Buyer")
	check(#W.invites == 1 and W.invites[1].name == "Buyer" and not W.invites[1].hw, "a Trade request: invited at once, from the chat event (no click)")
	check(#W.sent == sends, "nothing is said: the whisper waits for a key press or a click")
	check(I.frame:IsShown() and EnchSellerHelperInviteWhisper1:IsVisible(), "the Auto invite window opens with them waiting")
	check(lastChat("Buyer") ~= nil and lastChat("Click Whisper") ~= nil, "a line in chat says who and how to whisper")
	W.fire("CHAT_MSG_SAY", "bracer stam anyone??", "Buyer", "", "", "Buyer")
	check(#W.invites == 1, "the same person again within 5 min: not invited twice")
	W.run(301, 1)
	W.fire("CHAT_MSG_SAY", "bracer stam anyone??", "Buyer", "", "", "Buyer")
	check(#W.invites == 2, "after 5 min they can be invited again")

	W.fire("CHAT_MSG_GUILD", "need crusader", "Guildie", "", "", "Guildie")
	check(#W.invites == 2, "guild chat is not watched to start with")
	W.fire("CHAT_MSG_SAY", "need crusader", UnitName("player"), "", "", UnitName("player"))
	check(#W.invites == 2, "never yourself")
	W.group = { lead = true, members = { pal = true }, n = 2 }
	W.fire("CHAT_MSG_SAY", "need crusader", "Pal", "", "", "Pal")
	check(#W.invites == 2, "not someone already in your group")
	W.group = { lead = false, members = {}, n = 2 }
	W.fire("CHAT_MSG_SAY", "need crusader", "Other", "", "", "Other")
	check(#W.invites == 2 and lastChat("not its leader") ~= nil, "in someone else's group: not invited, and it says why")
	W.group = { lead = true, members = {}, n = 5 }
	W.fire("CHAT_MSG_YELL", "need crusader", "Other2", "", "", "Other2")
	check(#W.invites == 2, "a full party: not invited (the game would ask to make a raid)")
	W.group = nil
	W.fire("CHAT_MSG_WHISPER", "can you do crusader?", "Whisperer", "", "", "Whisperer", "", 0, 0, "", 0, 1, nil)
	check(#W.invites == 3 and I.waiting[1].name == "Whisperer", "a whisper asking: invited, newest on top")

	-- the whisper: one key press (the binding) or a click, one person
	check(W.whisperSounds == nil and W.sounds and W.sounds > 0, "a sound, never the whisper sound")
	W.press(function() I.whisperNewest() end)
	local s = lastSent()
	check(s and s.chatType == "WHISPER" and s.target == "Whisperer" and s.msg == "I can be of assistance, where are you? I'll come to you.",
		"the binding whispers the newest one the owner's line")
	check(ESH.Whisper.checked("whisperer") ~= nil, "and makes a whisper check")
	check(I.waiting[1] and I.waiting[1].name == "Buyer", "they leave the list; the next one moves up")
	ESH.db.inviteLine = "Hi {name}, I can do {enchant}, where are you?"
	W.click(EnchSellerHelperInviteWhisper1)
	s = lastSent()
	check(s and s.target == "Buyer" and s.msg:find("Hi Buyer, I can do ", 1, true) and s.msg:find("Minor Stamina", 1, true), "{name} and {enchant} in the line; the row's Whisper sends it")
	check(#I.waiting == 0 and not EnchSellerHelperInviteWhisper1:IsVisible(), "nobody left waiting")
	sends = #W.sent
	W.press(function() I.whisperNewest() end)
	check(#W.sent == sends, "the binding with nobody waiting sends nothing")

	-- someone with a check: the button reads Again
	I.recent = {}
	W.fire("CHAT_MSG_SAY", "bracer stam", "Buyer", "", "", "Buyer")
	check(EnchSellerHelperInviteWhisper1:GetText() == "Again", "someone already whispered: the button says Again (the click is the asking)")
	W.fire("CHAT_MSG_SYSTEM", "Buyer is already in a group.")
	check(I.waiting[1].note == "already in a group", "the game's \"already in a group\" is noted on the row")
	W.click(EnchSellerHelperInviteDismiss1)
	check(#I.waiting == 0, "the X takes a row away without a whisper")

	W.slash("invite off")
	check(ESH.db.inviteOn == false, "/esh invite off")
	W.slash("invite on")
	check(ESH.db.inviteOn == true, "/esh invite on")
	ESH.db.inviteFrom.CHANNEL = false
	W.fire("CHAT_MSG_CHANNEL", "need crusader", "Chan", "", "2. Trade - City", "Chan")
	check(#W.invites == 4, "an unticked kind of chat is not watched")
	ESH.db.inviteFrom.CHANNEL = true
	ESH.db.inviteOn = false
	ESH.db.inviteLine = I.DEFAULT_LINE
	I.frame:Hide()
	I.waiting, I.recent = {}, {}
	ESH.char.enchants = saved
	I.build()
	check(#W.invites == 4, "(count so far)")

	-- (0.56.0) location specific
	print("== auto invite: location specific (0.56.0)")
	check(ESH.db.inviteLocOnly == false, "Location specific is off to start with")
	ESH.char.enchants = { [20034] = { name = "Enchant Weapon - Crusader", slot = "Weapon", enchant = true } }
	I.build()
	ESH.db.inviteOn = true
	I.open()
	W.click(EnchSellerHelperInviteLocOnly)
	check(ESH.db.inviteLocOnly == true, "its tick turns it on")
	local oldZone = W.zone
	W.zone = "Thunder Bluff"
	local n0 = #W.invites
	local function ask(text, who) I.recent = {}; W.fire("CHAT_MSG_SAY", text, who, "", "", who) end
	ask("need crusader", "Nowhere")
	check(#W.invites == n0, "a request that names no place: not invited")
	for i, line in ipairs({ "LF crusader in TB", "crusader thunder bluff pls", "crusader Thunderbluff", "crusader in Thudnerbluff",
		"crusader tunderbluff", "crusader at TB bank" }) do
		ask(line, "Tb" .. i)
		check(#W.invites == n0 + i, "\"" .. line .. "\" in Thunder Bluff: invited")
	end
	n0 = #W.invites
	ask("LF crusader in UC", "Ucer")
	check(#W.invites == n0, "naming another city (UC) while you are in Thunder Bluff: not invited")
	W.zone = "Undercity"
	ask("LF crusader in UC", "Ucer")
	ask("crusader undercty?", "Ucer2")
	check(#W.invites == n0 + 2, "in Undercity: UC and a misspelled Undercity count")
	W.zone = "Orgrimmar"
	ask("crusader org", "Orc1")
	ask("crusader in orgrimar", "Orc2")
	check(#W.invites == n0 + 4, "in Orgrimmar: Org and Orgrimar count")
	ask("crusader tb", "Orc3")
	check(#W.invites == n0 + 4, "TB in Orgrimmar: not invited")
	W.zone = "The Crossroads"
	ask("crusader at crossroads", "Xr")
	check(#W.invites == n0 + 5, "elsewhere the zone's own name counts")
	W.zone = ""
	ask("crusader tb", "Lost")
	check(#W.invites == n0 + 5 and lastChat("cannot tell where you are") ~= nil, "nowhere known: nobody invited, and it says why")
	W.click(EnchSellerHelperInviteLocOnly)
	ask("need crusader", "Nowhere")
	check(#W.invites == n0 + 6, "unticked: any request again")
	ESH.char.enchants = {}
	I.build()
	ask("need crusader", "Nothing")
	check(#W.invites == n0 + 6, "only your own enchants: with none known, nobody is invited")
	W.zone = oldZone
	ESH.db.inviteOn = false
	I.frame:Hide()
	I.waiting, I.recent = {}, {}
	ESH.char.enchants = saved
	I.build()
end

print("== enchant requests (0.58.0)")
do
	local R, I = ESH.Requests, ESH.Invite
	local saved = ESH.char.enchants
	ESH.char.enchants = {
		[7457] = { name = "Enchant Bracer - Minor Stamina", slot = "Bracer", enchant = true },
		[20034] = { name = "Enchant Weapon - Crusader", slot = "Weapon", enchant = true },
	}
	I.build()
	check(ESH.db.requestsOn == true and ESH.db.requestsCityOnly == true, "defaults: on, only in cities")
	R.clear()
	W.invites = W.invites or {}
	local sends, invites = #W.sent, #W.invites
	local oldZone = W.zone
	W.zone = "Undercity"
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter bracer stam", "Buyer", "", "2. Trade - City", "Buyer")
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter bracer stam!!", "Buyer", "", "2. Trade - City", "Buyer")
	W.fire("CHAT_MSG_SAY", "anyone do crusader?", "Orc", "", "", "Orc")
	W.fire("CHAT_MSG_YELL", "need crusadr", "Troll", "", "", "Troll")
	W.fire("CHAT_MSG_CHANNEL", "LFG deadmines", "Tank", "", "4. LookingForGroup", "Tank")
	W.fire("CHAT_MSG_CHANNEL", "WTS crusader, your mats", "Seller", "", "2. Trade - City", "Seller")
	W.fire("CHAT_MSG_SAY", "need crusader", UnitName("player"), "", "", UnitName("player"))
	local list, total = R.tally(3600)
	check(total == 3, "three asks counted: a repeat, an LFG line, a seller and yourself are not")
	check(list[1] and list[1].id == 20034 and list[1].n == 2 and list[1].people == 2, "Crusader first: 2 asks from 2 people")
	check(list[2] and list[2].id == 7457 and list[2].n == 1, "then Minor Stamina")
	check(#W.sent == sends and #W.invites == invites, "it sends nothing and invites nobody (auto invite is off)")
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter for cloak agi", "Rogue", "", "2. Trade - City", "Rogue")
	W.fire("CHAT_MSG_CHANNEL", "where is the enchanting trainer?", "Newbie", "", "1. General - Undercity", "Newbie")
	local others = R.others(3600)
	check(#others == 1 and others[1].who == "Rogue", "an ask for an enchant you do not have is kept apart; a trainer question is not")
	W.run(16 * 60, 60)
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter bracer stam", "Buyer", "", "2. Trade - City", "Buyer")
	list, total = R.tally(nil)
	check(total == 4, "the same person again after 15 minutes is a new ask")
	list = R.tally(10 * 60)
	check(#list == 1 and list[1].id == 7457, "the period counts only asks inside it")

	-- (0.70.0) the rank asked for, and adverts (lines from the owner's saved file, 2026-12-26)
	do
		local mine = ESH.char.enchants
		ESH.char.enchants = {
			[7457] = { name = "Enchant Bracer - Minor Stamina", slot = "Bracer", enchant = true },
			[7779] = { name = "Enchant Bracer - Minor Agility", slot = "Bracer", enchant = true },
			[13419] = { name = "Enchant Cloak - Minor Agility", slot = "Cloak", enchant = true },
			[13378] = { name = "Enchant Shield - Minor Stamina", slot = "Shield", enchant = true },
			[7201] = { name = "Enchant Weapon - Insight", slot = "Weapon", enchant = true },
			[7202] = { name = "Enchant Weapon - Recovery", slot = "Weapon", enchant = true },
		}
		I.build()
		local function reads(line, what, id)
			local w, i = R.read(line)
			check(w == what and i == id, ("%q reads as %s %s (got %s %s)"):format(line, tostring(what), tostring(id), tostring(w), tostring(i)))
		end
		reads("LF enchanter agi to cloak", "ask", 13419)
		reads("LF +3 agi to cloak", "ask", 13419)
		reads("LF [Enchanting: Enchant Cloak - Minor Agility] my mats", "ask", 13419)
		reads("LF enchanter with insight", "ask", 7201)
		reads("LF +5 agi to cloak", "other")
		reads("LF enchanter 9 agi bracers", "other")
		reads("LF enchanter with excellent stamina to shield", "other")
		reads("LF enchanter [Enchanting: Enchant Cloak - Agility]", "other")
		reads("[Enchanting] Fiery/Revelation/Insight/Recovery || Chest +3stats/+8 int", nil)
		reads("free [Enchanting: Enchant Bracer - Minor Stamina] just open trade", nil)
		reads("All enchants baby! 5 agi to cloak, insight and more! HMU not a bot In TB!", nil)
		reads("youll never financiall recover", nil)
		-- the game's own number for your enchant decides when it gives one
		local spell = C_Spell
		C_Spell = setmetatable({ GetSpellDescription = function() return "Permanently enchant a cloak to increase Agility by 1." end }, { __index = spell })
		reads("LF +3 agi to cloak", "other")
		reads("LF +1 agi to cloak", "ask", 13419)
		C_Spell = spell
		-- the old counts, once
		local d = ESH.db.requests
		local log, other, ranked = d.log, d.other, d.ranked
		local function old(text) return { t = 1, id = 13419, label = "Enchant Cloak - Minor Agility", who = "X", kind = "say", text = text } end
		d.log, d.other, d.ranked = { old("LF agi to cloak"), old("LF +5 agi to cloak"), old("[Enchanting] 5 agi cloak/ insight/ recovery") }, {}, nil
		check(R.recount() == 2 and #d.log == 1 and #d.other == 1, "the old counts: another rank moves, an advert goes")
		check(R.recount() == 0 and #d.log == 1, "only once")
		d.log, d.other, d.ranked = log, other, ranked
		ESH.char.enchants = mine
		I.build()
	end

	W.zone = "The Barrens"
	W.fire("CHAT_MSG_SAY", "need crusader", "Far", "", "", "Far")
	check(select(2, R.tally(nil)) == 4, "outside a city: not counted")
	R.open()
	W.click(EnchSellerHelperRequestsCityOnly)
	check(ESH.db.requestsCityOnly == false, "the Only in cities tick")
	W.fire("CHAT_MSG_SAY", "need crusader", "Far", "", "", "Far")
	check(select(2, R.tally(nil)) == 5, "unticked: counted anywhere")
	W.click(EnchSellerHelperRequestsCityOnly)
	W.zone = "Undercity"

	W.click(EnchSellerHelperRequestsPeriod4)
	check(ESH.db.requestsPeriod == "all" and R.period().key == "all", "the All button picks every ask")
	R.paint()
	check(R.ui.rows[1]:IsVisible() and R.ui.rows[1].n:GetText() == "3", "the window's top row: Crusader, 3 asks")
	do -- (0.93.0) which of them you have
		local oldE, oldCount = ESH.char.enchants, ESH.Enchants.count
		local n = 5
		ESH.char.enchants = { [901] = { name = "Enchant Cloak - Minor Protection", slot = "Cloak", enchant = true }, [902] = { name = "Enchant Bracer - Lesser Strength", slot = "Bracer", enchant = true },
			[903] = { name = "Enchant Chest - Minor Absorption", slot = "Chest", enchant = true }, [904] = { name = "Enchant Weapon - Insight", slot = "Weapon", enchant = true } }
		ESH.Enchants.count = function() return n end
		check(R.mine(901):find("make 5", 1, true) and R.mine(999):find("not mine", 1, true), "(0.93.0) make 5, and not mine")
		n = 0
		check(R.mine(901):find("no mats", 1, true), "(0.93.0) no mats")
		check(R.nearest("LF enchanter 9 strength bracers") == "Bracer - Lesser Strength" and R.nearest("LF Crusader Enchant") == nil, "(0.93.0) another rank of one you have is named, Crusader is not")
		for text, id in pairs({ ["LF armor to cloak"] = 901, ["lf enchanter armour on cloke"] = 901, ["lf enchanter str on vambraces"] = 902, ["lf enchanter absorb bp"] = 903, ["lf insite wep"] = 904 }) do
			local what, got = R.read(text)
			check(what == "ask" and got == id, "(0.93.0) slang: " .. text)
		end
		ESH.char.enchants, ESH.Enchants.count = oldE, oldCount
	end
	check(R.ui.other[1]:IsVisible(), "and the line that named none of yours")
	W.click(EnchSellerHelperRequestsOn)
	check(ESH.db.requestsOn == false, "its tick turns tracking off")
	W.fire("CHAT_MSG_SAY", "need crusader", "Late", "", "", "Late")
	check(select(2, R.tally(nil)) == 5, "off: nothing counted")
	W.slash("requests on")
	check(ESH.db.requestsOn == true, "/esh requests on")
	W.click(EnchSellerHelperRequestsClear)
	check(select(2, R.tally(nil)) == 5, "one click on Clear only asks")
	W.click(EnchSellerHelperRequestsClear)
	check(select(2, R.tally(nil)) == 0 and #R.others(nil) == 0, "the second click forgets everything")
	ESH.Settings.open()
	check(EnchSellerHelperSettingsRequests ~= nil and EnchSellerHelperSettingsRequestsOpen ~= nil, "Settings has the tick and Open...")
	W.click(EnchSellerHelperSettingsRequestsCityOnly)
	check(ESH.db.requestsCityOnly == false, "(0.59.0) Settings' only-in-capital-cities tick")
	W.click(EnchSellerHelperSettingsRequestsCityOnly)
	check(ESH.db.requestsCityOnly == true and EnchSellerHelperOptionsRequestsCityOnly ~= nil, "back on; the Options panel has it too")
	local wasShown = ESH.Window.frame:IsShown()
	R.frame:Hide(); ESH.Window.frame:Hide()
	local before = select(2, R.tally(nil))
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter bracer stam", "Closed", "", "2. Trade - City", "Closed")
	check(select(2, R.tally(nil)) == before + 1, "(0.59.0) counted with every window closed")
	if wasShown then ESH.Window.frame:Show() end
	ESH.Settings.close()
	check(#W.sent == sends, "nothing in it ever sends")
	R.frame:Hide()
	ESH.db.requestsPeriod = "day"
	W.zone = oldZone
	ESH.char.enchants = saved
	I.build()
end

print("== closing")
W.slash("")
check(not win.isShown() and not wh.isOpen(), "closing the window closes the panel")

print("== the minimap button (0.4.0)")
local mmb = EnchSellerHelperMinimapButton
check(mmb and mmb:IsShown(), "the minimap button is shown to start with")
check(ESH.db.minimap.show == true and ESH.db.minimap.angle == 235, "at 235 degrees (clear of Item Sniper's button, at 200)")
local mp, mrel, _, mx, my = mmb:GetPoint()
check(mp == "CENTER" and mrel == Minimap and math.abs(mx - math.cos(math.rad(235)) * 80) < 0.01 and math.abs(my - math.sin(math.rad(235)) * 80) < 0.01,
	"on the edge of the minimap (80 from its centre)")
check(mmb.icon._texture == "Interface\\Icons\\Trade_Engraving", "with the addon's icon")
W.click(mmb)
check(win.isShown(), "a click opens the window")
W.click(mmb)
check(not win.isShown(), "another click closes it")
W.tooltipLines = {}
mmb._scripts.OnEnter(mmb)
check(W.tooltipLines[1] == "Ench Seller Helper", "hover: its name and what it does")
check(W.tooltipLines[2] ~= "Version " .. W.version, "(0.60.0, S7) not the version")
mmb._scripts.OnDragStart(mmb)
W.cursorX, W.cursorY = W.minimapX, W.minimapY + 100
W.run(0.2)
mmb._scripts.OnDragStop(mmb)
check(math.abs(ESH.db.minimap.angle - 90) < 0.01, "dragged to the top of the minimap: 90 degrees, kept")
_, _, _, mx, my = mmb:GetPoint()
check(math.abs(mx) < 0.01 and math.abs(my - 80) < 0.01, "and it sits there")
check(mmb._scripts.OnUpdate == nil, "letting go stops the drag")
W.chat = {}
W.slash("minimap off")
check(not mmb:IsShown() and ESH.db.minimap.show == false and lastChat("minimap button is hidden") ~= nil, "/esh minimap off hides it")
W.fire("PLAYER_ENTERING_WORLD")
check(not mmb:IsShown(), "and it stays hidden after a loading screen")
W.slash("minimap")
check(mmb:IsShown() and ESH.db.minimap.show == true, "/esh minimap shows it again")

print("== slash commands")
W.chat = {}
W.slash("?")
check(lastChat("/esh forget <minutes>") ~= nil and lastChat("/esh minimap [on|off]") ~= nil, "/esh ? lists the commands")
check(lastChat("/esh help [topic]") ~= nil, "and names /esh help")

print("== feature explanations (0.53.0, Help.lua)")
do
	local H = ESH.Help
	local sentBefore = #W.sent
	check(H ~= nil and #H.TOPICS >= 15, "there is a write-up for each feature")
	check(H.TOPICS[1].key == "auto", "Auto mode comes first")
	local long, seen = nil, {}
	for _, t in ipairs(H.TOPICS) do
		-- colour codes take no room on screen (0.56.1: the Auto line page's yellow words)
		local shown = t.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if #shown > H.MAX_CHARS then long = t.title .. " (" .. #shown .. ")" end
		check(not seen[t.key], "each topic has its own key: " .. t.key)
		seen[t.key] = true
	end
	check(long == nil, "every write-up fits the window without scrolling" .. (long and (": " .. long .. " is too long") or ""))
	ESH.Settings.open()
	check(EnchSellerHelperSettingsHelp ~= nil and EnchSellerHelperOptionsHelp ~= nil, "Settings and the Options panel have a Feature explanation button")
	W.click(EnchSellerHelperSettingsHelp)
	check(H.frame:IsShown() and H.current == "auto", "it opens the window on Auto mode")
	check(H.ui.text:GetText() == H.TOPICS[1].text, "showing the Auto mode write-up")
	W.click(EnchSellerHelperHelpTopic13)
	check(H.current == H.TOPICS[13].key and H.ui.head:GetText() == H.TOPICS[13].title, "a topic button shows that write-up")
	W.slash("help")
	check(not H.frame:IsShown(), "/esh help closes it again")
	W.slash("help pricing")
	check(H.frame:IsShown() and H.current == "pricing", "/esh help <word> opens that topic")
	H.close()
	ESH.Settings.close()
	check(#W.sent == sentBefore, "nothing in it sends")
end
W.slash("message LF work? {enchant}")
check(ESH.db.message == "LF work? {enchant}", "/esh message sets the default message")
W.slash("nearby 5")
check(ESH.db.nearbyMinutes == 5, "/esh nearby sets how long people stay on the list")
W.slash("forgetenchants")
check(next(ESH.char.enchants) == nil and next(ESH.char.ticked) == nil, "/esh forgetenchants forgets the list, and the ticks")

print("== every window alike (0.60.0: wow_addon_notes S11, S12, S21)")
do
	local special = {}
	for _, n in ipairs(UISpecialFrames) do special[n] = true end
	local missing, notFold, wins = {}, {}, ESH.windows()
	-- the popups that want an answer do not fold (an enchant's message box, Whisper again?, no materials, the Gave pick; 0.63.0: the thank-you ask)
	local POPUPS = { EnchSellerHelperAskFrame = true, EnchSellerHelperNoMatsFrame = true, EnchSellerHelperOwnMessageFrame = true,
		EnchSellerHelperGaveFrame = true, EnchSellerHelperThanksFrame = true, EnchSellerHelperReplaceFrame = true, EnchSellerHelperLinkTest = true }
	for _, f in ipairs(W.frames) do
		local n = f:GetName()
		if n and n:find("^EnchSellerHelper") and f:GetParent() == UIParent and not n:find("Button$") then
			if not special[n] and not (n == "EnchSellerHelperFindFrame" and special.EnchSellerHelperFindEscape) then missing[#missing + 1] = n end
			if not f.isStandIn and not f.collapseButton and not POPUPS[n] then notFold[#notFold + 1] = n end
		end
	end
	check(#missing == 0, "(S21) every top-level window is in UISpecialFrames, or has a stand-in there (missing: " .. table.concat(missing, ", ") .. ")")
	check(#notFold == 0, "(S11) every window but the popups folds to its title bar (not: " .. table.concat(notFold, ", ") .. ")")
	local fill = true
	for _, f in ipairs(wins) do if not f.solidFill then fill = false end end
	check(fill, "(S12) every window has a solid fill under it: nothing behind shows through")
	-- Escape: the game hides every shown frame named in UISpecialFrames
	local function Escape() for _, n in ipairs(UISpecialFrames) do if _G[n] and _G[n]:IsShown() then _G[n]:Hide() end end end
	local F = ESH.Find
	F.test({ key = "esc-test", name = "Esctest" })
	ESH.Settings.open()
	W.slash("")
	if not win.isShown() then W.slash("") end
	check(F.frame:IsShown() and F.standIn:IsShown() and win.isShown(), "(the answers box, its stand-in, the main window and the settings open)")
	W.combat = true
	Escape()
	check(F.frame:IsShown() and F.standIn:IsShown() and not win.isShown() and not ESH.Settings.frame:IsShown(), "Escape in combat: the others close, the answers box stays (locked) and its stand-in comes back")
	W.combat = false
	Escape()
	check(not F.frame:IsShown() and not F.standIn:IsShown(), "Escape after the fight closes the answers box too")
	check(#W.violations == 0, "and nothing locked was touched in combat")
	-- folding the answers box
	F.open()
	ESH.setCollapsed(F.frame, true)
	check(F.frame.isCollapsed and F.frame:GetHeight() == ESH.COLLAPSED_H, "the answers box folds to its title bar")
	F.layout()
	check(F.frame:GetHeight() == ESH.COLLAPSED_H, "and stays folded when it lays out again")
	W.combat = true
	ESH.setCollapsed(F.frame, false)
	check(F.frame.isCollapsed and #W.violations == 0, "not unfolded in combat (locked)")
	W.combat = false
	ESH.setCollapsed(F.frame, false)
	check(not F.frame.isCollapsed and F.frame:GetHeight() > ESH.COLLAPSED_H, "unfolded after")
	F.dismiss(F.list[1])
	F.close()
	-- a window dragged somewhere stays there, also after a reload
	local M = ESH.Macros
	M.toggle()
	M.frame:ClearAllPoints()
	M.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 111, 222)
	M.frame._scripts.OnDragStop(M.frame)
	local kept = ESH.db.places.EnchSellerHelperMacroFrame
	check(kept and kept[1] == "TOPLEFT" and kept[3] == 111 and kept[4] == 222, "(S11) a window dragged somewhere keeps the place")
	M.toggle()
	M.frame:ClearAllPoints()
	ESH.restorePlace(M.frame) -- what PLAYER_LOGIN does for each window
	local p, _, _, x, y = M.frame:GetPoint()
	check(p == "TOPLEFT" and x == 111 and y == 222, "and is put back there at the next login")
	-- the one opened or clicked last is in front
	local raised = 0
	local old = M.frame.Raise
	M.frame.Raise = function() raised = raised + 1 end
	M.toggle()
	M.frame._scripts.OnMouseDown(M.frame)
	check(raised == 2, "(S12) a window comes to the front when it opens and when it is clicked")
	M.frame.Raise = old
	M.toggle()
end

print("== Pause (0.61.0: wow_addon_notes S13, research/OFF-SWITCH.md)")
do
	-- the sweep: every handler and hook carries the guard in its first three lines, or says why it is exempt
	local unguarded = {}
	for _, file in ipairs(tocFiles) do
		local lines = {}
		for line in io.lines(ADDON .. "/" .. file) do lines[#lines + 1] = line end
		for i, line in ipairs(lines) do
			if line:find('SetScript("OnEvent"', 1, true) or line:find('SetScript("OnUpdate"', 1, true) or line:find("hooksecurefunc(", 1, true)
				or (line:find(":HookScript(", 1, true) and not line:find("Raise", 1, true) and not line:find("KeepPlace", 1, true) and not line:find("standIn", 1, true) and not line:find('"OnShow", function(self)', 1, true)) then
				local ok = line:find("pause-exempt", 1, true) or line:find(", nil)", 1, true)
				for j = i + 1, math.min(i + 3, #lines) do if lines[j]:find("ESH.paused", 1, true) then ok = true end end
				if not ok then unguarded[#unguarded + 1] = file .. ":" .. i end
			end
		end
	end
	check(#unguarded == 0, "every OnEvent / OnUpdate handler and hook checks ESH.paused first, or is marked pause-exempt (" .. table.concat(unguarded, ", ") .. ")")

	local S = ESH.Settings
	S.open()
	check(EnchSellerHelperSettingsPause ~= nil and EnchSellerHelperOptionsPause ~= nil and not EnchSellerHelperSettingsPause:GetChecked(), "Pause is in both places, unticked")
	local _, _, py = EnchSellerHelperSettingsPause:GetPoint()
	local _, _, oy = EnchSellerHelperSettingsOpenWhisper:GetPoint()
	check(py > oy, "and first")
	S.close()
	-- the windows open when the pause begins come back after it
	if not win.isShown() then W.slash("") end
	ESH.Macros.toggle()
	check(win.isShown() and ESH.Macros.frame:IsShown(), "(the main window and the Macros window are open)")
	S.open()
	W.click(EnchSellerHelperSettingsPause)
	check(ESH.paused and ESH.db.paused and not win.isShown() and not ESH.Macros.frame:IsShown(), "ticked: paused, the windows close")
	check(S.frame:IsShown(), "the settings stay")
	S.close()
	-- nothing runs
	ESH.db.inviteOn, ESH.db.requestsOn = true, true
	W.invites = W.invites or {}
	local sends, invites = #W.sent, #W.invites
	local asked = select(2, ESH.Requests.tally(nil))
	local oldZone = W.zone
	W.zone = "Undercity"
	ESH.char.enchants[20034] = ESH.char.enchants[20034] or { name = "Enchant Weapon - Crusader", slot = "Weapon", enchant = true }
	ESH.Invite.build()
	W.fire("CHAT_MSG_CHANNEL", "LF enchanter crusader", "Pausebuyer", "", "2. Trade - City", "Pausebuyer")
	W.fire("CHAT_MSG_SAY", "need crusader", "Pausebuyer2", "", "", "Pausebuyer2")
	check(select(2, ESH.Requests.tally(nil)) == asked, "no chat scanning for enchant requests while paused")
	check(#W.invites == invites, "no auto invite while paused")
	W.fire("CHAT_MSG_WHISPER", "hi", "Pausebuyer", "", "", "Pausebuyer")
	check(not ESH.Find.frame:IsShown(), "the answers box does not pop up")
	W.run(3)
	-- no window opens
	W.slash("")
	check(not win.isShown() and S.frame:IsShown(), "a bare /esh opens the settings instead of the window")
	S.close()
	W.click(EnchSellerHelperMinimapButton)
	check(not win.isShown() and S.frame:IsShown(), "so does the minimap button")
	S.close()
	ESH.Window.toggle()
	check(not win.isShown(), "and the window's key binding")
	ESH.Macros.open()
	check(not ESH.Macros.frame:IsShown(), "a window opened any other way closes again")
	W.chat = {}
	W.slash("say")
	check(#W.sent == sends and lastChat("paused") ~= nil, "/esh say (the action-bar macros) sends nothing and says it is paused")
	W.slash("version")
	check(lastChat("version " .. W.version) ~= nil, "/esh version still answers")
	-- a reload keeps it
	ESH.paused = false
	W.fire("ADDON_LOADED", NAME)
	check(ESH.paused == true, "it stays paused over a /reload")
	-- resume
	W.slash("pause off")
	check(not ESH.paused and not ESH.db.paused and win.isShown() and ESH.Macros.frame:IsShown(), "/esh pause off: resumed, the two windows are back")
	W.fire("CHAT_MSG_SAY", "need crusader", "Pausebuyer3", "", "", "Pausebuyer3")
	check(select(2, ESH.Requests.tally(nil)) == asked + 1, "and chat scanning runs again")
	check(#W.sent == sends, "nothing was sent")
	ESH.Macros.toggle()
	ESH.db.inviteOn = false
	W.zone = oldZone
	-- in combat the answers box cannot be closed: it closes when combat ends
	ESH.Find.test({ key = "pause-test", name = "Pausetest" })
	W.combat = true
	W.slash("pause on")
	check(ESH.paused and ESH.Find.frame:IsShown() and #W.violations == 0, "paused in combat: the answers box waits (locked)")
	W.combat = false
	W.fire("PLAYER_REGEN_ENABLED")
	check(not ESH.Find.frame:IsShown(), "and closes when combat ends")
	W.slash("pause off")
	ESH.Find.dismiss(ESH.Find.list[1])
	ESH.Find.close()
	check(not ESH.paused, "(resumed)")
end

print("== the red X on the minimap button while paused (0.68.0: wow_addon_notes S23)")
do
	local MM = ESH.Minimap
	local cross = MM.button.cross
	check(type(cross) == "table" and #cross == 2, "two bars make the X")
	check(not cross[1]:IsShown() and not cross[2]:IsShown(), "hidden while running")
	W.slash("pause on")
	check(cross[1]:IsShown() and cross[2]:IsShown(), "shown while paused")
	W.slash("pause off")
	check(not cross[1]:IsShown() and not cross[2]:IsShown(), "gone again when resumed")
	ESH.setPaused(true, true)
	check(cross[1]:IsShown(), "a quiet pause shows it too")
	ESH.setPaused(false, true)
	check(not cross[1]:IsShown(), "(resumed)")
end

print("== the log (0.68.0: wow_addon_notes S25)")
do
	local L = ESH.Log
	local function has(kind, pat)
		for i = #ESH.db.log, 1, -1 do
			local e = ESH.db.log[i]
			if e.k == kind and tostring(e.m):find(pat, 1, true) then return e end
		end
	end
	check(L ~= nil and type(ESH.db.log) == "table" and #ESH.db.log > 0, "the log is kept in the saved settings, and has lines already")
	local e = ESH.db.log[#ESH.db.log]
	check(type(e.t) == "number" and type(e.k) == "string" and type(e.m) == "string", "each line: time, kind, text")
	check(has("pause", "paused") and has("pause", "resumed"), "pause and resume are in it")
	check(has("command", "/esh pause on"), "every /esh typed is in it")
	-- a line sent
	W.sent = {}
	local anyID
	for id, x in pairs(ESH.char.enchants) do if x.enchant then anyID = id break end end
	W.now = W.now + 5 -- (past the double-click guard)
	W.press(function() ESH.send(anyID, "SAY", nil, { force = true }) end)
	check(#W.sent == 1 and has("sent", "Say: " .. W.sent[1].msg), "a line sent is in it, word for word (" .. #W.sent .. " sent)")
	-- whispers in and out
	W.fire("CHAT_MSG_WHISPER", "how much for boots agi?", "Buyerone")
	check(has("whisper", "from Buyerone: how much for boots agi?"), "a whisper to you")
	W.fire("CHAT_MSG_WHISPER_INFORM", "10s and your mats", "Buyerone")
	check(has("whisper", "to Buyerone: 10s and your mats"), "a whisper you typed yourself")
	-- gold
	W.money = 10000
	W.fire("PLAYER_LOGIN")
	W.money = 12345
	W.fire("PLAYER_MONEY")
	check(has("gold", "+2345") or has("gold", "+23s 45c"), "money in, with the new total: " .. tostring(ESH.db.log[#ESH.db.log].m))
	-- a setting
	local was = ESH.db.forgetAfter
	W.slash("forget 42")
	check(has("setting", "forgetAfter: " .. tostring(was) .. " -> 42"), "a setting changed: old and new")
	W.slash("forget " .. tostring(was))
	-- an error
	ESH.print("Not sent: testing")
	check(has("error", "Not sent: testing"), "a line not sent is an error")
	-- the window
	check(EnchSellerHelperLogButton ~= nil, "a Log button on the main window")
	W.click(EnchSellerHelperLogButton)
	check(L.frame:IsShown(), "it opens the log")
	local shown = L.ui.rows[#L.ui.rows]
	check(shown:IsShown() and shown.text:GetText():find("Not sent: testing", 1, true) ~= nil, "the newest line at the bottom")
	W.click(EnchSellerHelperLogKind_error)
	check(ESH.db.logHide.error == true and not L.ui.rows[#L.ui.rows].text:GetText():find("Not sent: testing", 1, true), "unticking a kind hides it")
	W.click(EnchSellerHelperLogKind_error)
	check(not ESH.db.logHide.error, "ticking it again shows it")
	EnchSellerHelperLogFind:SetText("buyerone")
	local all = true
	for _, x in ipairs(L.ui.list) do if not x.m:lower():find("buyerone", 1, true) then all = false end end
	check(#L.ui.list >= 2 and all, "Find shows only lines with that text")
	EnchSellerHelperLogFind:SetText("")
	-- scrolling
	for i = 1, 60 do ESH.log("message", "filler %d", i) end
	L.frame:GetScript("OnMouseWheel")(L.frame, 1)
	check(L.ui.offset == 3 and not L.ui.rows[#L.ui.rows].text:GetText():find("filler 60", 1, true), "the wheel scrolls up")
	ESH.log("message", "newest while scrolled")
	check(L.ui.offset == 3, "a new line does not pull you back down while you read")
	L.frame:GetScript("OnMouseWheel")(L.frame, -5)
	check(L.ui.offset == 0 and L.ui.rows[#L.ui.rows].text:GetText():find("newest while scrolled", 1, true), "wheel down: back at the newest")
	-- kept to its cap
	local n0 = #ESH.db.log
	for i = 1, L.MAX + 150 - n0 do ESH.log("message", "cap %d", i) end
	check(#ESH.db.log <= L.MAX + 100, "the newest " .. L.MAX .. " kept (" .. #ESH.db.log .. ")")
	-- paused: it still opens (it only reads)
	W.slash("pause on")
	W.slash("log")
	W.slash("log")
	check(L.frame:IsShown(), "/esh log opens it while paused")
	W.slash("pause off")
	-- Clear asks first
	W.click(EnchSellerHelperLogClear)
	check(#ESH.db.log > 0 and EnchSellerHelperLogClear:GetText() == "Sure?", "Clear asks first")
	W.click(EnchSellerHelperLogClear)
	check(#ESH.db.log == 0, "a second click clears it")
	check(#W.violations == 0, "no restricted call along the way")
	L.frame:Hide()
	check(ESH.Help and ESH.Help.TOPICS[#ESH.Help.TOPICS].key == "log", "the feature explanations have a Log page")
end

print("== Minimize all (0.62.0: wow_addon_notes S16)")
do
	local all = EnchSellerHelperMinimizeAll
	check(all ~= nil and all:GetParent() == win.frame, "a Minimize all button in the main window's title bar")
	local _, ax = all:GetPoint()
	check(ax == ESH.TITLE_X2 - 20, "20 px left of the window's own - / +")
	if not win.isShown() then W.slash("") end
	ESH.Macros.open()
	ESH.Settings.open()
	for _, f in ipairs(ESH.openFoldable()) do ESH.setCollapsed(f, false) end
	check(#ESH.openFoldable() >= 3 and not ESH.allMinimized(), "(three windows open, unfolded)")
	check(all._normal == "Interface\\Buttons\\UI-MinusButton-Up", "it shows -")
	W.click(all)
	local folded = true
	for _, f in ipairs(ESH.openFoldable()) do if not f.isCollapsed then folded = false end end
	check(folded and win.frame.isCollapsed and ESH.Macros.frame.isCollapsed and ESH.Settings.frame.isCollapsed, "a click folds every open window to its title bar")
	check(win.isShown() and ESH.Macros.frame:IsShown(), "they all stay open")
	check(ESH.db.collapsed.EnchSellerHelperMacroFrame == true, "each is kept folded, as a click on its own - / + would")
	check(not ESH.Requests.frame:IsShown() and not ESH.Requests.frame.isCollapsed, "a closed window is left alone")
	check(all._normal == "Interface\\Buttons\\UI-PlusButton-Up", "all folded: it shows +")
	W.click(all)
	check(not win.frame.isCollapsed and not ESH.Macros.frame.isCollapsed and not ESH.Settings.frame.isCollapsed, "a second click unfolds them all")
	ESH.setCollapsed(ESH.Macros.frame, true)
	check(all._normal == "Interface\\Buttons\\UI-MinusButton-Up", "one folded by hand: still -")
	W.slash("windows minimize")
	check(ESH.allMinimized(), "/esh windows minimize")
	W.slash("windows expand")
	check(not win.frame.isCollapsed and not ESH.Macros.frame.isCollapsed, "/esh windows expand")
	ESH.Macros.toggle()
	ESH.Settings.close()
end

print("== the settings scroll, and stay on the screen (0.62.0: wow_addon_notes S17)")
do
	local S = ESH.Settings
	check(EnchSellerHelperSettingsPause:GetParent() == S.content and S.content:GetParent() == S.scroll, "the options sit in a scrolling frame")
	check(EnchSellerHelperOptionsPause:GetParent() == S.panelContent, "on the Options, AddOns page too")
	UIParent:SetSize(1366, 1080) -- (0.71.0) the options are now taller than 85% of a 768 screen: there they scroll
	S.open()
	check(S.frame:GetHeight() == 30 + S.listHeight + 10 and S.frame:GetHeight() <= 1080 * 0.85, "on a tall screen the window is as tall as its options")
	S.close()
	UIParent:SetSize(1366, 400)
	S.open()
	check(S.frame:GetHeight() == math.floor(400 * 0.85), "on a short screen it is 85% of the screen's height, and the rest scrolls")
	ESH.setCollapsed(S.frame, true)
	check(S.frame:GetHeight() == ESH.COLLAPSED_H, "it still folds")
	ESH.setCollapsed(S.frame, false)
	check(S.frame:GetHeight() == math.floor(400 * 0.85), "and unfolds to that height")
	S.close()
	UIParent:SetSize(1366, 768)
end

print("== Close all (0.69.0: wow_addon_notes S29)")
do
	local b = EnchSellerHelperCloseAll
	check(b ~= nil and b:GetParent() == win.frame, "a Close all button in the main window's title bar")
	local _, x = b:GetPoint()
	check(x == ESH.TITLE_X2 - 40, "20 px left of Minimize all")
	local function open() if not win.isShown() then W.slash("") end; ESH.Macros.open(); ESH.Settings.open(); ESH.Whisper.open(ESH.LIST) end
	local function anyOpen() for _, f in ipairs(ESH.windows()) do if f:IsShown() then return f:GetName() end end return nil end
	open()
	W.click(b)
	check(anyOpen() == nil, "one click closes every window: " .. tostring(anyOpen()))
	open()
	W.slash("windows close")
	check(anyOpen() == nil, "/esh windows close")
end

print("== the whisper, price and message buttons switch enchant, and close on a second click (0.69.0: S30)")
do
	ESH.Window.show()
	ESH.Whisper.toggleFor(7867); ESH.Whisper.toggleFor(ESH.LIST)
	check(ESH.Whisper.isOpen() and ESH.Whisper.recipeID == ESH.LIST, "another Whisper button switches the open list")
	ESH.Whisper.toggleFor(ESH.LIST)
	check(not ESH.Whisper.isOpen(), "the same one again closes it")
	ESH.char.enchants[7867] = ESH.char.enchants[7867] or { name = "Enchant Boots - Minor Agility" }
	local id = 7867
	ESH.Pricing.toggleFor(id)
	check(ESH.Pricing.isOpen(), "Price opens the box")
	ESH.Pricing.toggleFor(id)
	check(not ESH.Pricing.isOpen(), "and closes it")
end

print("== never")
check(W.whisperSounds == nil, "the whisper sound was never played")
check(W.tooLong == nil, "no line over 255 characters was ever sent")
check(#W.violations == 0, "no restricted call outside a click")

-- last, after every other check: it clicks every button there is, so it may leave the fake client in any state
print("== every button that opens a window closes it on a second click (0.69.0: S30)")
do
	local windows = ESH.windows()
	windows[#windows + 1] = EnchSellerHelperWhisperFrame
	-- Ping pings on every click, and shows the answers box for it
	local function JOB(label) return label:find("^EnchSellerHelperWhisperPing") end
	local MIN = 15
	local buttons, bad, toggled, real = {}, {}, 0, print
	for _, f in ipairs(W.frames) do
		if (f._kind == "Button" or f._kind == "CheckButton") and f._scripts.OnClick then buttons[#buttons + 1] = f end
	end
	local function closeWindows() for _, f in ipairs(windows) do f:Hide() end end
	print = function() end -- (what the clicks print is of no interest)
	for _, b in ipairs(buttons) do
		closeWindows()
		local p = b._parent
		while p and p ~= UIParent do p:Show(); p = p._parent end
		local before, opened = {}, {}
		for _, f in ipairs(windows) do before[f] = f:IsShown() end
		local label = b:GetName() or (b.GetText and b:GetText()) or "?"
		local function click() pcall(W.press, function() b._scripts.OnClick(b, "LeftButton", false) end) end
		click()
		for _, f in ipairs(windows) do if f:IsShown() and not before[f] then opened[#opened + 1] = f end end
		if #opened > 0 and not JOB(label) then
			click()
			for _, f in ipairs(opened) do
				-- (the whisper list sits on the main window, which opens with it and stays)
				local host = f == win.frame and not EnchSellerHelperWhisperFrame:IsShown() and label:find("Whisper")
				if f:IsShown() and not host then bad[#bad + 1] = label .. " -> " .. tostring(f:GetName()) else toggled = toggled + 1 end
			end
		end
	end
	print = real
	closeWindows()
	check(#bad == 0, "no button leaves its window open: " .. table.concat(bad, ", "))
	check(toggled >= MIN, ("(%d buttons were seen to open and close a window)"):format(toggled))
end

do -- (0.95.0, S34) the columns of every list
	W.combat = false
	if ESH.paused then ESH.setPaused(false, true) end
	assert(loadfile(HARNESS .. "/columns_tests.lua"))({ W = W, check = check, columns = namespace.Columns })
	-- the main window: the name ends where the first part that shows begins, whatever is hidden
	local t = namespace.Columns.tables.main
	t:Set("SAY", false); t:Set("YELL", false)
	local row = EnchSellerHelper.Window.ui.rows[1]
	check(row.send.SAY:GetWidth() == 1 and row.send.SAY:GetParent() == namespace.Columns.park, "a hidden button gives up its room")
	t:ShowAll()
	check(row.send.SAY:GetWidth() == 46 and row.send.SAY:GetParent() == row, "and has it back")
end

print(failures == 0 and "\nALL TESTS PASSED" or ("\n" .. failures .. " FAILURE(S)"))
if arg and failures > 0 then os.exit(1) end
return failures
