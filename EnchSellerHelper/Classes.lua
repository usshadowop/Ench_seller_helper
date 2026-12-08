--[[
	Ench Seller Helper  -  class whispers (0.20.0, the owner's call): a whisper of its own for each class, with its own
	enchants, so a Paladin is whispered one thing and a Warlock another.

	* db.classWhispers[CLASS] = { on, message, enchants = { recipeID, ... } } (CLASS: the game's class file name,
	  "PALADIN"). The enchants are in order: {enchant1} is the first. "Use ticked" takes the main window's ticked
	  enchants, in the order ticked.
	* Whispering someone whose class is known (the whisper list, the Name box when they are on the list, the Whisper
	  target macro) sends their class's whisper instead of the ticked list, while that class's is on and has an
	  enchant this character knows. A row's own Whisper (one enchant picked) still sends that enchant. The core takes
	  "class:PALADIN" wherever a recipeID goes (ESH.classOf), so the check and "Whisper again?" work the same.
	* The message: empty means the main window's Whisper line. 1, 2, 3 and All as on the main window's lines; kept as
	  you type.
	* One line per click, as every whisper: the owner's no-spam rule.
	* The class list is the game's (GetNumClasses, GetClassInfo). Forever's client knows all thirteen classes
	  (UICharacterClassConstantsDocumentation.lua, forever branch); which of them can be played there the code does
	  not say, so the list is not trimmed.
]]

local ESH = _G.EnchSellerHelper
local C = {}
ESH.Classes = C
local Tip, Button = ESH.tip, ESH.button

-------------------------------------------------------------------------------
-- The data
-------------------------------------------------------------------------------

-- the game's classes, in its order: { { file = "WARRIOR", name = "Warrior" }, ... }
function C.list()
	if C.cached then return C.cached end
	local list = {}
	local n = (GetNumClasses and GetNumClasses()) or 0
	for i = 1, n do
		local name, file = GetClassInfo(i)
		if type(file) == "string" and file ~= "" then list[#list + 1] = { file = file, name = name or file } end
	end
	if #list > 0 then C.cached = list end
	return list
end

function C.name(file)
	for _, c in ipairs(C.list()) do if c.file == file then return c.name end end
	return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[file]) or tostring(file)
end

function C.color(file)
	local c = file and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(file)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]))
	if type(c) == "table" and c.r then return c.r, c.g, c.b end
	return 1, 1, 1
end

-- a class's whisper; make: start one (on, no message, no enchants) when it has none
function C.get(file, make)
	local all = ESH.db and ESH.db.classWhispers
	if type(all) ~= "table" or not file then return nil end
	if make and type(all[file]) ~= "table" then all[file] = { on = true, message = "", enchants = {} } end
	local set = all[file]
	if type(set) ~= "table" then return nil end
	if type(set.enchants) ~= "table" then set.enchants = {} end
	return set
end

