--[[
	Ench Seller Helper  -  what you gave whom (0.34.0, the owner's ask: "on the reply window mark what enchant I've
	given someone so I can keep track").

	* EnchSellerHelperCharDB.given[key] = { name, enchants = { [recipeID] = time() } }: per character, kept between
	  sessions, and apart from the whisper checks, so neither Clear checks nor a check running out forgets it.
	* By hand: each row of the answers box (Find.lua) has a Gave button. It opens a small box listing your enchants
	  with a tick box each; ticking one marks it given to that person, unticking takes the mark off.
	* By itself: an enchant you cast while a trade window is open (UNIT_SPELLCAST_SUCCEEDED for one of your enchant
	  recipes, whose recipeID is its spell ID) is held for the trade partner (unit "NPC", as Whisper.traded), and
	  marked given once the trade completes: UI_INFO_MESSAGE with the game's ERR_TRADE_COMPLETE text, or
	  TRADE_ACCEPT_UPDATE with both sides accepted before TRADE_CLOSED. A cancelled trade marks nothing.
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

G.trade = nil -- { key, name, cast = { [recipeID] = true }, accepted }

ESH.on("TRADE_SHOW", function()
	local name, realm = UnitName("NPC")
	local key, full = ESH.Nearby.key(name, realm)
	G.trade = key and { key = key, name = full, cast = {} } or nil
end)

ESH.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
	local t = G.trade
	if not (t and unit == "player") then return end
	local e = ESH.Enchants.get(spellID)
	if e and e.enchant then t.cast[spellID] = true end
end)

local function Complete()
	local t = G.trade
	if not t then return end
	G.trade = nil
	local any = {}
	for id in pairs(t.cast) do
		G.mark(t.key, t.name, id, true)
		local e = ESH.Enchants.get(id)
		any[#any + 1] = G.short(e and e.name)
	end
	if #any > 0 then ESH.print("Marked as given to %s: %s.", t.name, table.concat(any, ", ")) end
end
G.complete = Complete

ESH.on("TRADE_ACCEPT_UPDATE", function(player, target)
	if G.trade then G.trade.accepted = (player == 1 or player == true) and (target == 1 or target == true) end
end)
ESH.on("UI_INFO_MESSAGE", function(_, message)
	if G.trade and type(ERR_TRADE_COMPLETE) == "string" and message == ERR_TRADE_COMPLETE then Complete() end
end)
ESH.on("TRADE_CLOSED", function()
	if G.trade and G.trade.accepted then Complete() else G.trade = nil end
end)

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
