--[[
	Ench Seller Helper  -  the core: namespace, saved settings, events, the slash command, and building and sending
	the announcements (Say, Yell, Trade chat, Whisper). Loaded first (see the .toc); every other file hangs off the
	one global table, EnchSellerHelper.

	* Saved settings (account): EnchSellerHelperDB = { message, messages, kindMessages, useAll, classWhispers, tradeChannel, forgetAfter, nearbyMinutes,
	  showAll, pos, collapsed and places (Window.lua), minimap (Minimap.lua), openWhisper (Settings.lua) }. Per character: EnchSellerHelperCharDB = { enchants and ticked
	  (Enchants.lua), whispered (Whisper.lua), skill, maxSkill, readAt }. A newer build fills in what an older one did
	  not save.
	* A message is a template: {enchant} is replaced with the enchant's link; with no {enchant} in it, the link goes
	  in front. Each enchant can have a message of its own (messages[recipeID]); an empty one means "the default".
	* (0.17.0) The lines, the owner's call: the All line (db.message) and a line per button (db.kindMessages[kind]:
	  SAY, YELL, TRADE, WHISPER). With "All" ticked (db.useAll) every button sends the All line; unticked, each button
	  sends its own line, and an empty one the All line (ESH.lineFor). An enchant's own message still comes first.
	* (0.17.0) {enchant1}, {enchant2}, ...: the first, second, ... enchant in the line (the ticked list in the order
	  ticked), so words can go between them; {enchant} is every one without a number of its own. A line with a number
	  that has no enchant for it is not sent (ESH.fill says why). (0.19.0, the owner's call) A line with numbers and no
	  {enchant} may leave ticked enchants out: they are not sent, and the window's preview says so.
	* The ticked list (0.6.0): ESH.LIST stands for "every ticked enchant" wherever a recipeID goes (buildMessage,
	  send, the whisper panel). It goes out as the button's line with all their links where {enchant} is,
	  with " / " between them (ESH.LINK_SEP, 0.14.0): one line, refused like any other over 255 characters (a link is about 60 of them, so three or so fit).
	  (0.8.0) One ticked enchant goes out with its own message, as its row's buttons send it.
	* (0.8.0) /esh say, /esh yell, /esh trade and /esh whisper send the ticked list: the action-bar macros run them
	  (Macros.lua). A macro click, like a typed command's Enter, is a hardware event, so the send works there.
	* Sending. On Forever (1.60.1) chat goes through C_ChatInfo.SendChatMessage, which is HasRestrictions [doc]: it
	  works only inside a hardware event (a click or a key press). The global SendChatMessage exists only while the
	  game's "loadDeprecationFallbacks" setting is on [source: Blizzard_DeprecatedChatInfo], so it is the fallback
	  here, not the first choice. Every send in this addon comes straight from a button click.
	* Trade chat is a numbered channel: the first joined channel whose name starts with db.tradeChannel ("Trade",
	  e.g. "Trade - City") or, when that setting is a number, that channel number.
	* Chat lines are at most 255 characters, the link's hidden part included; a longer message is not sent.
	* (0.26.0) {price}, {matcost}, {diff}, {pct} in any line: that enchant's price worked out from its materials'
	  auction house prices (Pricing.lua; numbered {price1} ... for the ticked list). "price:ID" stands for an
	  enchant's price line wherever a recipeID goes (the Price box's buttons).
	* Never the whisper ("pst") sound: the owner's rule for every addon (the tests fail if a file names it).
]]

local ADDON_NAME, ns = ...
local ESH = {}
_G.EnchSellerHelper = ESH
ESH.name = type(ADDON_NAME) == "string" and ADDON_NAME or "EnchSellerHelper"

ESH.MAX_CHAT = 255
ESH.LIST = "list" -- stands for the ticked enchants, wherever a recipeID goes
ESH.DEFAULT_MESSAGE = "{enchant} - your mats, tips welcome. Whisper me!"

