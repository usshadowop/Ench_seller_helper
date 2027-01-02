--[[
	Ench Seller Helper  -  the auction house scan of your materials (0.43.0).

	The owner's ask: while the addon's window is open at the auction house, pull in the prices of every material the
	known enchants take, so each enchant can be priced (Disenchant Flips reads only dusts, essences and shards, so
	vials, orbs and the rest had no price), and show when the last scan ran and which prices are in use.
	"It doesn't have to be super fast or crazy, just a quick scan."

	* What is asked: every item in a reagent slot of any recipe on this character's list (Scan.mats), as one
	  C_AuctionHouse.SearchForItemKeys batch: up to 100 item keys for one throttle slot [doc]. More than 100: one
	  more batch per 100, each when the gate is open again. Not restricted, so it can go from a timer.
	* When: the auction house is open (AUCTION_HOUSE_SHOW .. AUCTION_HOUSE_CLOSED) and the main window is shown,
	  and the last scan of this house is older than Scan.AUTO_MINUTES, once per visit. The AH mats window's Scan now
	  asks again at once. One request per scan: no background reading, nothing that keeps the gate shut for long.
	* Item keys: Forever files commodities under a key with the item's level (Wool Cloth 15) [game, wow_addon_notes
	  quick start, section 5]; the key from the ID alone is a different, empty key. So the key is built with
	  GetItemInfo's item level, and the level the answer carries is kept (db.ahScan[house].levels) for next time.
	  An item the client has not loaded yet is asked for (RequestLoadItemDataByID) and waited for up to
	  Scan.LOAD_WAIT seconds; still unknown, it is left out of that scan.
	* The answer: AUCTION_HOUSE_BROWSE_RESULTS_UPDATED / _ADDED, read with GetBrowseResults(): minPrice (the lowest
	  unit price) and totalQuantity for each key [doc]. A material asked for and not in a full answer
	  (HasFullBrowseResults) is "none listed". A row with no quantity is not taken (another author saw the first
	  answer carry zero quantities [unverified]). Browse answers the player asked for (Blizzard's search box) that
	  happen to hold one of the materials are taken too: free.
	  Blizzard's Browse tab shows any browse answer [source: Blizzard_AuctionHouseBrowseResultsFrame.lua, forever
	  branch], so the materials show up there after a scan.
	* Kept: db.ahScan[realm-faction] = { at, asked, found, prices = { [itemID] = { p, n, t } }, levels }. Prices are
	  per house (realm and faction); the neutral houses are not told apart.
	* Used by Pricing.matPrice right after a price you typed: a scan up to Scan.FRESH_HOURS old first, older ones
	  only when Disenchant Flips has nothing (see Pricing.lua).
	* The AH mats window (Scan.open, /esh mats, the main window's AH mats button): when the last scan ran, what it
	  is doing now, and each material's price, where it comes from and how many of your recipes use it.
]]

local ESH = _G.EnchSellerHelper
local S = {}
ESH.Scan = S

S.AUTO_MINUTES = 10  -- an open window at the auction house scans by itself when the last scan is older than this
S.FRESH_HOURS = 24   -- a scan younger than this is used before Disenchant Flips' prices
S.LOAD_WAIT = 3      -- seconds to wait for item data the client does not have yet
S.ANSWER_WAIT = 10   -- seconds to wait for an answer before giving up on a scan
S.BATCH = 100        -- item keys in one SearchForItemKeys [doc: up to 100 per throttle slot]
S.ROW_H = 18  -- (0.57.0) the AH mats window grows to show every material: no scrolling
S.MIN_ROWS = 5

S.ahOpen = false
S.state = "idle"     -- "idle", "loading", "waiting" (for the gate), "asked"
S.note = nil         -- the last thing that went wrong, for the window

local AH = function() return _G.C_AuctionHouse end

-------------------------------------------------------------------------------
-- What to scan
-------------------------------------------------------------------------------

