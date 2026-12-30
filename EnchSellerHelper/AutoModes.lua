--[[
	Ench Seller Helper  -  (0.92.0) the three auto modes, the owner's ask of 30 Dec 2026.

	* Auto 1, level ups: what auto mode did before (Auto.lua, A.candidates), unchanged.
	* Auto 2, making money (A.pickMoney): skill-ups are not looked at. Two ways, picked in the menu (the owner's ask):
	  Prices: the whisper shows your price (the markup included), and an enchant's profit is that price less its mats.
	  Tips: no prices in the whisper; the profit is what people really gave for it per sale (Sales.lua) less its mats, once
	  it has A.MIN_SALES sales, before that your price less its mats.
	  No profit, or no price for a material: left out. Of two versions of one enchant the bigger profit. Most profit
	  first; on a tie the one asked for most in chat this week. Prices or Tips is the mode's own Price tick (A.tips).
	* Auto 3, extra mats (A.pickMats): neither skill-ups nor profit. Of two versions the better. Spare = what is in your
	  bags beyond the casts on your Restock list.
	  No mats ticked in the menu: every enchant the spare mats make, by its total mat cost, cheapest first or dearest
	  first (db.autoMatsDear; the owner's call of 30 Dec, instead of an order by material).
	  Mats ticked (char.autoMats): only those count, all you have of them, and only enchants made of nothing else. Those of
	  one single material go into that material's pile, best on top: the higher version, then the one that takes more of
	  it, then the stat the class wants most. The best of each pile first (biggest pile first), then the second best of
	  each. Enchants of several ticked materials after those, by total mat cost, by the same tick.
	* In every mode: the materials and the rod in your bags, the Max box, and the class's stats on a whisper to someone
	  whose class is known. The line is filled by A.build as before.
	* Each mode has its own Auto line, Max, Price and Cut: the ones in use are db.autoLine, autoMaxCost, autoPrice and
	  autoCut as before; A.setMode puts them away in db.autoModes[mode] and brings out the other mode's.
	* The menu (/esh auto, the number beside Auto): the mode, and the choices of Auto 2 and 3.
]]

local ESH = _G.EnchSellerHelper
local A = ESH.Auto
local Tip = ESH.tip

A.MIN_SALES = 3
A.MODES = {
	{ name = "Auto 1: level ups", text = "Skill-ups first, the cheapest mats first." },
	{ name = "Auto 2: making money", text = "The most profit first. Skill-ups are ignored." },
	{ name = "Auto 3: extra mats", text = "Uses up spare mats on the best enchant for their class." },
}

function A.mode()
	local n = ESH.db and tonumber(ESH.db.autoMode)
	return A.MODES[n] and n or 1
end

-- what a mode starts with the first time it is picked
local function Preset(mode)
	if mode == 2 then return { line = "Can I interest you in an enchant? {enchant}", price = true } end
	return { line = ESH.db.autoLine } -- (Auto 3: the line you have)
end

function A.setMode(mode)
	local db = ESH.db
	if not A.MODES[mode] then return end
	local was = A.mode()
	if mode ~= was then
		local ui = ESH.Window and ESH.Window.ui
		if ui and ui.lines and ui.lines.AUTO then ui.lines.AUTO.edit:ClearFocus() end -- (what is being typed is this mode's)
		if ui and ui.auto then ui.auto.max:ClearFocus() end
		db.autoModes[was] = { line = db.autoLine, max = db.autoMaxCost, price = db.autoPrice, cut = db.autoCut }
		local new = db.autoModes[mode] or Preset(mode)
		db.autoMode = mode
		db.autoLine, db.autoMaxCost = new.line or "", new.max
		db.autoPrice, db.autoCut = new.price and true or false, new.cut and true or false
	end
	ESH.refresh()
end

-- Auto 2 without prices in the whisper: its Price and Cut both off
function A.tips()
	local m = A.mode() == 2 and { price = ESH.db.autoPrice, cut = ESH.db.autoCut } or ESH.db.autoModes[2] or Preset(2)
	return not (m.price or m.cut)
end
function A.setTips(on)
	local db = ESH.db
	if A.mode() == 2 then
		db.autoPrice, db.autoCut = not on, false
	else
		local m = db.autoModes[2] or Preset(2)
		m.price, m.cut = not on, false
		db.autoModes[2] = m
	end
	ESH.refresh()
end

-- what an enchant earns: profit in copper and whether it is from sales; nil: a material has no price
function A.profit(id)
	local price, cost = ESH.Pricing.price(id)
	if not price then return nil end
	if A.tips() then
		local n, each = ESH.Sales.average(id)
		if n >= A.MIN_SALES then return each - cost, true end
	end
	return price - cost, false
end

-------------------------------------------------------------------------------
-- The picks
-------------------------------------------------------------------------------

-- the enchants you can cast now, within Max, that the class wants: { { id, name, cost, family, version }, ... }, and
-- how many you can cast and how many of those are over Max
local function Castable(class)
	local E, C, Pr = ESH.Enchants, ESH.Classes, ESH.Pricing
	local filter = class and C.WANTS[class]
	local limit, out, have, over = A.maxCost(), {}, 0, 0
	for id, e in pairs(ESH.char.enchants) do
		if e.enchant and (E.count(id) or 0) > 0 then
			have = have + 1
			local cost = Pr.cost(id)
			if limit and cost and cost > limit then over = over + 1
			elseif not filter or C.wants(class, id) then
				local name = tostring(e.name or "")
				out[#out + 1] = { id = id, name = name, cost = cost, reagents = e.reagents, family = E.family(name), version = E.rank(name) }
			end
		end
	end
	return out, have, over
end

local function NoneWhy(class, have, over)
	if have == 0 then return "auto mode found no enchant you have the materials for (the count beside each enchant)" end
	if over >= have then return ("auto mode found no enchant at or under your cost limit of %s (the Max box beside Loc)"):format(ESH.Pricing.money(A.maxCost())) end
	return ("auto mode found no enchant a %s wants that you have the materials for"):format(ESH.Classes.name(class) or tostring(class))
end

-- keeps one of each family: the one that beats the others
local function BestOfFamily(list, beats)
	local best, out = {}, {}
	for _, x in ipairs(list) do
		if not best[x.family] or beats(x, best[x.family]) then best[x.family] = x end
	end
	for _, x in ipairs(list) do if best[x.family] == x then out[#out + 1] = x end end
	return out
end

local function IDs(list)
	local ids = {}
	for i, x in ipairs(list) do ids[i] = x.id end
	return ids
end

local function ByName(x, y)
	if x.name ~= y.name then return x.name < y.name end
	return x.id < y.id
end

function A.pickMoney(class)
	local all, have, over = Castable(class)
	if #all == 0 then return {}, NoneWhy(class, have, over) end
	local list = {}
	for _, x in ipairs(all) do
		x.profit = A.profit(x.id)
		if x.profit and x.profit > 0 then list[#list + 1] = x end
	end
	if #list == 0 then return {}, "Auto 2 found no enchant that makes money: check your cut in Settings, or pick the other of Prices and Tips in the auto menu" end
	list = BestOfFamily(list, function(x, y)
		if x.profit ~= y.profit then return x.profit > y.profit end
		return x.version > y.version
	end)
	local asks = {}
	for _, s in ipairs(ESH.Requests and ESH.Requests.tally(7 * 86400) or {}) do asks[s.id] = s.n end
	table.sort(list, function(x, y)
		if x.profit ~= y.profit then return x.profit > y.profit end
		local a, b = asks[x.id] or 0, asks[y.id] or 0
		if a ~= b then return a > b end
		return ByName(x, y)
	end)
	return IDs(list)
end

-- the mats ticked in the menu ({ [itemID] = true }), and whether there are any
local function Ticked()
	local t = ESH.char and ESH.char.autoMats or {}
	return t, next(t) ~= nil
end

-- itemID -> how many the casts on the Restock list take
local function Reserved()
	local out = {}
	for id, e in pairs(ESH.char.enchants) do
		local casts = ESH.Restock and ESH.Restock.casts(id) or 0
		if casts > 0 then
			for _, slot in ipairs(e.reagents or {}) do
				local item = slot.items and slot.items[1]
				if item then out[item] = (out[item] or 0) + casts * (tonumber(slot.need) or 1) end
			end
		end
	end
	return out
end

-- a function giving how many of an item are spare: in your bags, less what Restock needs beyond your bank
function A.spare()
	local ticked, any = Ticked()
	local reserved = any and {} or Reserved()
	return function(item)
		local bags = ESH.Enchants.have(item)
		if any then return ticked[item] and bags or 0 end
		return math.max(0, math.min(bags, ESH.Restock.have(item) - (reserved[item] or 0)))
	end, any
end

-- how high a class wants an enchant's stat (1: first of a spec's list); 99: not at all, or no class
local function Wish(class, id)
	local stat, best = ESH.Classes.statOf(id), 99
	for _, spec in ipairs(class and ESH.Classes.WANTS[class] or {}) do
		for i, s in ipairs(spec[2]) do if s == stat and i < best then best = i end end
	end
	return best
end

-- cheapest or dearest first; no price comes last. nil on a tie
local function ByMoney(a, b)
	if a == b then return nil end
	if not a or not b then return a ~= nil end
	if ESH.db.autoMatsDear then return a > b end
	return a < b
end

function A.pickMats(class)
	local all, have, over = Castable(class)
	if #all == 0 then return {}, NoneWhy(class, have, over) end
	local spare, any = A.spare()
	local list = {}
	for _, x in ipairs(all) do
		local slots = x.reagents or {}
		local casts = #slots > 0 and math.huge or 0
		for _, slot in ipairs(slots) do
			local n, most = 0, nil
			for _, item in ipairs(slot.items or {}) do
				local s = spare(item)
				n = n + s
				if not most or s > most then most, x.item = s, item end
			end
			x.need = tonumber(slot.need) or 1
			casts = math.min(casts, math.floor(n / x.need))
		end
		x.single = #slots == 1
		if casts > 0 then x.wish = Wish(class, x.id); list[#list + 1] = x end
	end
	if #list == 0 then
		return {}, any and "Auto 3 found no enchant made only of the mats you ticked (the auto menu)" .. (class and " that their class wants" or "")
			or "Auto 3 found no spare mats: your Restock list needs what you have (tick the mats to use anyway in the auto menu)"
	end
	list = BestOfFamily(list, function(x, y)
		if x.version ~= y.version then return x.version > y.version end
		return ByName(x, y)
	end)
	local function ByCost(x, y)
		local first = ByMoney(x.cost, y.cost)
		if first ~= nil then return first end
		return ByName(x, y)
	end
	if not any then
		table.sort(list, ByCost)
		return IDs(list)
	end
	local piles, byItem, mixed, out = {}, {}, {}, {}
	for _, x in ipairs(list) do
		if x.single then
			local p = byItem[x.item]
			if not p then
				p = { item = x.item, n = spare(x.item) }
				byItem[x.item] = p
				piles[#piles + 1] = p
			end
			p[#p + 1] = x
		else
			mixed[#mixed + 1] = x
		end
	end
	local deepest = 0
	for _, p in ipairs(piles) do
		deepest = math.max(deepest, #p)
		table.sort(p, function(x, y)
			if x.version ~= y.version then return x.version > y.version end
			if x.need ~= y.need then return x.need > y.need end
			if x.wish ~= y.wish then return x.wish < y.wish end
			return ByName(x, y)
		end)
	end
	table.sort(piles, function(p, q)
		if p.n ~= q.n then return p.n > q.n end
		return p.item < q.item
	end)
	table.sort(mixed, ByCost)
	for i = 1, deepest do
		for _, p in ipairs(piles) do if p[i] then out[#out + 1] = p[i] end end
	end
	for _, x in ipairs(mixed) do out[#out + 1] = x end
	return IDs(out)
end

A.PICK = { [2] = A.pickMoney, [3] = A.pickMats } -- (A.candidates: Auto 1)

-------------------------------------------------------------------------------
-- The menu
-------------------------------------------------------------------------------

local WIDTH, HEIGHT = 540, 516
local ROWS = 20 -- the mats, in two columns

local frame = CreateFrame("Frame", "EnchSellerHelperAutoFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperAutoFrame") end
A.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperAutoFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { modes = {}, mats = {} }
A.menu = ui

local function Text(font, x, y, text)
	local t = body:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint("TOPLEFT", x, y)
	t:SetJustifyH("LEFT")
	t:SetText(text or "")
	return t
end
local function Tick(name, x, y, text, tip, click)
	local b = CreateFrame("CheckButton", name, body, "UICheckButtonTemplate")
	b:SetSize(22, 22)
	b:SetPoint("TOPLEFT", x, y)
	b:SetScript("OnClick", click)
	Tip(b, tip)
	b.label = Text("GameFontHighlightSmall", x + 24, y - 5, text)
	return b
end

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Auto modes")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	for i, m in ipairs(A.MODES) do
		ui.modes[i] = Tick("EnchSellerHelperAutoMode" .. i, 12, -30 - (i - 1) * 24, ("|cffffd100%s|r  %s"):format(m.name, m.text),
			m.name .. "\n\n" .. m.text .. "\n\nEach mode keeps its own Auto line, Max, Price and Cut: change them on the Auto row after picking the mode. The Auto tick on that row turns auto mode on.",
			function() A.setMode(i) end)
	end

	Text("GameFontNormal", 16, -112, "Auto 2: making money")
	ui.prices = Tick("EnchSellerHelperAutoPrices", 12, -128, "Prices: show my price with the markup",
		"Auto 2's whisper shows each enchant's price, your markup included (Settings, Universal cut).\n\nThe most profit first: your price less the mat cost.", function() A.setTips(false) end)
	ui.tips = Tick("EnchSellerHelperAutoTips", 272, -128, "Tips: no prices",
		("Auto 2's whisper shows no prices, so people give what they like.\n\nThe most profit first: what people gave you per sale less the mat cost, once an enchant has %d sales. Before that, your price less the mat cost. Items given do not count."):format(A.MIN_SALES), function() A.setTips(true) end)

	Text("GameFontNormal", 16, -162, "Auto 3: extra mats")
	ui.dear = Tick("EnchSellerHelperAutoMatsDear", 12, -178, "Most expensive first (unticked: cheapest first)",
		"The order of Auto 3 while no mats are ticked below: by the total mat cost of each enchant, always the best version you can make.\n\nWith mats ticked, the best enchant for each mat goes first, and this orders only those made of several mats.",
		function(self) ESH.db.autoMatsDear = self:GetChecked() and true or false; ESH.refresh() end)
	ui.note = Text("GameFontDisableSmall", 16, -208)
	ui.note:SetWidth(WIDTH - 110)
	local none = ESH.button(body, "None", 60, "EnchSellerHelperAutoMatsNone")
	none:SetPoint("TOPRIGHT", body, "TOPRIGHT", -12, -204)
	none:SetScript("OnClick", function() ESH.char.autoMats = {}; ESH.refresh() end)
	Tip(none, "Unticks every mat: Auto 3 then uses whatever your Restock list does not need.")
	ui.none = none
	for i = 1, ROWS do
		local right = i > ROWS / 2
		local b = Tick("EnchSellerHelperAutoMat" .. i, right and 272 or 12, -238 - ((i - 1) % (ROWS / 2)) * 24, "", function(self)
			return self.item and ("%s\n\nTicked: Auto 3 only offers enchants made of the ticked mats and nothing else, and may use all you have, also what your Restock list needs."):format(ESH.Pricing.itemName(self.item))
		end, function(self)
			if self.item then ESH.char.autoMats[self.item] = self:GetChecked() and true or nil end
			ESH.refresh()
		end)
		b.label:SetWidth(228)
		b.label:SetWordWrap(false)
		ui.mats[i] = b
	end
	ui.more = Text("GameFontDisableSmall", 16, -484)
end

-- the materials of your enchants that are in your bags or ticked, by name: { { item, name, n }, ... }
function A.mats()
	local seen, out, ticked = {}, {}, Ticked()
	for _, e in pairs(ESH.char.enchants) do
		for _, slot in ipairs(e.enchant and e.reagents or {}) do
			for _, item in ipairs(slot.items or {}) do
				if not seen[item] then
					seen[item] = true
					local n = ESH.Enchants.have(item)
					if n > 0 or ticked[item] then out[#out + 1] = { item = item, name = ESH.Pricing.itemName(item), n = n } end
				end
			end
		end
	end
	table.sort(out, function(x, y)
		if x.name ~= y.name then return x.name < y.name end
		return x.item < y.item
	end)
	return out
end

function A.paintMenu()
	if not frame:IsShown() or not ESH.char then return end
	for i, b in ipairs(ui.modes) do b:SetChecked(A.mode() == i) end
	ui.prices:SetChecked(not A.tips())
	ui.tips:SetChecked(A.tips())
	ui.dear:SetChecked(ESH.db.autoMatsDear)
	local ticked, any = Ticked()
	local mats = A.mats()
	local spare = A.spare()
	ui.note:SetText(any and "Only enchants made of the ticked mats, the best one for each mat first." or "Tick the mats to use up. None ticked: all that your Restock list does not need.")
	ui.none:SetEnabled(any)
	for i, b in ipairs(ui.mats) do
		local m = mats[i]
		b.item = m and m.item
		b:SetShown(m ~= nil)
		b.label:SetShown(m ~= nil)
		if m then
			b:SetChecked(ticked[m.item] and true or false)
			local price = ESH.Pricing.matPrice(m.item)
			b.label:SetText(("%s |cff40ff40%d|r%s |cffaaaaaa%s|r"):format(m.name, m.n, any and "" or (" |cffaaaaaa(%d spare)|r"):format(spare(m.item)),
				price and ESH.Pricing.money(price) or "no price"))
		end
	end
	ui.more:SetText(#mats == 0 and "No enchanting mats in your bags." or #mats > ROWS and ("+ %d more mats not shown"):format(#mats - ROWS) or "")
end
table.insert(ESH.refreshers, A.paintMenu)

function A.openMenu()
	if ESH.paused then return end
	frame:Show()
	if frame.Raise then frame:Raise() end
	ESH.syncCollapsed(frame)
	A.paintMenu()
end
function A.toggleMenu() if frame:IsShown() then frame:Hide() else A.openMenu() end end

-- /esh auto [1|2|3|on|off]
function A.slash(rest)
	rest = ESH.trim(rest):lower()
	local mode = tonumber(rest)
	if A.MODES[mode] then A.setMode(mode)
	elseif rest == "on" or rest == "off" then A.set("autoOn", rest == "on")
	else A.toggleMenu() return end
	ESH.print("%s, %s.", A.MODES[A.mode()].name, A.on() and "on" or "off (tick Auto, or /esh auto on)")
end
