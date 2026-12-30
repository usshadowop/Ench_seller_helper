--[[
	Ench Seller Helper  -  (0.58.0) enchant requests: the owner's ask, "a feature that monitors all chat windows,
	trade or otherwise, in a city and tracks which enchants people are asking for".

	* Listens to Say, Yell, every numbered channel (Trade, General, LookingForGroup ...), whispers to you and guild
	  chat (R.EVENTS). On to start with (db.requestsOn); with db.requestsCityOnly (on to start with) only while you are
	  in a city (R.inCity: ESH.locCode's UC / TB / Org, or a zone in R.CITY_ZONES).
	* A line counts as asking for an enchant when auto invite's matcher says so (Invite.match: your own learned
	  enchants, fuzzy, seller lines skipped). It sends nothing, invites nobody and prints nothing: it only counts.
	* (0.70.0) The rank must be yours too (R.fits): "+9 agi to bracers", "excellent stamina to shield" or "Enchant Cloak -
	  Agility" is not Minor Agility or Minor Stamina; such a line goes with those that name none of your enchants. A
	  line that names no rank ("agi to cloak") still counts. Other sellers' adverts (R.advert) count as nothing.
	* The same person asking for the same enchant again within R.REPEAT_MINUTES (15) is one ask (Trade spam).
	* A line that asks for an enchanter but names none of your enchants ("LF enchanter for cloak agi", "need
	  someone to enchant my shield") is kept apart (R.other, the newest R.MAX_OTHER): enchants you may not have.
	* Saved account-wide: db.requests = { log = { { t, id, label, who, kind, text }, ... }, other = { { t, who, kind,
	  text }, ... } }, oldest first, the log cut to R.MAX_LOG.
	* The Enchant requests window (/esh requests, Settings' Open... beside its tick): each enchant asked for in the
	  last hour, day, week or ever, with how many asks, how many people and when last; the lines on hover; below, the
	  lines that asked for something you do not have. Clear (two clicks) forgets it all.
]]

local ESH = _G.EnchSellerHelper
local R = {}
ESH.Requests = R

R.EVENTS = {
	CHAT_MSG_SAY = "say", CHAT_MSG_YELL = "yell", CHAT_MSG_CHANNEL = "channel",
	CHAT_MSG_WHISPER = "whisper", CHAT_MSG_GUILD = "guild",
}
R.REPEAT_MINUTES = 15
R.MAX_LOG = 1500
R.MAX_OTHER = 40
R.PERIODS = {
	{ key = "hour", text = "Hour", secs = 3600 },
	{ key = "day", text = "Day", secs = 86400 },
	{ key = "week", text = "Week", secs = 7 * 86400 },
	{ key = "all", text = "All", secs = nil },
}
-- cities outside ESH.LOC_CODES (the Horde ones); zone names as GetRealZoneText gives them [unverified for Forever]
R.CITY_ZONES = { ["Stormwind City"] = true, ["Ironforge"] = true, ["Darnassus"] = true }
-- words that make a line ask for an enchanter when it names none of your enchants
R.BUYER = { "lf ", "lfm", "wtb", "need", "looking for", "anyone", "any1", "who can", "can someone", "can anyone", "can any1" }

R.recent = {} -- ["who:id"] = time of the last counted ask (this session)

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

ESH.on("ADDON_LOADED", function(name)
	if name ~= ESH.name or not ESH.db then return end
	local db = ESH.db
	if db.requestsOn == nil then db.requestsOn = true end
	if db.requestsCityOnly == nil then db.requestsCityOnly = true end
	if db.requestsPeriod == nil then db.requestsPeriod = "day" end
	if type(db.requests) ~= "table" then db.requests = {} end
	if type(db.requests.log) ~= "table" then db.requests.log = {} end
	if type(db.requests.other) ~= "table" then db.requests.other = {} end
end)

function R.on() return ESH.db and ESH.db.requestsOn and true or false end
function R.cityOnly() return ESH.db and ESH.db.requestsCityOnly and true or false end
function R.data()
	local db = ESH.db
	if type(db.requests) ~= "table" then db.requests = {} end
	db.requests.log = db.requests.log or {}
	db.requests.other = db.requests.other or {}
	return db.requests
end

-- the city you are in (its zone name), or nil
function R.inCity()
	local zone = (GetRealZoneText and GetRealZoneText()) or ""
	if ESH.locCode and ESH.locCode() then return zone ~= "" and zone or ESH.locCode() end
	if R.CITY_ZONES[zone] then return zone end
	return nil
end

-- does a plain (lower-case) line ask for an enchanter? (another seller's line never does)
function R.asksForEnchanter(plain)
	if not (plain:find("ench", 1, true) or plain:find("chanter", 1, true)) then return false end
	if plain:find("trainer", 1, true) then return false end -- "where is the enchanting trainer?"
	if ESH.Invite.seller and ESH.Invite.seller(plain) then return false end
	plain = " " .. plain .. " "
	for _, b in ipairs(R.BUYER) do
		if plain:find(b, 1, true) then return true end
	end
	return plain:find("%?") ~= nil
end

-------------------------------------------------------------------------------
-- (0.70.0) The rank a line asks for, and adverts
-------------------------------------------------------------------------------

-- every rank word an enchant's name can carry (auto invite's, and those it does not know)
local RANKS = { excellent = true, inferior = true, advanced = true }
for w in pairs(ESH.Invite.GRADES) do RANKS[w] = true end
-- words that can stand between the rank or the number and the effect ("9 to agi" does not happen; "4 all stats" does)
local BETWEEN = { all = true, to = true, on = true, ["in"] = true, enchant = true }
-- the most a rank gives when the game does not say what yours does: a higher number is another rank [unverified]
local RANK_MOST = { minor = 3, lesser = 5 }

-- what the enchant adds, from the game's own words for it ("... increase Agility by 1."), or nil
local amounts = {}
function R.amount(id)
	if not id then return nil end
	if amounts[id] == nil then
		local ok, text
		if C_Spell and C_Spell.GetSpellDescription then ok, text = pcall(C_Spell.GetSpellDescription, id) end
		text = ok and Plain(text) or nil
		if type(text) ~= "string" or text == "" then return nil end -- (not loaded yet: asked again next time)
		amounts[id] = tonumber(text:match("by %+?(%d+)") or text:match("%+(%d+)")) or false
	end
	return amounts[id] or nil
end

-- "Enchant Bracer - Minor Agility" -> its name in lower case, its slot, its rank words, its effect words
local parsed = {}
local function Parse(label)
	local e = parsed[label]
	if e then return e end
	e = { name = ESH.Invite.plain(label), ranks = {}, words = {} }
	local slot, effect = e.name:match("^enchant (.-) %- (.+)$")
	e.slot = slot and slot:gsub("[^%w]", "")
	for w in (effect or e.name):gmatch("[%w]+") do
		if RANKS[w] then e.ranks[w] = true else e.words[w] = true end
	end
	parsed[label] = e
	return e
end

-- Is it this enchant's rank the line asks for? True as well when the line names no rank.
function R.fits(text, label, id)
	local I = ESH.Invite
	local e, plain = Parse(label), I.plain(text)
	if plain:find(e.name, 1, true) then return true end -- named in full, or linked
	-- another enchant named in full: "Enchant Cloak - Agility" is not Minor Agility
	for slot, effect in plain:gmatch("enchant ([%w ]-) %- ([%w ]+)") do
		if slot:gsub("[^%w]", "") == e.slot then
			for w in effect:gmatch("[%w]+") do if e.words[I.canon(w) or w] then return false end end
		end
	end
	local words = {}
	for w in plain:gmatch("[%w]+") do words[#words + 1] = w end
	local most
	for w in pairs(e.ranks) do most = most or RANK_MOST[w] end
	if e.words.resistance or e.words.protection or e.words.absorption then most = nil end
	local own = R.amount(id)
	local function NumberOK(n)
		if own then return n == own end
		return not most or n <= most
	end
	local named, other = false, false
	for i, w in ipairs(words) do
		if e.words[I.canon(w) or w] and not RANKS[w] and not BETWEEN[w] then
			-- the rank or number that goes with this word: before it ("+9 agi", "excellent shield stamina"), else right after
			local ok
			for j = i - 1, math.max(1, i - 3), -1 do
				local b = words[j]
				if RANKS[b] then ok = e.ranks[b] or false break end
				if b:match("^%d+$") then ok = NumberOK(tonumber(b)) break end
				if not (BETWEEN[b] or I.SLOTS[b] or e.words[I.canon(b) or b]) then break end
			end
			if ok == nil and words[i + 1] and words[i + 1]:match("^%d+$") and plain:find(w .. "%s*%+" .. words[i + 1]) then ok = NumberOK(tonumber(words[i + 1])) end
			if ok == false then other = true else named = true end
		end
	end
	return named or not other
end

local ASKS = { " lf ", " lfm ", " lfe ", " wtb ", " buying ", "looking for", " need ", " anyone ", " any1 ", "who can", "can someone", "can you", "how much", "does any", " any enchanter", " wants " }
local SELLS = { "open for business", "can i enchant", "anyone need", "anyone want", "services", "pop-up shop", "leveling up", "lvling enchants", "what you need", "not a bot" }
-- does the line ask for something (as an advert does not)?
local function Asks(plain)
	local line = " " .. plain:gsub("[^%w%?]+", " ") .. " "
	for _, a in ipairs(ASKS) do if line:find(a, 1, true) then return true end end
	return false
end
-- Is it another enchanter's advert? "[Enchanting] Fiery / Crusader / ...", "free [Enchant ...]", "LFW300"
function R.advert(plain)
	for _, w in ipairs(SELLS) do if plain:find(w, 1, true) then return true end end
	if plain:find("%f[%w]lfw%d*%f[%W]") then return true end
	if Asks(plain) then return false end
	if plain:find("[enchanting", 1, true) or plain:find("enchanting]", 1, true) or plain:find("%f[%w]free%f[%W]") then return true end
	local _, links = plain:gsub("%[enchant ", "")
	local _, bars = plain:gsub("[/|]", "")
	return links >= 2 or bars >= 3 or plain:find("and more", 1, true) ~= nil or plain:find("+ more", 1, true) ~= nil or plain:find("%d+[sg]%f[%W]") ~= nil
end

-- What a line is: "ask" with the enchant of yours it asks for, "other" (asks for an enchant, none of yours), or nil
function R.read(text)
	local I = ESH.Invite
	local plain = I.plain(text)
	if R.advert(plain) then return nil, nil, nil, plain end
	local id, label = I.match(text, function(l, i) return R.fits(text, l, i) end)
	if id then
		-- (a word that happens to be an effect: "you will never recover" asks for nothing)
		local slot = false
		for w in plain:gmatch("[%w]+") do if I.SLOTS[w] then slot = true end end
		if slot or Asks(plain) or plain:find("ench", 1, true) or plain:find("?", 1, true) then return "ask", id, label, plain end
		return nil, nil, nil, plain
	end
	if R.asksForEnchanter(plain) or I.match(text) then return "other", nil, nil, plain end
	return nil, nil, nil, plain
end

local function Cut(list, max)
	while #list > max do table.remove(list, 1) end
end

-- A chat line came in. Returns "ask" (an enchant of yours was counted), "repeat", "other" (asked for an enchanter,
-- none of yours named) or nil.
function R.heard(kind, text, sender)
	if not R.on() or not ESH.db then return nil end
	if R.cityOnly() and not R.inCity() then return nil end
	text, sender = Plain(text), Plain(sender)
	if type(text) ~= "string" or text == "" or type(sender) ~= "string" or sender == "" then return nil end
	local key, full = ESH.Nearby.key(sender)
	if not key or key == ESH.Nearby.selfKey() then return nil end
	local now = time()
	local what, id, label, plain = R.read(text)
	local d = R.data()
	if what == "ask" then
		local rk = key .. ":" .. id
		local last = R.recent[rk]
		if last and now - last < R.REPEAT_MINUTES * 60 then return "repeat" end
		R.recent[rk] = now
		d.log[#d.log + 1] = { t = now, id = id, label = label, who = full, kind = kind, text = text:sub(1, 255) }
		ESH.log("request", "%s (%s) asked for %s: %s", tostring(full), kind, tostring(label), text) -- (0.68.0, S25)
		Cut(d.log, R.MAX_LOG)
		R.paint()
		return "ask"
	end
	if what ~= "other" then return nil end
	for i = #d.other, 1, -1 do
		local o = d.other[i]
		if now - o.t >= R.REPEAT_MINUTES * 60 then break end
		if o.key == key and o.plain == plain then return "repeat" end
	end
	d.other[#d.other + 1] = { t = now, who = full, key = key, kind = kind, text = text:sub(1, 255), plain = plain }
	ESH.log("request", "%s (%s) asked for an enchanter, none of yours named: %s", tostring(full), kind, text) -- (0.68.0, S25)
	Cut(d.other, R.MAX_OTHER)
	R.paint()
	return "other"
end

-- (0.70.0) The asks counted before, read again once: adverts go, another rank goes with the lines that name none of
-- yours. By each entry's own enchant, so it does not matter which character is on. Returns how many went.
function R.recount()
	local d = R.data()
	if d.ranked then return 0 end
	d.ranked = true
	local keep, gone = {}, 0
	for _, e in ipairs(d.log) do
		local plain = ESH.Invite.plain(e.text)
		if type(e.text) ~= "string" or type(e.label) ~= "string" then keep[#keep + 1] = e
		elseif ESH.Invite.seller(plain) or R.advert(plain) then gone = gone + 1
		elseif not R.fits(e.text, e.label, e.id) then
			gone = gone + 1
			d.other[#d.other + 1] = { t = e.t, who = e.who, key = ESH.Nearby.key(e.who), kind = e.kind, text = e.text, plain = plain }
		else keep[#keep + 1] = e end
	end
	d.log = keep
	table.sort(d.other, function(a, b) return (a.t or 0) < (b.t or 0) end)
	Cut(d.other, R.MAX_OTHER)
	if gone > 0 then ESH.log("request", "the requests counted so far were read again: %d were adverts or asked for another rank than yours", gone) end
	return gone
end
ESH.on("PLAYER_LOGIN", function() if ESH.db then R.recount() end end)

for event, kind in pairs(R.EVENTS) do
	ESH.on(event, function(text, sender) R.heard(kind, text, sender) end)
end

-- the period picked: its entry in R.PERIODS
function R.period()
	local p = ESH.db and ESH.db.requestsPeriod
	for _, e in ipairs(R.PERIODS) do if e.key == p then return e end end
	return R.PERIODS[2]
end

-- every enchant asked for in the last secs seconds (nil: ever): { id, label, n, people, last, lines = { newest first } },
-- most asked first; and the asks in all
function R.tally(secs)
	local since = secs and (time() - secs) or nil
	local by, list, total = {}, {}, 0
	local log = R.data().log
	for i = #log, 1, -1 do
		local e = log[i]
		if since and e.t < since then break end
		total = total + 1
		local s = by[e.id]
		if not s then
			s = { id = e.id, label = e.label, n = 0, people = 0, who = {}, last = e.t, lines = {} }
			by[e.id] = s
			list[#list + 1] = s
		end
		s.n = s.n + 1
		local wk = tostring(e.who):lower()
		if not s.who[wk] then s.who[wk] = true; s.people = s.people + 1 end
		if #s.lines < 4 then s.lines[#s.lines + 1] = e end
	end
	table.sort(list, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		return a.last > b.last
	end)
	return list, total
end

-- lines that asked for an enchanter with none of yours named, newest first, in the period
function R.others(secs)
	local since = secs and (time() - secs) or nil
	local out, other = {}, R.data().other
	for i = #other, 1, -1 do
		if since and other[i].t < since then break end
		out[#out + 1] = other[i]
	end
	return out
end

function R.clear()
	local d = R.data()
	d.log, d.other = {}, {}
	R.recent = {}
	R.paint()
end

function R.setOn(on)
	ESH.db.requestsOn = on and true or false
	ESH.refresh()
end

-------------------------------------------------------------------------------
-- The Enchant requests window
-------------------------------------------------------------------------------

local Tip = ESH.tip
local WIDTH, HEIGHT = 460, 452
local ROWS, OTHER_ROWS = 10, 5

local frame = CreateFrame("Frame", "EnchSellerHelperRequestsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", -240, 40)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperRequestsFrame") end
R.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperRequestsFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { rows = {}, other = {}, periods = {} }
R.ui = ui

local function LinesTip(title, lines)
	local out = { title }
	for _, e in ipairs(lines) do
		out[#out + 1] = ("|cffffd100%s|r (%s, %s): %s"):format(e.who, e.kind, ESH.ago(time() - e.t), e.text)
	end
	return table.concat(out, "\n")
end

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Enchant requests")
	ui.title = title
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	local on = CreateFrame("CheckButton", "EnchSellerHelperRequestsOn", body, "UICheckButtonTemplate")
	on:SetSize(22, 22)
	on:SetPoint("TOPLEFT", 12, -30)
	on:SetScript("OnClick", function(self) R.setOn(self:GetChecked() and true or false) end)
	Tip(on, "Counts which of your enchants people ask for in Say, Yell, Trade, General, LookingForGroup and every other channel, whispers to you and guild chat. Near spellings and short forms count, as for auto invite. It sends nothing and invites nobody.")
	local onText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	onText:SetPoint("LEFT", on, "RIGHT", 2, 0)
	onText:SetText("Track requests")
	ui.on = on

	local city = CreateFrame("CheckButton", "EnchSellerHelperRequestsCityOnly", body, "UICheckButtonTemplate")
	city:SetSize(22, 22)
	city:SetPoint("TOPLEFT", 130, -30)
	city:SetScript("OnClick", function(self) ESH.db.requestsCityOnly = self:GetChecked() and true or false; R.paint() end)
	Tip(city, "Only count while you are in a city: Undercity, Thunder Bluff, Orgrimmar, Stormwind, Ironforge or Darnassus. Unticked: everywhere.")
	local cityText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	cityText:SetPoint("LEFT", city, "RIGHT", 2, 0)
	ui.city, ui.cityText = city, cityText

	local x = 12
	for i, p in ipairs(R.PERIODS) do
		local b = ESH.button(body, p.text, 52, "EnchSellerHelperRequestsPeriod" .. i)
		b:SetPoint("TOPLEFT", x, -58)
		b:SetScript("OnClick", function() ESH.db.requestsPeriod = p.key; R.paint() end)
		Tip(b, p.secs and ("Asks in the last " .. p.text:lower() .. ".") or "Every ask kept (the newest " .. R.MAX_LOG .. ").")
		ui.periods[i] = b
		x = x + 56
	end
	local clear = ESH.button(body, "Clear", 70, "EnchSellerHelperRequestsClear")
	clear:SetPoint("TOPRIGHT", body, "TOPRIGHT", -12, -58)
	clear:SetScript("OnClick", function(self)
		if ui.clearAsk and time() - ui.clearAsk <= 5 then
			ui.clearAsk = nil
			R.clear()
		else
			ui.clearAsk = time()
			self:SetText("Sure?")
		end
	end)
	Tip(clear, "Forgets every request counted so far. Click twice.")
	ui.clear = clear

	local head = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	head:SetPoint("TOPLEFT", 16, -88)
	head:SetPoint("RIGHT", body, "RIGHT", -16, 0)
	head:SetJustifyH("LEFT")
	ui.head = head
	local cols = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	cols:SetPoint("TOPLEFT", 16, -106)
	cols:SetText("asks   people   enchant")
	local lastHead = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	lastHead:SetPoint("TOPRIGHT", body, "TOPRIGHT", -14, -106)
	lastHead:SetText("last asked")
	local mineHead = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	mineHead:SetPoint("TOPRIGHT", body, "TOPRIGHT", -110, -106)
	mineHead:SetText("I have it")
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, body)
		r:SetSize(WIDTH - 28, 18)
		r:SetPoint("TOPLEFT", 14, -120 - (i - 1) * 18)
		r:EnableMouse(true)
		local n = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		n:SetPoint("LEFT", 0, 0)
		n:SetWidth(30)
		n:SetJustifyH("RIGHT")
		local people = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		people:SetPoint("LEFT", 34, 0)
		people:SetWidth(36)
		people:SetJustifyH("RIGHT")
		local last = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		last:SetPoint("RIGHT", 0, 0)
		last:SetWidth(90)
		last:SetJustifyH("RIGHT")
		local name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		name:SetPoint("LEFT", 80, 0)
		-- (0.93.0, the owner's ask) whether this character has the enchant, and how many it can make now
		local mine = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		mine:SetPoint("RIGHT", last, "LEFT", -6, 0)
		mine:SetWidth(76)
		mine:SetJustifyH("RIGHT")
		name:SetPoint("RIGHT", mine, "LEFT", -6, 0)
		name:SetJustifyH("LEFT")
		name:SetWordWrap(false)
		r.n, r.people, r.name, r.last, r.mine = n, people, name, last, mine
		Tip(r, function() return r.s and LinesTip(r.s.label .. ": " .. r.s.n .. " asks from " .. r.s.people .. " people. Newest:", r.s.lines) end)
		ui.rows[i] = r
	end
	ui.more = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	ui.more:SetPoint("TOPLEFT", 16, -120 - ROWS * 18 - 2)

	local otherHead = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	otherHead:SetPoint("TOPLEFT", 16, -120 - ROWS * 18 - 22)
	otherHead:SetText("Asked for an enchanter, none of my enchants named")
	ui.otherHead = otherHead
	for i = 1, OTHER_ROWS do
		local r = CreateFrame("Frame", nil, body)
		r:SetSize(WIDTH - 28, 16)
		r:SetPoint("TOPLEFT", 14, -120 - ROWS * 18 - 40 - (i - 1) * 16)
		r:EnableMouse(true)
		local t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		t:SetPoint("LEFT", 2, 0)
		t:SetPoint("RIGHT", 0, 0)
		t:SetJustifyH("LEFT")
		t:SetWordWrap(false)
		r.text = t
		Tip(r, function() return r.o and LinesTip(r.near and ("Asked for another rank. Yours: " .. r.near) or "Asked, not one of your enchants (or not read as one):", { r.o }) end)
		ui.other[i] = r
	end
end

-- (0.93.0) "make 5", "no mats", or "not mine" (another character's enchant: the counts are account-wide)
function R.mine(id)
	if not ESH.Enchants.get(id) then return "|cffff6060not mine|r" end
	local n = ESH.Enchants.count(id)
	if not n then return "|cff40ff40yes|r" end
	return n > 0 and ("|cff40ff40make %d|r"):format(n) or "|cffffd100no mats|r"
end

-- (0.93.0) the enchant of yours nearest to a line of the lower list: the same slot and effect in another rank. nil: none
function R.nearest(text)
	local _, label = ESH.Invite.match(text)
	return label and ESH.Given.short(label) or nil
end

function R.paint()
	if not frame:IsShown() or not ESH.db then return end
	if ui.clearAsk and time() - ui.clearAsk > 5 then ui.clearAsk = nil end
	if not ui.clearAsk then ui.clear:SetText("Clear") end
	ui.on:SetChecked(R.on())
	ui.city:SetChecked(R.cityOnly())
	local here = R.inCity()
	ui.cityText:SetText("Only in cities |cffaaaaaa(now " .. (here and ("in " .. here) or "not in a city") .. ")|r")
	local p = R.period()
	for i, b in ipairs(ui.periods) do
		if R.PERIODS[i] == p then
			if b.LockHighlight then b:LockHighlight() end
		elseif b.UnlockHighlight then
			b:UnlockHighlight()
		end
	end
	local list, total = R.tally(p.secs)
	local span = p.secs and ("in the last " .. p.text:lower()) or "kept"
	ui.title:SetText("Enchant requests  " .. (R.on() and "|cff00ff00tracking|r" or "|cffff6060off|r"))
	ui.head:SetText(("%d asks for %d of my enchants %s"):format(total, #list, span))
	local short = ESH.Given and ESH.Given.short
	for i, r in ipairs(ui.rows) do
		local s = list[i]
		r.s = s
		if s then
			r.n:SetText(tostring(s.n))
			r.people:SetText(tostring(s.people))
			r.name:SetText(short and short(s.label) or s.label)
			r.last:SetText(ESH.ago(time() - s.last))
			r.mine:SetText(R.mine(s.id))
			r:Show()
		else
			r:Hide()
		end
	end
	ui.more:SetText(#list > ROWS and ("+ " .. (#list - ROWS) .. " more, asked less") or "")
	local others = R.others(p.secs)
	for i, r in ipairs(ui.other) do
		local o = others[i]
		r.o = o
		if o then
			r.near = R.nearest(o.text)
			r.text:SetText(("|cffffd100%s|r |cffaaaaaa%s|r %s%s"):format(o.who, ESH.ago(time() - o.t), r.near and ("|cff40ff40[I have %s]|r "):format(r.near) or "", o.text))
			r:Show()
		else
			r:Hide()
		end
	end
	ui.otherHead:SetText(("Asked for an enchanter, none of my enchants named (%d)"):format(#others))
end
table.insert(ESH.refreshers, R.paint)
ESH.on("ZONE_CHANGED_NEW_AREA", function() R.paint() end)

function R.open()
	frame:Show()
	if frame.Raise then frame:Raise() end
	ESH.syncCollapsed(frame)
	R.paint()
end
function R.toggle() if frame:IsShown() then frame:Hide() else R.open() end end

-- /esh requests [on|off|clear|test <line>]
function R.slash(rest)
	local raw = ESH.trim(rest)
	rest = raw:lower()
	if rest == "on" then R.setOn(true); ESH.print("Enchant requests: tracking.")
	elseif rest == "off" then R.setOn(false); ESH.print("Enchant requests: off.")
	elseif rest:match("^test ") then
		local line = raw:sub(6)
		local what, _, label = R.read(line)
		if what == "ask" then ESH.print("Enchant requests would count that line as %s.", label)
		elseif what == "other" then ESH.print("Enchant requests: asks for an enchanter, none of your enchants named.")
		else ESH.print("Enchant requests would not count that line.") end
	else R.toggle() end
end