-- every material of every recipe on this character's list: { itemID = number of recipes using it }, sorted IDs
function S.mats()
	local uses, ids = {}, {}
	for _, e in pairs(ESH.char and ESH.char.enchants or {}) do
		for _, slot in ipairs(type(e.reagents) == "table" and e.reagents or {}) do
			for _, item in ipairs(slot.items or {}) do
				if type(item) == "number" then
					if not uses[item] then ids[#ids + 1] = item end
					uses[item] = (uses[item] or 0) + 1
				end
			end
		end
	end
	table.sort(ids)
	return ids, uses
end

-- this auction house's key in db.ahScan: realm and faction
function S.houseKey()
	local realm = GetRealmName and GetRealmName() or "?"
	local faction = UnitFactionGroup and UnitFactionGroup("player") or "?"
	return tostring(realm) .. "-" .. tostring(faction)
end

function S.house(create)
	if not ESH.db then return nil end
	ESH.db.ahScan = type(ESH.db.ahScan) == "table" and ESH.db.ahScan or {}
	local key = S.houseKey()
	local h = ESH.db.ahScan[key]
	if not h and create then
		h = { prices = {}, levels = {} }
		ESH.db.ahScan[key] = h
	end
	if h then h.prices, h.levels = h.prices or {}, h.levels or {} end
	return h
end

-- the scanned price of an item: copper, { age, n } (nil when never seen, or none listed at the last look)
function S.price(itemID)
	local h = S.house()
	local r = h and h.prices[itemID]
	if not (r and tonumber(r.p) and r.p > 0 and (r.n or 0) > 0) then return nil end
	return r.p, { age = math.max(0, time() - (r.t or 0)), n = r.n }
end

-- the item's level, for its key: the one an answer gave, else GetItemInfo's; nil while the client has not loaded it
local function ItemLevel(itemID, h)
	local kept = h and h.levels[itemID]
	if kept then return kept end
	local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if info then
		local ok, name, _, _, level = pcall(info, itemID)
		if ok and name and level then return level end
	end
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
	return nil
end

-------------------------------------------------------------------------------
-- Scanning
-------------------------------------------------------------------------------

local job -- { keys = { {itemKey, itemID} ... } still to send, asked = { [itemID] = true }, loadUntil, sentAt }

-- true when this house was scanned less than AUTO_MINUTES ago
function S.recent()
	local h = S.house()
	return h and h.at and (time() - h.at) < S.AUTO_MINUTES * 60 or false
end

-- starts a scan; why it cannot when it cannot
function S.start()
	if not S.ahOpen then S.note = "open the auction house first" ESH.refresh() return false, S.note end
	if job then return false, "already scanning" end
	local ids = S.mats()
	if #ids == 0 then
		S.note = "no materials known yet: open your Enchanting window once"
		ESH.refresh()
		return false, S.note
	end
	job = { ids = ids, asked = {}, loadUntil = GetTime() + S.LOAD_WAIT }
	ESH.log("scan", "AH scan started: %d materials", #ids) -- (0.68.0, S25)
	S.state, S.note = "loading", nil
	S.visited = true
	S.step()
	ESH.refresh()
	return true
end

-- builds the keys once every item is loaded (or the wait is over), then sends one batch whenever the gate is open
function S.step()
	if not job then return end
	local ah = AH()
	if not (S.ahOpen and ah) then S.stop("the auction house closed") return end
	local h = S.house(true)
	if not job.keys then
		local keys, missing = {}, 0
		for _, id in ipairs(job.ids) do
			local level = ItemLevel(id, h)
			if level then keys[#keys + 1] = { id = id, level = level } else missing = missing + 1 end
		end
		if missing > 0 and GetTime() < job.loadUntil then return end -- wait for the item data
		job.keys, job.unloaded = keys, missing
		if #keys == 0 then S.stop("the game has not loaded these items yet; try Scan now again") return end
		S.state = "waiting"
	end
	if S.state == "asked" then
		if GetTime() - (job.sentAt or 0) > S.ANSWER_WAIT then S.finish(false) end
		return
	end
	if ah.IsThrottledMessageSystemReady and not ah.IsThrottledMessageSystemReady() then return end
	local batch = {}
	while #job.keys > 0 and #batch < S.BATCH do
		local k = table.remove(job.keys, 1)
		local ok, key = pcall(ah.MakeItemKey, k.id, k.level)
		if ok and key then
			batch[#batch + 1] = key
			job.asked[k.id] = true
		end
	end
	if #batch == 0 then S.finish(true) return end
	job.sentAt = GetTime()
	job.batch = batch
	S.state = "asked"
	local sorts = { { sortOrder = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price or 0, reverseSort = false } }
	local ok, err = pcall(ah.SearchForItemKeys, batch, sorts)
	if not ok then S.stop("the search was refused: " .. tostring(err)) end
	ESH.refresh()
end

-- reads a browse answer: every row for one of your materials
function S.read(full)
	local ah = AH()
	if not (ah and ah.GetBrowseResults and ESH.db) then return end
	local ok, rows = pcall(ah.GetBrowseResults)
	if not ok or type(rows) ~= "table" then return end
	local _, uses = S.mats()
	local h = S.house(true)
	local now, seen = time(), {}
	for _, r in ipairs(rows) do
		local key = r.itemKey
		local id = key and key.itemID
		-- (0.74.0) a minPrice of 1e11 or more is no price [game: wow_addon_notes quick start, section 5]
		if id and uses[id] and (tonumber(r.totalQuantity) or 0) > 0 and (tonumber(r.minPrice) or 0) > 0 and r.minPrice < 1e11 then
			h.prices[id] = { p = r.minPrice, n = r.totalQuantity, t = now }
			if key.itemLevel and key.itemLevel > 0 then h.levels[id] = key.itemLevel end
			seen[id] = true
		end
	end
	if job and S.state == "asked" then
		local fullNow = full
		if fullNow == nil then fullNow = not ah.HasFullBrowseResults or ah.HasFullBrowseResults() end
		for id in pairs(job.asked) do
			if seen[id] then job.found = (job.found or 0) + 1; job.asked[id] = nil end
		end
		if fullNow then
			for id in pairs(job.asked) do -- none listed
				h.prices[id] = { p = 0, n = 0, t = now }
				job.none = (job.none or 0) + 1
			end
			job.asked = {}
			if #job.keys > 0 then S.state = "waiting" else S.finish(true) end
		end
	end
	ESH.refresh()
end

function S.finish(answered)
	local h = S.house(true)
	if job then
		if answered or (job.found or 0) > 0 then
			h.at = time()
			h.found = job.found or 0
			h.none = job.none or 0
			h.asked = (job.found or 0) + (job.none or 0)
			h.unloaded = job.unloaded or 0
			S.note = nil
			ESH.log("scan", "AH scan done: %d priced, %d with none listed", h.found, h.none) -- (0.68.0, S25)
		else
			S.note = "no answer from the auction house; try Scan now"
			ESH.log("scan", "AH scan: %s", S.note)
		end
	end
	job = nil
	S.state = "idle"
	ESH.refresh()
end

function S.stop(why)
	if job then ESH.log("scan", "AH scan stopped: %s", tostring(why or "")) end -- (0.68.0, S25)
	job = nil
	S.state = "idle"
	S.note = why
	ESH.refresh()
end

function S.busy() return job ~= nil end

ESH.on("AUCTION_HOUSE_SHOW", function() S.ahOpen, S.visited = true, false; ESH.refresh() end)
ESH.on("AUCTION_HOUSE_CLOSED", function()
	S.ahOpen = false
	if job then S.stop("the auction house closed before the scan finished") end
	ESH.refresh()
end)
ESH.on("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() S.read() end)
ESH.on("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", function() S.read() end)
ESH.on("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function() S.step() end)

-- twice a second: start the visit's scan when the window is open at the auction house; move a scan on
do
	local ticker = CreateFrame("Frame")
	local nextAt = 0
	ticker:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		local t = GetTime()
		if t < nextAt then return end
		nextAt = t + 0.5
		if not ESH.db then return end
		if job then S.step() return end
		-- (0.74.0) the Restock window open at the auction house starts the visit's scan too
		if S.ahOpen and not S.visited and ((ESH.Window and ESH.Window.isShown()) or (ESH.Restock and ESH.Restock.isOpen())) then
			S.visited = true
			if not S.recent() then S.start() end
		end
	end)
end

-------------------------------------------------------------------------------
-- Words for the windows
-------------------------------------------------------------------------------

-- "Last AH scan 5 min ago: 30 of 34 materials listed" / "No AH scan yet ..." / "Scanning ..."
function S.summary()
	if job then
		if S.state == "loading" then return "|cffffd100Scanning the auction house: loading item data ...|r" end
		if S.state == "waiting" then return "|cffffd100Scanning the auction house: waiting for its gate ...|r" end
		return ("|cffffd100Scanning the auction house: asked for %d material%s ...|r"):format(#(job.batch or {}), #(job.batch or {}) == 1 and "" or "s")
	end
	local h = S.house()
	local text
	if h and h.at then
		text = ("Last AH scan %s: %d of %d materials listed"):format(ESH.ago(time() - h.at), h.found or 0, h.asked or 0)
		if (h.unloaded or 0) > 0 then text = text .. (", %d not loaded by the game"):format(h.unloaded) end
		text = text .. "."
	else
		text = "No AH scan yet: open the auction house with this addon's window open."
	end
	if S.note then text = text .. " |cffff6060(" .. S.note .. ")|r" end
	return text
end

-- a few words for the main window's status line
function S.short()
	if job then return "AH scan running" end
	local h = S.house()
	if h and h.at then return "AH scan " .. ESH.ago(time() - h.at) end
	return "no AH scan yet"
end

-------------------------------------------------------------------------------
-- The AH mats window
-------------------------------------------------------------------------------

local WIDTH = 620
local function HeightFor(n) return 120 + math.max(S.MIN_ROWS, n) * S.ROW_H end
local HEIGHT = HeightFor(0)
local box = CreateFrame("Frame", "EnchSellerHelperMatsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
box:SetSize(WIDTH, HEIGHT)
box:SetPoint("CENTER", UIParent, "CENTER", 120, 40)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperMatsFrame") end
S.frame = box
-- (0.60.0, S11) everything but the title bar, so the window folds to it like the others
local body = CreateFrame("Frame", "EnchSellerHelperMatsFrameBody", box)
body:SetPoint("TOPLEFT")
body:SetPoint("BOTTOMRIGHT")
local ui = { rows = {} }
S.ui = ui

local function Text(parent, font)
	local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
	f:SetJustifyH("LEFT")
	f:SetWordWrap(false)
	return f
end

do
	local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("AH material prices")
	local close = CreateFrame("Button", "EnchSellerHelperMatsClose", box, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() box:Hide() end)
	ESH.collapsible(box, body, HEIGHT) -- (0.60.0, S11)

	ui.summary = Text(body)
	ui.summary:SetPoint("TOPLEFT", 14, -32)
	ui.summary:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.order = Text(body, "GameFontDisableSmall")
	ui.order:SetPoint("TOPLEFT", 14, -48)
	ui.order:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.order:SetText("Prices are used in this order: a price you typed (Price box), this scan (up to a day old), Disenchant Flips, an older scan, TSM.")

	local cols = { { key = "name", label = "Material", x = 14, w = 232 }, { key = "each", label = "Each", x = 250, w = 86 }, { key = "from", label = "Price used from", x = 340, w = 212 },
		{ key = "uses", label = "Recipes", x = 556, w = 50 } }
	local heads = {}
	for _, c in ipairs(cols) do
		local h = Text(body, "GameFontNormalSmall")
		h:SetPoint("TOPLEFT", c.x, -68)
		h:SetWidth(c.w)
		h:SetText(c.label)
		heads[c.key] = h
	end
	ui.columns = select(2, ...).Columns.New({ id = "matPrices", name = "AH material prices", win = body, x = 2, y = -68, cols = cols })
	ui.columns:Head(heads)
	ui.empty = Text(body)
	ui.empty:SetPoint("TOPLEFT", 14, -90)
	ui.empty:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	ui.empty:SetWordWrap(true)

	local scan = ESH.button(body, "Scan now", 90, "EnchSellerHelperMatsScan")
	scan:SetPoint("BOTTOMLEFT", 12, 12)
	scan:SetScript("OnClick", function()
		local ok, why = S.start()
		if not ok and why then ESH.print("AH scan: %s.", why) end
	end)
	ESH.tip(scan, "Asks the auction house for the lowest price of every material your recipes take: one request for up to 100 materials. Needs the auction house open. The window also scans by itself when it is open at the auction house and the last scan is over 10 minutes old.")
	ui.scan = scan
	ui.count = Text(body, "GameFontDisableSmall")
	ui.count:SetPoint("LEFT", scan, "RIGHT", 10, 0)
	local closeB = ESH.button(body, "Close", 70, "EnchSellerHelperMatsCloseButton")
	closeB:SetPoint("BOTTOMRIGHT", -12, 12)
	closeB:SetScript("OnClick", function() box:Hide() end)
end

-- (0.57.0) row i, made the first time a list is that long
local function Row(i)
	if ui.rows[i] then return ui.rows[i] end
	local y = -86 - (i - 1) * S.ROW_H
	local r = {}
	r.name = Text(body); r.name:SetPoint("TOPLEFT", 14, y); r.name:SetWidth(232)
	r.each = Text(body); r.each:SetPoint("TOPLEFT", 250, y); r.each:SetWidth(86)
	r.from = Text(body, "GameFontDisableSmall"); r.from:SetPoint("TOPLEFT", 340, y); r.from:SetWidth(212)
	r.uses = Text(body); r.uses:SetPoint("TOPLEFT", 556, y); r.uses:SetWidth(50)
	ui.columns:Row(r)
	ui.rows[i] = r
	return r
end

function S.paint()
	if not (ESH.db and box:IsShown()) then return end
	ui.summary:SetText(S.summary())
	local ids, uses = S.mats()
	local Pr = ESH.Pricing
	local list = {}
	for _, id in ipairs(ids) do list[#list + 1] = { id = id, name = Pr.itemName(id), uses = uses[id] } end
	table.sort(list, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
	for i = 1, #list do Row(i) end
	ESH.setFullHeight(box, HeightFor(#list)) -- (0.60.0: stays folded while folded)
	ui.empty:SetShown(#list == 0)
	ui.empty:SetText(#list == 0 and "No materials known yet: open your Enchanting window once, so the addon can read what your recipes take." or "")
	local priced = 0
	for _, m in ipairs(list) do if Pr.matPrice(m.id) then priced = priced + 1 end end
	for i, r in ipairs(ui.rows) do
		local m = list[i]
		for _, f in pairs(r) do f:SetShown(m ~= nil) end
		if m then
			r.name:SetText(m.name)
			local p, kind, info = Pr.matPrice(m.id)
			if p then
				r.each:SetText(Pr.money(p))
				r.from:SetText(Pr.sourceText(kind, info))
			else
				local h = S.house()
				local rec = h and h.prices[m.id]
				r.each:SetText("|cffff6060none|r")
				r.from:SetText(rec and ("none listed at the last scan, " .. ESH.ago(time() - (rec.t or 0))) or "no price anywhere")
			end
			r.uses:SetText(tostring(m.uses))
		end
	end
	ui.count:SetText(("%d material%s, %d with a price"):format(#list, #list == 1 and "" or "s", priced))
	ui.scan:SetEnabled(S.ahOpen and not job)
end
table.insert(ESH.refreshers, S.paint)

function S.open() box:Show(); ESH.syncCollapsed(box); S.paint() end
function S.close() box:Hide() end
function S.toggle() if box:IsShown() then box:Hide() else S.open() end end
function S.isOpen() return box:IsShown() and true or false end

-- the open window's ages move: repaint now and then
do
	local ticker = CreateFrame("Frame")
	local nextAt = 0
	ticker:SetScript("OnUpdate", function()
		if ESH.paused then return end -- (0.61.0, S13: Pause.lua)
		local t = GetTime()
		if t < nextAt then return end
		nextAt = t + 5
		if box:IsShown() then S.paint() end
	end)
end
