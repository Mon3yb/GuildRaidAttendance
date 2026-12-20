local GRA, gra = unpack(select(2, ...))

-----------------------------------------
-- style (retail fix-up)
-----------------------------------------
-- Two looks: "modern" (flat dark panels, green accents: the widgets as Widgets.lua builds them) and
-- "blizzard" (the game's frame border, red buttons, checkboxes and dropdown buttons, gold accents).
-- Widgets register here as they are built. The saved choice is only known at ADDON_LOADED, after the
-- frames of Frames/*.lua exist, so the look is applied once then; widgets built later get it at once.
-- Switching the look needs a /reload. GRA_A_Variables["style"]: "modern" | "blizzard".

gra.STYLES = {"modern", "blizzard"}

local pending = {} -- {kind, widget, args} until ApplyStyle; nil afterwards
local current       -- the style in use, once applied

function GRA:GetStyle()
	return current or "modern"
end

function GRA:IsBlizzardStyle()
	return current == "blizzard"
end

-----------------------------------------
-- colours
-----------------------------------------
-- the modern accent (chartreuse) becomes Blizzard gold
local GOLD = {1, .82, 0}

local function IsAccent(r, g, b)
	return type(r) == "number" and math.abs(r - .5) < .02 and g > .98 and b < .02
end

local function MapColor(r, g, b, a)
	if IsAccent(r, g, b) then return GOLD[1], GOLD[2], GOLD[3], a end
	return r, g, b, a
end

-- route later colour changes through MapColor, and map the colours already set
local function HookColors(f)
	if f.graColorHooked or not f.SetBackdropColor then return end
	f.graColorHooked = true
	local setBg, setBorder = f.SetBackdropColor, f.SetBackdropBorderColor
	f.SetBackdropColor = function(self, r, g, b, a) setBg(self, MapColor(r, g, b, a)) end
	f.SetBackdropBorderColor = function(self, r, g, b, a) setBorder(self, MapColor(r, g, b, a)) end
	if f.GetBackdropColor then
		local ok, r, g, b, a = pcall(f.GetBackdropColor, f)
		if ok and r then setBg(f, MapColor(r, g, b, a)) end
		ok, r, g, b, a = pcall(f.GetBackdropBorderColor, f)
		if ok and r then setBorder(f, MapColor(r, g, b, a)) end
	end
end

-- the frame keeps its backdrop (callers still colour it), but it is invisible from now on
local function HideBackdrop(f)
	if not f.SetBackdropColor then return end
	f:SetBackdropColor(0, 0, 0, 0)
	f:SetBackdropBorderColor(0, 0, 0, 0)
	f.SetBackdropColor = function() end
	f.SetBackdropBorderColor = function() end
end

local function SameColor(c, r, g, b, a)
	return c and math.abs(c[1] - r) < .01 and math.abs(c[2] - g) < .01 and math.abs(c[3] - b) < .01
		and math.abs((c[4] or 1) - (a or 1)) < .01
end

-----------------------------------------
-- skins (blizzard only; modern is the built look)
-----------------------------------------
local skins = {}

-- inner panels, rows, scroll bars: stay flat, gold instead of green
skins.panel = HookColors

-- popups, menus, tooltips: a tooltip border
skins.popup = function(f)
	if f.graShadow then f.graShadow:Hide() end
	if not f.SetBackdrop then return end
	local r, g, b, a = .06, .06, .06, .95
	f:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8x8",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
		insets = {left = 3, right = 3, top = 3, bottom = 3},
	})
	f:SetBackdropColor(r, g, b, a)
	f:SetBackdropBorderColor(.8, .8, .8, 1)
	HookColors(f)
	-- the flat look resets borders to black; on this border that means silver
	local setBorder = f.SetBackdropBorderColor
	f.SetBackdropBorderColor = function(self, r, g, b, a)
		if r and r < .05 and g < .05 and b < .05 then r, g, b = .8, .8, .8 end
		setBorder(self, r, g, b, a)
	end
end
skins.tooltip = skins.popup

-- window backgrounds (Blizzard style), chosen on the Appearance page and changed at once.
-- GRA_A_Variables["styleBackground"]: a key of gra.STYLE_BACKGROUNDS (an unknown key shows the first),
-- ["styleBackgroundDim"]: 0..0.8
gra.STYLE_BACKGROUNDS = {
	{key = "rock", label = "Rock", file = [[Interface\FrameGeneral\UI-Background-Rock]]},
	{key = "stone", label = "Stone", atlas = "ClassHall_StoneFrame-BackgroundTile"},
	{key = "wood", label = "Wood", atlas = "Garr_WoodFrame-BackgroundTile"},
	{key = "bank", label = "Bank", atlas = "bank-frame-background"},
	{key = "dark", label = "Dark", atlas = "UI-DialogBox-Background-Dark"},
}
gra.DEFAULT_STYLE_BACKGROUND = "rock"

local windowBackgrounds = {} -- {tile, dim} of every skinned window

local function GetBackgroundDef()
	local key = GRA_A_Variables and GRA_A_Variables["styleBackground"]
	for _, def in ipairs(gra.STYLE_BACKGROUNDS) do
		if def.key == key then return def end
	end
	return gra.STYLE_BACKGROUNDS[1]
end

local function SetBackground(tile, dim)
	local def = GetBackgroundDef()
	if def.atlas then
		tile:SetAtlas(def.atlas, false)
	else
		tile:SetTexture(def.file, "REPEAT", "REPEAT")
	end
	tile:SetHorizTile(true)
	tile:SetVertTile(true)
	dim:SetColorTexture(0, 0, 0, GRA_A_Variables and GRA_A_Variables["styleBackgroundDim"] or 0)
end

-- apply the saved background and darkness to every window
function GRA:UpdateStyleBackground()
	for _, w in ipairs(windowBackgrounds) do SetBackground(w.tile, w.dim) end
end

-- main windows and their side panels: the game's metal frame around the header and the body
local function ApplyFrameBorder(border)
	if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
		for _, layout in ipairs({"ButtonFrameTemplateNoPortrait", "SimplePanelTemplate"}) do
			if pcall(NineSliceUtil.ApplyLayoutByName, border, layout) then return end
		end
	end
	-- fallback: the old dialog border
	border:SetBackdrop({edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24})
end

local BORDER_PAD = 5
-- the background stops inside the metal edges, so its square corners do not show past the rounded ones
-- (the metal is thinner on the right and at the bottom; in game 2026-12-20 an even 4 left a gap there)
local BG_INSET_TOPLEFT, BG_INSET_BOTTOMRIGHT = 4, 1
local function InsetInBorder(tex, border)
	tex:SetPoint("TOPLEFT", border, "TOPLEFT", BG_INSET_TOPLEFT, -BG_INSET_TOPLEFT)
	tex:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -BG_INSET_BOTTOMRIGHT, BG_INSET_BOTTOMRIGHT)
end

skins.window = function(f)
	local header = f.header
	if f.graShadow then f.graShadow:Hide() end

	local border = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.graBorder = border
	-- the metal border is drawn inside its frame: put it BORDER_PAD outside the window, so it does not
	-- cover content placed near the edges (side panels place theirs 5 from the edge)
	border:SetPoint("TOPLEFT", header or f, "TOPLEFT", -BORDER_PAD, 0)
	border:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", BORDER_PAD, -BORDER_PAD)
	-- a panel attached to the right of another window: move it out by both borders
	for i = 1, f:GetNumPoints() do
		local point, rel, relPoint, x, y = f:GetPoint(i)
		if rel and rel.graBorderPadded and (relPoint == "TOPRIGHT" or relPoint == "BOTTOMRIGHT") then
			f:SetPoint(point, rel, relPoint, x + 2 * BORDER_PAD, y)
		end
	end
	f.graBorderPadded = true
	border:SetFrameLevel(f:GetFrameLevel())

	local bg = border:CreateTexture(nil, "BACKGROUND", nil, -8)
	InsetInBorder(bg, border)
	bg:SetColorTexture(.05, .05, .05, .95) -- under the background, in case it is missing
	local tile = border:CreateTexture(nil, "BACKGROUND", nil, -7)
	InsetInBorder(tile, border)
	local dim = border:CreateTexture(nil, "BACKGROUND", nil, -6)
	InsetInBorder(dim, border)
	windowBackgrounds[#windowBackgrounds + 1] = {tile = tile, dim = dim}
	SetBackground(tile, dim)
	ApplyFrameBorder(border)

	HideBackdrop(f)
	if header then
		HideBackdrop(header)
		-- the × becomes the game's close button; other header buttons (←) keep their look
		local close = header.closeBtn
		if close and close:GetText() == "×" then
			local c = CreateFrame("Button", nil, header, "UIPanelCloseButton")
			c:SetFrameLevel(header:GetFrameLevel() + 5)
			-- in the top-right corner of the metal frame, like Blizzard's own windows (their default anchor)
			c:SetPoint("TOPRIGHT", border, "TOPRIGHT", 1, 0)
			c:SetScript("OnClick", function()
				local onClick = close:GetScript("OnClick")
				if onClick then onClick(close, "LeftButton") end
			end)
			close:SetAlpha(0)
			close:EnableMouse(false)
			header.blizzardCloseBtn = c
		end
		-- the main window's TRACK button: a bit lower than the title bar, 1 from the left edge
		if header.trackBtn then
			header.trackBtn:SetHeight(18)
			header.trackBtn:ClearAllPoints()
			header.trackBtn:SetPoint("LEFT", header, "LEFT", 1, 0)
		end
	end
end

-- solid buttons become the game's red button; list items and tiny buttons stay flat
local RED_BUTTON_COLORS = {
	default = true, red = true, green = true, cyan = true, blue = true,
	yellow = true, chartreuse = true, magenta = true,
}

local function SetButtonState(b)
	local suffix = ""
	if not b:IsEnabled() then
		suffix = "-Disabled"
	elseif b.graPressed then
		suffix = "-Pressed"
	end
	b.graLeft:SetAtlas("128-RedButton-Left" .. suffix)
	b.graCenter:SetAtlas("_128-RedButton-Center" .. suffix)
	b.graRight:SetAtlas("128-RedButton-Right" .. suffix)
	if b.graHover or b.graSelected then b:LockHighlight() else b:UnlockHighlight() end
	local tint = b.graTint
	for _, t in ipairs({b.graLeft, b.graCenter, b.graRight}) do
		if tint then t:SetVertexColor(tint[1], tint[2], tint[3]) else t:SetVertexColor(1, 1, 1) end
	end
end

skins.button = function(b, buttonColor, width, height)
	if not RED_BUTTON_COLORS[buttonColor or "default"] or (width or 0) < 30 then
		HookColors(b)
		return
	end
	height = height or b:GetHeight()
	local capWidth = math.min(math.floor(height * 114 / 128 + .5), math.floor((width or 60) / 2))

	b.graLeft = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.graLeft:SetPoint("TOPLEFT")
	b.graLeft:SetPoint("BOTTOMLEFT")
	b.graLeft:SetWidth(capWidth)
	b.graRight = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.graRight:SetPoint("TOPRIGHT")
	b.graRight:SetPoint("BOTTOMRIGHT")
	b.graRight:SetWidth(capWidth)
	b.graCenter = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.graCenter:SetPoint("TOPLEFT", b.graLeft, "TOPRIGHT")
	b.graCenter:SetPoint("BOTTOMRIGHT", b.graRight, "BOTTOMLEFT")
	b:SetHighlightAtlas("128-RedButton-Highlight", "ADD")

	-- gold text, white on mouse-over, like the game's buttons
	if b:GetNormalFontObject() == GRA_FONT_SMALL then b:SetNormalFontObject(GRA_FONT_SMALL_GOLD) end

	-- Callers colour buttons through the backdrop: its normal colour, its hover colour, a green
	-- border for the selected tab, or a state colour (the TRACK button while tracking). Read those
	-- into highlight and tint, and keep the backdrop itself invisible.
	local setBg, setBorder = b.SetBackdropColor, b.SetBackdropBorderColor
	setBg(b, 0, 0, 0, 0)
	setBorder(b, 0, 0, 0, 0)
	b.SetBackdropColor = function(self, r, g, bl, a)
		self.graHover, self.graTint = false, nil
		if SameColor(self.hoverColor, r, g, bl, a) then
			self.graHover = true
		elseif not SameColor(self.color, r, g, bl, a) then
			-- a state colour: tint the button with it
			r, g, bl = MapColor(r, g, bl)
			self.graTint = {.55 + r * .45, .55 + g * .45, .55 + bl * .45}
		end
		SetButtonState(self)
	end
	b.SetBackdropBorderColor = function(self, r, g, bl)
		self.graSelected = IsAccent(r, g, bl)
		SetButtonState(self)
	end

	b:HookScript("OnMouseDown", function(self) if self:IsEnabled() then self.graPressed = true SetButtonState(self) end end)
	b:HookScript("OnMouseUp", function(self) self.graPressed = false SetButtonState(self) end)
	b:HookScript("OnEnable", SetButtonState)
	b:HookScript("OnDisable", SetButtonState)
	SetButtonState(b)
end

skins.checkbox = function(cb)
	cb:SetNormalAtlas("checkbox-minimal")
	cb:SetPushedAtlas("checkbox-minimal")
	cb:SetHighlightAtlas("checkbox-minimal", "ADD")
	local checked = cb:CreateTexture(nil, "ARTWORK")
	checked:SetAtlas("checkmark-minimal")
	cb:SetCheckedTexture(checked)
	local disabled = cb:CreateTexture(nil, "ARTWORK")
	disabled:SetAtlas("checkmark-minimal-disabled")
	cb:SetDisabledCheckedTexture(disabled)
end

-- textures coloured with the accent (separators, progress bars)
skins.accentTexture = function(t, alpha)
	t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], alpha or 1)
end

-- Labels written before the style was known carry the green escape; make them gold. Texts written
-- later use gra.colors.accent, which is gold by then.
local GREEN_ESCAPE = "|c[fF][fF]80[fF][fF]00"
local GOLD_ESCAPE = "|cFFFFD100"

local function RecolorLabels(frame)
	for _, region in ipairs({frame:GetRegions()}) do
		if region:GetObjectType() == "FontString" then
			local text = region:GetText()
			if text and text:find(GREEN_ESCAPE) then
				region:SetText((text:gsub(GREEN_ESCAPE, GOLD_ESCAPE)))
			end
		end
	end
	for _, child in ipairs({frame:GetChildren()}) do
		RecolorLabels(child)
	end
end

skins.dropdownButton = function(b)
	b:SetNormalAtlas("common-dropdown-a-button")
	b:SetPushedAtlas("common-dropdown-a-button-pressed")
	b:SetDisabledAtlas("common-dropdown-a-button-disabled")
	b:SetHighlightAtlas("common-dropdown-a-button-hover", "ADD")
	HideBackdrop(b)
end

-----------------------------------------
-- register / apply
-----------------------------------------
-- kind: panel, popup, tooltip, window, button (buttonColor, width, height), checkbox, dropdownButton,
-- accentTexture (alpha)
function GRA:RegisterStyled(kind, widget, ...)
	if pending then
		pending[#pending + 1] = {kind, widget, {...}}
	elseif current == "blizzard" and skins[kind] then
		skins[kind](widget, ...)
	end
end

local function ApplyFontColors()
	for _, name in ipairs({"GRA_FONT_NORMAL", "GRA_FONT_TITLE", "GRA_FONT_TEXT3"}) do
		_G[name]:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)
	end
end

-- once, at ADDON_LOADED
function GRA:ApplyStyle(style)
	if not pending then return end
	current = style == "blizzard" and "blizzard" or "modern"
	local list = pending
	pending = nil
	if current ~= "blizzard" then return end
	ApplyFontColors()
	gra.colors.accent = {s = GOLD_ESCAPE, t = {GOLD[1], GOLD[2], GOLD[3], 1}}
	for _, p in ipairs(list) do
		local ok, err = pcall(skins[p[1]], p[2], unpack(p[3]))
		if not ok then GRA:Debug("|cffff3030Style:|r " .. tostring(err)) end
	end
	for _, p in ipairs(list) do
		if p[1] == "window" then pcall(RecolorLabels, p[2]) end
	end
end