local DEFAULTS = {
	message = ESH.DEFAULT_MESSAGE, -- the All line
	messages = {},       -- [recipeID] = this enchant's own message
	kindMessages = {},   -- (0.17.0) [kind] = that button's own line ("SAY", "YELL", "TRADE", "WHISPER"); none: the All line
	useAll = false,      -- (0.17.0) every button sends the All line
	classWhispers = {},  -- (0.20.0) [CLASS] = { on, message, enchants = { recipeID, ... } }: that class's whisper (Classes.lua)
	tradeChannel = "Trade",
	forgetAfter = 60,    -- minutes a whisper check lasts (0 = until cleared)
	nearbyMinutes = 15,  -- minutes someone stays on the nearby list after they were last seen
	showAll = false,     -- list every Enchanting recipe, not only the enchants
	collapsed = {},      -- [window name] = true: folded to its title bar (Window.lua)
	paused = false,      -- (0.61.0, S13) the whole addon off until unticked (Pause.lua)
	places = {},         -- (0.60.0) [window name] = { point, relPoint, x, y }: where a window was dragged (Window.lua, ESH.windows)
	openWhisper = false, -- the whisper list opens whenever the main window opens (Settings.lua)
	findPopup = true,    -- (0.15.0) the answers box pops up when someone answers an offer (Find.lua)
	findMark = true,     -- (0.15.0) its Find button also puts the star over them
	findOmw = true,      -- (0.71.0) Find whispers someone it found, once per person (Find.onMyWay)
	findOmwLine = "On my way to you!",
	findInvite = true,   -- (0.72.0) decline a party invite from someone you whispered; Find tells them and pings (Find.onInvite)
	findInviteLine = "No invite necessary, on my way to you!",
	levelFilter = false, -- (0.25.0) the whisper list shows only levelMin to levelMax (Whisper.lua)
	levelMin = 1,
	levelMax = 60,
	classFilter = {},    -- (0.36.0) [CLASS] = true: the whisper list shows only these classes (none: all; Whisper.lua)
	priceLine = nil,     -- (0.26.0) the price line (Pricing.lua); nil: Pricing.DEFAULT_LINE
	priceAdjust = {},    -- (0.26.0) [recipeID] = percent over (+) or under (-) the raw mat cost
	priceDefault = 0,    -- (0.26.0) the percent for an enchant without one of its own
	priceAfter = {},     -- (0.47.0) ["ALL"/"SAY"/"YELL"/"TRADE"/"WHISPER"] = true: that line puts each enchant's price right after its link (ESH.fill; the tick on its row). 0.46.0's one priceAfterLink tick becomes all five.
	priceModifier = false, -- (0.45.0) {price} in a line takes the cut (the enchant's own percent, else the universal cut); off: the raw mat cost
	priceOn = {},        -- (0.26.0) [recipeID] = true: that enchant's own buttons send the price line
	matPrices = {},      -- (0.26.0) [itemID] = copper: a material price you typed, used before the market's
	ahScan = {},         -- (0.43.0) ["realm-faction"] = { at, asked, found, none, unloaded, prices = { [itemID] = { p, n, t } }, levels = { [itemID] = level } } (Scan.lua)
	warnNoMats = true,   -- (0.42.0) ask before sending a line with an enchant you have no materials for (Settings)
	waveOn = false,      -- (0.64.0) /wave at your target after the Whisper target macro whispers them (Whisper.wave)
	thanksEmote = "bow", -- (0.90.0) the emote that goes with each of the three lines below ("": none; Given.sendThanks)
	thanksMoreEmote = "",
	thanksTipEmote = "bow",
	thanksOn = false,    -- (0.41.0) whisper a thank-you when you click Trade in a trade you enchanted in (Given.lua)
	thanksLine = "Thanks! Enjoy your {enchant}.",
	thanksMoreLine = "Enjoy the {enchant} any others?", -- (0.82.0) the box's second choice
	thanksTipLine = "Thank you, that wasn't needed but truly appreciated", -- (0.82.0) its third: only when they gave something
	askReplace = true,   -- (0.79.0) whisper them before an enchant on their item is replaced (Given.lua)
	askReplaceLine = "Are you sure you want to replace {old} on your {item} with {new}?",
	autoMode = 1,        -- (0.92.0) 1 level ups, 2 making money, 3 extra mats (AutoModes.lua)
	autoModes = {},      -- (0.92.0) [mode] = { line, max, price, cut }: those of the modes not in use
	reportPeriod = "all", reportSort = "profit", -- (0.92.0) the sales report (Sales.lua)
	autoMatsDear = false, -- (0.92.0) Auto 3 offers the dearest first (off: the cheapest)
	autoOn = false,      -- (0.51.0) auto mode: the list bar, the macros and the whisper list pick the enchants themselves (Auto.lua)
	autoPrice = false,   -- (0.51.0) auto mode puts each enchant's price after it
	autoCut = false,     -- (0.51.0) auto mode puts each enchant's price at the universal cut after it, and the cut once
	autoLine = nil,      -- (0.55.0) the Auto line: every button's while Auto is ticked ({loc}, {enchant}, {cutnote}); set at load (ESH.defaultAutoLine)
	autoSkillOnly = false, -- (0.88.0) auto mode offers only enchants that give a skill-up
	autoOwnLines = false, -- (0.86.0) auto mode fills each button's own line (Say, Yell, Trade, Whisper, All) and the Auto line rests
	locOn = false,       -- (0.54.0) the list bar's Loc tick: every line sent starts with the city you are in ("UC-"; ESH.locPrefix)
	scale = 1,           -- (0.33.0) the main window's size (and the whisper list's, which is part of it), 0.7 to 1.5
}
ESH.DEFAULTS = DEFAULTS -- (0.92.1) for the settings' Default button
local CHAR_DEFAULTS = { enchants = {}, whispered = {}, ticked = {}, given = {}, autoMats = {} } -- (0.34.0) given: Given.lua

local function Fill(t, defaults)
	for k, v in pairs(defaults) do
		if t[k] == nil then t[k] = type(v) == "table" and {} or v end
	end
end

-------------------------------------------------------------------------------
-- Printing
-------------------------------------------------------------------------------

-- (0.56.1) every {word} in text in the game's yellow, for the explanations of the Auto line's words
function ESH.yellowWords(text)
	text = text:gsub("|cffffd100({%a+})|r", "%1")
	return (text:gsub("{%a+}", function(w) return "|cffffd100" .. w .. "|r" end))
end

function ESH.print(fmt, ...)
	local text = select("#", ...) > 0 and fmt:format(...) or fmt
	DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffEnch Seller:|r " .. text)
end

-- (0.68.0, S25) one line in the log (Log.lua fills it in; until then nothing)
function ESH.log() end

function ESH.version()
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	return get and get(ESH.name, "Version") or "?"
end

-- "3 min ago", "1 h 5 min ago": seconds as the windows show them
function ESH.ago(seconds)
	seconds = math.max(0, math.floor(seconds or 0))
	if seconds < 60 then return seconds .. " s ago" end
	local m = math.floor(seconds / 60)
	if m < 60 then return m .. " min ago" end
	local h = math.floor(m / 60)
	m = m % 60
	return h .. " h" .. (m > 0 and (" " .. m .. " min") or "") .. " ago"
end

function ESH.trim(s) return (tostring(s or "")):match("^%s*(.-)%s*$") end

-------------------------------------------------------------------------------
-- Events: every file can listen with ESH.on(event, fn)
-------------------------------------------------------------------------------

local handlers = {}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
	if ESH.paused and not ESH.PAUSE_OK[event] then return end -- (0.61.0, S13: Pause.lua)
	for _, fn in ipairs(handlers[event] or {}) do fn(...) end
