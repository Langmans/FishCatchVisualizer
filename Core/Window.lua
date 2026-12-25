local _, ns = ...

-- A bar list window, the catch window's and later the Wowhead window's: a title, a subtitle, a
-- row of buttons, then one status bar per row with a label on the left and numbers on the right.
-- It takes no mouse itself, so clicks go through to the world; only its buttons do.
--
-- The player moves it with what they move the rest with: ElvUI, EllesmereUI, BlizzMove or Blizzard's Edit
-- Mode (LibPutItThere). Position, scale and opacity are kept for each, and in Edit Mode per layout:
-- profile.layouts[spot][window key] = { point, x, y, scale, alpha }, every field falling back to
-- DEFAULTS. The background is see-through by default, as Fishbringer's. The appearance settings in
-- the Edit Mode dialog are the profile's (Core\Appearance.lua).

---@type Addon
local Addon = ns
local L = Addon.L
---@type LibEditMode
local LEM = LibStub("LibEditMode")

local WIDTH, PAD = 260, 8
-- The header: the title's distance from the top edge, and the gaps under the title, the subtitle
-- and the buttons. Its height follows the font size (Window:Measure).
local TOP, TITLE_GAP, SUBTITLE_GAP, BUTTON_GAP = 6, 2, 4, 4
local MIN_ROW_HEIGHT, ROW_GAP = 16, 2
-- A line of text is about a quarter higher than its font size.
local LINE_HEIGHT = 1.25
-- A button is as wide as its label plus this, so a bigger font never cuts a label off.
local BUTTON_PAD = 8
local BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }
-- A window's place and look in a layout it has not been touched in.
---@type AddonWindowLook
local DEFAULTS = { point = "RIGHT", x = -60, y = 120, scale = 1, alpha = 0 }
-- The sliders for its look, there and in the options.
---@type table<"scale"|"alpha", AddonWindowSlider>
Addon.WINDOW_SLIDERS = {
    scale = { name = L.SCALE, min = 0.5, max = 2, step = 0.05 },
    alpha = { name = L.OPACITY, min = 0, max = 1, step = 0.05 },
}
-- How much larger than the other text the title is.
local TITLE_LARGER = 2

---Every window made, so a text change reaches them all.
---@type AddonWindow[]
local windows = {}
Addon.windows = windows

---@class AddonWindow
local Window = {}
Window.__index = Window

---A font string on the window, hidden until it has something to say.
---@param frame Frame
---@param font string
---@return FontString
local function Text(frame, font)
    local text = frame:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH("LEFT")
    return text
end

---This window's saved fields for a spot, made when missing.
---@param spot string LibPutItThere's: an Edit Mode layout, or the addon that moves the window
---@return AddonWindowLayout
function Window:Saved(spot)
    local layouts = Addon.db.profile.layouts
    local layout = layouts[spot]
    if not layout then
        layout = {}
        layouts[spot] = layout
    end
    local saved = layout[self.key]
    if not saved then
        saved = {} --[[@as AddonWindowLayout]]
        layout[self.key] = saved
    end
    return saved
end

---Where the player put the window, nil for where it starts.
---@param spot string
---@return LibPutItThereSpot?
function Window:Where(spot)
    local layout = Addon.db.profile.layouts[spot]
    local saved = layout and layout[self.key]
    return saved and saved.point and saved --[[@as LibPutItThereSpot]] or nil
end

---Saves where the player moved the window, or forgets it.
---@param spot string
---@param where LibPutItThereSpot?
function Window:SavePosition(spot, where)
    local saved = self:Saved(spot)
    if where then
        saved.point, saved.relPoint, saved.x, saved.y = where.point, where.relPoint, where.x, where.y
    else
        saved.point, saved.relPoint, saved.x, saved.y = nil, nil, nil, nil
    end
end

---The window's scale and opacity at a spot, each the saved value or the default.
---@param spot string? the one in use without
---@return number scale
---@return number alpha
function Window:Look(spot)
    local layout = Addon.db.profile.layouts[spot or self.place:GetSpot()]
    local saved = layout and layout[self.key]
    return saved and saved.scale or DEFAULTS.scale, saved and saved.alpha or DEFAULTS.alpha