-- the links of a class's enchants this character knows, in order
function C.links(file)
	local links, set = {}, C.get(file)
	if not set then return links end
	for _, id in ipairs(set.enchants) do
		if ESH.Enchants.get(id) then links[#links + 1] = ESH.Enchants.link(id) end
	end
	return links
end

-- the id to whisper someone of this class with ("class:PALADIN"), or nil when their class has no whisper on
function C.whisperFor(file)
	local set = file and C.get(file)
	if set and set.on and #C.links(file) > 0 then return "class:" .. file end
	return nil
end

-- true when any class has its whisper on
function C.any()
	if not (ESH.db and type(ESH.db.classWhispers) == "table") then return false end
	for file in pairs(ESH.db.classWhispers) do if C.whisperFor(file) then return true end end
	return false
end

-- the class's message as typed; empty: the Whisper line
function C.template(file)
	local set = C.get(file)
	local t = set and type(set.message) == "string" and ESH.trim(set.message) or ""
	if t ~= "" then return t end
	return (ESH.lineFor("WHISPER"))
end

-- the class's line as it goes out, or nil and why
function C.messageFor(file)
	if not C.get(file) then return nil, ("there is no whisper for %s"):format(C.name(file)) end
	local links = C.links(file)
	if #links == 0 then return nil, ("no enchants picked for %s: tick them in the main window, then Use ticked in Classes"):format(C.name(file)) end
	return C.fill(file, C.template(file), links)
end

-- ESH.fill, with the class's own words when a number has no enchant
function C.fill(file, template, links)
	local out, why, left = ESH.fill(template, links)
	if out then return out, why, left end
	for d in template:gmatch(ESH.SLOT) do
		local k = tonumber(d)
		if k and not links[k] then
			return nil, ("the message has {enchant%s}, but %s has %d enchant%s: add more with Use ticked, or take {enchant%s} out"):format(
				d, C.name(file), #links, #links == 1 and "" or "s", d)
		end
	end
	return nil, why
end

-------------------------------------------------------------------------------
-- The window: the classes on the left, the picked one's whisper on the right
-------------------------------------------------------------------------------

local WIDTH, HEIGHT, LIST_W, ROW_H, ENCHANT_ROWS = 560, 420, 130, 20, 6
local RIGHT_X = 12 + LIST_W + 12

local frame = CreateFrame("Frame", "EnchSellerHelperClassFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EnchSellerHelperClassFrame") end
C.frame = frame
local body = CreateFrame("Frame", "EnchSellerHelperClassFrameBody", frame)
body:SetPoint("TOPLEFT")
body:SetSize(WIDTH, HEIGHT)
local ui = { classes = {}, enchants = {} }
C.ui = ui

do
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("Class whispers")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() frame:Hide() end)
	ESH.collapsible(frame, body, HEIGHT)

	-- the right side: the picked class's whisper
	local name = body:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	name:SetPoint("TOPLEFT", RIGHT_X, -36)
	ui.name = name

	local on = CreateFrame("CheckButton", "EnchSellerHelperClassOn", body, "UICheckButtonTemplate")
	on:SetSize(22, 22)
	on:SetPoint("TOPLEFT", RIGHT_X - 4, -58)
	on:SetScript("OnClick", function(self)
		local set = C.get(C.selected, true)
		set.on = self:GetChecked() and true or false
		ESH.refresh()
	end)
	local onText = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	onText:SetPoint("LEFT", on, "RIGHT", 2, 0)
	ui.on, ui.onText = on, onText

	local label = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", RIGHT_X, -92)
	label:SetText("Message:")
	local edit = CreateFrame("EditBox", "EnchSellerHelperClassMessage", body, "InputBoxTemplate")
	edit:SetSize(WIDTH - RIGHT_X - 60 - 108, 20)
	edit:SetPoint("TOPLEFT", RIGHT_X + 58, -87)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(ESH.MAX_CHAT)
	local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("LEFT", 2, 0)
	hint:SetText("empty: your Whisper line")
	ui.edit, ui.hint = edit, hint
	local function Keep(self)
		if not C.selected then return end
		C.get(C.selected, true).message = ESH.trim(self:GetText())
		ESH.refresh()
	end
	local before
	edit:SetScript("OnEditFocusGained", function() local set = C.get(C.selected); before = set and set.message or "" end)
	edit:SetScript("OnTextChanged", function(self, userInput)
		if userInput then Keep(self) end
		hint:SetShown((self:GetText() or "") == "")
		C.paintLine()
	end)
	edit:SetScript("OnEnterPressed", function(self) Keep(self); self:ClearFocus() end)
	edit:SetScript("OnEscapePressed", function(self) self:SetText(before or ""); Keep(self); self:ClearFocus() end)
	Tip(edit, "What this class is whispered. {enchant1}, {enchant2} ... are its enchants below, in order; {enchant} is the ones without a number. Empty: your Whisper line from the main window, with these enchants. Kept as you type.")
	local prev = edit
	for n = 1, 3 do
		local b = Button(body, tostring(n), 22, "EnchSellerHelperClassSlot" .. n)
		b:SetPoint("LEFT", prev, "RIGHT", n == 1 and 6 or 2, 0)
		b:SetScript("OnClick", function() if C.selected then ESH.Window.putSlot(edit, n); Keep(edit) end end)
		Tip(b, ("Puts {enchant%d} in the message, where the cursor is: this class's enchant number %d below."):format(n, n))
		prev = b
	end
	local all = Button(body, "All", 30, "EnchSellerHelperClassSlotAll")
	all:SetPoint("LEFT", prev, "RIGHT", 2, 0)
	all:SetScript("OnClick", function()
		local set = C.selected and C.get(C.selected)
		if not set then return end
		ESH.Window.putAll(edit, #set.enchants)
		Keep(edit)
	end)
	Tip(all, "Puts a place for each of this class's enchants in the message, where the cursor is: {enchant1} / {enchant2} / ...")

	-- the class's enchants, in order
	local elabel = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	elabel:SetPoint("TOPLEFT", RIGHT_X, -124)
	elabel:SetText("Its enchants, in order:")
	local use = Button(body, "Use ticked", 90, "EnchSellerHelperClassUseTicked")
	use:SetPoint("TOPRIGHT", -14, -118)
	use:SetScript("OnClick", function() C.useTicked() end)
	Tip(use, "Takes the enchants ticked in the main window, in the order you ticked them, as this class's enchants (the ones it had are replaced).")
	local clear = Button(body, "Clear", 60, "EnchSellerHelperClassClear")
	clear:SetPoint("RIGHT", use, "LEFT", -6, 0)
	clear:SetScript("OnClick", function()
		local set = C.selected and C.get(C.selected)
		if set then set.enchants = {} ESH.refresh() end
	end)
	Tip(clear, "Takes every enchant off this class's whisper.")
	for i = 1, ENCHANT_ROWS do
		local row = CreateFrame("Frame", nil, body)
		row:SetSize(WIDTH - RIGHT_X - 14, ROW_H)
		row:SetPoint("TOPLEFT", RIGHT_X, -146 - (i - 1) * ROW_H)
		local num = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		num:SetPoint("LEFT", 0, 0)
		num:SetWidth(16)
		num:SetJustifyH("RIGHT")
		num:SetText(i .. ".")
		local icon = row:CreateTexture(nil, "ARTWORK")
		icon:SetSize(16, 16)
		icon:SetPoint("LEFT", 20, 0)
		local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
		text:SetPoint("RIGHT", row, "RIGHT", -28, 0)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(false)
		local x = Button(row, "x", 22, "EnchSellerHelperClassRemove" .. i)
		x:SetPoint("RIGHT", 0, 0)
		x:SetScript("OnClick", function()
			local set = C.selected and C.get(C.selected)
			if set and set.enchants[i] then table.remove(set.enchants, i) ESH.refresh() end
		end)
		Tip(x, "Take this enchant off the class's whisper.")
		row.icon, row.text, row.x = icon, text, x
		ui.enchants[i] = row
	end
	local more = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	more:SetPoint("TOPLEFT", RIGHT_X + 20, -146 - ENCHANT_ROWS * ROW_H)
	ui.more = more

	local preview = body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	preview:SetPoint("TOPLEFT", RIGHT_X, -300)
	preview:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
	preview:SetJustifyH("LEFT")
	preview:SetJustifyV("TOP")
	preview:SetHeight(56)
	ui.preview = preview

	local info = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	info:SetPoint("BOTTOMLEFT", RIGHT_X, 14)
	info:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
	info:SetJustifyH("LEFT")
	info:SetText("Someone of this class is whispered this from the whisper list (bar's Whisper, Name box) and the Whisper target macro, instead of the ticked list. One line per click; the check and \"Whisper again?\" work as always.")
	ui.info = info

	-- the left side: one button per class, the game's list
	for i, c in ipairs(C.list()) do
		local b = CreateFrame("Button", "EnchSellerHelperClass" .. c.file, body)
		b:SetSize(LIST_W, ROW_H)
		b:SetPoint("TOPLEFT", 12, -36 - (i - 1) * ROW_H)
		b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		local sel = b:CreateTexture(nil, "BACKGROUND")
		sel:SetAllPoints()
		sel:SetColorTexture(0.2, 0.5, 1, 0.25)
		sel:Hide()
		local check = b:CreateTexture(nil, "ARTWORK")
		check:SetSize(14, 14)
		check:SetPoint("LEFT", 2, 0)
		check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
		local text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		text:SetPoint("LEFT", 20, 0)
		text:SetText(c.name)
		text:SetTextColor(C.color(c.file))
		b:SetScript("OnClick", function() C.select(c.file) end)
		Tip(b, function()
			local id = C.whisperFor(c.file)
			return id and ("%s are whispered their own line. Click to change it."):format(c.name) or ("Click to give %s a whisper of their own."):format(c.name)
		end)
		b.file, b.sel, b.check, b.text = c.file, sel, check, text
		ui.classes[#ui.classes + 1] = b
	end
end

-- the line under the enchants: what this class is whispered, as typed now
function C.paintLine()
	if not (ESH.db and frame:IsShown() and C.selected) then return end
	local file = C.selected
	local links = C.links(file)
	local typed = ESH.trim(ui.edit:GetText() or "")
	if typed == "" then typed = (ESH.lineFor("WHISPER")) end
	local name = C.name(file)
	if #links == 0 then
		ui.preview:SetText(("No enchants for %s yet: tick them in the main window, then Use ticked."):format(name))
		return
	end
	local out, why, left = C.fill(file, typed, links)
	if not out then
		ui.preview:SetText(("|cffff6060%s will not be whispered: %s|r"):format(name, tostring(why)))
		return
	end
	local len = ("%d/%d"):format(#out, ESH.MAX_CHAT)
	if #out > ESH.MAX_CHAT then len = "|cffff6060" .. len .. "|r" end
	local set = C.get(file)
	local off = (set and not set.on) and "  |cffff8800(off: tick the box above to use it)|r" or ""
	local leftOut = (left and left > 0) and ("  |cff888888(leaves out %d)|r"):format(left) or ""
	ui.preview:SetText(("%s are whispered (%s): |cffffffff%s|r%s%s"):format(name, len, out, leftOut, off))
end

function C.refresh()
	if not (ESH.db and frame:IsShown()) then return end
	if not C.selected then
		for _, c in ipairs(C.list()) do if C.whisperFor(c.file) then C.selected = c.file break end end
		C.selected = C.selected or (C.list()[1] and C.list()[1].file)
	end
	for _, b in ipairs(ui.classes) do
		b.sel:SetShown(b.file == C.selected)
		b.check:SetShown(C.whisperFor(b.file) ~= nil)
	end
	local file = C.selected
	if not file then return end
	local set = C.get(file)
	local name = C.name(file)
	ui.name:SetText(name)
	ui.name:SetTextColor(C.color(file))
	ui.on:SetChecked((set == nil) or set.on and true or false)
	ui.onText:SetText(("Whisper %s this instead of the ticked list"):format(name))
	if not ui.edit:HasFocus() then ui.edit:SetText(set and set.message or "") end
	ui.hint:SetShown((ui.edit:GetText() or "") == "")
	local ids = set and set.enchants or {}
	for i, row in ipairs(ui.enchants) do
		local id = ids[i]
		if id then
			local e = ESH.Enchants.get(id)
			row.icon:SetTexture(e and e.icon or "Interface\\Icons\\Trade_Engraving")
			row.text:SetText(e and e.name or ("|cff888888recipe %d (not known on this character)|r"):format(id))
			row:Show()
		else
			row:Hide()
		end
	end
	ui.more:SetText(#ids > ENCHANT_ROWS and ("and %d more"):format(#ids - ENCHANT_ROWS) or (#ids == 0 and "None yet: tick enchants in the main window, then Use ticked." or ""))
	C.paintLine()
end
table.insert(ESH.refreshers, C.refresh)

function C.select(file)
	if ui.edit:HasFocus() then ui.edit:ClearFocus() end
	C.selected = file
	C.refresh()
end

-- the ticked enchants become the picked class's, in the order ticked
function C.useTicked()
	if not C.selected then return end
	local ids = ESH.Enchants.tickedIDs()
	if #ids == 0 then
		ESH.print("Tick the enchants for %s in the main window first, in the order you want them, then Use ticked.", C.name(C.selected))
		return
	end
	local set = C.get(C.selected, true)
	set.enchants = {}
	for i, id in ipairs(ids) do set.enchants[i] = id end
	ESH.refresh()
end

function C.open()
	frame:Show()
	ESH.syncCollapsed(frame)
	C.refresh()
end
function C.close() frame:Hide() end
function C.toggle() if frame:IsShown() then frame:Hide() else C.open() end end