end)
function ESH.on(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		events:RegisterEvent(event)
	end
	table.insert(handlers[event], fn)
end

-- the window and panels redraw through this; Window.lua and Whisper.lua fill it in
ESH.refreshers = {}
function ESH.refresh()
	for _, fn in ipairs(ESH.refreshers) do fn() end
end

ESH.on("ADDON_LOADED", function(name)
	if name ~= ESH.name then return end
	EnchSellerHelperDB = type(EnchSellerHelperDB) == "table" and EnchSellerHelperDB or {}
	EnchSellerHelperCharDB = type(EnchSellerHelperCharDB) == "table" and EnchSellerHelperCharDB or {}
	ESH.db, ESH.char = EnchSellerHelperDB, EnchSellerHelperCharDB
	if ESH.db.thanksBow == false then ESH.db.thanksEmote, ESH.db.thanksTipEmote = "", "" end -- (0.90.0) 0.89's tick, off
	ESH.db.thanksBow = nil
	Fill(ESH.db, DEFAULTS)
	Fill(ESH.char, CHAR_DEFAULTS)
	if type(ESH.db.message) ~= "string" then ESH.db.message = ESH.DEFAULT_MESSAGE end
	if type(ESH.db.autoLine) ~= "string" then ESH.db.autoLine = ESH.defaultAutoLine() end -- (0.55.0)
	-- (0.47.0) 0.46.0's one Settings tick: every line had prices after the links, so every line's tick is on
	if ESH.db.priceAfterLink then
		for _, k in ipairs({ "ALL", "SAY", "YELL", "TRADE", "WHISPER" }) do ESH.db.priceAfter[k] = true end
	end
	ESH.db.priceAfterLink = nil
	ESH.db.columns = type(ESH.db.columns) == "table" and ESH.db.columns or {} -- (0.95.0, S34) Columns.lua
	function ns.Columns.store() return ESH.db.columns end
	ns.Columns.Load()
	ESH.loaded = true
	if ESH.Whisper and ESH.Whisper.prune then ESH.Whisper.prune() end
end)

-------------------------------------------------------------------------------
-- Messages
-------------------------------------------------------------------------------

-- (0.17.0) The buttons with a line of their own, in the order the window shows them.
ESH.LINE_KINDS = { "SAY", "YELL", "TRADE", "WHISPER" }

-- The line a button sends (kind: "SAY", "YELL", "TRADE", "WHISPER"; nil: the All line), as typed. Second value:
-- the kind whose line it is, or "ALL".
function ESH.lineFor(kind)
	local all = (ESH.db and ESH.db.message) or ESH.DEFAULT_MESSAGE
	if not kind or not ESH.db or ESH.db.useAll then return all, "ALL" end
	local own = type(ESH.db.kindMessages) == "table" and ESH.db.kindMessages[kind]
	if type(own) == "string" and own:match("%S") then return own, kind end
	return all, "ALL"
end

-- (0.47.0) true when the line row key ("ALL", "SAY" ...) has its price-after-each-enchant tick on
function ESH.priceAfterOn(key)
	return (ESH.db and type(ESH.db.priceAfter) == "table" and key ~= nil and ESH.db.priceAfter[key]) and true or false
end
function ESH.setPriceAfter(key, on)
	ESH.db.priceAfter[key] = on and true or nil
	ESH.refresh()
end
-- the tick that counts for a button's kind: the row of the line it sends (its own, or the All line's)
function ESH.priceAfterFor(kind)
	return ESH.priceAfterOn(select(2, ESH.lineFor(kind)))
end

