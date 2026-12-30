--[[
	Ench Seller Helper  -  (0.68.0) the log: the owner's standard S25 for every addon (wow_addon_notes
	research/ACTIVITY-LOG.md). Loaded right after Window.lua (it uses its window helpers).

	* ESH.log(kind, fmt, ...) adds one timed line: { t = time(), k = kind, m = text, c = character }, kept
	  account-wide in EnchSellerHelperDB.log, oldest first, the newest L.MAX (3000) kept. Writing is an append and a
	  trim; the window repaints only while it is shown. The core's ESH.log is a do-nothing until this file loads.
	* What goes in (L.KINDS, in L.ORDER):
	  - sent: every line the addon sends (ESH.send: Say, Yell, Trade, whispers; the thank-you; auto invite's whisper;
	    the /wave and /bow; the zone /who);
	  - whisper: every whisper you get (CHAT_MSG_WHISPER), and every whisper you send by hand (CHAT_MSG_WHISPER_INFORM);
	  - invite: auto invite's invites, and why one was not sent;
	  - request: enchant requests counted from chat (Requests.heard);
	  - trade: trades opened, enchants marked given;
	  - gold: every change to your money (PLAYER_MONEY), with the new total;
	  - scan: the auction house scan started, finished or stopped;
	  - setting: any saved setting changed, old and new (L.checkSettings: the plain values of EnchSellerHelperDB,
	    compared on each ESH.refresh, which every settings change makes);
	  - pause: paused and resumed (S13);
	  - command: every /esh typed;
	  - message: everything the addon prints in chat (ESH.print);
	  - error: a line not sent and why ("Not sent: ...").
	* The window (/esh log, the main window's Log button): newest at the bottom, scrolled to it unless you scrolled
	  up (wheel or bar); a tick box per kind (db.logHide[kind] = true: hidden), a Find box, Clear (two clicks). Each
	  line: time, kind, character when not this one, the text; the mouse over a line shows all of it. It reads only;
	  it opens while paused (it sends nothing).
]]

local ESH = _G.EnchSellerHelper
local L = {}
ESH.Log = L

L.MAX = 3000
L.ORDER = { "sent", "whisper", "invite", "request", "trade", "gold", "scan", "setting", "pause", "command", "message", "error" }
L.KINDS = {
	sent = { label = "Sent", color = "ff66ff66", help = "Every line the addon sent: Say, Yell, Trade, whispers, the thank-you, auto invite's whisper, the /wave and /bow, the zone /who." },
	whisper = { label = "Whispers", color = "ffff80ff", help = "Every whisper to you, and every whisper you typed yourself." },
	invite = { label = "Invites", color = "ff80c0ff", help = "Auto invite: who was invited for which enchant, and who was not and why." },
	request = { label = "Requests", color = "ffffd100", help = "Enchant requests counted from chat (the Enchant requests window)." },
	trade = { label = "Trades", color = "ffffa040", help = "Trades opened, and enchants marked as given." },
	gold = { label = "Gold", color = "ffffe080", help = "Every change to your money, with the new total, and (0.74.0) every Restock purchase asked for and made." },
	scan = { label = "AH scan", color = "ff40e0d0", help = "The auction house scan of your materials: started, finished, stopped." },
	setting = { label = "Settings", color = "ffc0c0c0", help = "Every saved setting that changed: old value and new." },
	pause = { label = "Pause", color = "ffff6060", help = "Paused and resumed." },
	command = { label = "Commands", color = "ffa0a0ff", help = "Every /esh command typed." },
	message = { label = "Messages", color = "ff66ccff", help = "Everything the addon said in your chat box." },
	error = { label = "Errors", color = "ffff4040", help = "Lines not sent, and why." },
}

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

function L.me()
	local n = UnitName and UnitName("player")
	return type(n) == "string" and n or nil
end

function L.data()
	local db = ESH.db
	if not db then return nil end
	if type(db.log) ~= "table" then db.log = {} end
	return db.log
end

-- the money as the windows show it: "1g 23s 45c"
local function Money(c)
	if ESH.Pricing and ESH.Pricing.money then return ESH.Pricing.money(c) end
	return tostring(c) .. "c"
