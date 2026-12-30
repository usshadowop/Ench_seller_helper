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
	ESH.log("trade", "trade opened with %s", tostring(full or name)) -- (0.68.0, S25)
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
	if G.thanksDue then G.thanksDue(t) end -- (0.63.0) the thank-you not sent yet: asked for with one click
end
G.complete = Complete

local function Yes(v) return v == 1 or v == true end
ESH.on("TRADE_ACCEPT_UPDATE", function(player, target)
	local t = G.trade
	if not t then return end
	Debug("accept: you %s, them %s", tostring(player), tostring(target))
	t.youAccepted = Yes(player)
	t.theyAccepted = Yes(target) -- (0.63.0) your Trade click now finishes the trade (the thank-you goes with it)
	t.accepted = Yes(player) and Yes(target)
	t.done = t.done or t.accepted -- (0.82.0)
	G.readOffer(Yes(player) or Yes(target))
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
-- go out from a click (C_ChatInfo.SendChatMessage is HasRestrictions on Forever), never from the trade's events.
-- (0.63.0) The owner's ask: only once the trade is complete, not when you click Trade after enchanting. So:
--   * Your click on the trade window's Trade button (TradeFrameTradeButton, TradeFrame.xml, forever branch; hooked,
--     so the game's accept runs first) sends it only when they had already accepted (TRADE_ACCEPT_UPDATE's second
--     value): that click is the one that finishes the trade, and the window closes with it.
--   * When you accept first, nothing goes then. Once the trade completes (Given's own completion check), a small box
--     asks "Send thanks" with the line in it: one click sends it (no event may). A cancelled trade sends nothing.
-- db.thanksOn on and an enchant of yours cast in this trade; db.thanksLine once ({enchant}: the enchant's link;
-- {name}: their first name). One line, once per trade; nothing if the line is empty or will not fit.
-------------------------------------------------------------------------------

-- the thank-you line for a trade, or nil and why. (0.82.0) which: nil or 1 the thank-you, 2 "any others?", 3 for a
-- tip (only when they put gold or items in the trade: t.offered). 2 and 3 get the link only where {enchant} is.
G.THANKS = { "thanksLine", "thanksMoreLine", "thanksTipLine" }
function G.thanksFor(t, which)
	which = which or 1
	local line = ESH.db and ESH.trim(ESH.db[G.THANKS[which]] or "") or ""
	if line == "" then return nil, "the thank-you line is empty (Settings)" end
	if which == 3 and not t.offered then return nil, "they put nothing in the trade" end
	local ids, links = {}, {}
	for id in pairs(t.cast) do ids[#ids + 1] = id end
	table.sort(ids)
	for i, id in ipairs(ids) do links[i] = ESH.Enchants.link(id) end
	local first = tostring(t.name or ""):match("^([^%-]+)") or tostring(t.name or "")
	line = line:gsub("{[Nn][Aa][Mm][Ee]}", (first:gsub("%%", "%%%%")))
	local msg, why = line, nil
	if which == 1 or line:find("{", 1, true) then msg, why = ESH.fill(line, links, ids) end -- (0.46.0: no price after the link in a thank-you)
	if not msg then return nil, why end
	if #msg > ESH.MAX_CHAT then return nil, ("the thank-you line is %d characters, chat takes %d"):format(#msg, ESH.MAX_CHAT) end
	return msg
end

-- (0.82.0) What they put in the trade for you: gold (GetTargetTradeMoney) or an item in slots 1 to 6 (slot 7 is the
-- item to enchant) [source: MoneyFrame.lua, TradeFrame.lua]. Read again on every change; once somebody has accepted,
-- only ever added to, so a trade window emptied as it completes does not lose it (a change by either side takes the
-- accepts back, and then it is read afresh).
local function ReadOffer(accepted)
	local t = G.trade
	if not t then return end
	local any = false
	if GetTargetTradeMoney then
		local ok, c = pcall(GetTargetTradeMoney)
		if ok and not (issecretvalue and issecretvalue(c)) and (tonumber(c) or 0) > 0 then any = true end
	end
	if not any and GetTradeTargetItemInfo then
		for i = 1, G.SLOT - 1 do
			local ok, name = pcall(GetTradeTargetItemInfo, i)
			if ok and name ~= nil and not (issecretvalue and issecretvalue(name)) and name ~= "" then any = true break end
		end
	end
	if accepted ~= nil then t.locked = accepted or t.done end
	t.offered = any or (t.locked and t.offered) or false
end
G.readOffer = ReadOffer
for _, event in ipairs({ "TRADE_SHOW", "TRADE_UPDATE", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED" }) do
	ESH.on(event, function() ReadOffer() end)
end

-- is a thank-you wanted for this trade
local function Wanted(t) return t and ESH.db and ESH.db.thanksOn and not t.thanked and next(t.cast) ~= nil end

-- sends the thank-you for a trade (from a click only), once. which: as G.thanksFor
function G.sendThanks(t, which)
	if not Wanted(t) then return end
	local msg, why = G.thanksFor(t, which)
	t.thanked = true
	if not msg then ESH.print("No thank-you sent: %s.", tostring(why)) return end
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage
	if not send then return end
	local key = ESH.Nearby.key(t.name)
	if key and ESH.Find then ESH.Find.thanksAt[key] = GetTime() end -- (0.78.0) a thank-you is no new offer
	send(msg, "WHISPER", nil, t.name)
	if ESH.Log then ESH.Log.sent("WHISPER", msg, t.name) end -- (0.68.0, S25)
	Debug("thank-you whispered to %s", tostring(t.name))
end

-- the Trade button's click (from the hook): the thank-you, when this click finishes the trade
function G.onAccept()
	local t = G.trade
	if not Wanted(t) then return end
	if t.theyAccepted then G.sendThanks(t)
	else Debug("you accepted first: the thank-you waits for the trade to complete") end
end
if TradeFrameTradeButton and TradeFrameTradeButton.HookScript then
	TradeFrameTradeButton:HookScript("OnClick", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		G.onAccept()
	end)
	G.hooked = true
end

-- (0.63.0) The box after a completed trade whose thank-you did not go yet: the lines to choose from and Not now.
local ask = CreateFrame("Frame", "EnchSellerHelperThanksFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
ask:SetSize(440, 174)
ask:SetPoint("TOP", UIParent, "TOP", 0, -220)
ask:SetFrameStrata("DIALOG")
ask:SetToplevel(true)
ask:EnableMouse(true)
ask:SetMovable(true)
ask:RegisterForDrag("LeftButton")
ask:SetScript("OnDragStart", ask.StartMoving)
ask:SetScript("OnDragStop", ask.StopMovingOrSizing)
ask:SetClampedToScreen(true)
ask:Hide()
ESH.backdrop(ask)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperThanksFrame") end
G.ask = ask
do
	local head = ask:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	head:SetPoint("TOPLEFT", 12, -10)
	head:SetPoint("RIGHT", ask, "RIGHT", -12, 0)
	head:SetJustifyH("LEFT")
	head:SetWordWrap(false)
	ask.head = head
	-- (0.82.0, the owner's ask) a choice of three: a button each, its line beside it
	ask.choices = {}
	for i, c in ipairs({
		{ "Send thanks", "EnchSellerHelperThanksSend", "Whispers them this line now. Once per trade: any of the choices closes the box." },
		{ "Any others?", "EnchSellerHelperThanksMore", "Whispers them this line instead, to ask if they want another enchant." },
		{ "For the tip", "EnchSellerHelperThanksTip", "Whispers them this line instead. Shown because they put gold or items in the trade for you." },
	}) do
		local b = Button(ask, c[1], 100, c[2])
		b:SetScript("OnClick", function() local t = ask.trade; ask:Hide(); G.sendThanks(t, i) end)
		Tip(b, c[3])
		local line = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		line:SetPoint("LEFT", b, "RIGHT", 8, 0)
		line:SetPoint("RIGHT", ask, "RIGHT", -12, 0)
		line:SetHeight(30)
		line:SetJustifyH("LEFT")
		line:SetJustifyV("MIDDLE")
		b.line = line
		ask.choices[i] = b
	end
	ask.line = ask.choices[1].line
	local no = Button(ask, "Not now", 90, "EnchSellerHelperThanksNo")
	no:SetPoint("BOTTOM", ask, "BOTTOM", 0, 10)
	no:SetScript("OnClick", function() if ask.trade then ask.trade.thanked = true end ask:Hide() end)
	Tip(no, "Sends nothing for this trade.")
end

-- the trade completed with the thank-you not sent (you accepted first): the box asks for the click, with every line
-- there is for this trade
function G.thanksDue(t)
	if ESH.paused or not Wanted(t) then return end
	local n, firstWhy = 0, nil
	for i, b in ipairs(ask.choices) do
		local msg, why = G.thanksFor(t, i)
		if i == 1 then firstWhy = why end
		b:SetShown(msg ~= nil)
		b.line:SetShown(msg ~= nil)
		b.line:SetText(msg or "")
		if msg then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", ask, "TOPLEFT", 12, -34 - n * 34)
			n = n + 1
		end
	end
	if n == 0 then ESH.print("No thank-you sent: %s.", tostring(firstWhy)) t.thanked = true return end
	ask.trade = t -- a newer trade takes the box; the older one's thank-you is dropped
	ask.head:SetText(("Trade with %s complete"):format(tostring(t.name)))
	ask:SetHeight(34 + n * 34 + 38)
	ask:Show()
	if ask.Raise then ask:Raise() end
end

-------------------------------------------------------------------------------
-- (0.81.0, the owner's ask) Which enchants go on the item they put in the trade window
-------------------------------------------------------------------------------
-- The item in slot 7 ("Will not be traded", the only one an enchant can be cast on), its equip slot from
-- C_Item.GetItemInfoInstant (no waiting for item data) [source: ItemDocumentation.lua], and the slot word of an
-- enchant's name (Enchants.slotOf). A two-handed weapon takes the "Weapon" enchants as well as the "2H Weapon" ones.
G.FITS = {
	INVTYPE_FEET = { Boots = true }, INVTYPE_WRIST = { Bracer = true }, INVTYPE_HAND = { Gloves = true },
	INVTYPE_CHEST = { Chest = true }, INVTYPE_ROBE = { Chest = true }, INVTYPE_CLOAK = { Cloak = true },
	INVTYPE_SHIELD = { Shield = true }, INVTYPE_WEAPON = { Weapon = true }, INVTYPE_WEAPONMAINHAND = { Weapon = true },
	INVTYPE_WEAPONOFFHAND = { Weapon = true }, INVTYPE_2HWEAPON = { Weapon = true, ["2H Weapon"] = true },
}

-- the enchant slots the item now in the trade takes ({ Boots = true }), when the trade is with this key; else nil
function G.itemSlots(key)
	local t = G.trade
	if not (t and key and t.key == key and GetTradeTargetItemLink and C_Item and C_Item.GetItemInfoInstant) then return nil end
	local ok, link = pcall(GetTradeTargetItemLink, G.SLOT)
	if not ok or type(link) ~= "string" or (issecretvalue and issecretvalue(link)) then return nil end
	local ok2, _, _, _, equip = pcall(C_Item.GetItemInfoInstant, link)
	return ok2 and equip and G.FITS[equip] or nil
end
-- (slots: from G.itemSlots) true when this enchant goes on that item
function G.fits(slots, recipeID)
	local e = slots and ESH.Enchants.get(recipeID)
	local slot = e and ESH.Enchants.slotOf(e.name)
	return slot ~= nil and slots[slot] == true
end
local function PaintAnswers() if ESH.Find and ESH.Find.frame:IsShown() then ESH.Find.paint() end end
for _, event in ipairs({ "TRADE_SHOW", "TRADE_UPDATE", "TRADE_TARGET_ITEM_CHANGED", "TRADE_CLOSED", "TRADE_REQUEST_CANCEL" }) do
	ESH.on(event, PaintAnswers)
end

-------------------------------------------------------------------------------
-- (0.79.0, the owner's ask) Their item already has an enchant: ask them before replacing it
-------------------------------------------------------------------------------
-- Clicking their item (slot 7) with an enchant on the cursor, when it already has one, fires TRADE_REPLACE_ENCHANT
-- (existing, replacement) and the game's own Yes / No box waits for you [source: ItemDocumentation.lua, a synchronous
-- event; GameDialogDefs.lua]. No event may send chat, so the handler only notes it (G.replace) and the whisper goes
-- from a hook on that slot's OnClick, which runs after the game's own click code and still inside the click (the way
-- the thank-you goes from the Trade button). Should the event come after the click, a box asks for one (Ask them).
-- The game's Yes / No box is left alone.
G.replace = nil -- { trade, old, new }: noted, not asked yet

local function Clean(v)
	if issecretvalue and issecretvalue(v) then return nil end
	if type(v) ~= "string" then return nil end
	v = v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|\r\n]", " ")
	v = ESH.trim(v)
	return v ~= "" and v or nil
end

-- the question for a noted replacement, or nil and why
function G.replaceLine(r)
	local line = ESH.db and ESH.trim(ESH.db.askReplaceLine or "") or ""
	if line == "" then return nil, "the line is empty (Settings)" end
	local ok, item = false, nil
	if GetTradeTargetItemInfo then ok, item = pcall(GetTradeTargetItemInfo, G.SLOT) end
	local words = { old = r.old, new = r.new, item = ok and Clean(item) or "item",
		name = tostring(r.trade.name or ""):match("^([^%-]+)") or "" }
	line = line:gsub("{(%a+)}", function(w) return words[w:lower()] end)
	if #line > ESH.MAX_CHAT then return nil, ("it is %d characters, chat takes %d"):format(#line, ESH.MAX_CHAT) end
	return line
end

local replaceBox = CreateFrame("Frame", "EnchSellerHelperReplaceFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
G.replaceBox = replaceBox

-- whispers the question (from a click only), once per trade for each pair of enchants
function G.askReplace(r)
	G.replace = nil
	replaceBox:Hide()
	if not r or ESH.paused or G.trade ~= r.trade then return false end
	local msg, why = G.replaceLine(r)
	if not msg then ESH.print("They were not asked about replacing the enchant: %s.", why) return false end
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage
	if not send then return false end
	r.trade.asked = r.trade.asked or {}
	r.trade.asked[r.old .. "\n" .. r.new] = true
	send(msg, "WHISPER", nil, r.trade.name)
	if ESH.Log then ESH.Log.sent("WHISPER", msg, r.trade.name) end
	return true
end

ESH.on("TRADE_REPLACE_ENCHANT", function(old, new)
	local t = G.trade
	old, new = Clean(old), Clean(new)
	Debug("their item already has %s; replacing it with %s", tostring(old), tostring(new))
	if not (t and old and new and ESH.db and ESH.db.askReplace) then return end
	if t.asked and t.asked[old .. "\n" .. new] then return end
	if ESH.trim(ESH.db.askReplaceLine or "") == "" then return end
	G.replace = { trade = t, old = old, new = new }
	replaceBox.wait:Show() -- the click's hook asks now; otherwise the box comes up on the next frame
end)

-- (an answer is in, or the trade is over: nothing left to ask)
local function Drop() G.replace = nil; replaceBox:Hide() end
ESH.on("TRADE_CLOSED", Drop)
ESH.on("TRADE_REQUEST_CANCEL", Drop)
ESH.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
	local e = unit == "player" and ESH.Enchants.get(spellID)
	if e and e.enchant then Drop() end
end)

-- [source: TradeFrame.xml, forever branch: TradeRecipientItem7, its $parentItemButton]
if TradeRecipientItem7ItemButton and TradeRecipientItem7ItemButton.HookScript then
	TradeRecipientItem7ItemButton:HookScript("OnClick", function()
		if ESH.paused then return end -- (S13: Pause.lua)
		if G.replace then G.askReplace(G.replace) end
	end)
	G.replaceHooked = true
end

do -- the box for a replacement the click did not catch
	replaceBox:SetSize(380, 112)
	replaceBox:SetPoint("TOP", UIParent, "TOP", 0, -340) -- (below the game's own Yes / No box)
	replaceBox:SetFrameStrata("DIALOG")
	replaceBox:SetToplevel(true)
	replaceBox:EnableMouse(true)
	replaceBox:SetMovable(true)
	replaceBox:RegisterForDrag("LeftButton")
	replaceBox:SetScript("OnDragStart", replaceBox.StartMoving)
	replaceBox:SetScript("OnDragStop", replaceBox.StopMovingOrSizing)
	replaceBox:SetClampedToScreen(true)
	replaceBox:Hide()
	ESH.backdrop(replaceBox)
	if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperReplaceFrame") end
	local head = replaceBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	head:SetPoint("TOPLEFT", 12, -10)
	head:SetPoint("RIGHT", replaceBox, "RIGHT", -12, 0)
	head:SetJustifyH("LEFT")
	head:SetWordWrap(false)
	head:SetText("Their item already has an enchant")
	local line = replaceBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	line:SetPoint("TOPLEFT", 12, -32)
	line:SetPoint("RIGHT", replaceBox, "RIGHT", -12, 0)
	line:SetHeight(40)
	line:SetJustifyH("LEFT")
	line:SetJustifyV("TOP")
	replaceBox.line = line
	local yes = Button(replaceBox, "Ask them", 110, "EnchSellerHelperReplaceSend")
	yes:SetPoint("BOTTOMRIGHT", replaceBox, "BOTTOM", -4, 10)
	yes:SetScript("OnClick", function() G.askReplace(replaceBox.ask) end)
	Tip(yes, "Whispers them this line now.")
	local no = Button(replaceBox, "Not now", 90, "EnchSellerHelperReplaceNo")
	no:SetPoint("BOTTOMLEFT", replaceBox, "BOTTOM", 4, 10)
	no:SetScript("OnClick", Drop)
	Tip(no, "Sends nothing.")
	local wait = CreateFrame("Frame")
	wait:Hide()
	wait:SetScript("OnUpdate", function(self)
		self:Hide()
		if ESH.paused then return end -- (S13: Pause.lua)
		local r = G.replace
		if not r then return end
		G.replace = nil
		local msg, why = G.replaceLine(r)
		if not msg then ESH.print("They were not asked about replacing the enchant: %s.", why) return end
		replaceBox.ask = r
		line:SetText(msg)
		replaceBox:Show()
		if replaceBox.Raise then replaceBox:Raise() end
	end)
	replaceBox.wait = wait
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