-- (0.55.0) The Auto line, or nil when it is blank (then auto mode fills each button's own line, as in 0.51.0).
function ESH.autoLine()
	local t = ESH.db and ESH.db.autoLine
	if type(t) == "string" and t:match("%S") then return t end
	return nil
end
-- (0.86.0, the owner's ask) The line auto mode builds on: the Auto line, or nil when each button keeps its own words
-- (the Auto row's tick is off, db.autoOwnLines, or the Auto line is blank) and auto mode only picks the enchants.
function ESH.autoLineUsed()
	if ESH.db and ESH.db.autoOwnLines then return nil end
	return ESH.autoLine()
end
function ESH.setAutoOwnLines(on)
	on = on and true or false
	if ESH.db.autoOwnLines ~= on then
		ESH.db.autoOwnLines = on
		ESH.log("setting", "Auto mode: %s", on and "each button's own line, the enchants picked for it" or "every button sends the Auto line")
	end
	ESH.refresh()
end
function ESH.setAutoLine(text)
	ESH.db.autoLine = ESH.trim(text)
	ESH.refresh()
end
-- the Auto line a first load starts with: the words for what is ticked (the owner's ask: "already have the Loc,
-- enchant and price / cut fields populated when those are checked"; he types his own words between them)
function ESH.defaultAutoLine()
	local t = "{enchant}"
	if ESH.db and ESH.db.locOn then t = "{loc}" .. t end
	if ESH.db and ESH.db.autoCut then t = t .. " {cutnote}" end
	return t
end
-- a tick turned on puts its word in the Auto line (Loc in front, Cut at the end) unless it is there; off takes it out.
-- A blank Auto line stays blank.
function ESH.autoLineWord(word, on)
	if not ESH.autoLine() then return end -- blank: the buttons' own lines are used, nothing to put in
	local t = ESH.db.autoLine
	local pat = "{" .. word:gsub("%a", function(c) return "[" .. c:upper() .. c:lower() .. "]" end) .. "}"
	local has = t:find(pat) ~= nil
	if on and not has then
		t = (word == "loc") and ("{loc}" .. t) or (ESH.trim(t) .. " {" .. word .. "}")
	elseif not on and has then
		t = t:gsub(" ?" .. pat, "")
	end
	ESH.db.autoLine = ESH.trim(t)
end

-- Sets a button's own line; nil or blank: it sends the All line.
function ESH.setLine(kind, text)
	text = ESH.trim(text)
	ESH.db.kindMessages[kind] = text ~= "" and text or nil
	ESH.refresh()
end

-- The message an enchant goes out with from a button (kind), as typed: its own when it has one, else the button's
-- line. Second value: true when it is the enchant's own.
-- (0.26.0) Next comes the price line, when that enchant is set to send it (Pricing.lua; third value "price").
function ESH.template(recipeID, kind)
	local own = ESH.db and ESH.db.messages[recipeID]
	if type(own) == "string" and own:match("%S") then return own, true end
	if ESH.Pricing and ESH.Pricing.isOn(recipeID) then return ESH.Pricing.line(), true, "price" end
	return (ESH.lineFor(kind)), false
end

-- Sets an enchant's own message; nil or blank goes back to the default.
function ESH.setTemplate(recipeID, text)
	text = ESH.trim(text)
	ESH.db.messages[recipeID] = text ~= "" and text or nil
	ESH.refresh()
end

function ESH.setDefaultTemplate(text)
	text = ESH.trim(text)
	ESH.db.message = text ~= "" and text or ESH.DEFAULT_MESSAGE
	ESH.refresh()
end

-- {enchant} or {enchant<n>}, in any letter case
ESH.SLOT = "{[Ee][Nn][Cc][Hh][Aa][Nn][Tt](%d*)}"
-- (0.24.0) any {word}: an enchant's own variable ({bracer1}, Enchants.var) when it is not one of the above
ESH.NAMED = "{(%w+)}"
-- {enchant...}, and (0.26.0) the price words ({price}, {matcost}, {diff}, {pct}, Pricing.lua): not an enchant's name
local function IsSlotWord(w)
	local l = w:lower()
	if l == "loc" or l == "cutnote" then return true end -- (0.55.0) put in by ESH.fill itself
	return l:match("^enchant%d*$") ~= nil or (ESH.Pricing ~= nil and ESH.Pricing.isWord(w))
end

-- (0.24.0) true when a line names an enchant by its variable ({bracer1}, or a word that is none: fill says so)
function ESH.hasNamed(t)
	for w in tostring(t or ""):gmatch(ESH.NAMED) do if not IsSlotWord(w) then return true end end
	return false
end

-- (0.24.0) true when a line names its enchants by variable only (no {enchant}, {enchant1} ...): nothing need be
-- ticked for it
function ESH.onlyNamed(t)
	t = tostring(t or "")
	return ESH.hasNamed(t) and not t:find(ESH.SLOT)
end

-- (0.44.0) The enchants a bare price word ({price}, {cut} ...) stands for, in order: with {enchant} in the line,
-- the ones it shows (every link without a number or variable of its own; none left: all); with only numbers, the
-- numbered ones in the order they come; with only variables, those; with none of these, all (they go in front).
-- ids: the recipeIDs in the order of the links; used: the links a variable names (by index).
function ESH.bareIDs(template, ids, used, namedIDs)
	local numbered, seen, hasAll = {}, {}, false
	for d in template:gmatch(ESH.SLOT) do
		if d == "" then hasAll = true
		elseif not seen[d] then seen[d] = true; numbered[#numbered + 1] = tonumber(d) end
	end
	if hasAll then
		local rest = {}
		for i, id in ipairs(ids) do if not used[i] and not seen[tostring(i)] then rest[#rest + 1] = id end end
		return #rest > 0 and rest or ids
	end
	if #numbered > 0 then
		local out = {}
		for _, k in ipairs(numbered) do if ids[k] then out[#out + 1] = ids[k] end end
		return out
	end
	if #namedIDs > 0 then return namedIDs end
	return ids
end

-- A template with the links in it (links: one link, or a list of them). {enchant1}, {enchant2}, ... (0.17.0) is
-- the first, second, ... link; {enchant} is every link without a number of its own, ESH.LINK_SEP between them.
-- (0.24.0) {bracer1}, {boots2} ... is that enchant of yours, wherever it is (Enchants.var); one of the links
-- named that way is not put in again for {enchant}. With none of these, the links go in front. Returns the line and
-- how many links it leaves out (0.19.0: numbers and no {enchant}; the owner sends several different lines), or nil
-- and why: a number with no link for it, or a {word} that is no enchant of yours.
-- (0.26.0) ids: the recipeIDs of links, in the same order, for the price words ({price}, {price1} ...; Pricing.lua);
-- with none, the enchants the line names by variable, in the order named.
-- (0.46.0) withPrice: every link goes in with its price right after it ("[Boots] 22s / [Bracer] 11s";
-- Pricing.priceAfter, which follows Price modifier). (0.47.0) the caller says so, from the tick on the row of the
-- line it fills (ESH.priceAfterFor); never for the thank-you whisper or the price line.
function ESH.fill(template, links, ids, withPrice)
	if type(links) ~= "table" then links = { links } end
	withPrice = withPrice and ESH.Pricing ~= nil
	local function Priced(link, id)
		if not withPrice or not id then return link end
		local p = ESH.Pricing.priceAfter(id)
		return p and (link .. " " .. p) or link
	end
	template = ESH.trim(template)
	-- (0.55.0) {loc}: the Loc tick's city code there ("UC-", nothing when off or elsewhere; ESH.withLoc then puts
	-- none in front). {cutnote}: the cut in brackets (Auto's own Fill puts it in only with Cut ticked).
	local LOC, NOTE = "{[Ll][Oo][Cc]}", "{[Cc][Uu][Tt][Nn][Oo][Tt][Ee]}"
	if template:find(LOC) then
		local pre = ESH.locPrefix()
		template = ESH.trim(template:gsub(LOC, function() return pre end))
	end
	if template:find(NOTE) then
		local note = ESH.Pricing and ("(" .. ESH.Pricing.cutNote() .. ")") or ""
		template = ESH.trim(template:gsub(NOTE, function() return note end))
	end
	local used, slots, hasAll, named, namedIDs = {}, 0, false, {}, {}
	for w in template:gmatch(ESH.NAMED) do
		if not IsSlotWord(w) and not named[w:lower()] then
			local id = ESH.Enchants.byVar(w)
			if not id then
				return nil, ("the line has {%s}, which is none of your enchants (the button beside each enchant puts its own in)"):format(w)
			end
			local link = ESH.Enchants.link(id)
			named[w:lower()] = Priced(link, id)
			namedIDs[#namedIDs + 1] = id
			for i, l in ipairs(links) do if l == link then used[i] = true end end
		end
	end
	if ESH.Pricing then
		local why
		local all = (type(ids) == "table" and #ids > 0) and ids or namedIDs
		template, why = ESH.Pricing.fillWords(template, all, ESH.bareIDs(template, all, used, namedIDs))
		if not template then return nil, why end
	end
	for d in template:gmatch(ESH.SLOT) do
		slots = slots + 1
		if d == "" then
			hasAll = true
		else
			local k = tonumber(d)
			if not links[k] then
				if #links == 1 then
					return nil, ("the line has {enchant%s}, but this is one enchant: tick several and use the bar above the list, or take {enchant%s} out"):format(d, d)
				end
				return nil, ("the line has {enchant%s}, but %d enchants are ticked"):format(d, #links)
			end
			used[k] = true
		end
	end
	-- (0.46.0) the links as they go in: with their prices when that is ticked (ids line up with links)
	local shown = {}
	for i, link in ipairs(links) do shown[i] = Priced(link, type(ids) == "table" and #ids == #links and ids[i] or nil) end
	local rest = {}
	for i in ipairs(links) do if not used[i] then rest[#rest + 1] = shown[i] end end
	if slots == 0 and next(named) == nil then
		local all = table.concat(shown, ESH.LINK_SEP)
		return ESH.trim(all .. (template ~= "" and (" " .. template) or ""))
	end
	local out = template:gsub(ESH.NAMED, function(w) return named[w:lower()] end) -- (nil: {enchant...} stays)
	out = out:gsub(ESH.SLOT, function(d)
		if d == "" then return table.concat(rest, ESH.LINK_SEP) end
		return shown[tonumber(d)]
	end)
	return ESH.trim(out), nil, hasAll and 0 or #rest
end

-- What an enchant (or the ticked list) is called in the windows and the whisper checks.
-- (0.20.0) "class:PALADIN" stands for that class's whisper (Classes.lua) wherever a recipeID goes: its class, or nil
function ESH.classOf(id)
	return type(id) == "string" and id:match("^class:(.+)$") or nil
end
-- (0.51.0) "auto" / "auto:MAGE" stands for the auto line (Auto.lua, which fills this in): true and the class
function ESH.autoOf(id) return false end
-- (0.26.0) "price:7418" stands for that enchant's price line (Pricing.lua, the Price box's buttons): its recipeID, or nil
function ESH.priceOf(id)
	return type(id) == "string" and tonumber(id:match("^price:(%d+)$")) or nil
end

function ESH.label(recipeID)
	local isAuto, autoClass = ESH.autoOf(recipeID) -- (0.51.0)
	if isAuto then return ESH.Auto.label(autoClass) end
	if recipeID == ESH.LIST and ESH.Auto and ESH.Auto.on() then return ESH.Auto.label() end
	local class = ESH.classOf(recipeID)
	if class then return ("your %s whisper"):format(ESH.Classes.name(class)) end
	local priced = ESH.priceOf(recipeID)
	if priced then
		local n = ESH.label(priced)
		return n and (n .. " (price line)") or nil
	end
	if recipeID == ESH.LIST then
		local ids = ESH.Enchants.tickedIDs()
		if #ids == 1 then return ESH.label(ids[1]) end
		if #ids == 0 then return "your line" end -- (0.24.0) a line that names its enchants
		return ("your %d ticked enchants"):format(#ids)
	end
	local e = ESH.Enchants and ESH.Enchants.get(recipeID)
	return e and e.name or nil
end

-- What goes between the ticked list's links (0.14.0, the owner's call): "[Enchant A] / [Enchant B]".
ESH.LINK_SEP = " / "

-- The ticked enchants' links, in the order ticked.
function ESH.tickedLinks()
	local links = {}
	for i, id in ipairs(ESH.Enchants.tickedIDs()) do links[i] = ESH.Enchants.link(id) end
	return links
end

-- The line as it comes out from a button (kind; nil: the All line), however long, or nil and why there is none.
-- The ticked list: the button's line with the ticked enchants' links in it (ESH.fill); one ticked enchant: its own
-- line.
-- (0.34.0) The enchants of yours linked in a chat line (spell links, or the older enchant links), in order, once
-- each: what a whisper offered, for the answers box's Cast buttons.
function ESH.linkIDs(text)
	local ids, seen = {}, {}
	if type(text) ~= "string" then return ids end
	for _, pattern in ipairs({ "|Hspell:(%d+)", "|Henchant:(%d+)" }) do
		for id in text:gmatch(pattern) do
			id = tonumber(id)
			local e = id and ESH.Enchants and ESH.Enchants.get(id)
			if e and e.enchant and not seen[id] then seen[id] = true; ids[#ids + 1] = id end
		end
	end
	return ids
end

-- (0.54.0) The Loc tick, the owner's ask: every line the addon sends for you (ESH.messageFor: the buttons, the bar,
-- auto, class whispers, the whisper list, the price line) starts with a short code for the city you are in, so
-- buyers know where to come. Not in another zone. The thank-you and auto invite's whisper are replies and keep none.
-- The zone is GetRealZoneText(), the English names [unverified on Forever: the client is English, Nearby.lua reads it
-- too]; the map IDs are the usual ones (Orgrimmar 1454, Thunder Bluff 1456, Undercity 1458) [unverified for Forever],
-- a second way in.
ESH.LOC_CODES = { ["Undercity"] = "UC", ["Thunder Bluff"] = "TB", ["Orgrimmar"] = "Org" }
ESH.LOC_MAPS = { [1458] = "UC", [1456] = "TB", [1454] = "Org" }
function ESH.locOn() return (ESH.db and ESH.db.locOn) and true or false end
-- the code for where you are ("UC"), or nil outside those cities
function ESH.locCode()
	local zone = (GetRealZoneText and GetRealZoneText()) or ""
	if ESH.LOC_CODES[zone] then return ESH.LOC_CODES[zone] end
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	return map and ESH.LOC_MAPS[map] or nil
end
-- what goes in front of a line now: "UC-" (joined straight on, 0.54.1, the owner's ask), or "" (Loc off, or not in one of the cities)
function ESH.locPrefix()
	if not ESH.locOn() then return "" end
	local code = ESH.locCode()
	return code and (code .. "-") or ""
end
-- msg with the prefix in front (not twice: a line you typed starting "UC-" keeps its own)
function ESH.withLoc(msg)
	if type(msg) ~= "string" then return msg end
	local pre = ESH.locPrefix()
	-- (0.55.0) nor where {loc} put it already, anywhere in the line
	if pre == "" or msg:sub(1, #pre):lower() == pre:lower() or msg:find(pre, 1, true) then return msg end
	return pre .. msg
end

-- the window's preview and lengths follow you from city to city
for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
	ESH.on(ev, function() if ESH.locOn() and ESH.loaded then ESH.refresh() end end)
end

function ESH.messageFor(recipeID, kind)
	local msg, why, extra = ESH.rawMessageFor(recipeID, kind)
	if msg then msg = ESH.withLoc(msg) end
	return msg, why, extra
end

-- the line before the Loc prefix
function ESH.rawMessageFor(recipeID, kind)
	-- (0.51.0) the auto line (Auto.lua): "auto" / "auto:MAGE", and the ticked list while auto mode is on
	local isAuto, autoClass = ESH.autoOf(recipeID)
	if isAuto then return ESH.Auto.messageFor(kind, autoClass) end
	if recipeID == ESH.LIST and ESH.Auto and ESH.Auto.on() then return ESH.Auto.messageFor(kind, nil) end
	local class = ESH.classOf(recipeID)
	if class then return ESH.Classes.messageFor(class) end
	local priced = ESH.priceOf(recipeID)
	if priced then
		if not ESH.Enchants.get(priced) then return nil, "that enchant is not on your list" end
		return ESH.fill(ESH.Pricing.line(), ESH.Enchants.link(priced), { priced })
	end
	if recipeID == ESH.LIST then
		local ids = ESH.Enchants.tickedIDs()
		if #ids == 0 then
			-- (0.24.0) a line that names its enchants ({bracer1}) needs nothing ticked
			local line = (ESH.lineFor(kind))
			if ESH.onlyNamed(line) then return ESH.fill(line, {}, nil, ESH.priceAfterFor(kind)) end
			return nil, "nothing is ticked: tick the enchants you want in the line first, or put them in by name (the button beside each enchant)"
		end
		if #ids == 1 then return ESH.rawMessageFor(ids[1], kind) end
		return ESH.fill((ESH.lineFor(kind)), ESH.tickedLinks(), ids, ESH.priceAfterFor(kind))
	end
	local e = ESH.Enchants and ESH.Enchants.get(recipeID)
	if not e then return nil, "that enchant is not on your list" end
	local template, _, isPrice = ESH.template(recipeID, kind)
	return ESH.fill(template, ESH.Enchants.link(recipeID), { recipeID }, isPrice ~= "price" and ESH.priceAfterFor(kind))
end

-- The line that goes out for an enchant (or the ticked list) from a button (kind), or nil and why not.
function ESH.buildMessage(recipeID, kind)
	local msg, why = ESH.messageFor(recipeID, kind)
	if not msg then return nil, why end
	if #msg > ESH.MAX_CHAT then
		if recipeID == ESH.LIST then
			return nil, ("the line is %d characters with the links, and chat takes at most %d. Untick an enchant or shorten the message."):format(#msg, ESH.MAX_CHAT)
		end
		return nil, ("the message is %d characters with the link, and chat takes at most %d. Shorten it."):format(#msg, ESH.MAX_CHAT)
	end
	return msg
end

-------------------------------------------------------------------------------
-- Sending (only ever from a click: C_ChatInfo.SendChatMessage is restricted)
-------------------------------------------------------------------------------

ESH.KINDS = { SAY = "Say", YELL = "Yell", TRADE = "Trade", WHISPER = "Whisper" }
ESH.lastSent = {} -- [kind] = time(): the last time each button sent something (tooltips show it)
local recent = {} -- [kind:target:line] = GetTime(): the same line twice within 2 s (a double click) sends once

local function MaxChannels()
	return (Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatChannels) or 20
end

-- The Trade channel's number and name, or nil when you are not in it here.
function ESH.tradeChannel()
	local want = ESH.trim(ESH.db and ESH.db.tradeChannel or "Trade")
	local number = tonumber(want)
	if number then
		local id, name = GetChannelName(number)
		if id and id > 0 then return id, name end
		return nil
	end
	want = want:lower()
	for i = 1, MaxChannels() do
		local id, name = GetChannelName(i)
		if id and id > 0 and type(name) == "string" and name:lower():sub(1, #want) == want then return id, name end
	end
	return nil
end

local function SendChat(msg, chatType, target)
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if not send then ESH.print("This client has no way for an addon to send chat.") return false end
	send(msg, chatType, nil, target)
	return true
end

-- Sends an enchant's message (ESH.LIST: the ticked list's): kind is "SAY", "YELL", "TRADE" or "WHISPER" (target:
-- the name to whisper). Returns true when the line went out.
-- (0.42.0) the owner's ask: the enchants in a line you have no materials for (Enchants.count says 0, also for a
-- missing rod since 0.66.0; not known:
-- not counted), as names
function ESH.outOfMats(msg)
	local out = {}
	for _, id in ipairs(ESH.linkIDs(msg)) do
		local n = ESH.Enchants.count(id)
		if n ~= nil and n <= 0 then
			local e = ESH.Enchants.get(id)
			local name = tostring(e and e.name or id):gsub("^Enchant%s+", "")
			local rod = ESH.Enchants.missingTool(id) -- (0.66.0) a missing rod counts as no materials, and is named
			out[#out + 1] = rod and ("%s (no %s)"):format(name, rod) or name
		end
	end
	return out
end

-- (0.42.0) "No materials" box: what would have gone out, and Send anyway (its own click sends it)
local matsBox
local function MatsBox()
	if matsBox then return matsBox end
	local f = CreateFrame("Frame", "EnchSellerHelperNoMatsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetSize(380, 130)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 160)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:Hide()
	ESH.backdrop(f)
	if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperNoMatsFrame") end
	local text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("TOPLEFT", 16, -16)
	text:SetPoint("RIGHT", f, "RIGHT", -16, 0)
	text:SetJustifyH("LEFT")
	f.text = text
	local again = ESH.button(f, "Send anyway", 120, "EnchSellerHelperNoMatsSend")
	again:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -4, 14)
	again:SetScript("OnClick", function()
		local p = f.pending
		f:Hide()
		if not p then return end
		local ok = ESH.send(p.recipeID, p.kind, p.target, { force = true })
		if ok and p.onSent then p.onSent() end
	end)
	local cancel = ESH.button(f, "Cancel", 100, "EnchSellerHelperNoMatsCancel")
	cancel:SetPoint("BOTTOMLEFT", f, "BOTTOM", 4, 14)
	cancel:SetScript("OnClick", function() f:Hide() end)
	f:SetScript("OnHide", function() f.pending = nil end)
	matsBox = f
	ESH.matsBox = f
	return f
end

-- opts (0.42.0): force (send without the no-materials check), onSent (called when Send anyway sends it)
function ESH.send(recipeID, kind, target, opts)
	opts = opts or {}
	if not ESH.KINDS[kind] then return false, "unknown kind" end
	local msg, why = ESH.buildMessage(recipeID, kind)
	if not msg then ESH.print("Not sent: %s", why) return false, why end
	if not opts.force and ESH.db and ESH.db.warnNoMats then
		local out = ESH.outOfMats(msg)
		if #out > 0 then
			local f = MatsBox()
			f.pending = { recipeID = recipeID, kind = kind, target = target, onSent = opts.onSent }
			f.text:SetText(("You have no materials for |cffffd100%s|r.\n\n%s it anyway?"):format(table.concat(out, ", "),
				kind == "WHISPER" and ("Whisper " .. tostring(target)) or ("Send the " .. (ESH.KINDS[kind] or kind) .. " line")))
			f:Show()
			if f.Raise then f:Raise() end
			ESH.print("Not sent yet: you have no materials for %s. Send anyway in the box, or turn the warning off in Settings.", table.concat(out, ", "))
			return false, "no materials"
		end
	end
	local chatType, to = kind, nil
	if kind == "TRADE" then
		local id = ESH.tradeChannel()
		if not id then
			ESH.print("Not sent: you are not in the %s channel here (Trade chat is only in cities). /esh channel <name or number> picks another channel.", ESH.db.tradeChannel)
			return false, "no channel"
		end
		chatType, to = "CHANNEL", id
	elseif kind == "WHISPER" then
		target = ESH.trim(target)
		if target == "" then return false, "no name" end
		to = target
	end
	local key = kind .. ":" .. tostring(to or "") .. ":" .. msg
	if recent[key] and GetTime() - recent[key] < 2 then return false, "double click" end
	if not SendChat(msg, chatType, to) then return false, "no chat" end
	recent[key] = GetTime()
	ESH.lastSent[kind] = time()
	if ESH.Log then ESH.Log.sent(kind, msg, kind == "WHISPER" and to or nil) end -- (0.68.0, S25)
	return true
end

-------------------------------------------------------------------------------
-- The slash command: /esh (also /enchseller)
-------------------------------------------------------------------------------

local function Help()
	ESH.print("v%s commands:", ESH.version())
	ESH.print("  /esh                      - open or close the window")
	ESH.print("  /esh message <text>       - the All line; {enchant} is where the link goes")
	ESH.print("  /esh channel <name|number> - the channel the Trade button posts in (now %s)", tostring(ESH.db.tradeChannel))
	ESH.print("  /esh forget <minutes>     - how long a whisper check lasts, 0 = until cleared (now %s)", tostring(ESH.db.forgetAfter))
	ESH.print("  /esh nearby <minutes>     - how long someone stays on the nearby list (now %s)", tostring(ESH.db.nearbyMinutes))
	ESH.print("  /esh clear                - clear every whisper check")
	ESH.print("  /esh read                 - read the open Enchanting window now")
	ESH.print("  /esh forgetenchants       - forget this character's enchant list")
	ESH.print("  /esh settings             - the settings window")
	ESH.print("  /esh macros               - the Macros window: action-bar macros for each kind of message")
	ESH.print("  /esh classes              - class whispers: a whisper of its own for each class")
	ESH.print("  /esh find                 - the answers box: who answered your offers, with Find and Reply")
	ESH.print("  /esh invite [on|off|whisper] - auto invite: invite people who ask in chat for your enchants; whisper: the newest one")
	ESH.print("  /esh report               - the sales report: sales, gold, tips, mats and profit for each enchant")
	ESH.print("  /esh auto [1|2|3|on|off]  - the auto modes: level ups, making money, extra mats; no word: their menu")
	ESH.print("  /esh requests [on|off]    - enchant requests: which of your enchants people ask for in city chat")
	ESH.print("  /esh say | yell | trade   - send your ticked list (what the macros run)")
	ESH.print("  /esh whisper [name]       - whisper your target (or that name) your ticked list, with the check")
	ESH.print("  /esh price <enchant name>  - the Price box: what an enchant's materials cost, your price, the price line")
	ESH.print("  /esh mats | scan          - material prices and the last AH scan; scan: scan the auction house now")
	ESH.print("  /esh restock [clear|mail] - the Restock window: casts to hold materials for, what is short, Buy at the auction house")
	ESH.print("  /esh pricepct <+n|-n>      - the price, in percent over or under the mat cost, for enchants without their own (now %s)", ESH.Pricing.pctText(ESH.db.priceDefault))
	ESH.print("  /esh minimap [on|off]     - show or hide the minimap button")
	ESH.print("  /esh columns [reset] - which columns are hidden; reset shows them all")
	ESH.print("  /esh windows minimize|expand|close - fold every open window to its title bar, unfold them all, or close them all")
	ESH.print("  /esh scale <percent>      - the main window's size, %d to %d (now %d%%)", math.floor(ESH.SCALE_MIN * 100 + 0.5), math.floor(ESH.SCALE_MAX * 100 + 0.5), math.floor(ESH.scale() * 100 + 0.5))
	ESH.print("  /esh help [topic]         - feature explanations: how each feature works")
	ESH.print("  /esh pause [on|off]       - pause the whole addon (now %s): nothing runs, no window opens", ESH.paused and "paused" or "running")
	ESH.print("  /esh version")
end

function ESH.slash(msg)
	if not ESH.loaded then ESH.print("still loading.") return end
	local cmd, rest = ESH.trim(msg):match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	ESH.log("command", "/esh %s", ESH.trim(msg)) -- (0.68.0, S25)
	-- (0.61.0, S13) paused: only the switch, the settings, help and the version answer; a bare /esh opens the settings
	if ESH.paused then
		if cmd == "" or cmd == "show" then
			if ESH.Settings then ESH.Settings.open() end
			return
		end
		local ok = { pause = true, settings = true, options = true, config = true, help = true, features = true, ["?"] = true, version = true, log = true }
		if not ok[cmd] then ESH.print(ESH.PAUSE_LINE) return end
	end
	if cmd == "pause" then -- (0.61.0) Pause.lua
		ESH.pauseCommand(rest)
	elseif cmd == "" or cmd == "show" then
		if ESH.Window then ESH.Window.toggle() end
	elseif cmd == "message" or cmd == "msg" then
		if rest == "" then ESH.print("The All line: %s", ESH.db.message)
		else ESH.setDefaultTemplate(rest); ESH.print("The All line: %s", ESH.db.message) end
	elseif cmd == "channel" then
		if rest ~= "" then ESH.db.tradeChannel = rest end
		local id, name = ESH.tradeChannel()
		ESH.print("The Trade button posts in %q: %s", ESH.db.tradeChannel, id and ("channel " .. id .. ", " .. tostring(name)) or "not joined here")
	elseif cmd == "forget" then
		local n = tonumber(rest)
		if n and n >= 0 then ESH.db.forgetAfter = math.floor(n) end
		ESH.print("Whisper checks last %s.", ESH.db.forgetAfter == 0 and "until you clear them" or (ESH.db.forgetAfter .. " min"))
		ESH.refresh()
	elseif cmd == "nearby" then
		local n = tonumber(rest)
		if n and n >= 1 then ESH.db.nearbyMinutes = math.floor(n) end
		ESH.print("Someone stays on the nearby list for %d min after they were last seen.", ESH.db.nearbyMinutes)
		ESH.refresh()
	elseif cmd == "clear" then
		if ESH.Whisper then ESH.Whisper.clear() end
	elseif cmd == "read" then
		local n, new = ESH.Enchants.read()
		if n then ESH.print("Enchanting read: %d recipe(s), %d new.", n, new) else ESH.print("Open your Enchanting window first (%s).", tostring(new)) end
	elseif cmd == "forgetenchants" then
		ESH.char.enchants, ESH.char.ticked = {}, {}
		ESH.print("This character's enchant list is forgotten. Open your Enchanting window to read it again.")
		ESH.refresh()
	elseif cmd == "say" or cmd == "yell" or cmd == "trade" then
		ESH.send(ESH.LIST, cmd:upper())
	elseif cmd == "whisper" or cmd == "w" then
		if ESH.Whisper then ESH.Whisper.whisperTarget(rest) end
	elseif cmd == "settings" or cmd == "options" or cmd == "config" then
		if ESH.Settings then ESH.Settings.toggle() end
	elseif cmd == "macros" or cmd == "macro" then
		if ESH.Macros then ESH.Macros.toggle() end
	elseif cmd == "classes" or cmd == "class" then
		if ESH.Classes then ESH.Classes.toggle() end
	elseif cmd == "find" or cmd == "answers" then
		if ESH.Find then ESH.Find.toggle() end
	elseif cmd == "invite" or cmd == "autoinvite" then -- (0.52.0) Invite.lua
		if ESH.Invite then ESH.Invite.slash(rest) end
	elseif cmd == "report" or cmd == "sales" then ESH.Sales.toggle() -- (0.92.0) Sales.lua
	elseif cmd == "auto" then ESH.Auto.slash(rest) -- (0.92.0) AutoModes.lua
	elseif cmd == "requests" or cmd == "asks" then -- (0.58.0) Requests.lua
		if ESH.Requests then ESH.Requests.slash(rest) end
	elseif cmd == "price" or cmd == "prices" then
		ESH.Pricing.slash(rest)
	elseif cmd == "mats" or cmd == "scan" then -- (0.43.0) Scan.lua
		if cmd == "scan" then local ok, why = ESH.Scan.start(); if not ok and why then ESH.print("AH scan: %s.", why) end end
		ESH.Scan.open()
	elseif cmd == "restock" then -- (0.74.0) Restock.lua
		if ESH.Restock then ESH.Restock.slash(rest) end
	elseif cmd == "pricepct" then
		local n = ESH.Pricing.parsePct(rest)
		if n then ESH.db.priceDefault = n; ESH.refresh() end
		ESH.print("Enchants without a percent of their own are priced at %s the raw mat cost (%s).", ESH.Pricing.diffText(ESH.db.priceDefault), ESH.Pricing.pctText(ESH.db.priceDefault))
	elseif cmd == "windows" or cmd == "window" then -- (0.62.0, S16) Minimize all
		local a = rest:lower():match("^%s*(%S*)")
		if a == "minimize" or a == "min" or a == "collapse" then ESH.minimizeAll(true)
		elseif a == "expand" or a == "max" then ESH.minimizeAll(false)
		elseif a == "close" then ESH.print("%d window(s) closed.", ESH.closeAll()) -- (0.69.0, S29) Close all
		else ESH.print("Usage: /esh windows minimize | expand | close  (fold every open window to its title bar, unfold them all, or close them all)") end
	elseif cmd == "minimap" then
		if ESH.Minimap and ESH.Minimap.slash then ESH.Minimap.slash(rest) else ESH.print("This client has no minimap.") end
	elseif cmd == "scale" or cmd == "size" then
		local n = tonumber((rest:gsub("%%", "")))
		if n then ESH.setScale(n / 100) end
		ESH.print("The window is at %d%% (%d to %d; the Settings window has - and +).", math.floor(ESH.scale() * 100 + 0.5), math.floor(ESH.SCALE_MIN * 100 + 0.5), math.floor(ESH.SCALE_MAX * 100 + 0.5))
	elseif cmd == "tradedebug" then -- (0.40.0) Given.lua: say every trade signal in chat
		if ESH.Given then ESH.Given.toggleDebug() end
	elseif cmd == "linktest" then -- (0.37.0) TEMPORARY: LinkTest.lua
		if ESH.LinkTest then ESH.LinkTest.toggle() end
	elseif cmd == "help" or cmd == "features" then -- (0.53.0) Help.lua
		if ESH.Help then ESH.Help.slash(rest) end
	elseif cmd == "log" then -- (0.68.0, S25) Log.lua
		if ESH.Log then ESH.Log.slash(rest) end
	elseif cmd == "columns" then -- (0.95.0, S34) Columns.lua
		ns.Columns.Slash(rest, function(text) ESH.print("%s", text) end)
	elseif cmd == "version" then
		ESH.print("version %s", ESH.version())
	else
		Help()
	end
end

-------------------------------------------------------------------------------
-- (0.33.0) The window's size: db.scale, from 70% to 150% in steps of 5%. Applied to the main window, which holds the
-- whisper list, so both grow and shrink together (Window.applyScale).
-------------------------------------------------------------------------------

ESH.SCALE_MIN, ESH.SCALE_MAX, ESH.SCALE_STEP = 0.7, 1.5, 0.05

function ESH.scale()
	local s = ESH.db and tonumber(ESH.db.scale) or 1
	if not s or s ~= s then return 1 end
	return math.max(ESH.SCALE_MIN, math.min(ESH.SCALE_MAX, s))
end

-- Keeps a new size (a factor: 1 = 100%), rounded to the step and held between the limits, and applies it.
function ESH.setScale(s)
	s = tonumber(s)
	if not (s and ESH.db) then return end
	s = math.floor(s / ESH.SCALE_STEP + 0.5) * ESH.SCALE_STEP
	ESH.db.scale = math.max(ESH.SCALE_MIN, math.min(ESH.SCALE_MAX, s))
	if ESH.Window and ESH.Window.applyScale then ESH.Window.applyScale() end
	ESH.refresh()
end

-------------------------------------------------------------------------------
-- (0.33.0) Key bindings (Bindings.xml; Options, Keybindings, AddOns): the texts the game shows for them
-------------------------------------------------------------------------------

BINDING_HEADER_ENCHSELLERHELPER = "Ench Seller Helper"
BINDING_NAME_ENCHSELLERHELPER_TOGGLE = "Open or close the window"
BINDING_NAME_ENCHSELLERHELPER_WHISPER = "Open or close the whisper list"
BINDING_NAME_ENCHSELLERHELPER_FIND = "Open or close the answers box"

SLASH_ENCHSELLERHELPER1 = "/esh"
SLASH_ENCHSELLERHELPER2 = "/enchseller"
SlashCmdList.ENCHSELLERHELPER = function(msg) ESH.slash(msg) end
