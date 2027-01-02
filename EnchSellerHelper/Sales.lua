--[[
	Ench Seller Helper  -  (0.92.0) sales, and the report of them (the owner's ask of 30 Dec 2026).

	* char.sales: one line per enchant given in a completed trade, oldest first:
	  { t, id, who, paid, tip, cost, items }  (copper; items: they put items and no gold in; cost nil: no price known).
	  Written by S.sold (Given.lua, Complete); filled once from the log (S.fromLog), at today's mat prices.
	* The gold of a trade: the prices you whispered them for these enchants in the 2 hours before (S.quoted reads them from
	  the log, the figure after each link) are what they owed; everything over that is a tip. No price whispered: all of
	  it is a tip. Shared evenly between the enchants of the trade beyond their prices.
	* S.tally(since, sort): the report's rows and totals. S.average(id): how many sales and gold per sale (Auto 2, Tips).
	* The window (Report on the main window, /esh report).
]]

local ESH = _G.EnchSellerHelper
local S = {}
ESH.Sales = S

S.MAX = 3000        -- lines kept
S.QUOTE_SECONDS = 2 * 3600

-- "Name Realm" and "Name-Realm" alike
local function Name(s) return (tostring(s or ""):gsub(" ", "-"):lower()) end

-- the price you whispered someone for an enchant before a moment: copper, or nil
function S.quoted(who, id, at)
	local log = type(ESH.db.log) == "table" and ESH.db.log or {}
	who = Name(who)
	for i = #log, 1, -1 do
		local x = log[i]
		if x.t < at - S.QUOTE_SECONDS then break end
		if x.t <= at and (x.k == "sent" or x.k == "whisper") then
			local text = tostring(x.m)
			local to, line = text:match("^Whisper to (.-): (.+)$")
			if not to then to, line = text:match("^to (.-): (.+)$") end
			if to and Name(to) == who then
				for link, after in line:gmatch("|H%a+:(%d+)[^|]*|h[^|]*|h|?r?([^|]*)") do
					local price = tonumber(link) == id and after:match("^%s*(%d+[gsc][%dgsc ]*)")
					price = price and ESH.Pricing.parseMoney(price)
					if price then return price end
				end
			end
		end
	end
	return nil
end

local function Add(list, t, who, ids, paid, items)
	local quotes, owed = {}, 0
	for _, id in ipairs(ids) do
		quotes[id] = paid > 0 and S.quoted(who, id, t) or 0
		owed = owed + quotes[id]
	end
	local tip = math.max(0, paid - owed) / #ids
	for _, id in ipairs(ids) do
		local price = paid >= owed and quotes[id] or paid * quotes[id] / owed
		list[#list + 1] = { t = t, id = id, who = who, paid = price + tip, tip = tip, cost = (ESH.Pricing.cost(id)), items = items or nil }
	end
	while #list > S.MAX do table.remove(list, 1) end
	S.averages = nil
end

-- the sales in the log: each "Marked as given to X: a, b." with the gold that came in within 2 seconds of it
function S.fromLog()
	local list, byName, gold = {}, {}, {}
	for id, e in pairs(ESH.char.enchants) do byName[ESH.Given.short(e.name)] = id end
	local log = type(ESH.db.log) == "table" and ESH.db.log or {}
	local me = ESH.Log.me()
	for _, x in ipairs(log) do
		local plus = x.k == "gold" and x.c == me and tostring(x.m):match("^%+(.-) %(now")
		if plus then gold[#gold + 1] = { t = x.t, copper = ESH.Pricing.parseMoney(plus) or 0 } end
	end
	for _, x in ipairs(log) do
		if x.c == me then
			local who, names = tostring(x.m):match("^Marked as given to (.-): (.+)%.$")
			local ids, paid = {}, 0
			for name in ((names or "") .. ", "):gmatch("(.-), ") do ids[#ids + 1] = byName[name] end
			for _, g in ipairs(gold) do if math.abs(g.t - x.t) <= 2 then paid = paid + g.copper end end
			if #ids > 0 then Add(list, x.t, who, ids, paid) end
		end
	end
	return list
end

function S.list()
	local char = ESH.char
	if type(char.sales) ~= "table" then char.sales = S.fromLog(); S.averages = nil end
	return char.sales
end

-- a completed trade (Given.lua): t.cast the enchants, t.paid the gold, t.offered gold or items
function S.sold(t)
	if not (ESH.char and t and next(t.cast)) then return end
	local ids, paid = {}, t.paid or 0
	for id in pairs(t.cast) do ids[#ids + 1] = id end
	table.sort(ids)
	Add(S.list(), time(), t.name, ids, paid, paid == 0 and t.offered or nil)
	if S.paint then S.paint() end
end

-- how many sales an enchant has and the gold per sale
function S.average(id)
	local list = S.list()
	if not S.averages or S.averages.of ~= list then
		local a = { of = list }
		for _, x in ipairs(list) do
			local s = a[x.id] or { n = 0, copper = 0 }
			s.n, s.copper = s.n + 1, s.copper + x.paid
			a[x.id] = s
		end
		S.averages = a
	end
	local s = S.averages[id]
	if not s then return 0, 0 end
	return s.n, s.copper / s.n
end

local function Count(row, x)
	local cost = x.cost or (ESH.Pricing.cost(x.id))
	row.n = row.n + 1
	if x.paid > 0 then row.paying = row.paying + 1 end
	if x.items then row.items = row.items + 1 end
	row.paid, row.tip = row.paid + x.paid, row.tip + x.tip
	if cost then row.cost = row.cost + cost else row.unpriced = row.unpriced + 1 end
	row.profit = row.paid - row.cost
end
local function Row(id) return { id = id, n = 0, paying = 0, items = 0, paid = 0, tip = 0, cost = 0, profit = 0, unpriced = 0, sales = {} } end

-- the enchants sold since a moment (nil: all), the most of `sort` first ("name": A to Z), and the totals
function S.tally(since, sort)
	local byID, rows, total = {}, {}, Row()
	for _, x in ipairs(S.list()) do
		if not since or x.t >= since then
			local r = byID[x.id]
			if not r then
				r = Row(x.id)
				local e = ESH.Enchants.get(x.id)
				r.name = ESH.Given.short(e and e.name) or tostring(x.id)
				byID[x.id] = r
				rows[#rows + 1] = r
			end
			Count(r, x)
			Count(total, x)
			table.insert(r.sales, 1, x)
		end
	end
	for _, r in ipairs(rows) do r.each = r.profit / r.n end
	table.sort(rows, function(a, b)
		if sort ~= "name" and a[sort] ~= b[sort] then return a[sort] > b[sort] end
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
	return rows, total
end

-------------------------------------------------------------------------------
-- The window
-------------------------------------------------------------------------------

local Tip = ESH.tip
local WIDTH, HEIGHT, ROWS = 640, 424, 15

S.PERIODS = {
	{ key = "today", text = "Today", since = function()
		local h, m = tonumber(date("%H")), tonumber(date("%M"))
		return time() - (h and m and h * 3600 + m * 60 or 86400)
	end },
	{ key = "week", text = "7 days", since = function() return time() - 7 * 86400 end },
	{ key = "month", text = "30 days", since = function() return time() - 30 * 86400 end },
	{ key = "all", text = "All", since = function() return nil end },
}
S.COLUMNS = {
	{ key = "name", text = "Enchant", x = 14, w = 190, tip = "The enchant." },
	{ key = "n", text = "Sales", x = 206, w = 46, tip = "How many you gave, free ones too." },
	{ key = "paying", text = "Paid", x = 254, w = 46, tip = "How many of those were paid for with gold." },
	{ key = "paid", text = "Gold in", x = 302, w = 80, tip = "All the gold people put in the trades, tips included." },
	{ key = "tip", text = "Tips", x = 384, w = 76, tip = "The gold over the price you whispered them. When your whisper had no price, all of it is a tip." },
	{ key = "cost", text = "Mats", x = 462, w = 76, tip = "What the materials were worth when you gave them. Sales from before 0.92.0 are at the prices of the day the addon was updated." },
	{ key = "profit", text = "Profit", x = 540, w = 84, tip = "Gold in less mats." },
}

local frame = CreateFrame("Frame", "EnchSellerHelperReportFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperReportFrame") end
S.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperReportFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { rows = {}, periods = {}, heads = {}, offset = 0 }
S.ui = ui

local function Gold(c)
	if c <= -0.5 then return "|cffff6060-" .. ESH.Pricing.money(-c) .. "|r" end
	return ESH.Pricing.money(c)
end

local function RowTip(r)
	if not r then return nil end
	local out = { r.name, ("Profit per sale: %s"):format(Gold(r.each)) }
	if r.items > 0 then out[#out + 1] = ("%d gave items instead of gold (not counted)"):format(r.items) end
	if r.unpriced > 0 then out[#out + 1] = ("%d without a mat price: their mats count as nothing"):format(r.unpriced) end
	out[#out + 1] = "\nNewest:"
	for i = 1, math.min(8, #r.sales) do
		local x = r.sales[i]
		out[#out + 1] = ("|cffffd100%s|r (%s): %s"):format(tostring(x.who), ESH.ago(time() - x.t),
			x.paid > 0 and ESH.Pricing.money(x.paid) .. (x.tip >= 0.5 and x.tip < x.paid and (", %s of it tip"):format(ESH.Pricing.money(x.tip)) or "") or x.items and "items" or "nothing")
	end
	return table.concat(out, "\n")
end

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Sales report")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)
	for i, p in ipairs(S.PERIODS) do
		local b = ESH.button(body, p.text, 60, "EnchSellerHelperReportPeriod" .. i)
		b:SetPoint("TOPLEFT", 12 + (i - 1) * 64, -30)
		b:SetScript("OnClick", function() ESH.db.reportPeriod = p.key; ui.offset = 0; S.paint() end)
		Tip(b, p.key == "all" and "Every sale kept." or p.key == "today" and "Sales since midnight." or "Sales of the last " .. p.text .. ".")
		ui.periods[i] = b
	end
	ui.total = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	ui.total:SetPoint("TOPLEFT", 16, -60)
	ui.total:SetWidth(WIDTH - 32)
	ui.total:SetJustifyH("LEFT")
	local byKey = {}
	for i, c in ipairs(S.COLUMNS) do
		local b = CreateFrame("Button", "EnchSellerHelperReportHead" .. i, body)
		b:SetSize(c.w, 16)
		b:SetPoint("TOPLEFT", c.x, -98)
		local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		t:SetPoint(i == 1 and "LEFT" or "RIGHT", 0, 0)
		b.text = t
		b:SetScript("OnClick", function() ESH.db.reportSort = c.key; ui.offset = 0; S.paint() end)
		Tip(b, c.tip .. "\n\nClick to sort by it.")
		ui.heads[i] = b
		byKey[c.key] = b
	end
	local columns = select(2, ...).Columns.New({ id = "sales", name = "Sales report", win = body, x = 2, y = -99, cols = S.COLUMNS })
	columns:Head(byKey)
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, body)
		r:SetSize(WIDTH - 24, 18)
		r:SetPoint("TOPLEFT", 0, -116 - (i - 1) * 18)
		r:EnableMouse(true)
		r.cells = {}
		local cells = {}
		for k, c in ipairs(S.COLUMNS) do
			local t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			t:SetPoint("LEFT", c.x, 0)
			t:SetWidth(c.w)
			t:SetJustifyH(k == 1 and "LEFT" or "RIGHT")
			t:SetWordWrap(false)
			r.cells[k] = t
			cells[c.key] = t
		end
		columns:Row(cells)
		Tip(r, function(self) return RowTip(self.r) end)
		ui.rows[i] = r
	end
	ui.more = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	ui.more:SetPoint("TOPLEFT", 16, -116 - ROWS * 18 - 6)
	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", function(_, delta) ui.offset = ui.offset - delta * 3; S.paint() end)
end

function S.period()
	for _, p in ipairs(S.PERIODS) do if p.key == ESH.db.reportPeriod then return p end end
	return S.PERIODS[4]
end

function S.paint()
	if not frame:IsShown() or not ESH.char then return end
	local period, sort = S.period(), ESH.db.reportSort
	local known = false
	for _, c in ipairs(S.COLUMNS) do known = known or c.key == sort end
	if not known then sort = "profit" end
	local rows, total = S.tally(period.since(), sort)
	for i, b in ipairs(ui.periods) do
		if S.PERIODS[i] == period then b:LockHighlight() else b:UnlockHighlight() end
	end
	for i, b in ipairs(ui.heads) do
		b.text:SetText((S.COLUMNS[i].key == sort and "|cffffffff%s|r" or "%s"):format(S.COLUMNS[i].text))
	end
	ui.total:SetText(total.n == 0 and "No sales in this period." or
		("%d sales, %d paid with gold. Gold in %s, of which tips %s.\nMats %s. Profit %s (%s per sale)."):format(total.n, total.paying,
			Gold(total.paid), Gold(total.tip), Gold(total.cost), Gold(total.profit), Gold(total.profit / total.n)))
	ui.offset = math.max(0, math.min(ui.offset, #rows - ROWS))
	for i, f in ipairs(ui.rows) do
		local r = rows[i + ui.offset]
		f.r = r
		f:SetShown(r ~= nil)
		if r then
			for k, c in ipairs(S.COLUMNS) do
				f.cells[k]:SetText(k == 1 and r.name or (c.key == "n" or c.key == "paying") and tostring(r[c.key]) or Gold(r[c.key]))
			end
		end
	end
	ui.more:SetText(#rows > ROWS and ("%d to %d of %d enchants, scroll for the rest"):format(ui.offset + 1, math.min(#rows, ui.offset + ROWS), #rows) or "")
end
table.insert(ESH.refreshers, S.paint)

function S.open()
	if ESH.paused then return end
	frame:Show()
	if frame.Raise then frame:Raise() end
	ESH.syncCollapsed(frame)
	S.paint()
end
function S.toggle() if frame:IsShown() then frame:Hide() else S.open() end end
