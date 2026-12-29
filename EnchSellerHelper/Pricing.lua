--[[
	Ench Seller Helper  -  pricing (0.26.0): what an enchant's materials cost at the auction house, your price as a
	percent over or under that, and a line that says so ("[Enchant] 20s my mats 25% less than raw AH mat cost.").

	The owner's ask (0.26.0): take the material prices from the scans of his Disenchant Flips addon (repo
	usshadowop/enchant_helper), price each enchant's raw mats from them, give each enchant a +/- percent, and make a
	whisper or yell from it.

	* A material's price, the first of these that exists (Pricing.matPrice):
	  1. "yours": a price you typed for it in the Price box (db.matPrices[itemID]): for a material nobody scans, or
	     when you want your own figure.
	  2. "live": Disenchant Flips' live price, the average of its last average scan, at the auction house you are at
	     by its reckoning (your faction's, or the neutral one in Booty Bay, Gadgetzan, Everlook), else at the other.
	     Read through its own call, DisenchantFlips.Prices.price(itemID, house) (Disenchant Flips 0.8.0: returns
	     price, "live" / "last" / "tsm", age in seconds, readings). Disenchant Flips reads the 24 dusts, essences and
	     shards only, so a vial, a fang or an orb has no price from it.
	  3. "last": Disenchant Flips' newest reading, however old (its age goes with it).
	  4. "tsm": TradeSkillMaster's DBMarket, when TSM is installed.
	  (0.43.0) "ah": this addon's own auction house scan of every material (Scan.lua), the lowest price listed. A
	  scan up to Scan.FRESH_HOURS (24) old comes right after "yours"; an older one after Disenchant Flips, before TSM.
	  A material slot the game lets you fill with one of several items takes the cheapest priced one.
	  Another addon's saved prices load only while that addon is enabled, so with Disenchant Flips off, only your
	  own prices and TSM's are there.
	* An enchant's mat cost is the sum of need x price over its required materials (kept by Enchants.read from the
	  Enchanting window: open it once). No price for one of them: no cost, and a line with {price} is not sent
	  (never a wrong figure in chat).
	* Your price: the mat cost plus your percent (db.priceAdjust[recipeID]; none: db.priceDefault, 0 to start with;
	  /esh pricepct), rounded to the silver from 1 silver up, to the copper below it.
	* The words, in any line (the price line, the lines at the top, an enchant's own message, a class whisper):
	  {price} your price, {matcost} the raw mat cost, {diff} "25% less than" / "10% more than" / "the same as",
	  {pct} "-25%". (0.45.0) {price} has the percent on it only with Settings' Price modifier ticked
	  (db.priceModifier); off, it is the raw mat cost (Pr.words). With several enchants in a line, {price1}, {price2} ... (the order of {enchant1} ...); (0.44.0) a
	  bare {price} lists each one's price, " / " between, in the order {enchant} shows them. ESH.fill puts them in (Pricing.fillWords).
	* The price line (db.priceLine; Pricing.DEFAULT_LINE, the owner's own words, to start with) goes out from the
	  Price box's Say, Yell, Trade and Whisper ("price:ID", see the core), and from the enchant's own buttons and the
	  macros when its "send the price line" box is ticked (db.priceOn[recipeID]; ESH.template).
	* Sending is the core's: one line, from a click.
]]

local ESH = _G.EnchSellerHelper
local Pr = {}
ESH.Pricing = Pr

Pr.DEFAULT_LINE = "{enchant} {price} my mats {diff} raw AH mat cost."
Pr.WORDS = { price = true, matcost = true, diff = true, pct = true, cut = true } -- (0.29.0: cut)
Pr.MAT_ROWS = 6
Pr.REPAINT = 5 -- seconds: windows showing prices are repainted this often (the scans move the prices)

local floor = math.floor

-------------------------------------------------------------------------------
-- Text: money, percent
-------------------------------------------------------------------------------

-- copper as chat text: "1g 20s", "20s", "45c", "1g 5c"
function Pr.money(copper)
	copper = floor((tonumber(copper) or 0) + 0.5)
	local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. "g" end
	if s > 0 then out[#out + 1] = s .. "s" end
	if c > 0 or #out == 0 then out[#out + 1] = c .. "c" end
	return table.concat(out, " ")
end

-- "1g 20s", "25s", "45c", "1g20s50c", "250" (copper) -> copper; nil when it is not money
function Pr.parseMoney(text)
	text = ESH.trim(text):lower()
	if text == "" then return nil end
	local total, rest = 0, text
	local any = false
	rest = rest:gsub("(%d+%.?%d*)%s*([gsc]?)", function(n, unit)
		local v = tonumber(n)
		if not v then return end
		any = true
		total = total + v * ((unit == "g" and 10000) or (unit == "s" and 100) or 1)
		return ""
	end)
	if not any or rest:match("[^%s,]") then return nil end
	return floor(total + 0.5)
end

-- "+10", "-25%", "10" -> 10, -25, 10; nil when it is not a percent from -99 to 1000
function Pr.parsePct(text)
	local t = ESH.trim(text):gsub("%%", ""):gsub("%s", "")
	local n = tonumber(t)
	if not n or n < -99 or n > 1000 then return nil end
	return n
end

local function Num(n)
	if n == floor(n) then return tostring(floor(n)) end
	return ("%.1f"):format(n)
end

-- "+10%", "-25%", "0%"
function Pr.pctText(n)
	n = tonumber(n) or 0
	return (n > 0 and "+" or (n < 0 and "-" or "")) .. Num(math.abs(n)) .. "%"
end

-- "25% less than", "10% more than", "the same as"
function Pr.diffText(n)
	n = tonumber(n) or 0
	if n < 0 then return Num(-n) .. "% less than" end
	if n > 0 then return Num(n) .. "% more than" end
	return "the same as"
end

-------------------------------------------------------------------------------
-- Material prices
-------------------------------------------------------------------------------

-- Disenchant Flips, when it is loaded and has its price call
function Pr.flips()
	local df = _G.DisenchantFlips
	if type(df) == "table" and type(df.Prices) == "table" and type(df.Prices.price) == "function" then return df end
	return nil
end

local function FlipsHouses(df)
	local ok, cur = pcall(function() return df.House.current() end)
	cur = ok and cur or "faction"
	return { cur, cur == "neutral" and "faction" or "neutral" }
end

function Pr.houseName(house)
	local df = Pr.flips()
	local ok, name = pcall(function() return df.House.name(house) end)
	if ok and type(name) == "string" then return name end
	return house == "neutral" and "neutral auction house" or "auction house"
end

-- price in copper, where it comes from ("yours", "live", "last", "tsm"), and { age, n, house, other } (or nil)
function Pr.matPrice(itemID)
	local own = ESH.db and ESH.db.matPrices and tonumber(ESH.db.matPrices[itemID])
	if own and own > 0 then return own, "yours", {} end
	-- (0.43.0) this addon's own auction house scan (Scan.lua): up to a day old first, older after Disenchant Flips
	local scanned, sinfo
	if ESH.Scan then scanned, sinfo = ESH.Scan.price(itemID) end
	if scanned and sinfo.age < ESH.Scan.FRESH_HOURS * 3600 then return scanned, "ah", sinfo end
	local df = Pr.flips()
	if df then
		local found = {}
		for i, house in ipairs(FlipsHouses(df)) do
			local ok, p, kind, age, n = pcall(df.Prices.price, itemID, house)
			if ok and type(p) == "number" and p > 0 and (kind == "live" or kind == "last") then
				found[#found + 1] = { p = p, kind = kind, info = { age = age, n = n, house = house, other = i > 1 } }
			end
		end
		for _, want in ipairs({ "live", "last" }) do
			for _, f in ipairs(found) do
				if f.kind == want then return f.p, f.kind, f.info end
			end
		end
	end
	if scanned then return scanned, "ah", sinfo end
	local tsm = _G.TSM_API and _G.TSM_API.GetCustomPriceValue
	if tsm then
		local ok, v = pcall(tsm, "DBMarket", "i:" .. itemID)
		if ok and type(v) == "number" and v > 0 then return v, "tsm", {} end
	end
	return nil
end

-- where a price comes from, in a few words
function Pr.sourceText(kind, info)
	info = info or {}
	if kind == "yours" then return "your price" end
	if kind == "tsm" then return "TSM market" end
	if kind == "ah" then return ("AH scan %s, %d up"):format(ESH.ago(info.age or 0), info.n or 0) end
	local where = info.other and (" at the " .. Pr.houseName(info.house)) or ""
	if kind == "live" then
		return ("live%s, %d reading%s"):format(where, info.n or 0, info.n == 1 and "" or "s")
	end
	if kind == "last" then return ("last read %s%s"):format(ESH.ago(info.age or 0), where) end
	return "no price"
end

function Pr.itemName(itemID)
	local name = itemID and ((C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)) or (GetItemInfo and GetItemInfo(itemID)))
	if not name then
		local df = Pr.flips()
		name = df and type(df.Data) == "table" and type(df.Data.MATS) == "table" and df.Data.MATS[itemID] or nil
		if not name and itemID and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
	end
	return name or ("item " .. tostring(itemID))
end

-------------------------------------------------------------------------------
-- An enchant's cost and price
-------------------------------------------------------------------------------

-- The raw mat cost in copper, nil and why when it cannot be worked out, and the parts:
-- { { itemID, name, need, each, sum, kind, info }, ... } (each nil: no price for it)
function Pr.cost(recipeID)
	local e = ESH.Enchants.get(recipeID)
	if not e then return nil, "that enchant is not on your list", {} end
	if type(e.reagents) ~= "table" or #e.reagents == 0 then
		return nil, "its materials are not known yet: open your Enchanting window once", {}
	end
	local parts, total, missing = {}, 0, {}
	for _, slot in ipairs(e.reagents) do
		local need = tonumber(slot.need) or 1
		local best
		for _, item in ipairs(slot.items or {}) do
			local p, kind, info = Pr.matPrice(item)
			if p and (not best or p < best.each) then best = { item = item, each = p, kind = kind, info = info } end
		end
		local item = best and best.item or (slot.items and slot.items[1])
		local part = { itemID = item, name = Pr.itemName(item), need = need }
		if best then
			part.each, part.kind, part.info, part.sum = best.each, best.kind, best.info, best.each * need
			total = total + part.sum
		else
			missing[#missing + 1] = part.name
		end
		parts[#parts + 1] = part
	end
	if #missing > 0 then
		return nil, ("no price for %s (open the auction house with this addon's window open to scan it, or type a price for it in the Price box)"):format(table.concat(missing, ", ")), parts
	end
	return total, nil, parts
end

-- the enchant's percent (its own, else the default), and whether it is its own
function Pr.pct(recipeID)
	local own = ESH.db and ESH.db.priceAdjust and tonumber(ESH.db.priceAdjust[recipeID])
	if own then return own, true end
	return tonumber(ESH.db and ESH.db.priceDefault) or 0, false
end

function Pr.setPct(recipeID, n)
	ESH.db.priceAdjust[recipeID] = tonumber(n)
	ESH.refresh()
end

-- rounded: to the silver from 1 silver up, to the copper below it
function Pr.round(copper)
	if copper >= 100 then return floor(copper / 100 + 0.5) * 100 end
	return math.max(1, floor(copper + 0.5))
end

-- your price in copper, the raw mat cost, the percent, the parts; or nil, why, parts
function Pr.price(recipeID)
	local cost, why, parts = Pr.cost(recipeID)
	if not cost then return nil, why, parts end
	local pct = Pr.pct(recipeID)
	return Pr.round(cost * (1 + pct / 100)), cost, pct, parts
end

-- (0.77.0, the owner's ask) An enchant's raw mat cost and how many you can make now, in short, coloured: "45s, make 5"
-- (the answers box's Cast buttons, the whisper list's tooltips). The raw cost, not your price: it is what a cast costs you.
function Pr.costAndCount(recipeID)
	local cost = Pr.cost(recipeID)
	local n = ESH.Enchants.count(recipeID)
	return (cost and ("|cffffd100" .. Pr.money(cost) .. "|r") or "|cff999999no price|r") .. ", "
		.. (not n and "|cff999999make ?|r" or n > 0 and ("|cff40ff40make %d|r"):format(n) or "|cffff6060make 0|r")
end

-- (0.45.0, the owner's call) Settings' "Price modifier" tick (db.priceModifier): ticked, {price} in a line is the
-- mat cost with the cut (the enchant's own percent in its Price box, else the universal cut), as before 0.45.0; not
-- ticked, {price} is the raw scanned mat cost, and {diff} / {pct} say "the same as" / "0%" to match.
function Pr.modifierOn() return (ESH.db and ESH.db.priceModifier) and true or false end

-- (0.46.0) the price that goes right after an enchant's link (Settings' "Price after each enchant"): {price}'s
-- figure, so it follows Price modifier; nil when a material has no price (the link goes in alone)
function Pr.priceAfter(recipeID)
	local words = Pr.words(recipeID)
	return words and words.price or nil
end

-- the words for a line: { price, matcost, diff, pct, cut }, or nil and why
function Pr.words(recipeID)
	local price, cost, pct = Pr.price(recipeID)
	if price and not Pr.modifierOn() then price, pct = Pr.round(cost), 0 end
	if not price then
		local e = ESH.Enchants.get(recipeID)
		return nil, ("no price for %s: %s"):format(e and e.name or "that enchant", tostring(cost))
	end
	return { price = Pr.money(price), matcost = Pr.money(cost), diff = Pr.diffText(pct), pct = Pr.pctText(pct), cut = Pr.cutWords(cost),
		cutMoney = Pr.money(Pr.round(cost * (1 + Pr.cut() / 100))) }
end

-- true when w is one of the price words ({price}, {price2}, {matcost}, {cut} ...)
function Pr.isWord(w)
	local base = tostring(w or ""):lower():match("^(%a+)%d*$")
	return base ~= nil and Pr.WORDS[base] == true
end

-- (0.27.0) the universal cut: Settings' "Universal cut" box, the same number as /esh pricepct (db.priceDefault).
-- It prices every enchant without a percent of its own.
-- (0.29.0, the owner's call) {cut} (or [cut]) is the enchant's price at the universal cut, with the cut in brackets:
-- "20s (25% under AH mat cost)"; {cut1}, {cut2} ... for several enchants, as {price1}. (0.27.0 put in only "25%".)
function Pr.cut() return tonumber(ESH.db and ESH.db.priceDefault) or 0 end
function Pr.cutText() return Num(math.abs(Pr.cut())) .. "%" end

-- "25% under AH mat cost", "10% over AH mat cost", "at AH mat cost"
function Pr.cutNote(n)
	n = tonumber(n) or Pr.cut()
	if n < 0 then return Num(-n) .. "% under AH mat cost" end
	if n > 0 then return Num(n) .. "% over AH mat cost" end
	return "at AH mat cost"
end

-- what {cut} puts in for a raw mat cost (copper): "20s (25% under AH mat cost)"
function Pr.cutWords(cost)
	local n = Pr.cut()
	return ("%s (%s)"):format(Pr.money(Pr.round(cost * (1 + n / 100))), Pr.cutNote(n))
end

-- (0.44.0) a bare word for several enchants: each one's, ESH.LINK_SEP between, in the order of {enchant};
-- {diff} and {pct} once when they are the same for all; {cut} lists the prices, then the cut once:
-- "9s / 41c (25% under AH mat cost)".
local function ListWords(base, list)
	local parts, same = {}, true
	for i, words in ipairs(list) do
		parts[i] = base == "cut" and words.cutMoney or words[base]
		if parts[i] ~= parts[1] then same = false end
	end
	if base == "cut" then return ("%s (%s)"):format(table.concat(parts, ESH.LINK_SEP), Pr.cutNote()) end
	if same and (base == "diff" or base == "pct") then return parts[1] end
	return table.concat(parts, ESH.LINK_SEP)
end

-- A template with the price words filled in for the enchants ids (in the order of {enchant1} ...), or nil and why.
-- (0.44.0) bare: the enchants a word without a number stands for (ESH.bareIDs; default ids). One: its words;
-- several: each one's in turn (ListWords), so {enchant} for {price} reads "A / B for 9s / 41c".
function Pr.fillWords(template, ids, bare)
	ids = ids or {}
	bare = bare or ids
	local err
	-- [cut], [cut2] (any case) are {cut}, {cut2}
	template = template:gsub("%[([Cc][Uu][Tt])(%d*)%]", "{%1%2}")
	local out = template:gsub("{(%a+)(%d*)}", function(w, d)
		if err then return nil end
		local base = w:lower()
		if not Pr.WORDS[base] then return nil end
		local id
		if d ~= "" then
			id = ids[tonumber(d)]
			if not id then
				err = ("the line has {%s%s}, but there is no enchant %s in it"):format(w, d, d)
				return nil
			end
		elseif #bare == 1 then
			id = bare[1]
		elseif #bare == 0 then
			err = ("the line has {%s}, but no enchant to price"):format(w)
			return nil
		else
			local list = {}
			for i, b in ipairs(bare) do
				local words, why = Pr.words(b)
				if not words then err = why return nil end
				list[i] = words
			end
			return ListWords(base, list)
		end
		local words, why = Pr.words(id)
		if not words then err = why return nil end
		return words[base]
	end)
	if err then return nil, err end
	return out
end

-- the price line, as typed
function Pr.line()
	local t = ESH.db and ESH.db.priceLine
	if type(t) == "string" and t:match("%S") then return t end
	return Pr.DEFAULT_LINE
end

function Pr.setLine(text)
	text = ESH.trim(text)
	ESH.db.priceLine = text ~= "" and text or nil
	ESH.refresh()
end

-- true when the enchant's own buttons send the price line
function Pr.isOn(recipeID)
	return (ESH.db and type(ESH.db.priceOn) == "table" and recipeID ~= nil and ESH.db.priceOn[recipeID]) and true or false
end

function Pr.setOn(recipeID, on)
	ESH.db.priceOn[recipeID] = on and true or nil
	ESH.refresh()
end

-- the main window's Price button's tooltip
function Pr.tip(recipeID)
	local e = recipeID and ESH.Enchants.get(recipeID)
	if not e then return nil end
	local price, cost, pct = Pr.price(recipeID)
	local lines = {}
	if price then
		lines[#lines + 1] = ("%s: |cffffffff%s|r"):format(e.name, Pr.money(price))
		lines[#lines + 1] = ("Raw mat cost %s; your price is %s that (%s)."):format(Pr.money(cost), Pr.diffText(pct), Pr.pctText(pct))
	else
		lines[#lines + 1] = ("%s: no price yet. %s."):format(e.name, tostring(cost))
	end
	if Pr.isOn(recipeID) then lines[#lines + 1] = "|cff40ff40Its buttons send the price line.|r" end
	lines[#lines + 1] = "\nClick: the Price box (each material's price, your percent, the price line, and buttons to send it)."
	return table.concat(lines, "\n")
end

-------------------------------------------------------------------------------
-- The Price box
-------------------------------------------------------------------------------

local WIDTH, HEIGHT = 680, 400
local box = CreateFrame("Frame", "EnchSellerHelperPriceFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
box:SetSize(WIDTH, HEIGHT)
box:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
box:SetFrameStrata("DIALOG")
box:SetToplevel(true)
box:SetMovable(true)
box:EnableMouse(true)
box:RegisterForDrag("LeftButton")
box:SetClampedToScreen(true)
box:SetScript("OnDragStart", function(self) self:StartMoving() end)
box:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
box:Hide()
ESH.backdrop(box)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperPriceFrame") end
Pr.frame = box
-- (0.60.0, S11) everything but the title bar, so the window folds to it like the others
local body = CreateFrame("Frame", "EnchSellerHelperPriceFrameBody", box)
body:SetPoint("TOPLEFT")
body:SetPoint("BOTTOMRIGHT")
local ui = { mats = {} }
Pr.ui = ui

local function Small(parent, font)
	local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
	f:SetJustifyH("LEFT")
	f:SetWordWrap(false)
	return f
end

-- an edit box kept as typed (keep(text) on each key), its text put back from paint when it has no focus
local function Edit(name, width, keep)
	local edit = CreateFrame("EditBox", name, body, "InputBoxTemplate")
	edit:SetSize(width, 20)
	edit:SetAutoFocus(false)
	local before -- the text when you clicked into it: Escape puts it back
	edit:SetScript("OnTextChanged", function(self, userInput) if userInput and ESH.db then keep(self:GetText()) end end)
	edit:SetScript("OnEditFocusGained", function(self) before = self:GetText(); self.hint:Hide() end)
	edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	edit:SetScript("OnEscapePressed", function(self)
		self:SetText(before or "")
		self:ClearFocus()
	end)
	-- kept on Enter or a click elsewhere too (a pasted or set text has no key presses)
	edit:SetScript("OnEditFocusLost", function(self) if ESH.db then keep(self:GetText()) end; Pr.paint() end)
	local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("LEFT", 2, 0)
	edit.hint = hint
	return edit
end
local function Fill(edit, text)
	if not edit:HasFocus() and edit:GetText() ~= text then edit:SetText(text) end
	edit.hint:SetShown(edit:GetText() == "" and not edit:HasFocus())
end

do
	local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetPoint("RIGHT", box, "RIGHT", -58, 0) -- (0.60.0: clear of the - / +)
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	ui.title = title
	local close = CreateFrame("Button", "EnchSellerHelperPriceClose", box, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() box:Hide() end)
	ESH.collapsible(box, body, HEIGHT) -- (0.60.0, S11)

	ui.source = Small(body, "GameFontDisableSmall")
	ui.source:SetPoint("TOPLEFT", 14, -30)
	ui.source:SetPoint("RIGHT", box, "RIGHT", -14, 0)

	local h1 = Small(body, "GameFontNormalSmall")
	h1:SetPoint("TOPLEFT", 14, -50)
	h1:SetText("Materials")
	local h2 = Small(body, "GameFontNormalSmall")
	h2:SetPoint("TOPLEFT", 250, -50)
	h2:SetText("Price (each = for the enchant, and from where)")
	local h3 = Small(body, "GameFontNormalSmall")
	h3:SetPoint("TOPLEFT", 572, -50)
	h3:SetText("Your price")

	for i = 1, Pr.MAT_ROWS do
		local y = -66 - (i - 1) * 22
		local m = {}
		m.name = Small(body)
		m.name:SetPoint("TOPLEFT", 14, y - 4)
		m.name:SetWidth(232)
		m.value = Small(body)
		m.value:SetPoint("TOPLEFT", 250, y - 4)
		m.value:SetWidth(314)
		m.edit = Edit("EnchSellerHelperPriceMat" .. i, 86, function(text)
			local item = m.itemID
			if not item then return end
			local t = ESH.trim(text)
			if t == "" then
				ESH.db.matPrices[item] = nil
			else
				local c = Pr.parseMoney(t)
				if not c or c <= 0 then Pr.paint() return end
				ESH.db.matPrices[item] = c
			end
			ESH.refresh()
		end)
		m.edit:SetPoint("TOPLEFT", 576, y)
		m.edit.hint:SetText("market")
		ESH.tip(m.edit, "A price of your own for this material, used instead of the market's: 45c, 1s 20c, 2g (a bare number is copper). Empty: the market's price. Kept for every enchant that uses it.")
		ui.mats[i] = m
	end
	local y = -66 - Pr.MAT_ROWS * 22
	ui.noMats = Small(body)
	ui.noMats:SetPoint("TOPLEFT", 14, -70)
	ui.noMats:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.noMats:SetWordWrap(true)

	ui.cost = Small(body, "GameFontHighlight")
	ui.cost:SetPoint("TOPLEFT", 14, y - 6)
	ui.cost:SetPoint("RIGHT", box, "RIGHT", -14, 0)

	local pctLabel = Small(body)
	pctLabel:SetPoint("TOPLEFT", 14, y - 34)
	pctLabel:SetText("Your price:")
	ui.pct = Edit("EnchSellerHelperPricePct", 56, function(text)
		local id = Pr.id
		if not id then return end
		if ESH.trim(text) == "" then Pr.setPct(id, nil) return end
		local n = Pr.parsePct(text)
		if n then Pr.setPct(id, n) else Pr.paint() end
	end)
	ui.pct:SetPoint("TOPLEFT", 92, y - 29)
	ESH.tip(ui.pct, function()
		return ("This enchant's price, in percent over (+10) or under (-10) the raw mat cost. Empty: the universal cut in Settings, %s (/esh pricepct sets it too)."):format(Pr.pctText(ESH.db.priceDefault))
	end)
	ui.pctAfter = Small(body)
	ui.pctAfter:SetPoint("LEFT", ui.pct, "RIGHT", 8, 0)
	ui.pctAfter:SetPoint("RIGHT", box, "RIGHT", -14, 0)

	local lineLabel = Small(body)
	lineLabel:SetPoint("TOPLEFT", 14, y - 62)
	lineLabel:SetText("Price line:")
	ui.line = Edit("EnchSellerHelperPriceLine", 480, function(text) Pr.setLine(text) end)
	ui.line:SetPoint("TOPLEFT", 92, y - 57)
	ui.line:SetMaxLetters(ESH.MAX_CHAT)
	ui.line.hint:SetText("empty: " .. Pr.DEFAULT_LINE)
	ESH.tip(ui.line, "The price line, the same for every enchant. {enchant} is the link, {price} your price, {matcost} the raw mat cost, {diff} \"25% less than\" / \"10% more than\" / \"the same as\", {pct} \"-25%\". These work in any line too. Kept as you type.")
	local default = ESH.button(body, "Default", 70, "EnchSellerHelperPriceLineDefault")
	default:SetPoint("LEFT", ui.line, "RIGHT", 8, 0)
	default:SetScript("OnClick", function() ui.line:ClearFocus(); Pr.setLine(nil) end)
	ESH.tip(default, "Back to the starting line: " .. Pr.DEFAULT_LINE)

	ui.preview = Small(body)
	ui.preview:SetPoint("TOPLEFT", 14, y - 88)
	ui.preview:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.preview:SetWordWrap(true)

	local on = CreateFrame("CheckButton", "EnchSellerHelperPriceOn", body, "UICheckButtonTemplate")
	on:SetSize(22, 22)
	on:SetPoint("TOPLEFT", 10, y - 122)
	on:SetScript("OnClick", function(self) if Pr.id then Pr.setOn(Pr.id, self:GetChecked()) end end)
	ESH.tip(on, "Ticked: this enchant's own Say, Yell, Trade and Whisper in the main window, the whisper list and the macros send the price line (unless it has a message of its own, from Msg). Its price shows green.")
	ui.on = on
	local onText = Small(body)
	onText:SetPoint("LEFT", on, "RIGHT", 2, 0)
	onText:SetText("This enchant's own buttons and the macros send the price line")

	local closeB = ESH.button(body, "Close", 70, "EnchSellerHelperPriceCloseButton")
	closeB:SetPoint("BOTTOMRIGHT", -12, 12)
	closeB:SetScript("OnClick", function() box:Hide() end)
	ui.send = {}
	local prev
	for _, kind in ipairs({ "SAY", "YELL", "TRADE", "WHISPER" }) do
		local b = ESH.button(body, ESH.KINDS[kind], kind == "WHISPER" and 70 or 56, "EnchSellerHelperPrice" .. ESH.KINDS[kind])
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("BOTTOMLEFT", 12, 12) end
		if kind == "WHISPER" then
			b:SetScript("OnClick", function() if Pr.id then ESH.Whisper.toggleFor("price:" .. Pr.id) end end)
			ESH.tip(b, "Opens the whisper list with the price line: click a name to whisper it (a check marks who you whispered).")
		else
			b:SetScript("OnClick", function() if Pr.id then ESH.send("price:" .. Pr.id, kind) end end)
			ESH.tip(b, ("Sends the price line in %s now."):format(kind == "TRADE" and "Trade chat" or (kind == "SAY" and "/say" or "/yell")))
		end
		ui.send[kind] = b
		prev = b
	end
end

-- paints the box for Pr.id
function Pr.paint()
	if not (ESH.db and box:IsShown() and Pr.id) then return end
	local id = Pr.id
	local e = ESH.Enchants.get(id)
	if not e then box:Hide() return end
	ui.title:SetText("Price: " .. tostring(e.name))
	-- (0.43.0) the last AH scan, and where the other prices come from
	local df = Pr.flips()
	ui.source:SetText(ESH.Scan.summary() .. (df and " Then Disenchant Flips, then TSM." or " Then TSM (Disenchant Flips is not loaded).") .. " A price you type beside a material wins.")

	local price, cost, pct, parts = Pr.price(id)
	local why
	if not price then why, parts = cost, pct end
	parts = parts or {}
	ui.noMats:SetShown(#parts == 0)
	ui.noMats:SetText(#parts == 0 and ("|cffff6060" .. tostring(why) .. ".|r") or "")
	for i, m in ipairs(ui.mats) do
		local p = parts[i]
		m.itemID = p and p.itemID
		m.name:SetShown(p ~= nil)
		m.value:SetShown(p ~= nil)
		m.edit:SetShown(p ~= nil)
		if p then
			m.name:SetText(("%d x %s"):format(p.need, p.name))
			if p.each then
				local fresh = p.kind == "ah" and p.info and (p.info.age or 0) < ESH.Scan.FRESH_HOURS * 3600
				local color = (p.kind == "live" or p.kind == "yours" or fresh) and "" or "|cffffd100"
				m.value:SetText(("%s%s = %s|r  |cff999999%s|r"):format(color, Pr.money(p.each), Pr.money(p.sum), Pr.sourceText(p.kind, p.info)))
			else
				m.value:SetText("|cffff6060no price|r")
			end
			local own = ESH.db.matPrices[p.itemID]
			Fill(m.edit, own and Pr.money(own) or "")
		end
	end
	if #parts > Pr.MAT_ROWS then ui.mats[Pr.MAT_ROWS].name:SetText(("... and %d more"):format(#parts - Pr.MAT_ROWS + 1)) end

	local myPct, ownPct = Pr.pct(id)
	ui.cost:SetText(cost and price and ("Raw AH mat cost: |cffffffff%s|r"):format(Pr.money(cost)) or "Raw AH mat cost: |cffff6060not known|r")
	Fill(ui.pct, ownPct and Num(myPct) or "")
	ui.pct.hint:SetText(Pr.pctText(ESH.db.priceDefault))
	local typed = ESH.trim(ui.pct:GetText())
	local bad = typed ~= "" and not Pr.parsePct(typed)
	if bad then
		ui.pctAfter:SetText("|cffff6060a percent from -99 to 1000, like -25 or +10|r")
	elseif price then
		ui.pctAfter:SetText(("%%  = |cff40ff40%s|r, %s the mat cost%s"):format(Pr.money(price), Pr.diffText(myPct), ownPct and "" or " (the default)"))
	else
		ui.pctAfter:SetText(("%%  (%s the mat cost%s)"):format(Pr.diffText(myPct), ownPct and "" or ", the default"))
	end

	Fill(ui.line, ESH.db.priceLine or "")
	local out, lineWhy = ESH.buildMessage("price:" .. id, "SAY")
	if out then
		ui.preview:SetText(("Goes out as (%d/%d): |cffffffff%s|r"):format(#out, ESH.MAX_CHAT, out))
	else
		ui.preview:SetText("|cffff6060Will not send: " .. tostring(lineWhy) .. "|r")
	end
	for _, b in pairs(ui.send) do b:SetEnabled(out ~= nil) end
	ui.on:SetChecked(Pr.isOn(id))
end
table.insert(ESH.refreshers, Pr.paint)

-- opens the box for an enchant
function Pr.open(recipeID)
	if not (recipeID and ESH.Enchants.get(recipeID)) then return end
	if Pr.id ~= recipeID then
		for _, m in ipairs(ui.mats) do m.edit:ClearFocus() end
		ui.pct:ClearFocus()
		ui.pct:SetText("")
	end
	Pr.id = recipeID
	box:Show()
	ESH.syncCollapsed(box)
	Pr.paint()
end
function Pr.close() box:Hide() end
-- (0.69.0, S30) the Price button: a second click on the same enchant's closes the box; another enchant's switches it
function Pr.toggleFor(recipeID)
	if box:IsShown() and Pr.id == recipeID then Pr.close() else Pr.open(recipeID) end
end
function Pr.isOpen() return box:IsShown() and true or false end
box:SetScript("OnHide", function()
	for _, m in ipairs(ui.mats) do m.edit:ClearFocus() end
	ui.pct:ClearFocus()
	ui.line:ClearFocus()
end)

-- the scans move the prices: repaint what shows them now and then
do
	local ticker = CreateFrame("Frame")
	local nextAt = 0
	ticker:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		local t = GetTime()
		if t < nextAt then return end
		nextAt = t + Pr.REPAINT
		if box:IsShown() then Pr.paint() end
		if ESH.Window and ESH.Window.isShown() then ESH.Window.refresh() end
	end)
end

-- /esh price <name>: the Price box for the first enchant whose name has that text
function Pr.slash(rest)
	local want = ESH.trim(rest):lower()
	if want == "" then
		if Pr.id and ESH.Enchants.get(Pr.id) then Pr.open(Pr.id) return end
		ESH.print("/esh price <part of an enchant's name>: its Price box. Or click the price beside an enchant in the window.")
		return
	end
	local best
	for _, r in ipairs(ESH.Enchants.rows(true, want)) do
		if r.id then best = r.id break end
	end
	if not best then ESH.print("No enchant of yours has %q in its name.", rest) return end
	local price, cost, pct = Pr.price(best)
	local e = ESH.Enchants.get(best)
	if price then
		ESH.print("%s: %s (raw mat cost %s, %s).", e.name, Pr.money(price), Pr.money(cost), Pr.pctText(pct))
	else
		ESH.print("%s: no price yet, %s.", e.name, tostring(cost))
	end
	Pr.open(best)
end