end

---Puts the window in its place, at its scale and opacity.
function Window:ApplyLayout()
    local frame = self.frame
    local scale, alpha = self:Look()
    frame:SetScale(scale)
    frame:SetBackdropColor(0, 0, 0, alpha)
    frame:SetBackdropBorderColor(0, 0, 0, alpha)
    self.place:Use()
end

---Changes the window's scale or opacity.
---@param field "scale"|"alpha"
---@param value number
---@param spot string? the one in use without
function Window:SetLook(field, value, spot)
    self:Saved(spot or self.place:GetSpot())[field] = value
    self:ApplyLayout()
end

---A slider of the window's Edit Mode dialog for its scale or opacity.
---@param field "scale"|"alpha"
---@return LibEditModeSetting
function Window:Slider(field)
    local slider = Addon.WINDOW_SLIDERS[field]
    return {
        kind = LEM.SettingType.Slider,
        name = slider.name,
        default = DEFAULTS[field],
        minValue = slider.min,
        maxValue = slider.max,
        valueStep = slider.step,
        ---@param layoutName string
        ---@return number
        get = function(layoutName)
            local scale, alpha = self:Look(layoutName)
            return field == "scale" and scale or alpha
        end,
        ---@param layoutName string
        ---@param value number
        set = function(layoutName, value)
            self:SetLook(field, value, layoutName)
        end,
    }
end

---Gives a font string the window's text, `larger` points above its size, in the appearance's
---colour `colorKey` (none: the button labels, which Select colours). Before the first
---ApplyAppearance the template's font stays.
---@param text FontString
---@param larger number?
---@param colorKey "titleColor"|"textColor"|nil
function Window:StyleText(text, larger, colorKey)
    local appearance = self.appearance
    if not appearance then return end
    text:SetFont(appearance.path, appearance.size + (larger or 0), appearance.flags)
    text:SetShadowOffset(appearance.shadowX, appearance.shadowY)
    local shadow = appearance.shadowColor
    text:SetShadowColor(shadow.r, shadow.g, shadow.b, shadow.a)
    if not colorKey then return end
    local color = appearance[colorKey]
    text:SetTextColor(color.r, color.g, color.b)
end

---The appearance for every font string and bar the window has, and for those it makes later.
---@param appearance AddonAppearance
function Window:ApplyAppearance(appearance)
    self.appearance = appearance
    self:Measure(appearance.size)
    self:StyleText(self.title, TITLE_LARGER, "titleColor")
    self:StyleText(self.subtitle, nil, "textColor")
    self:StyleText(self.empty, nil, "textColor")
    self:StyleText(self.more, nil, "textColor")
    for _, button in pairs(self.buttons) do
        self:StyleText(button.label)
        button:SetSize(button.label:GetStringWidth() + BUTTON_PAD, self.lineHeight)
    end
    for i, row in ipairs(self.rows) do
        self:StyleText(row.left, nil, "textColor")
        self:StyleText(row.right, nil, "textColor")
        self:PlaceRow(i, row.bar)
        self:StyleBar(row)
    end
end

---The height of a line of text of `size` points.
---@param size number
---@return number
local function Line(size)
    return math.ceil(size * LINE_HEIGHT)
end

---Sizes a line, the rows and the header (title, subtitle and buttons) for text of `size` points.
---@param size number
function Window:Measure(size)
    local line = Line(size)
    self.lineHeight, self.rowHeight = line, math.max(MIN_ROW_HEIGHT, line)
    self.header = TOP + Line(size + TITLE_LARGER) + TITLE_GAP + line + SUBTITLE_GAP + line + BUTTON_GAP
end

---Puts row i's bar under the header and the rows before it.
---@param i number
---@param bar StatusBar
function Window:PlaceRow(i, bar)
    bar:SetHeight(self.rowHeight)
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -(self.header + (i - 1) * (self.rowHeight + ROW_GAP)))
    bar:SetPoint("RIGHT", self.frame, "RIGHT", -PAD, 0)
end

