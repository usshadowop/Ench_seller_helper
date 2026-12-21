--[[
	Ench Seller Helper  -  the minimap button (0.4.0; loaded last, see the .toc)

	* Left-click: the Ench Seller Helper window, open or closed. (0.10.0) Right-click: the settings window. Drag it around the edge of the minimap to move it;
	  where it sits is kept.
	* Shown to start with. /esh minimap off hides it, /esh minimap on shows it again.
	* The icon is the one the AddOns list shows for the addon (the .toc's IconTexture, Trade_Engraving).
	* The layout is the one every minimap button uses (LibDBIcon), as Item Sniper's Minimap.lua has it in game: a 31x31
	  button, the dark disc 24x24 and the icon 18x18 centred, the ring 50x50 from the top left corner.
	* (0.68.0, S23) While paused a red X sits over the icon (MM.paintPaused, btn.cross); gone when Pause is unticked.
	* It starts at 235 degrees (west-south-west), clear of Item Sniper's button (200 degrees to start with).

	Saved: EnchSellerHelperDB.minimap = { show = true|false, angle = degrees around the minimap, 0 = east, 90 = north }.
]]

local ESH = _G.EnchSellerHelper
local MM = {}
ESH.Minimap = MM

MM.ICON = "Interface\\Icons\\Trade_Engraving"
MM.ANGLE = 235

-- the setting, filled in on first use
local function DB()
	local db = ESH.db
	if not db then return nil end
	if type(db.minimap) ~= "table" then db.minimap = {} end
	if db.minimap.show == nil then db.minimap.show = true end
	if type(db.minimap.angle) ~= "number" then db.minimap.angle = MM.ANGLE end
	return db.minimap
end
MM.db = DB

if not Minimap then return end

local btn = CreateFrame("Button", "EnchSellerHelperMinimapButton", Minimap)
btn:SetSize(31, 31)
btn:SetFrameStrata("MEDIUM")
btn:SetFrameLevel(8)
btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
btn:RegisterForDrag("LeftButton")
btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
do
	local bg = btn:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetSize(24, 24)
	bg:SetPoint("CENTER", btn, "CENTER")
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(MM.ICON)
	icon:SetTexCoord(0.05, 0.95, 0.05, 0.95) -- (the icon's square edge trimmed: it sits in a round ring)
	icon:SetSize(18, 18)
	icon:SetPoint("CENTER", btn, "CENTER")
	btn.icon = icon
	local border = btn:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(50, 50)
	border:SetPoint("TOPLEFT", btn, "TOPLEFT")
	btn.border, btn.bg = border, bg
	-- (0.68.0, S23) a red X over the icon while paused: two bars drawn by the addon, one sublevel under the ring
	btn.cross = {}
	for i, deg in ipairs({ 45, -45 }) do
		local bar = btn:CreateTexture(nil, "OVERLAY", nil, -1)
		bar:SetColorTexture(1, 0.1, 0.1, 0.95)
		bar:SetSize(24, 4)
		bar:SetPoint("CENTER", btn, "CENTER")
		if bar.SetRotation then bar:SetRotation(math.rad(deg)) end
		bar:Hide()
		btn.cross[i] = bar
	end
end

-- (0.68.0, S23) the red X shown while paused, hidden otherwise; on every refresh (ESH.setPaused makes one)
function MM.paintPaused()
	for _, bar in ipairs(btn.cross) do bar:SetShown(ESH.paused and true or false) end
end
table.insert(ESH.refreshers, MM.paintPaused)
btn:Hide()
MM.button = btn

-- puts the button on the edge of the minimap at its angle
function MM.place()
	local m = DB()
	if not m then return end
	local a = math.rad(m.angle)
	local r = ((Minimap.GetWidth and Minimap:GetWidth()) or 140) / 2 + 10
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

-- shown or hidden as the setting says
function MM.refresh()
	local m = DB()
	if not m then return end
	MM.place()
	btn:SetShown(m.show and true or false)
	MM.paintPaused()
end

function MM.set(on)
	local m = DB()
	if not m then return end
	m.show = on and true or false
	MM.refresh()
	ESH.print(m.show and "The minimap button is shown: click it for the window, drag it along the edge to move it."
		or "The minimap button is hidden. /esh minimap on shows it again.")
end

btn:SetScript("OnClick", function(_, mouse)
	if mouse == "RightButton" then
		if ESH.Settings then ESH.Settings.toggle() end
	elseif ESH.Window then
		ESH.Window.toggle()
	end
end)
btn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText("Ench Seller Helper", 1, 1, 1)
	if ESH.paused then -- (0.61.0, S13) either click opens the settings (Window.toggle does it for the left one)
		GameTooltip:AddLine("Paused. Click: settings, to untick Pause.", 1, 0.5, 0.25)
	else
		GameTooltip:AddLine("Click: your enchants, to say, yell, post or whisper.", 0.9, 0.9, 0.9)
	end
	GameTooltip:AddLine("Right-click: settings.", 0.9, 0.9, 0.9)
	GameTooltip:AddLine("Drag: move it along the edge of the minimap.", 0.6, 0.6, 0.6)
	GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- dragging: the angle follows the cursor around the minimap's centre
btn:SetScript("OnDragStart", function(self)
	self:SetScript("OnUpdate", function() -- (pause-exempt: dragging the minimap button, which stays while paused)
		local m = DB()
		local mx, my = Minimap:GetCenter()
		local cx, cy = GetCursorPosition()
		if not (m and mx and my and cx and cy) then return end
		local s = (Minimap.GetEffectiveScale and Minimap:GetEffectiveScale()) or 1
		m.angle = math.deg(math.atan2(cy / s - my, cx / s - mx)) % 360
		MM.place()
	end)
end)
btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

-- /esh minimap [on | off]
function MM.slash(rest)
	local a = ESH.trim(rest):lower()
	local m = DB()
	if not m then return end
	if a == "" then MM.set(not m.show)
	elseif a == "on" or a == "show" or a == "1" then MM.set(true)
	elseif a == "off" or a == "hide" or a == "0" then MM.set(false)
	else ESH.print("Usage: /esh minimap [on | off]  (now %s)", m.show and "shown" or "hidden") end
end

ESH.on("PLAYER_LOGIN", function() MM.refresh() end)
ESH.on("PLAYER_ENTERING_WORLD", function() MM.refresh() end)