end
L.money = Money

local dirty = false
function L.add(kind, fmt, ...)
	local log = L.data()
	if not log then return end
	local ok, text = true, fmt
	if select("#", ...) > 0 then ok, text = pcall(string.format, tostring(fmt), ...) end
	if not ok then text = tostring(fmt) end
	log[#log + 1] = { t = time(), k = L.KINDS[kind] and kind or "message", m = tostring(text), c = L.me() }
	if #log > L.MAX + 100 then -- trimmed in a batch, not on every line
		local cut = #log - L.MAX
		local keep = {}
		for i = cut + 1, #log do keep[#keep + 1] = log[i] end
		ESH.db.log = keep
	end
	dirty = true
	if L.frame and L.frame:IsShown() then L.paint() end
end
ESH.log = L.add

-- everything the addon prints goes in too, under the kind its words say (else message)
L.PRINT_KINDS = {
	{ "^Not sent", "error" }, { "^No thank%-you sent", "error" }, { "not invited:", "error" },
	{ "^Auto invite:", "invite" }, { "^Marked as given", "trade" }, { "^paused", "pause" }, { "^resumed", "pause" },
}
function L.printKind(text)
	for _, p in ipairs(L.PRINT_KINDS) do if text:find(p[1]) then return p[2] end end
	return "message"
end
do
	local print = ESH.print
	function ESH.print(fmt, ...)
		print(fmt, ...)
		local ok, text = true, fmt
		if select("#", ...) > 0 then ok, text = pcall(string.format, tostring(fmt), ...) end
		if not ok then text = tostring(fmt) end
		text = tostring(text)
		L.add(L.printKind(text), "%s", text)
	end
end

-------------------------------------------------------------------------------
-- Settings changed: the plain values of the saved settings, compared on each refresh
-------------------------------------------------------------------------------

L.SKIP = { paused = true } -- logged as the pause kind
local snap
local function Show(v)
	if type(v) == "string" then
		v = v:gsub("|", "||")
		if #v > 80 then v = v:sub(1, 77) .. "..." end
		return '"' .. v .. '"'
	end
	return tostring(v)
end
function L.snapshot()
	snap = {}
	for k, v in pairs(ESH.db or {}) do
		local t = type(v)
		if (t == "string" or t == "number" or t == "boolean") and not L.SKIP[k] then snap[k] = v end
	end
end
function L.checkSettings()
	if not ESH.db then return end
	if not snap then L.snapshot() return end
	local seen = {}
	for k, v in pairs(ESH.db) do
		local t = type(v)
		if (t == "string" or t == "number" or t == "boolean") and not L.SKIP[k] then
			seen[k] = true
			if snap[k] ~= v then L.add("setting", "%s: %s -> %s", k, Show(snap[k]), Show(v)) end
		end
	end
	for k, v in pairs(snap) do
		if not seen[k] then L.add("setting", "%s: %s -> (default)", k, Show(v)) end
	end
	L.snapshot()
end
table.insert(ESH.refreshers, 1, function() L.checkSettings() end)

-------------------------------------------------------------------------------
-- What comes in: whispers, money
-------------------------------------------------------------------------------

ESH.on("ADDON_LOADED", function(name)
	if name ~= ESH.name or not ESH.db then return end
	L.data()
	if type(ESH.db.logHide) ~= "table" then ESH.db.logHide = {} end
end)

ESH.on("PLAYER_LOGIN", function()
	L.snapshot()
	L.gold = GetMoney and GetMoney() or nil
	L.add("message", "logged in (version %s)", ESH.version())
end)

ESH.on("CHAT_MSG_WHISPER", function(text, sender)
	text, sender = Plain(text), Plain(sender)
	if type(text) ~= "string" then return end
	L.add("whisper", "from %s: %s", tostring(sender or "?"), text)
end)
ESH.on("CHAT_MSG_WHISPER_INFORM", function(text, target)
	text, target = Plain(text), Plain(target)
	if type(text) ~= "string" or L.lastSentWhisper == text then L.lastSentWhisper = nil return end
	L.add("whisper", "to %s: %s", tostring(target or "?"), text)
end)

ESH.on("PLAYER_MONEY", function()
	local now = GetMoney and GetMoney()
	if type(now) ~= "number" then return end
	local was = L.gold
	L.gold = now
	if type(was) ~= "number" or was == now then return end
	local d = now - was
	L.add("gold", "%s%s (now %s)", d > 0 and "+" or "-", Money(math.abs(d)), Money(now))
end)

-- a line the addon sent (kind: "SAY", "YELL", "TRADE", "WHISPER", or words; target: who, for a whisper)
function L.sent(kind, msg, target)
	if kind == "WHISPER" then L.lastSentWhisper = msg end -- its CHAT_MSG_WHISPER_INFORM is not logged twice
	local what = (ESH.KINDS and ESH.KINDS[kind]) or tostring(kind)
	if target and target ~= "" then
		L.add("sent", "%s to %s: %s", what, tostring(target), tostring(msg))
	else
		L.add("sent", "%s: %s", what, tostring(msg))
	end
end

-------------------------------------------------------------------------------
-- The window
-------------------------------------------------------------------------------

local Tip = ESH.tip
local WIDTH, ROW_H, ROWS = 680, 16, 20
local ROWS_Y = -112
local HEIGHT = -ROWS_Y + ROWS * ROW_H + 16

local frame = CreateFrame("Frame", "EnchSellerHelperLogFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(WIDTH, HEIGHT)
frame:SetPoint("CENTER", UIParent, "CENTER", 60, 20)
frame:SetFrameStrata("DIALOG")
frame:SetToplevel(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:EnableMouseWheel(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
frame:Hide()
frame.pauseExempt = true -- it only reads, so it opens while paused (S13)
ESH.backdrop(frame)
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperLogFrame") end
L.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperLogFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { ticks = {}, rows = {}, offset = 0, list = {} }
L.ui = ui

local function Hidden(kind) return ESH.db and ESH.db.logHide and ESH.db.logHide[kind] and true or false end

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	ui.title = title
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	-- a tick box per kind, two rows of six
	for i, kind in ipairs(L.ORDER) do
		local k = L.KINDS[kind]
		local col, line = (i - 1) % 6, math.floor((i - 1) / 6)
		local b = CreateFrame("CheckButton", "EnchSellerHelperLogKind_" .. kind, body, "UICheckButtonTemplate")
		b:SetSize(20, 20)
		b:SetPoint("TOPLEFT", 12 + col * 110, -30 - line * 22)
		b:SetScript("OnClick", function(self)
			ESH.db.logHide[kind] = (not self:GetChecked()) or nil
			ui.offset = 0
			L.paint()
		end)
		Tip(b, k.help)
		local text = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("LEFT", b, "RIGHT", 1, 0)
		text:SetText("|c" .. k.color .. k.label .. "|r")
		ui.ticks[kind] = b
	end

	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", 14, -82)
	label:SetText("Find:")
	local find = CreateFrame("EditBox", "EnchSellerHelperLogFind", body, "InputBoxTemplate")
	find:SetSize(160, 20)
	find:SetPoint("TOPLEFT", 50, -77)
	find:SetAutoFocus(false)
	find:SetScript("OnTextChanged", function(self) ui.find = (self:GetText() or ""):lower(); ui.offset = 0; L.paint() end)
	find:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	find:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	Tip(find, "Only lines with this text: a name, an enchant, gold ...")
	ui.findEdit = find

	local count = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	count:SetPoint("LEFT", find, "RIGHT", 12, 0)
	ui.count = count

	local clear = ESH.button(body, "Clear", 70, "EnchSellerHelperLogClear")
	clear:SetPoint("TOPRIGHT", body, "TOPRIGHT", -12, -78)
	clear:SetScript("OnClick", function(self)
		if ui.clearAsk and time() - ui.clearAsk <= 5 then
			ui.clearAsk = nil
			L.clear()
		else
			ui.clearAsk = time()
			self:SetText("Sure?")
		end
	end)
	Tip(clear, "Forgets every line of the log. Click twice.")
	ui.clear = clear

	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, body)
		r:SetSize(WIDTH - 44, ROW_H)
		r:SetPoint("TOPLEFT", 14, ROWS_Y - (i - 1) * ROW_H)
		r:EnableMouse(true)
		local t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		t:SetPoint("LEFT", 0, 0)
		t:SetPoint("RIGHT", 0, 0)
		t:SetJustifyH("LEFT")
		t:SetWordWrap(false)
		r.text = t
		Tip(r, function() return r.full end)
		ui.rows[i] = r
	end

	local bar = CreateFrame("Slider", "EnchSellerHelperLogScrollBar", body)
	bar:SetOrientation("VERTICAL")
	bar:EnableMouse(true)
	bar:SetSize(12, ROWS * ROW_H)
	bar:SetPoint("TOPRIGHT", -12, ROWS_Y)
	bar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1, 0.06)
	-- the bar's top is the oldest line: its value counts down from the newest (offset 0, at the bottom)
	bar:SetScript("OnValueChanged", function(_, value)
		if ui.drawing then return end
		local _, max = bar:GetMinMaxValues()
		local v = math.floor(max - (value or 0) + 0.5)
		if v ~= ui.offset then ui.offset = v; L.paint() end
	end)
	ui.bar = bar
end

frame:SetScript("OnMouseWheel", function(_, delta)
	ui.offset = math.max(0, math.min(math.max(0, #ui.list - ROWS), ui.offset + delta * 3))
	L.paint()
end)

-- the lines the ticks and the Find box let through, oldest first
function L.visible()
	local out, find = {}, ui.find
	if find == "" then find = nil end
	for _, e in ipairs(L.data() or {}) do
		if not Hidden(e.k) and (not find or tostring(e.m):lower():find(find, 1, true) or tostring(e.c or ""):lower():find(find, 1, true)) then
			out[#out + 1] = e
		end
	end
	return out
end

function L.line(e)
	local k = L.KINDS[e.k] or L.KINDS.message
	local who = (e.c and e.c ~= L.me()) and (" |cffaaaaaa" .. e.c .. "|r") or ""
	return ("|cff999999%s|r |c%s%s|r%s  %s"):format(date("%H:%M:%S", e.t), k.color, k.label, who, tostring(e.m))
end

function L.paint()
	if not frame:IsShown() or not ESH.db then return end
	dirty = false
	if ui.clearAsk and time() - ui.clearAsk > 5 then ui.clearAsk = nil end
	if not ui.clearAsk then ui.clear:SetText("Clear") end
	for kind, b in pairs(ui.ticks) do b:SetChecked(not Hidden(kind)) end
	local list = L.visible()
	ui.list = list
	local max = math.max(0, #list - ROWS)
	if ui.offset > max then ui.offset = max end
	-- the bottom row is the newest shown; offset: how many newer lines are scrolled past
	local last = #list - ui.offset
	local first = math.max(1, last - ROWS + 1)
	for i, r in ipairs(ui.rows) do
		local e = list[first + i - 1]
		if e and first + i - 1 <= last then
			local text = L.line(e)
			r.text:SetText(text)
			r.full = text
			r:Show()
		else
			r.full = nil
			r:Hide()
		end
	end
	ui.drawing = true
	ui.bar:SetMinMaxValues(0, max)
	ui.bar:SetValue(max - ui.offset)
	ui.drawing = false
	ui.bar:SetShown(max > 0)
	local all = #(L.data() or {})
	ui.count:SetText(("%d of %d lines%s"):format(#list, all, ui.offset > 0 and (" |cffffd100(scrolled up " .. ui.offset .. ")|r") or ""))
	ui.title:SetText("Ench Seller Helper log")
end

function L.clear()
	ESH.db.log = {}
	ui.offset = 0
	L.paint()
end

function L.open()
	frame:Show()
	if frame.Raise then frame:Raise() end
	ESH.syncCollapsed(frame)
	ui.offset = 0
	L.paint()
end
function L.toggle() if frame:IsShown() then frame:Hide() else L.open() end end

-- /esh log [clear]
function L.slash(rest)
	local a = ESH.trim(rest):lower()
	if a == "clear" then L.clear(); ESH.print("The log is cleared.")
	else L.toggle() end
end