---A colour from red through yellow to `color` as `share` goes from 0 to 1, as ElvUI's Health By
---Value colours health.
---@param share number
---@param color AddonColor
---@return number r, number g, number b
local function ByShare(share, color)
    if share < 0.5 then return 1, share * 2, 0 end
    local t = (share - 0.5) * 2
    return (1 - t) + color.r * t, (1 - t) + color.g * t, color.b * t
end

---Draws a row's bar and its background the appearance's way. A transparent bar's background
---covers only the empty part, from the fill's edge to the bar's end.
---@param row AddonBarRow
function Window:StyleBar(row)
    local look = self.appearance
    if not look then return end
    local bar, background = row.bar, row.background
    bar:SetStatusBarTexture(look.barTexture)
    bar:SetReverseFill(look.barReverseFill)
    background:SetTexture(look.barTexture)
    background:ClearAllPoints()
    if look.barTransparent then
        local fill = bar:GetStatusBarTexture()
        local near, far = "LEFT", "RIGHT"
        if look.barReverseFill then
            near, far = far, near
        end
        background:SetPoint("TOP" .. near, fill, "TOP" .. far)
        background:SetPoint("BOTTOM" .. near, fill, "BOTTOM" .. far)
        background:SetPoint("BOTTOM" .. far, bar, "BOTTOM" .. far)
    else
        background:SetAllPoints()
    end
    local color = look.barColor
    local r, g, b = color.r, color.g, color.b
    if look.barByShare then
        r, g, b = ByShare(row.value / self.topValue, color)
    end
    local backR, backG, backB = r, g, b
    local custom = look.barBackground
    if custom then
        backR, backG, backB = custom.r, custom.g, custom.b
    end
    local alpha, backAlpha = look.barAlpha, look.backgroundAlpha
    if look.barInvert then
        r, g, b, alpha, backR, backG, backB, backAlpha = backR, backG, backB, backAlpha, r, g, b, alpha
    end
    bar:SetStatusBarColor(r, g, b, alpha)
    background:SetVertexColor(backR, backG, backB, backAlpha)
end

---Adds a button to the row under the subtitle, each next to the one before.
---@param key string
---@param label string
---@param onClick fun()
function Window:AddButton(key, label, onClick)
    local button = CreateFrame("Button", nil, self.frame)
    local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetAllPoints()
    text:SetText(label)
    self:StyleText(text)
    button:SetSize(text:GetStringWidth() + BUTTON_PAD, self.lineHeight)
    button.label = text
    button:SetScript("OnClick", onClick)
    local previous = self.buttons[self.lastButton]
    if previous then
        button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
    else
        button:SetPoint("TOPLEFT", self.subtitle, "BOTTOMLEFT", 0, -SUBTITLE_GAP)
    end
    self.buttons[key], self.lastButton = button, key
end

---Marks one button as the chosen one: gold, the others grey.
---@param key string
function Window:Select(key)
    for buttonKey, button in pairs(self.buttons) do
        local selected = buttonKey == key
        button.selected = selected
        if selected then
            button.label:SetTextColor(1, 0.82, 0)
        else
            button.label:SetTextColor(0.6, 0.6, 0.6)
        end
    end
end

---@param title string
---@param subtitle string
function Window:SetTitle(title, subtitle)
    self.title:SetText(title)
    self.subtitle:SetText(subtitle)
end

---Fills row i, made on first use: the bar at `value` (0 to 1). Rows come most caught first, so
---row 1's value is the top that the colours by share are measured against.
---@param i number
---@param left string
---@param right string
---@param value number
function Window:FillRow(i, left, right, value)
    local row = self.rows[i]
    if not row then
        local bar = CreateFrame("StatusBar", nil, self.frame)
        bar:SetMinMaxValues(0, 1)
        self:PlaceRow(i, bar)
        local background = bar:CreateTexture(nil, "BACKGROUND")
        -- A long name is cut short rather than wrapped onto the next row.
        local leftText = Text(bar, "GameFontHighlightSmall")
        leftText:SetWordWrap(false)
        leftText:SetPoint("LEFT", 4, 0)
        local rightText = Text(bar, "GameFontHighlightSmall")
        rightText:SetPoint("RIGHT", -4, 0)
        rightText:SetJustifyH("RIGHT")
        leftText:SetPoint("RIGHT", rightText, "LEFT", -4, 0)
        self:StyleText(leftText, nil, "textColor")
        self:StyleText(rightText, nil, "textColor")
        row = { bar = bar, background = background, left = leftText, right = rightText, value = value }
        self.rows[i] = row
    end
    if i == 1 then self.topValue = value end
    row.value = value
    self:StyleBar(row)
    local look = self.appearance
    row.bar:SetValue(value, look and look.barInterpolation)
    row.left:SetText(left)
    row.right:SetText(right)
