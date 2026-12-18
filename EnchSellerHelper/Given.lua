--[[
	Ench Seller Helper  -  what you gave whom (0.34.0, the owner's ask: "on the reply window mark what enchant I've
	given someone so I can keep track").

	* EnchSellerHelperCharDB.given[key] = { name, enchants = { [recipeID] = time() } }: per character, kept between
	  sessions, and apart from the whisper checks, so neither Clear checks nor a check running out forgets it.
	* By hand (0.39.0: only to correct; the owner wants it found by itself): a right-click on a row's "Gave:" line in
	  the answers box (Find.lua) opens a small box listing your enchants with a tick box each.
	* By itself: an enchant you cast while a trade window is open (UNIT_SPELLCAST_SUCCEEDED for one of your enchant
	  recipes, whose recipeID is its spell ID) is held for the trade partner (unit "NPC", as Whisper.traded), and
	  marked given once the trade completes: UI_INFO_MESSAGE with the game's ERR_TRADE_COMPLETE text, or
	  TRADE_ACCEPT_UPDATE with both sides accepted before TRADE_CLOSED. A cancelled trade marks nothing. (0.39.0) The
	  trade is kept for G.LATE seconds after TRADE_CLOSED, so a "Trade complete." that comes after the close still
	  marks it; ERR_TRADE_COMPLETE is matched by its text or by the message type LE_GAME_ERR_TRADE_COMPLETE.
	  (0.40.0) The owner saw no mark after a trade, so two more ways in: the enchant shown on their item in slot 7
	  (GetTradeTargetItemInfo's enchantment, on TRADE_TARGET_ITEM_CHANGED and each accept), and a trade you had
	  accepted that closes with no cancel message (ERR_TRADE_CANCELLED ..., TRADE_REQUEST_CANCEL) within G.LATE
	  seconds counts as finished. /esh tradedebug says every one of these signals in chat.
	  [Not checked in game: which of those Forever fires for a completed trade, and that the cast on the trade slot
	  fires UNIT_SPELLCAST_SUCCEEDED. The Gave button is there either way.]
	* Shown in the answers box under the name ("Gave: Bracer - Minor Health"), and in the whisper list's tooltip.
]]

local ESH = _G.EnchSellerHelper
local G = {}
ESH.Given = G
local Tip, Button = ESH.tip, ESH.button

local function Store() return ESH.char and ESH.char.given or {} end

-- "Enchant Bracer - Minor Health" -> "Bracer - Minor Health"
function G.short(name)
	name = tostring(name or "?")
	return (name:gsub("^Enchant%s+", ""))
end

-- The recipeIDs given to a key, newest first.
function G.ids(key)
	local rec = key and Store()[key]
	local list = {}
	if type(rec) ~= "table" or type(rec.enchants) ~= "table" then return list end
	for id in pairs(rec.enchants) do list[#list + 1] = id end
	table.sort(list, function(a, b)
		local ta, tb = rec.enchants[a] or 0, rec.enchants[b] or 0
		if ta ~= tb then return ta > tb end
		return tostring(a) < tostring(b)
	end)
	return list
end

function G.has(key, id)
	local rec = key and Store()[key]
	return type(rec) == "table" and type(rec.enchants) == "table" and rec.enchants[id] ~= nil
end

-- Marks (on) or unmarks an enchant as given to someone.
function G.mark(key, name, id, on)
	if not (key and id and ESH.char) then return end
	local s = Store()
	local rec = s[key]
	if on then
		if type(rec) ~= "table" then rec = { enchants = {} }; s[key] = rec end
		rec.name = name or rec.name
		rec.enchants = rec.enchants or {}
		rec.enchants[id] = time()
	elseif type(rec) == "table" and type(rec.enchants) == "table" then
		rec.enchants[id] = nil
		if next(rec.enchants) == nil then s[key] = nil end
	end
	ESH.refresh()
	if ESH.Find and ESH.Find.paint then ESH.Find.paint() end
end

-- "Bracer - Minor Health, Boots - Minor Agility", or nil when nothing was given.
function G.text(key)
	local names = {}
	for _, id in ipairs(G.ids(key)) do
		local e = ESH.Enchants.get(id)
		names[#names + 1] = G.short(e and e.name or ("enchant " .. tostring(id)))
	end
	return #names > 0 and table.concat(names, ", ") or nil
end

-------------------------------------------------------------------------------
-- By itself: enchants cast into a trade, marked when the trade completes
-------------------------------------------------------------------------------

G.trade = nil -- { key, name, cast = { [recipeID] = true }, accepted, youAccepted }
G.LATE = 3    -- (0.39.0) seconds a closed trade still takes its "Trade complete."
G.closed = nil -- (0.39.0) the trade just closed, waiting for that message: { trade, at, assume }
G.SLOT = 7    -- the trade window's "Will not be traded" slot (TradeFrame.xml: TRADE_ENCHANT_SLOT)

-- (0.40.0) /esh tradedebug: every trade signal the addon sees, said in chat (db.tradeDebug)
local function Debug(fmt, ...)
	if ESH.db and ESH.db.tradeDebug then ESH.print("|cff999999[trade]|r " .. fmt, ...) end
end
G.debug = Debug

local function IDs(t)
	local list = {}
	for id in pairs(t.cast) do list[#list + 1] = tostring(id) end
	return #list > 0 and table.concat(list, ",") or "none"
end

-- (0.40.0) the enchant of yours an enchantment text names (the trade window shows the enchant on their item):
-- its full name, or the part after "Enchant <slot> - ", any case
function G.byText(text)
	if type(text) ~= "string" or text == "" then return nil end
	local want = text:lower()
	for id, e in pairs(ESH.char and ESH.char.enchants or {}) do
		if e.enchant and type(e.name) == "string" then
			local full = e.name:lower()
			local short = (e.name:match("%-%s*(.+)$") or e.name):lower()
			if want == full or want == short or full:find(want, 1, true) then return id end
		end
	end
	return nil
end

-- (0.40.0) reads the enchant shown on their item in the trade window's slot 7 (GetTradeTargetItemInfo: name,
-- texture, quantity, quality, isUsable, enchantment), a second way to see what you cast
function G.readSlot()
	local t = G.trade
	if not (t and GetTradeTargetItemInfo) then return end
	local ok, name, _, _, _, _, enchantment = pcall(GetTradeTargetItemInfo, G.SLOT)
	if not ok then return end
	if enchantment and enchantment ~= "" then
		local id = G.byText(enchantment)
		Debug("their item %s shows the enchant \"%s\": %s", tostring(name), tostring(enchantment), id and ("yours, " .. id) or "not one of yours")
		if id then t.cast[id] = true end
	end
end

ESH.on("TRADE_SHOW", function()
	local name, realm = UnitName("NPC")
	local key, full = ESH.Nearby.key(name, realm)
	G.trade = key and { key = key, name = full, cast = {} } or nil
	G.closed = nil
	Debug("trade opened with %s", tostring(full or name))
end)

ESH.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
	local t = G.trade
	if not (t and unit == "player") then return end
	local e = ESH.Enchants.get(spellID)
	Debug("you cast spell %s: %s", tostring(spellID), (e and e.enchant) and e.name or "not one of your enchants")
	if e and e.enchant then t.cast[spellID] = true end
end)

ESH.on("TRADE_TARGET_ITEM_CHANGED", function(slot)
	if G.trade and (slot == nil or slot == G.SLOT) then G.readSlot() end
end)

local function Complete(t, how)
	t = t or G.trade
	if not t then return end
	if t == G.trade then G.trade = nil end
	if G.closed and G.closed.trade == t then G.closed = nil end
	local any = {}
	for id in pairs(t.cast) do
		G.mark(t.key, t.name, id, true)
		local e = ESH.Enchants.get(id)
		any[#any + 1] = G.short(e and e.name)
	end
	Debug("trade with %s finished (%s); enchants: %s", tostring(t.name), tostring(how), IDs(t))
	if #any > 0 then ESH.print("Marked as given to %s: %s.", t.name, table.concat(any, ", ")) end
end
G.complete = Complete

local function Yes(v) return v == 1 or v == true end
ESH.on("TRADE_ACCEPT_UPDATE", function(player, target)
	local t = G.trade
	if not t then return end
	Debug("accept: you %s, them %s", tostring(player), tostring(target))
	t.youAccepted = Yes(player)
	t.accepted = Yes(player) and Yes(target)
	G.readSlot()
end)

local function Cancelled(message)
	for _, k in ipairs({ "ERR_TRADE_CANCELLED", "ERR_TRADE_TARGET_DEAD", "ERR_TRADE_TOO_FAR", "ERR_TRADE_BAG_FULL", "ERR_TRADE_TARGET_BAG_FULL", "ERR_TRADE_MAX_COUNT_EXCEEDED", "ERR_TRADE_TARGET_MAX_COUNT_EXCEEDED" }) do
		if type(_G[k]) == "string" and message == _G[k] then return true end
	end
	return false
end

local function Message(messageType, message)
	if not (G.trade or G.closed) then return end
	Debug("game message %s: %s", tostring(messageType), tostring(message))
	local done = (type(ERR_TRADE_COMPLETE) == "string" and message == ERR_TRADE_COMPLETE)
		or (LE_GAME_ERR_TRADE_COMPLETE ~= nil and messageType == LE_GAME_ERR_TRADE_COMPLETE)
	if done then
		if G.trade then Complete(G.trade, "Trade complete")
		elseif G.closed and GetTime() - G.closed.at <= G.LATE then Complete(G.closed.trade, "Trade complete, after the close") end
	elseif Cancelled(message) then
		Debug("trade cancelled: nothing marked")
		G.trade, G.closed = nil, nil
	end
end
ESH.on("UI_INFO_MESSAGE", Message)
ESH.on("UI_ERROR_MESSAGE", Message)
ESH.on("TRADE_REQUEST_CANCEL", function()
	if G.trade or G.closed then Debug("trade cancelled (TRADE_REQUEST_CANCEL): nothing marked") end
	G.trade, G.closed = nil, nil
end)

ESH.on("TRADE_CLOSED", function()
	local t = G.trade
	if not t then return end
	Debug("trade window closed; you accepted: %s, both: %s; enchants: %s", tostring(t.youAccepted or false), tostring(t.accepted or false), IDs(t))
	if t.accepted then Complete(t, "both accepted") return end
	G.trade = nil
	-- (0.40.0) you had accepted and the window closed: the other side's accept finishes a trade, and the game may
	-- not report that accept. Marked after LATE seconds unless a cancel comes first.
	if next(t.cast) then G.closed = { trade = t, at = GetTime(), assume = t.youAccepted } end
end)

do -- (0.40.0) the closed trade you had accepted, marked when LATE seconds pass with no cancel
	local f = CreateFrame("Frame")
	f:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		local c = G.closed
		if c and GetTime() - c.at > G.LATE then
			if c.assume then Complete(c.trade, "you accepted and it closed with no cancel")
			else Debug("closed before you accepted: nothing marked"); G.closed = nil end
		end
	end)
end

-------------------------------------------------------------------------------
-- (0.41.0) The thank-you whisper, the owner's ask ("an auto whisper after applying an enchant"). A whisper may only
-- go out from a click (C_ChatInfo.SendChatMessage is HasRestrictions on Forever), never from the trade's events,
-- so it goes with your own click on the trade window's Trade button (TradeFrameTradeButton, TradeFrame.xml, forever
-- branch; hooked, so the game's accept runs first): when db.thanksOn is set and an enchant of yours was cast in
-- this trade, the partner gets db.thanksLine once ({enchant}: the enchant's link; {name}: their name). One line,
-- once per trade; nothing if the line is empty or will not fit.
-------------------------------------------------------------------------------

-- the thank-you line for a trade, or nil and why
function G.thanksFor(t)
	local line = ESH.db and ESH.trim(ESH.db.thanksLine or "") or ""
	if line == "" then return nil, "the thank-you line is empty (Settings)" end
	local ids, links = {}, {}
	for id in pairs(t.cast) do ids[#ids + 1] = id end
	table.sort(ids)
	for i, id in ipairs(ids) do links[i] = ESH.Enchants.link(id) end
	local first = tostring(t.name or ""):match("^([^%-]+)") or tostring(t.name or "")
	line = line:gsub("{[Nn][Aa][Mm][Ee]}", (first:gsub("%%", "%%%%")))
	local msg, why = ESH.fill(line, links, ids) -- (0.46.0: no price after the link in a thank-you)
	if not msg then return nil, why end
	if #msg > ESH.MAX_CHAT then return nil, ("the thank-you line is %d characters, chat takes %d"):format(#msg, ESH.MAX_CHAT) end
	return msg
end

-- the Trade button's click (from the hook): the thank-you, when it is on and due
function G.onAccept()
	local t = G.trade
	if not (t and ESH.db and ESH.db.thanksOn) or t.thanked or not next(t.cast) then return end
	local msg, why = G.thanksFor(t)
	if not msg then ESH.print("No thank-you sent: %s.", tostring(why)) t.thanked = true return end
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage
	if not send then return end
	send(msg, "WHISPER", nil, t.name)
	t.thanked = true
	Debug("thank-you whispered to %s", tostring(t.name))
end
if TradeFrameTradeButton and TradeFrameTradeButton.HookScript then
	TradeFrameTradeButton:HookScript("OnClick", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		G.onAccept()
	end)
	G.hooked = true
end

function G.toggleDebug()
	if not ESH.db then return end
	ESH.db.tradeDebug = not ESH.db.tradeDebug or nil
	ESH.print("Trade debug is %s.%s", ESH.db.tradeDebug and "on" or "off", ESH.db.tradeDebug and " Every trade signal is said in chat in grey; /esh tradedebug again turns it off." or "")
end

-------------------------------------------------------------------------------
-- By hand: the Gave box
-------------------------------------------------------------------------------

local MAX, ROW_H = 20, 22
local box = CreateFrame("Frame", "EnchSellerHelperGaveFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
box:SetSize(300, 60)
box:SetFrameStrata("FULLSCREEN_DIALOG")
box:SetToplevel(true)
box:EnableMouse(true)
box:SetClampedToScreen(true)
box:Hide()
ESH.backdrop(box)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperGaveFrame") end
G.box = box
local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", 12, -10)
title:SetPoint("RIGHT", box, "RIGHT", -28, 0)
title:SetJustifyH("LEFT")
title:SetWordWrap(false)
box.title = title
local close = CreateFrame("Button", nil, box, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 2, 2)
close:SetScript("OnClick", function() box:Hide() end)
local empty = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
empty:SetPoint("TOPLEFT", 14, -34)
empty:SetText("No enchants yet: open your Enchanting window once.")
box.checks = {}
for i = 1, MAX do
	local c = CreateFrame("CheckButton", "EnchSellerHelperGave" .. i, box, "UICheckButtonTemplate")
	c:SetSize(22, 22)
	c:SetPoint("TOPLEFT", 10, -30 - (i - 1) * ROW_H)
	local label = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label = label
	c:SetScript("OnClick", function(self)
		if box.key and self.id then G.mark(box.key, box.name, self.id, self:GetChecked() and true or false) end
	end)
	box.checks[i] = c
end

function G.paintBox()
	if not box:IsShown() then return end
	box.title:SetText("Gave " .. tostring(box.name) .. ":")
	local rows = ESH.Enchants.rows(false, "")
	local n = 0
	for _, r in ipairs(rows) do
		if r.id and n < MAX then
			n = n + 1
			local c = box.checks[n]
			c.id = r.id
			c.label:SetText(G.short(r.e.name))
			c:SetChecked(G.has(box.key, r.id))
			c:Show(); c.label:Show()
		end
	end
	for i = n + 1, MAX do box.checks[i].id = nil; box.checks[i]:Hide(); box.checks[i].label:Hide() end
	empty:SetShown(n == 0)
	box:SetHeight(40 + math.max(n, 1) * ROW_H)
end
table.insert(ESH.refreshers, G.paintBox)

-- Opens the Gave box for someone, beside the button clicked (anchor), or closes it when it is already theirs.
function G.open(key, name, anchor)
	if not key then return end
	if box:IsShown() and box.key == key then box:Hide() return end
	box.key, box.name = key, name
	box:ClearAllPoints()
	if anchor then box:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, 0) else box:SetPoint("CENTER", UIParent, "CENTER", 0, 100) end
	box:Show()
	if box.Raise then box:Raise() end
	G.paintBox()
end
function G.close() box:Hide() end
