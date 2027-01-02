--[[
	Ench Seller Helper  -  the Restock window (0.74.0).

	The owner's ask (28 Dec 2026): "a restock window in enchant helper. I put how many of each I want to restock and
	when I open the AH it prices them out and does the buy step similar to how restocking works in Crafting Buddy
	but less heavy". Read as: a number of casts beside each enchant, the materials for that many kept in stock.

	* The list. Every enchant on your list with a Casts box (char.restock[recipeID] = casts). 3 beside Boots - Minor
	  Agility means "hold the materials for 3 of them".
	* The materials. Need = the sum over those enchants of casts x what one takes. Have = your bags and bank
	  (GetItemCount with the bank [doc; the bank part not seen in game]). Mail = bought here and not yet taken from
	  the mailbox (char.restockMail; it falls as the units reach your bags while the mailbox is open; Mail taken
	  clears it). To buy = Need - Have - Mail.
	* Prices. The AH mats scan (Scan.lua: one request for every material) runs by itself when this window is open at
	  the auction house, as it does for the main window, and gives each line its lowest listing.
	* Pay at most. A price typed in the line's box (db.restockCap[itemID]) or, with the box empty, the usual price
	  plus db.restockOverPct percent (25 to start with). The usual price: a price you typed in a Price box, else
	  TSM's DBMarket, else the scan's lowest. Nothing is bought over it.
	* Buying, as Crafting Buddy's shopping order does it (its Order.lua), cut down to stackable items:
	  - while the window is open at the auction house, the next line still short has its listings read (one
	    SendSearchQuery, or a refresh of what the client holds), and what a press would buy is worked out from them;
	  - a press of Buy (the button, or the key under Key Bindings > AddOns) sends one StartCommoditiesPurchase of the
	    units at or under the most, up to what is still short (90% of what is there when that is all of it: a
	    purchase is all or nothing [game]). Restricted calls run only inside the press [doc]; nothing is searched
	    inside it. The quote is confirmed only when its total is within units x the most, cancelled otherwise;
	  - one purchase per press, never by itself. After a failed purchase the house answers errors for about 0.3 s
	    [game]: the next press waits that out.
	* The gate. Every request waits for C_AuctionHouse.IsThrottledMessageSystemReady() and stands back while Item
	  Sniper scans (ItemSniper.IsScanning(), when it is loaded: sniping never gets slower) and while this addon's own
	  scan is out. A read of its own (not a press) also waits while the mouse is on the game's auction house window:
	  a search then can empty the list under it [game, Crafting Buddy 0.45.4].
	* Nothing here runs with the window closed, and nothing while paused.
	Not seen in game: all of it (built on the fake client, from Crafting Buddy's buying, which is).
]]

local ESH = _G.EnchSellerHelper
local R = {}
ESH.Restock = R

R.OVER_PCT = 25      -- percent over the usual price, to start with
R.PREP_FRESH = 20    -- listings read this long ago are still good for a press
R.READ_WAIT = 5      -- seconds to wait for the rows of a read
R.SKIP_FOR = 60      -- a line with nothing under its most is read again after this
R.FAIL_WAIT = 0.4    -- after a failed purchase [game: 0.3 s of errors]
R.HOLD = 6           -- nothing else of ours goes out this long after a purchase is sent, or until its answer
R.GIVE_UP = 10       -- a purchase with no answer is given up after this
R.MAX_PRICE = 1e11   -- a price of this or more is no price [game: minPrice can be the largest 64-bit number]
R.ENCH_ROWS, R.MAT_ROWS = 10, 10 -- (0.75.0: 8; the slot headings take rows too)
R.MAX_CASTS = 999

local AH = function() return _G.C_AuctionHouse end
local function Pr() return ESH.Pricing end

-------------------------------------------------------------------------------
-- What you want, and what it takes
-------------------------------------------------------------------------------

local function Wants()
	local c = ESH.char
	if not c then return {} end
	c.restock = type(c.restock) == "table" and c.restock or {}
	return c.restock
end
local function Mail()
	local c = ESH.char
	if not c then return {} end
	c.restockMail = type(c.restockMail) == "table" and c.restockMail or {}
	return c.restockMail
end
local function Caps()
	if not ESH.db then return {} end
	ESH.db.restockCap = type(ESH.db.restockCap) == "table" and ESH.db.restockCap or {}
	return ESH.db.restockCap
end

function R.casts(recipeID) return tonumber(Wants()[recipeID]) or 0 end
function R.setCasts(recipeID, n)
	n = math.floor(tonumber(n) or 0)
	if n > R.MAX_CASTS then n = R.MAX_CASTS end
	local was = R.casts(recipeID)
	Wants()[recipeID] = n > 0 and n or nil
	if was ~= R.casts(recipeID) then R.prep = nil; R.skip = {} end
end
function R.clear()
	if ESH.char then ESH.char.restock = {} end
	R.prep = nil
end

function R.overPct()
	local n = ESH.db and tonumber(ESH.db.restockOverPct)
	return (n and n >= 0) and n or R.OVER_PCT
end
function R.setOverPct(n)
	n = tonumber(n)
	if not (ESH.db and n and n >= 0 and n <= 1000) then return false end
	if n ~= R.overPct() then ESH.log("setting", "Restock: pay at most %s%% over the usual price (was %s%%)", tostring(n), tostring(R.overPct())) end
	ESH.db.restockOverPct = n
	R.prep, R.skip = nil, {}
	return true
end

-- what you hold of an item: bags and bank [doc: C_Item.GetItemCount(item, includeBank)]; bags only for the mail count
local function Count(itemID, bank)
	local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
	if not fn then return 0 end
	local ok, n = pcall(fn, itemID, bank and true or false)
	return ok and tonumber(n) or 0
end
function R.have(itemID) return Count(itemID, true) end

-- the usual price of a material: yours (a Price box), else TSM's DBMarket, else the lowest the scan saw
function R.usual(itemID)
	local own = ESH.db and ESH.db.matPrices and tonumber(ESH.db.matPrices[itemID])
	if own and own > 0 then return own, "yours" end
	local tsm = _G.TSM_API and _G.TSM_API.GetCustomPriceValue
	if tsm then
		local ok, v = pcall(tsm, "DBMarket", "i:" .. itemID)
		if ok and type(v) == "number" and v > 0 and v < R.MAX_PRICE then return v, "tsm" end
	end
	local low = ESH.Scan and ESH.Scan.price(itemID)
	if low and low < R.MAX_PRICE then return low, "ah" end
	return nil
end

-- the most a unit may cost: the line's own box, else the usual price and the percent. Copper, and whether it was typed
function R.cap(itemID)
	local own = tonumber(Caps()[itemID])
	if own and own > 0 then return own, true end
	local usual = R.usual(itemID)
	if not usual then return nil, false end
	return math.max(1, math.floor(usual * (100 + R.overPct()) / 100)), false
end
function R.setCap(itemID, copper)
	copper = tonumber(copper)
	Caps()[itemID] = (copper and copper > 0) and math.floor(copper) or nil
	R.prep, R.skip = nil, {}
end

R.STATUS = {
	enough = "|cff808080enough|r", mail = "|cff80c0ffin the mail|r", buy = "|cff00ff00buy|r",
	over = "|cffffd100listed over your most|r", none = "|cffff6060none listed|r", nocap = "|cffff8800type a most|r",
	unknown = "|cffaaaaaanot scanned yet|r", hand = "|cffff8800not stackable: by hand|r",
}

-- the lines: one per material of the enchants with a number, sorted by name
-- { id, name, need, have, mail, left, low, lowAge, cap, typed, status }
function R.lines()
	local need, order = {}, {}
	local have = {}
	for recipeID, casts in pairs(Wants()) do
		local e = ESH.Enchants and ESH.Enchants.get and ESH.Enchants.get(recipeID)
		casts = tonumber(casts) or 0
		if e and casts > 0 then
			for _, slot in ipairs(type(e.reagents) == "table" and e.reagents or {}) do
				local id = slot.items and slot.items[1]
				if type(id) == "number" then
					if not need[id] then
						need[id] = 0; order[#order + 1] = id
						local h = 0
						for _, item in ipairs(slot.items) do if type(item) == "number" then h = h + R.have(item) end end
						have[id] = h
					end
					need[id] = need[id] + casts * (tonumber(slot.need) or 1)
				end
			end
		end
	end
	local mail = Mail()
	local lines = {}
	for _, id in ipairs(order) do
		local l = { id = id, name = Pr().itemName(id), need = need[id], have = have[id], mail = tonumber(mail[id]) or 0 }
		l.left = math.max(0, l.need - l.have - l.mail)
		l.cap, l.typed = R.cap(id)
		local h = ESH.Scan and ESH.Scan.house()
		local rec = h and h.prices[id]
		if rec and (rec.n or 0) > 0 and (tonumber(rec.p) or 0) > 0 and rec.p < R.MAX_PRICE then
			l.low, l.lowN, l.lowAge = rec.p, rec.n, math.max(0, time() - (rec.t or 0))
		end
		if R.lowSeen and R.lowSeen[id] and GetTime() - R.lowSeen[id].at < 600 then -- (a read of ours is newer than the scan)
			l.low, l.lowN, l.lowAge = R.lowSeen[id].p, R.lowSeen[id].n, 0
			if not l.low then rec = { n = 0 } end
		end
		if l.left <= 0 then l.status = (l.mail > 0 and l.need > l.have) and "mail" or "enough"
		elseif R.notStackable and R.notStackable[id] then l.status = "hand"
		elseif not l.cap then l.status = "nocap"
		elseif l.low then l.status = l.low <= l.cap and "buy" or "over"
		elseif rec then l.status = "none"
		else l.status = "unknown" end
		lines[#lines + 1] = l
	end
	table.sort(lines, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
	return lines
end

-- what is left to buy and what it would cost at the lowest prices now: lines, units, copper (priced lines only)
function R.total()
	local n, units, cost = 0, 0, 0
	for _, l in ipairs(R.lines()) do
		if l.left > 0 then
			n, units = n + 1, units + l.left
			if l.low then cost = cost + l.left * l.low end
		end
	end
	return n, units, cost
end

-------------------------------------------------------------------------------
-- The gate
-------------------------------------------------------------------------------

R.WHY = {
	closed = "the auction house is not open", gate = "the auction house is busy", ours = "a purchase is on its way",
	itemsniper = "Item Sniper is scanning (stop its scan to restock)", scan = "the AH mats scan is running",
	hand = "your mouse is on the auction house window",
}
function R.why(w) return R.WHY[w] or tostring(w) end

local function MouseOnWindow()
	local root = _G.AuctionHouseFrame
	if not (type(root) == "table" and root.IsShown and root:IsShown()) then return false end
	local focus
	if GetMouseFoci then local t = GetMouseFoci(); focus = type(t) == "table" and t[1] or nil
	elseif GetMouseFocus then focus = GetMouseFocus() end
	local guard = 0
	while type(focus) == "table" and guard < 30 do
		if focus == root then return true end
		focus = focus.GetParent and focus:GetParent() or nil
		guard = guard + 1
	end
	return false
end

-- why not to send now, or nil. press: a click or key press of yours (your hand on the game's window does not count)
function R.busy(press)
	local ah = AH()
	if not (ESH.Scan and ESH.Scan.ahOpen and ah) then return "closed" end
	if R.hold and GetTime() < R.hold then return "ours" end
	if ah.IsThrottledMessageSystemReady and not ah.IsThrottledMessageSystemReady() then return "gate" end
	local IS = _G.ItemSniper
	if type(IS) == "table" and type(IS.IsScanning) == "function" then
		local ok, v = pcall(IS.IsScanning)
		if ok and v then return "itemsniper" end
	end
	if ESH.Scan.busy() then return "scan" end
	if not press and MouseOnWindow() then return "hand" end
	return nil
end

-------------------------------------------------------------------------------
-- Reading the next line's listings, and what a press would buy
-------------------------------------------------------------------------------

R.skip, R.searched, R.unanswered, R.lowSeen, R.notStackable = {}, {}, {}, {}, {}

local function ItemLevel(id)
	local h = ESH.Scan and ESH.Scan.house()
	local kept = h and h.levels[id]
	if kept then return kept end
	local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if info then
		local ok, name, _, _, level = pcall(info, id)
		if ok and name and level then return level end
	end
	return nil
end

-- stackable (a commodity)? The game's word for the key when it has one, else the stack size; unknown counts as yes
-- (every enchanting material stacks)
local function IsCommodity(id, key)
	local ah = AH()
	if ah.GetItemKeyInfo then
		local ok, info = pcall(ah.GetItemKeyInfo, key)
		if ok and type(info) == "table" and info.isCommodity ~= nil then return info.isCommodity and true or false end
	end
	local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if info then
		local ok, name, _, _, _, _, _, _, stack = pcall(info, id)
		if ok and name and tonumber(stack) then return tonumber(stack) > 1 end
	end
	return true
end

-- the next line to read for: short, with a most, listed at or under it as far as the scan knows, not passed over lately
function R.next(lines)
	for _, l in ipairs(lines or R.lines()) do
		if l.left > 0 and (l.status == "buy" or l.status == "unknown") and not (R.skip[l.id] and GetTime() - R.skip[l.id] < R.SKIP_FOR) then
			return l
		end
	end
	return nil
end

-- asks for the listings of a line's item (one request, only when the gate is free)
function R.read(line, press)
	if not line then return false end
	local why = R.busy(press)
	if why then R.waiting = why return false end
	R.waiting = nil
	local ah, id = AH(), line.id
	local level = ItemLevel(id)
	if not level then
		if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
		R.waiting = "the game is still loading " .. line.name
		return false
	end
	local key = ah.MakeItemKey(id, level)
	if not IsCommodity(id, key) then
		R.notStackable[id] = true
		return false
	end
	-- (as Crafting Buddy and Item Sniper do) a refresh only for what the client holds rows of; otherwise a search
	local held = R.searched[id] and not R.unanswered[id] and ah.HasSearchResults and ah.HasSearchResults(key)
	R.reading = { id = id, at = GetTime() }
	local sorts = { { sortOrder = (Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price) or 0, reverseSort = false } }
	local ok, err
	if held and ah.RefreshCommoditySearchResults then ok, err = pcall(ah.RefreshCommoditySearchResults, id)
	else ok, err = pcall(ah.SendSearchQuery, key, sorts, false) end
	if not ok then
		R.reading = nil
		R.skip[id] = GetTime()
		ESH.log("error", "Restock: the search for %s was refused: %s", line.name, tostring(err))
		return false
	end
	R.searched[id] = true
	return true
end

-- what a press would buy, from the rows just read: { id, name, qty, expect, maxTotal, cap, at }, or nil and why
function R.decide(line, rows)
	local cap, want = line.cap, line.left
	if not cap then return nil, "no most to go by" end
	local avail, priced = 0, {}
	for _, r in ipairs(rows) do
		local unit = tonumber(r.unitPrice)
		if unit and unit > 0 and unit <= cap then
			local n = (tonumber(r.quantity) or 0) - (tonumber(r.numOwnerItems) or 0) -- (your own units are skipped by the server [game])
			if n > 0 then avail = avail + n; priced[#priced + 1] = { unit = unit, n = n } end
		end
	end
	if avail <= 0 then return nil, "nothing listed at or under " .. Pr().money(cap) end
	table.sort(priced, function(a, b) return a.unit < b.unit end)
	local qty = want
	if avail < want * 1.1 then qty = math.max(1, math.min(want, math.floor(avail * 0.9))) end
	local money = GetMoney and GetMoney() or math.huge
	local got, total = 0, 0
	for _, p in ipairs(priced) do
		local take = math.min(qty - got, p.n, math.floor((money - total) / p.unit))
		if take <= 0 then break end
		got, total = got + take, total + take * p.unit
	end
	if got <= 0 then return nil, "not enough gold" end
	return { id = line.id, name = line.name, qty = got, expect = total, maxTotal = got * cap, cap = cap, at = GetTime() }
end

local function OnRows(itemID)
	local rd = R.reading
	if not rd then return end
	if itemID ~= nil and itemID ~= rd.id then return end
	local ah = AH()
	local n = ah.GetNumCommoditySearchResults and ah.GetNumCommoditySearchResults(rd.id) or 0
	if n == 0 and itemID ~= nil then return end -- (UPDATED names the item while its rows are still empty [game]: wait for RECEIVED)
	local rows = {}
	for i = 1, n do rows[#rows + 1] = ah.GetCommoditySearchResultInfo(rd.id, i) end
	R.reading = nil
	R.unanswered[rd.id] = nil
	local low, units = nil, 0
	for _, r in ipairs(rows) do
		local p = tonumber(r.unitPrice)
		if p and p > 0 and p < R.MAX_PRICE and (not low or p < low) then low = p end
		units = units + (tonumber(r.quantity) or 0)
	end
	R.lowSeen[rd.id] = { p = low, n = units, at = GetTime() }
	local line
	for _, l in ipairs(R.lines()) do if l.id == rd.id then line = l end end
	if not line or line.left <= 0 then R.prep = nil; ESH.refresh() return end
	local decision, why = R.decide(line, rows)
	R.prep, R.prepWhy = decision, why
	if not decision then R.skip[rd.id] = GetTime() end
	ESH.refresh()
end
ESH.on("COMMODITY_SEARCH_RESULTS_RECEIVED", function() OnRows(nil) end)
ESH.on("COMMODITY_SEARCH_RESULTS_UPDATED", function(itemID) OnRows(itemID) end)
ESH.on("COMMODITY_SEARCH_RESULTS_ADDED", function(itemID) OnRows(itemID) end)

-- a read with no answer: the next one is a fresh search; the line is passed over for a while
local function ReadTimedOut()
	local rd = R.reading
	R.reading = nil
	if not rd then return end
	R.unanswered[rd.id] = true
	R.skip[rd.id] = GetTime()
	ESH.log("scan", "Restock: no answer from the auction house for %s", Pr().itemName(rd.id))
	ESH.refresh()
end

-- keeps a decision ready while the window is open at the auction house
function R.step()
	if not (R.isOpen() and ESH.Scan and ESH.Scan.ahOpen) then return end
	if R.inflight then
		if GetTime() - R.inflight.at > R.GIVE_UP then
			ESH.print("Restock: no answer for the purchase of %d %s; look in your mail before buying it again.", R.inflight.qty, R.inflight.name)
			R.inflight, R.hold = nil, nil
			ESH.refresh()
		end
		return
	end
	if R.reading and GetTime() - R.reading.at > R.READ_WAIT then ReadTimedOut() end
	if R.reading then return end
	if R.prep and GetTime() - R.prep.at < R.PREP_FRESH then return end
	local had = R.prep ~= nil
	R.prep = nil
	local line = R.next()
	local was = R.waiting
	R.waiting = nil
	if line then R.read(line, false) end
	if had or was ~= R.waiting or R.reading then ESH.refresh() end
end

-------------------------------------------------------------------------------
-- The press, and the purchase
-------------------------------------------------------------------------------

-- Runs the restricted call at once from what was read; never searches for it inside the press.
function R.press()
	if ESH.paused then return false end
	if not R.isOpen() then return false end -- (asleep with the window closed: the key does nothing)
	if not (ESH.Scan and ESH.Scan.ahOpen) then ESH.print("Restock: open the auction house to buy.") return false end
	if R.inflight then ESH.print("Restock: a purchase is still on its way.") return false end
	local p = R.prep
	local fresh = p and GetTime() - p.at < R.PREP_FRESH
	if not fresh then
		if R.reading and GetTime() - R.reading.at <= R.READ_WAIT then
			ESH.print("Restock: still reading the listings of %s; press again in a moment.", Pr().itemName(R.reading.id))
			return false
		end
		local lines = R.lines()
		local line = R.next(lines)
		if not line then
			local short = false
			for _, l in ipairs(lines) do if l.left > 0 then short = true end end
			ESH.print(short and "Restock: nothing listed at or under what you pay at most right now." or "Restock: nothing left to buy.")
			return false
		end
		local sent = R.read(line, true)
		if sent then ESH.print("Restock: reading the listings of %s; press again in a moment.", line.name)
		elseif R.waiting then ESH.print("Restock: not now, %s.", R.why(R.waiting)) end
		ESH.refresh()
		return false
	end
	local why = R.busy(true)
	if why then ESH.print("Restock: not now, %s. Press again in a moment.", R.why(why)) return false end
	R.prep = nil
	R.inflight = { id = p.id, name = p.name, qty = p.qty, maxTotal = p.maxTotal, cap = p.cap, at = GetTime() }
	R.hold = GetTime() + R.HOLD
	local ok, err = pcall(AH().StartCommoditiesPurchase, p.id, p.qty)
	if not ok then
		R.inflight, R.hold = nil, nil
		ESH.print("Restock: the purchase was refused: %s", tostring(err))
		return false
	end
	ESH.log("gold", "asked for %d %s at up to %s each", p.qty, p.name, Pr().money(p.cap))
	ESH.refresh()
	return true
end

local function Failed(fmt, ...)
	R.inflight = nil
	R.hold = GetTime() + R.FAIL_WAIT
	ESH.print(fmt, ...)
	ESH.refresh()
end

function R.bought(id, qty, total)
	local f = R.inflight
	R.inflight, R.hold = nil, nil
	local mail = Mail()
	mail[id] = (tonumber(mail[id]) or 0) + qty
	if R.mailOpen then R.bagsAt[id] = R.bagsAt[id] or Count(id, false) end
	local name = f and f.name or Pr().itemName(id)
	local each = math.floor(total / math.max(1, qty) + 0.5)
	if ESH.db and ESH.db.restockSound ~= false and SOUNDKIT and SOUNDKIT.LOOT_WINDOW_COIN_SOUND then pcall(PlaySound, SOUNDKIT.LOOT_WINDOW_COIN_SOUND, "Master") end
	ESH.log("gold", "bought %d %s for %s (%s each) at the auction house", qty, name, Pr().money(total), Pr().money(each))
	ESH.print("Restock: bought %d %s for %s (%s each). It is in your mail.", qty, name, Pr().money(total), Pr().money(each))
	R.spent = (R.spent or 0) + total
	ESH.refresh()
end

ESH.on("COMMODITY_PRICE_UPDATED", function(_, totalPrice)
	local f = R.inflight
	if not f or f.quoted then return end
	f.quoted = true
	local total = tonumber(totalPrice)
	if total and total <= f.maxTotal then
		f.total = total
		AH().ConfirmCommoditiesPurchase(f.id, f.qty)
	else
		pcall(AH().CancelCommoditiesPurchase)
		Failed("Restock: not bought. %d %s would cost %s, over %s (%s each). The listings moved; press again.", f.qty, f.name,
			total and Pr().money(total) or "?", Pr().money(f.maxTotal), Pr().money(f.cap))
	end
end)
ESH.on("COMMODITY_PRICE_UNAVAILABLE", function()
	local f = R.inflight
	if not f then return end
	pcall(AH().CancelCommoditiesPurchase)
	Failed("Restock: not bought. The auction house has no price for %d %s now (sold out?). Press again.", f.qty, f.name)
end)
ESH.on("COMMODITY_PURCHASE_SUCCEEDED", function()
	local f = R.inflight
	if f and f.quoted then R.bought(f.id, f.qty, f.total or f.maxTotal) end
end)
ESH.on("COMMODITY_PURCHASE_FAILED", function()
	local f = R.inflight
	if not f then return end
	Failed("Restock: the purchase of %d %s failed (someone bought some of those units first). Press again.", f.qty, f.name)
end)
ESH.on("AUCTION_HOUSE_CLOSED", function()
	R.prep, R.reading, R.waiting = nil, nil, nil
	R.searched, R.unanswered, R.skip = {}, {}, {}
end)
ESH.on("AUCTION_HOUSE_SHOW", function() R.skip = {} end)

-- the key (Bindings.xml): one press, one purchase, only with the window open
function EnchSellerHelper_RestockBuy(keystate)
	if keystate == "up" then return end
	R.press()
end
BINDING_NAME_ENCHSELLERHELPER_RESTOCK_BUY = "Restock: buy the next material"

-------------------------------------------------------------------------------
-- Bought and in the mail: it falls as the units reach your bags while the mailbox is open
-------------------------------------------------------------------------------

R.mailOpen, R.bagsAt = false, {}
ESH.on("MAIL_SHOW", function()
	R.mailOpen, R.bagsAt = true, {}
	for id in pairs(Mail()) do R.bagsAt[id] = Count(id, false) end
end)
ESH.on("MAIL_CLOSED", function() R.mailOpen = false end)
ESH.on("BAG_UPDATE_DELAYED", function()
	if not R.mailOpen then return end
	local mail, changed = Mail(), false
	for id, n in pairs(mail) do
		local now = Count(id, false)
		local was = R.bagsAt[id] or now
		if now > was then
			local left = (tonumber(n) or 0) - (now - was)
			mail[id] = left > 0 and left or nil
			changed = true
		end
		R.bagsAt[id] = now
	end
	if changed then ESH.refresh() end
end)
function R.mailTaken()
	if ESH.char then ESH.char.restockMail = {} end
	R.prep = nil
	ESH.refresh()
end

-------------------------------------------------------------------------------
-- The window
-------------------------------------------------------------------------------

local WIDTH, ROW_H = 660, 20
local ENCH_Y = -76
local MAT_Y = ENCH_Y - R.ENCH_ROWS * ROW_H - 44
local HEIGHT = -MAT_Y + R.MAT_ROWS * ROW_H + 96
local box = CreateFrame("Frame", "EnchSellerHelperRestockFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
box:SetSize(WIDTH, HEIGHT)
box:SetPoint("CENTER", UIParent, "CENTER", -80, 20)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperRestockFrame") end
R.frame = box
local body = CreateFrame("Frame", "EnchSellerHelperRestockFrameBody", box)
body:SetPoint("TOPLEFT")
body:SetPoint("BOTTOMRIGHT")
local ui = { ench = {}, mats = {}, enchOffset = 0, matOffset = 0, find = "", only = false }
R.ui = ui
local painting = false
-- a box being typed in is left (and kept) before its row shows another enchant or material
local function Blur()
	for _, r in ipairs(ui.ench) do if r.casts and r.casts.HasFocus and r.casts:HasFocus() then r.casts:ClearFocus() end end
	for _, r in ipairs(ui.mats) do if r.cap and r.cap.HasFocus and r.cap:HasFocus() then r.cap:ClearFocus() end end
end

local function Text(parent, font, x, y, width)
	local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
	f:SetJustifyH("LEFT")
	f:SetWordWrap(false)
	if x then f:SetPoint("TOPLEFT", x, y) end
	if width then f:SetWidth(width) end
	return f
end
local function Edit(name, parent, width, tip)
	local e = CreateFrame("EditBox", name, parent, "InputBoxTemplate")
	e:SetSize(width, 18)
	e:SetAutoFocus(false)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus(); R.paint() end)
	if tip then ESH.tip(e, tip) end
	return e
end

-- the enchants the top list shows: every enchant on your list (Find narrows it), or only the ones with a number
function R.enchantRows()
	-- (0.75.0) under their slot headings, as the main window lists them, when Slot headings is ticked (a heading with
	-- nothing under it is left out); else one list. Sorted inside a heading, or over the whole list.
	local rows = ESH.Enchants and ESH.Enchants.rows and ESH.Enchants.rows(false, ui.find) or {}
	local groups, group = {}, nil
	local slots = R.slotsOn()
	for _, r in ipairs(rows) do
		if r.header then
			if slots or not group then group = { header = slots and r or nil, list = {} }; groups[#groups + 1] = group end
		elseif r.id and (not ui.only or R.casts(r.id) > 0) then
			if not group then group = { list = {} }; groups[#groups + 1] = group end
			group.list[#group.list + 1] = { id = r.id, e = r.e, at = #group.list + 1 }
		end
	end
	local sort, back = R.sort()
	local out, count = {}, 0
	for _, g in ipairs(groups) do
		if sort ~= "list" then
			for _, r in ipairs(g.list) do r.key = R.sortKey(sort, r.id) end
			table.sort(g.list, function(a, b)
				-- an enchant with no skill-up, or no price, is last either way round
				if (a.key == nil) ~= (b.key == nil) then return b.key == nil end
				if a.key and a.key ~= b.key then if back then return a.key > b.key end return a.key < b.key end
				return a.at < b.at
			end)
		end
		if #g.list > 0 then
			if g.header then out[#out + 1] = g.header end
			for _, r in ipairs(g.list) do out[#out + 1] = r; count = count + 1 end
		end
	end
	return out, count
end

-- (0.75.0, the owner's ask) Slot headings on or off, and the order: "list" (the main window's), "skill" (best
-- level-up first: orange, then yellow, then green; more points first) or "price" (the materials for one, cheapest
-- first). A second click on the same order turns it round.
R.SORTS = { "list", "skill", "price" }
function R.slotsOn() return not (ESH.db and ESH.db.restockSlots == false) end
function R.setSlots(on) if ESH.db then ESH.db.restockSlots = on and true or false end end
function R.sort()
	local v = ESH.db and ESH.db.restockSort
	if v ~= "skill" and v ~= "price" then v = "list" end
	return v, (ESH.db and ESH.db.restockSortBack) and true or false
end
function R.setSort(which)
	if not ESH.db then return end
	local now, back = R.sort()
	if which == now and which ~= "list" then ESH.db.restockSortBack = not back
	else ESH.db.restockSort, ESH.db.restockSortBack = which, false end
end
-- lower is first: the skill-up's colour and points, or the mat cost of one cast; nil when there is none
function R.sortKey(sort, id)
	if sort == "skill" then
		local d, ups = ESH.Enchants.skillUp(id)
		if not d then return nil end
		return d * 100 - math.min(99, tonumber(ups) or 1)
	end
	return (Pr().cost(id))
end

-- (0.94.0, the owner's ask) the enchants with a number that the rows on screen do not show, and where they are:
-- { { id, name, casts, where = "above" | "below" | "find" (Find leaves it out) } }, and their casts added up. Their
-- materials are bought like any other's.
function R.offscreen(rows)
	local at = {}
	for i, row in ipairs(rows or R.enchantRows()) do if row.id then at[row.id] = i end end
	local out, casts = {}, 0
	for id in pairs(Wants()) do
		local e, n = ESH.Enchants.get(id), R.casts(id)
		local i = at[id]
		local where = not i and "find" or i <= ui.enchOffset and "above" or i > ui.enchOffset + R.ENCH_ROWS and "below" or nil
		if e and n > 0 and where then
			out[#out + 1] = { id = id, name = (tostring(e.name):gsub("^Enchant ", "")), casts = n, where = where, at = i or math.huge }
			casts = casts + n
		end
	end
	table.sort(out, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.name < b.name end)
	return out, casts
end
function R.offscreenText(off, casts)
	if #off == 0 then return "" end
	local n = { above = 0, below = 0, find = 0 }
	for _, o in ipairs(off) do n[o.where] = n[o.where] + 1 end
	local parts = {}
	if n.above > 0 then parts[#parts + 1] = n.above .. " above" end
	if n.below > 0 then parts[#parts + 1] = n.below .. " below" end
	if n.find > 0 then parts[#parts + 1] = n.find .. " left out by Find" end
	return ("|cffff8000Not on screen: %d more enchant%s with casts, %d cast%s (%s)|r"):format(#off, #off == 1 and "" or "s", casts, casts == 1 and "" or "s", table.concat(parts, ", "))
end
-- the button beside that line: only the enchants with a number, Find emptied; when that is the list already, its next page
function R.showOffscreen()
	if ui.only and ui.find == "" then
		local last = math.max(0, #R.enchantRows() - R.ENCH_ROWS)
		ui.enchOffset = ui.enchOffset >= last and 0 or math.min(last, ui.enchOffset + R.ENCH_ROWS)
	else
		ui.only, ui.find, ui.enchOffset = true, "", 0
	end
	R.paint()
end

do
	local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Restock materials")
	local close = CreateFrame("Button", "EnchSellerHelperRestockClose", box, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() box:Hide() end)
	ESH.collapsible(box, body, HEIGHT)

	ui.summary = Text(body, nil, 14, -32)
	ui.summary:SetPoint("RIGHT", box, "RIGHT", -14, 0)

	-- the enchants
	local label = Text(body, "GameFontHighlightSmall", 14, -54)
	label:SetText("Find:")
	local find = Edit("EnchSellerHelperRestockFind", body, 110, "Only enchants whose name has this text: boots, agility, minor ...")
	find:SetPoint("TOPLEFT", 50, -50)
	find:SetScript("OnTextChanged", function(self) if painting then return end ui.find = self:GetText() or ""; ui.enchOffset = 0; R.paint() end)
	find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	ui.findEdit = find
	local only = CreateFrame("CheckButton", "EnchSellerHelperRestockOnly", body, "UICheckButtonTemplate")
	only:SetSize(22, 22)
	only:SetPoint("TOPLEFT", 172, -48)
	only:SetScript("OnClick", function(self) Blur(); ui.only = self:GetChecked() and true or false; ui.enchOffset = 0; R.paint() end)
	ESH.tip(only, "Show only the enchants that have a number of casts.")
	Text(body, "GameFontHighlightSmall", 196, -54):SetText("Only with a number")
	ui.only_check = only
	-- (0.75.0) Slot headings, and the order
	local slots = CreateFrame("CheckButton", "EnchSellerHelperRestockSlots", body, "UICheckButtonTemplate")
	slots:SetSize(22, 22)
	slots:SetPoint("TOPLEFT", 306, -48)
	slots:SetScript("OnClick", function(self) Blur(); R.setSlots(self:GetChecked()); ui.enchOffset = 0; R.paint() end)
	ESH.tip(slots, "Ticked: the enchants sit under their slot headings (Boots, Bracer ...), as in the main window, and an order sorts inside each heading. Unticked: one list, each name with its slot, sorted over all of it.")
	Text(body, "GameFontHighlightSmall", 330, -54):SetText("Slot headings")
	ui.slots_check = slots
	Text(body, "GameFontHighlightSmall", 420, -54):SetText("Sort:")
	ui.sortButtons = {}
	local sx = 452
	for _, def in ipairs({ { "list", "List", 44, "The main window's order: lowest rank to highest." },
		{ "skill", "Level up", 68, "Best level-up first: orange, then yellow, then green, more skill points first; enchants that give no skill last. Click again to turn it round." },
		{ "price", "Price", 50, "By the materials for one cast, cheapest first; enchants with no price last. Click again for dearest first." } }) do
		local b = ESH.button(body, def[2], def[3], "EnchSellerHelperRestockSort_" .. def[1])
		b:SetPoint("TOPLEFT", sx, -49)
		sx = sx + def[3] + 4
		b:SetScript("OnClick", function() Blur(); R.setSort(def[1]); ui.enchOffset = 0; R.paint() end)
		ESH.tip(b, def[4])
		b.label = def[2]
		ui.sortButtons[def[1]] = b
	end
	local heads = { { "Enchant, [you can cast now], classes (the wheel scrolls)", 14, 420 }, { "Casts", 444, 56 }, { "Mats for one", 506, 74 } }
	local hs = {}
	for i, c in ipairs(heads) do hs[i] = Text(body, "GameFontNormalSmall", c[2], ENCH_Y + 2, c[3]); hs[i]:SetText(c[1]) end
	-- (0.95.0, S34) show and hide columns. Mats for one leaves its room empty: the count of the list stands over it
	local enchColumns = select(2, ...).Columns.New({ id = "restock", name = "Restock: enchants", win = body, x = 2, y = ENCH_Y + 2, cols = {
		{ key = "name", label = "Enchant", x = 32, w = 400 }, { key = "casts", label = "Casts", x = 440, w = 50 }, { key = "cost", label = "Mats for one", x = 498, w = 140, fixed = true } } })
	enchColumns:Head({ name = hs[1], casts = hs[2], cost = hs[3] })
	ui.enchCount = Text(body, "GameFontDisableSmall", 580, ENCH_Y + 2, 70)
	local area = CreateFrame("Frame", "EnchSellerHelperRestockEnchants", body)
	area:SetPoint("TOPLEFT", 8, ENCH_Y - 14)
	area:SetSize(WIDTH - 16, R.ENCH_ROWS * ROW_H)
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, delta)
		Blur()
		ui.enchOffset = math.max(0, math.min(math.max(0, #R.enchantRows() - R.ENCH_ROWS), ui.enchOffset - delta * 3))
		R.paint()
	end)
	ui.enchArea = area
	for i = 1, R.ENCH_ROWS do
		local y = -(i - 1) * ROW_H
		local r = {}
		-- (0.75.0, the owner's ask) as the main window shows an enchant: the skill-up arrow, the name without its
		-- slot, [how many you can cast now], the classes it is useful for
		r.skill = ESH.makeSkill(area)
		r.skill:SetPoint("TOPLEFT", 2, y - 2)
		r.name = Text(area, "GameFontHighlight", 32, y - 2, 400)
		r.header = Text(area, "GameFontNormal", 6, y - 2, 300)
		r.casts = Edit("EnchSellerHelperRestockCasts" .. i, area, 40, "How many of this enchant you want to hold the materials for. 0 or empty: none. The materials list below adds them up.")
		r.casts:SetPoint("TOPLEFT", 440, y)
		r.casts:SetMaxLetters(3)
		-- kept as it is typed, and again at Enter or when the box is left (a paste, or text set without typing)
		local function Keep(self)
			if painting or not r.id then return false end
			local n = tonumber(ESH.trim(self:GetText())) or 0
			if n == R.casts(r.id) then return false end
			R.setCasts(r.id, n)
			return true
		end
		r.casts:SetScript("OnTextChanged", function(self, user) if user and Keep(self) then R.paint(true) end end)
		r.casts:SetScript("OnEnterPressed", function(self) Keep(self); self:ClearFocus() end)
		r.casts:SetScript("OnEditFocusLost", function(self) if painting then return end Keep(self); R.paint() end)
		r.cost = Text(area, nil, 498, y - 3, 140)
		enchColumns:Row({ name = r.name, casts = r.casts, cost = r.cost })
		ui.ench[i] = r
	end
	ui.enchEmpty = Text(body, nil, 14, ENCH_Y - 18)
	ui.enchEmpty:SetPoint("RIGHT", box, "RIGHT", -14, 0)

	-- (0.94.0) casts on enchants the list does not show right now: how many, where, and a button to see them
	ui.off = Text(body, nil, 14, ENCH_Y - 14 - R.ENCH_ROWS * ROW_H - 7, 520)
	local offB = ESH.button(body, "Show them", 84, "EnchSellerHelperRestockShowThem")
	offB:SetPoint("TOPRIGHT", box, "TOPRIGHT", -14, ENCH_Y - 14 - R.ENCH_ROWS * ROW_H - 3)
	offB:SetScript("OnClick", function() Blur(); R.showOffscreen() end)
	offB:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Enchants with casts that are not on screen. Their materials are in the list below and are bought too. Click: lists only the enchants that have a number (untick Only with a number for all of them); when they are more than fit, each click shows the next ones.", 1, 1, 1, 1, true)
		local off = R.offscreen()
		for i, o in ipairs(off) do
			if i > 20 then GameTooltip:AddLine(("and %d more"):format(#off - 20)) break end
			GameTooltip:AddLine(("%d x %s"):format(o.casts, o.name), 1, 0.5, 0)
		end
		GameTooltip:Show()
	end)
	offB:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ui.offButton = offB

	-- the materials
	local mheads = { { "Material", 14 }, { "Need", 200 }, { "Have", 244 }, { "Mail", 288 }, { "To buy", 330 }, { "Lowest", 384 }, { "Pay at most", 450 }, { "", 540 } }
	local mcols = { { key = "name", label = "Material", x = 6, w = 184 }, { key = "need", label = "Need", x = 192, w = 40 }, { key = "have", label = "Have", x = 236, w = 40 },
		{ key = "mail", label = "Mail", x = 280, w = 40 }, { key = "left", label = "To buy", x = 322, w = 50 }, { key = "low", label = "Lowest", x = 376, w = 62 },
		{ key = "cap", label = "Pay at most", x = 446, w = 78 }, { key = "status", label = "Status", x = 532, w = 116 } }
	local mhs = {}
	for i, c in ipairs(mheads) do
		local h = Text(body, "GameFontNormalSmall", c[2], MAT_Y + 2, mcols[i].key == "name" and 180 or mcols[i].w)
		h:SetText(c[1])
		mhs[mcols[i].key] = h
	end
	local matColumns = select(2, ...).Columns.New({ id = "restockMats", name = "Restock: materials", win = body, x = 2, y = MAT_Y + 2, cols = mcols })
	matColumns:Head(mhs)
	local marea = CreateFrame("Frame", "EnchSellerHelperRestockMaterials", body)
	marea:SetPoint("TOPLEFT", 8, MAT_Y - 14)
	marea:SetSize(WIDTH - 16, R.MAT_ROWS * ROW_H)
	marea:EnableMouseWheel(true)
	marea:SetScript("OnMouseWheel", function(_, delta)
		Blur()
		ui.matOffset = math.max(0, math.min(math.max(0, #(ui.lines or {}) - R.MAT_ROWS), ui.matOffset - delta * 3))
		R.paint()
	end)
	ui.matArea = marea
	for i = 1, R.MAT_ROWS do
		local y = -(i - 1) * ROW_H
		local r = {}
		r.name = Text(marea, nil, 6, y - 3, 184)
		r.need = Text(marea, nil, 192, y - 3, 40)
		r.have = Text(marea, nil, 236, y - 3, 40)
		r.mail = Text(marea, nil, 280, y - 3, 40)
		r.left = Text(marea, nil, 322, y - 3, 50)
		r.low = Text(marea, nil, 376, y - 3, 62)
		r.cap = Edit("EnchSellerHelperRestockCap" .. i, marea, 72, "The most you pay for one, as 3s 50c (or 350). Empty: the usual price plus the percent at the bottom of this window (grey). Nothing is bought over it.")
		r.cap:SetPoint("TOPLEFT", 446, y)
		local function Keep(self)
			if painting or not r.id then return end
			local text = ESH.trim(self:GetText())
			local shown = r.shown or ""
			if text == shown then return end
			if text == "" then R.setCap(r.id, nil)
			else
				local copper = Pr().parseMoney(text)
				if copper and copper > 0 then
					ESH.log("setting", "Restock: pay at most %s for %s", Pr().money(copper), Pr().itemName(r.id))
					R.setCap(r.id, copper)
				end
			end
			R.paint()
		end
		r.cap:SetScript("OnEnterPressed", function(self) Keep(self); self:ClearFocus() end)
		r.cap:SetScript("OnEditFocusLost", Keep)
		r.status = Text(marea, nil, 532, y - 3, 116)
		matColumns:Row(r)
		ui.mats[i] = r
	end
	ui.matEmpty = Text(body, nil, 14, MAT_Y - 18)
	ui.matEmpty:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.matEmpty:SetWordWrap(true)

	-- the bottom: the percent, the total, what a press would do, the buttons
	local by = MAT_Y - 14 - R.MAT_ROWS * ROW_H
	Text(body, nil, 14, by - 10):SetText("With no most typed, pay at most")
	local pct = Edit("EnchSellerHelperRestockPct", body, 36, "With no price typed in a line's Pay at most box: how far over the usual price a unit may cost, in percent. 25: up to a quarter over it. The usual price is a price you typed in a Price box, else TSM's market price, else the lowest listing at the last scan.")
	pct:SetPoint("TOPLEFT", 196, by - 6)
	pct:SetMaxLetters(4)
	local function KeepPct(self)
		if painting then return end
		local n = tonumber((ESH.trim(self:GetText()):gsub("%%", "")))
		if n then R.setOverPct(n) end
		R.paint()
	end
	pct:SetScript("OnEnterPressed", function(self) KeepPct(self); self:ClearFocus() end)
	pct:SetScript("OnEditFocusLost", KeepPct)
	ui.pct = pct
	Text(body, nil, 238, by - 10):SetText("% over the usual price")
	ui.total = Text(body, "GameFontHighlight", 384, by - 10)
	ui.total:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.next = Text(body, "GameFontHighlight", 14, by - 32)
	ui.next:SetPoint("RIGHT", box, "RIGHT", -14, 0)

	local buy = ESH.button(body, "Buy", 110, "EnchSellerHelperRestockBuy")
	buy:SetPoint("BOTTOMLEFT", 12, 12)
	buy:SetScript("OnClick", function() R.press() end)
	ESH.tip(buy, "Buys the next material still short: one purchase per click, the units listed at or under what you pay at most, up to what is still to buy. The line above says what the click would buy. Needs the auction house open. A key can do the same: Key Bindings > AddOns > Ench Seller Helper.")
	ui.buy = buy
	local scan = ESH.button(body, "Scan now", 84, "EnchSellerHelperRestockScan")
	scan:SetPoint("LEFT", buy, "RIGHT", 8, 0)
	scan:SetScript("OnClick", function()
		R.skip, R.lowSeen = {}, {}
		local ok, why = ESH.Scan.start()
		if not ok and why then ESH.print("AH scan: %s.", why) end
	end)
	ESH.tip(scan, "Reads the lowest price of every material again (the AH mats scan: one request). It runs by itself when this window is open at the auction house and the last scan is over 10 minutes old.")
	ui.scan = scan
	local taken = ESH.button(body, "Mail taken", 84, "EnchSellerHelperRestockMailTaken")
	taken:SetPoint("LEFT", scan, "RIGHT", 8, 0)
	taken:SetScript("OnClick", function() R.mailTaken() end)
	ESH.tip(taken, "Empties the Mail column: what was bought here and not yet seen arriving in your bags. It empties by itself as you take the mail; use this when it is wrong.")
	ui.taken = taken
	local clear = ESH.button(body, "Clear casts", 90, "EnchSellerHelperRestockClear")
	clear:SetPoint("LEFT", taken, "RIGHT", 8, 0)
	clear:SetScript("OnClick", function() R.clear(); R.paint() end)
	ESH.tip(clear, "Takes the number off every enchant, so nothing is left to restock.")
	local closeB = ESH.button(body, "Close", 70, "EnchSellerHelperRestockCloseButton")
	closeB:SetPoint("BOTTOMRIGHT", -12, 12)
	closeB:SetScript("OnClick", function() box:Hide() end)
end

-- the line over the buttons: what a press would do now
function R.nextText(lines)
	if not (ESH.Scan and ESH.Scan.ahOpen) then return "Open the auction house: the prices are read and Buy works there." end
	local f = R.inflight
	if f then return ("|cffffd100Buying %d %s ...|r"):format(f.qty, f.name) end
	local p = R.prep
	if p and GetTime() - p.at < R.PREP_FRESH then
		return ("|cff00ff00Buy:|r %d %s for about %s (%s each at most)."):format(p.qty, p.name, Pr().money(p.expect), Pr().money(p.cap))
	end
	if R.reading then return ("Reading the listings of %s ..."):format(Pr().itemName(R.reading.id)) end
	local short = false
	for _, l in ipairs(lines) do if l.left > 0 then short = true end end
	if not short then return #lines > 0 and "Nothing left to buy." or "" end
	if not R.next(lines) then return "Nothing listed at or under what you pay at most right now." end
	if R.waiting then return ("Waiting: %s."):format(R.why(R.waiting)) end
	return "Reading the next material ..."
end

-- keepFocus: a Casts box is being typed in; its text is left as it is
function R.paint(keepFocus)
	if not (ESH.db and box:IsShown()) then return end
	painting = true
	ui.summary:SetText(ESH.Scan.summary())
	if ui.findEdit:GetText() ~= ui.find then ui.findEdit:SetText(ui.find) end
	ui.only_check:SetChecked(ui.only)
	ui.slots_check:SetChecked(R.slotsOn())
	local sortNow, sortBack = R.sort()
	for which, b in pairs(ui.sortButtons) do
		b:SetText(which == sortNow and ("|cff00ff00" .. b.label .. (which ~= "list" and (sortBack and " ^" or " v") or "") .. "|r") or b.label)
	end

	local rows, shown = R.enchantRows()
	ui.enchOffset = math.max(0, math.min(ui.enchOffset, math.max(0, #rows - R.ENCH_ROWS)))
	for i, r in ipairs(ui.ench) do
		local row = rows[i + ui.enchOffset]
		local id = row and row.id or nil
		if id ~= r.id and r.casts.HasFocus and r.casts:HasFocus() then r.casts:ClearFocus() end -- (its number is kept already)
		r.id = id
		for _, f in pairs(r) do if type(f) == "table" and f.SetShown then f:SetShown(id ~= nil) end end
		r.header:SetShown(row ~= nil and row.header ~= nil)
		r.header:SetText(row and row.header or "")
		if not id then r.skill:Hide() end
		if id then
			local n = R.casts(row.id)
			-- under a slot heading the name goes without its slot; in one list it keeps it ("Bracer - Minor Health")
			local short = R.slotsOn() and ESH.Window and ESH.Window.shortName and ESH.Window.shortName(row.e) or (tostring(row.e.name):gsub("^Enchant ", ""))
			r.name:SetText(short .. ESH.countText(row.id) .. (ESH.Classes and ESH.Classes.codesAfter and ESH.Classes.codesAfter(row.id) or ""))
			ESH.paintSkill(r.skill, row.id)
			local want = n > 0 and tostring(n) or ""
			if not (keepFocus and r.casts.HasFocus and r.casts:HasFocus()) and r.casts:GetText() ~= want then r.casts:SetText(want) end
			local cost = Pr().cost(row.id)
			r.cost:SetText(cost and Pr().money(cost) or "|cff808080no price|r")
		end
	end
	local off, offCasts = R.offscreen(rows)
	ui.off:SetText(R.offscreenText(off, offCasts))
	ui.offButton:SetShown(#off > 0)
	ui.offButton:SetText(ui.only and ui.find == "" and "Next ones" or "Show them")
	local _, all = ESH.Enchants.rows(false, "")
	ui.enchCount:SetText(#rows > R.ENCH_ROWS and ("%d-%d of %d"):format(ui.enchOffset + 1, math.min(#rows, ui.enchOffset + R.ENCH_ROWS), #rows) or "")
	ui.enchEmpty:SetText(shown == 0 and ((all or 0) == 0 and "No enchants known yet: open your Enchanting window once." or (ui.only and "No enchant has a number yet: untick Only with a number and type one." or "No enchant has that in its name.")) or "")

	local lines = R.lines()
	ui.lines = lines
	ui.matOffset = math.max(0, math.min(ui.matOffset, math.max(0, #lines - R.MAT_ROWS)))
	for i, r in ipairs(ui.mats) do
		local l = lines[i + ui.matOffset]
		local id = l and l.id or nil
		if id ~= r.id and r.cap.HasFocus and r.cap:HasFocus() then r.cap:ClearFocus() end
		r.id = id
		for _, f in pairs(r) do if type(f) == "table" and f.SetShown then f:SetShown(l ~= nil) end end
		if l then
			r.name:SetText(l.name)
			r.need:SetText(tostring(l.need))
			r.have:SetText(tostring(l.have))
			r.mail:SetText(l.mail > 0 and tostring(l.mail) or "")
			r.left:SetText(l.left > 0 and ("|cffffffff%d|r"):format(l.left) or "|cff8080800|r")
			r.low:SetText(l.low and Pr().money(l.low) or "")
			r.shown = l.cap and Pr().money(l.cap) or ""
			if not (r.cap.HasFocus and r.cap:HasFocus()) then
				r.cap:SetText(r.shown)
				if r.cap.SetTextColor then if l.typed then r.cap:SetTextColor(1, 1, 1) else r.cap:SetTextColor(0.6, 0.6, 0.6) end end
			end
			r.status:SetText(R.STATUS[l.status] or "")
		end
	end
	ui.matEmpty:SetText(#lines == 0 and "Type a number of casts beside an enchant above: the materials for that many are listed here, with what you hold and what is left to buy." or "")

	if not (ui.pct.HasFocus and ui.pct:HasFocus()) then ui.pct:SetText(tostring(R.overPct())) end
	local n, units, cost = R.total()
	ui.total:SetText(n > 0 and ("To buy: %d unit%s of %d material%s, about %s"):format(units, units == 1 and "" or "s", n, n == 1 and "" or "s", Pr().money(cost)) or "")
	ui.next:SetText(R.nextText(lines))
	ui.buy:SetEnabled(ESH.Scan.ahOpen and not R.inflight and true or false)
	ui.scan:SetEnabled(ESH.Scan.ahOpen and not ESH.Scan.busy() and true or false)
	local anyMail = false
	for _ in pairs(Mail()) do anyMail = true end
	ui.taken:SetEnabled(anyMail)
	painting = false
end
table.insert(ESH.refreshers, R.paint)

function R.open() box:Show(); ESH.syncCollapsed(box); R.paint() end
function R.close() box:Hide() end
function R.toggle() if box:IsShown() then box:Hide() else R.open() end end
function R.isOpen() return box:IsShown() and true or false end

-- four times a second while the window is open: keep a decision ready; the ages on it move
do
	local ticker = CreateFrame("Frame")
	local nextAt, paintAt = 0, 0
	ticker:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (S13: Pause.lua)
		local t = GetTime()
		if t < nextAt then return end
		nextAt = t + 0.25
		if not (ESH.db and box:IsShown()) then return end
		R.step()
		if t >= paintAt then paintAt = t + 5; R.paint(true) end
	end)
end

-- /esh restock [clear | mail]
function R.slash(rest)
	local a = (rest or ""):lower():match("^%s*(%S*)")
	if a == "clear" then R.clear(); ESH.print("Restock: every number of casts is off.")
	elseif a == "mail" then R.mailTaken(); ESH.print("Restock: the Mail column is empty.")
	elseif a == "" then R.toggle() return
	else ESH.print("/esh restock  (opens or closes the window)  |  /esh restock clear  |  /esh restock mail") return end
	R.paint()
end