end

---Shows `note` in a font string at `y` under the window's top, or hides it without one.
---@param text FontString
---@param note string?
---@param y number
local function ShowNote(text, note, y)
    text:SetShown(note ~= nil)
    if not note then return end
    text:SetText(note)
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", PAD, y)
end

---Shows the first `count` rows and hides the rest, then a note under them: `empty` when there
---is nothing, `more` when rows were left out. Sizes the window to fit.
---@param count number
---@param empty string?
---@param more string?
function Window:ShowRows(count, empty, more)
    for i, row in ipairs(self.rows) do
        row.bar:SetShown(i <= count)
    end
    local height = self.header + count * (self.rowHeight + ROW_GAP)
    ShowNote(self.empty, empty, -height)
    ShowNote(self.more, more, -height)
    local notes = (empty or more) and self.lineHeight or 0
    self.frame:SetHeight(height + notes + PAD)
end

---A new, hidden window. `key` names it in the saved layouts and, capitalised, its frame
---("<NAME>CatchesWindow"); `name` is what the player sees on it
---while moving it.
---@param key string
---@param name string
---@return AddonWindow
function Addon.NewBarWindow(key, name)
    local frameName = Addon.Global(key:sub(1, 1):upper() .. key:sub(2) .. "Window")
    local frame = CreateFrame("Frame", frameName, UIParent, "BackdropTemplate")
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetBackdrop(BACKDROP)
    frame:EnableMouse(false)
    frame:Hide()
    local window = setmetatable({ key = key, frame = frame, rows = {}, buttons = {} }, Window) --[[@as AddonWindow]]
    -- Until the appearance arrives: the default font size.
    window:Measure(Addon.DEFAULTS.profile.fontSize)
    frame:SetSize(WIDTH, window.header + PAD)
    window.title = Text(frame, "GameFontNormal")
    window.title:SetPoint("TOPLEFT", PAD, -TOP)
    window.title:SetPoint("RIGHT", -PAD, 0)
    window.subtitle = Text(frame, "GameFontDisableSmall")
    window.subtitle:SetPoint("TOPLEFT", window.title, "BOTTOMLEFT", 0, -TITLE_GAP)
    window.empty = Text(frame, "GameFontDisableSmall")
    window.empty:Hide()
    window.more = Text(frame, "GameFontDisableSmall")
    window.more:Hide()
    window.name = name
    windows[#windows + 1] = window
    return window
end

---Hands the window to what the player moves frames with, and puts it in its place.
function Window:SetupPlace()
    local settings = { self:Slider("scale"), self:Slider("alpha") }
    for _, setting in ipairs(Addon.AppearanceSettings()) do
        settings[#settings + 1] = setting
    end
    self.place = LibStub("LibPutItThere-1.0"):New({
        frame = self.frame,
        key = assert(self.frame:GetName()) .. "Mover",
        addon = Addon.NAME,
        title = self.name,
        default = DEFAULTS,
        way = Addon.db.profile.mover,
        ---@param spot string
        ---@return LibPutItThereSpot?
        get = function(spot)
            return self:Where(spot)
        end,
        ---@param spot string
        ---@param where LibPutItThereSpot?
        set = function(spot, where)
            self:SavePosition(spot, where)
        end,
        settings = settings,
        ---@param on boolean
        onEdit = function(on)
            Addon.editing = on
            Addon:UpdateCatchWindow()
        end,
        onLayout = function()
            self:ApplyLayout()
        end,
    })
    self:ApplyLayout()
end

---Gives every window its place. At login, when the addons that move them are there too.
function Addon:SetupPlaces()
    for _, window in ipairs(windows) do
        window:SetupPlace()
    end
end
