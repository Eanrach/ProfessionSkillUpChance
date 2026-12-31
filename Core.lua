-- Profession Skill-Up Chance
-- Shows the chance that a profession recipe grants a skill point: as a
-- percentage at the end of each recipe row, and as a panel with the
-- breakpoints under the selected recipe.
--
-- Independent implementation. Breakpoint values come from Blizzard's
-- SkillLineAbility table (see Breakpoints.lua); the mapping from those levels
-- to a percentage is described in README.md.
local ADDON_NAME, ns = ...

local text = ns.L
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

-- Values marked as secret cannot be compared: treat them as present.
local issecretvalue = issecretvalue or function() return false end

-------------------------------------------------------------------------------
-- Settings
-------------------------------------------------------------------------------
local function Settings()
    local db = _G.ProfessionSkillUpChanceDB
    if type(db) ~= "table" then
        db = {}
        _G.ProfessionSkillUpChanceDB = db
    end
    return db
end
local function RowEnabled() return Settings().rowChance ~= false end
local function PanelEnabled() return Settings().panel ~= false end

-- Run a refresh at most once per frame.
local function Coalesce(run)
    local queued = false
    return function()
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            run()
        end)
    end
end

local events = CreateFrame("Frame")

-------------------------------------------------------------------------------
-- Breakpoints: skillLineAbilityID -> { yellow, grey }
-------------------------------------------------------------------------------
local breakpointById
local function Breakpoints()
    if breakpointById then return breakpointById end
    breakpointById = {}
    local packed = ns.BREAKPOINTS
    if type(packed) ~= "string" then return breakpointById end
    for id, yellow, grey in packed:gmatch("(%d+),(%d+),(%d+);") do
        breakpointById[tonumber(id)] = { tonumber(yellow), tonumber(grey) }
    end
    ns.BREAKPOINTS = nil
    return breakpointById
end

-------------------------------------------------------------------------------
-- Difficulty colours and skill reading
-------------------------------------------------------------------------------
local ORANGE, YELLOW, GREEN, GREY = 0, 1, 2, 3
local COLORS = {
    [ORANGE] = { 1.00, 0.50, 0.25 },
    [YELLOW] = { 1.00, 0.82, 0.00 },
    [GREEN]  = { 0.25, 0.75, 0.25 },
    [GREY]   = { 0.50, 0.50, 0.50 },
}
local MUTED = { 0.60, 0.62, 0.66 }

-- Skill levels are cached until the profession list changes. The plain level
-- and the level including bonuses are both kept: some recipes judge their
-- breakpoints against one, some against the other.
local cachedEffective, cachedBase
local function ForgetSkill()
    cachedEffective, cachedBase = nil, nil
end
local function CurrentSkill()
    if cachedEffective == nil then
        local info = Professions.GetProfessionInfo()
        local base = info and info.skillLevel
        if base and base > 0 then
            cachedBase = base
            cachedEffective = base + (info.skillModifier or 0)
        else
            cachedEffective = false
            cachedBase = nil
        end
    end
    return cachedEffective or nil, cachedBase
end

-- Does a skill level place the recipe in the difficulty the game reports?
local function FitsDifficulty(difficulty, skill, yellow, grey)
    if difficulty == ORANGE then
        return skill < yellow
    elseif difficulty == GREY then
        return skill >= grey
    elseif difficulty == YELLOW or difficulty == GREEN then
        return skill >= yellow and skill < grey
    end
    return true
end

-- Returns: percent, yellow, grey, skill used, skill points (when above 1).
local function ComputeChance(info)
    if type(info) ~= "table" or not info.learned or not info.canSkillUp then return end
    if not Professions.InLocalCraftingMode() then return end

    local difficulty = info.relativeDifficulty
    local levels = Breakpoints()[info.skillLineAbilityID]
    if not levels then
        -- Without breakpoints an orange recipe is still a certain point.
        return difficulty == ORANGE and 100 or nil
    end
    local yellow, grey = levels[1], levels[2]
    if grey <= yellow then
        return difficulty == ORANGE and 100 or nil
    end

    local effective, base = CurrentSkill()
    if not effective then return end

    -- Orange and grey are fixed by the game. For yellow and green recipes the
    -- game's reported difficulty tells us which skill value to apply.
    local skill = base
    if not FitsDifficulty(difficulty, skill, yellow, grey) then
        if FitsDifficulty(difficulty, effective, yellow, grey) then
            skill = effective
        elseif difficulty == YELLOW or difficulty == GREEN then
            return
        end
    end

    local chance
    if difficulty == ORANGE then
        chance = 100
    elseif difficulty == GREY or skill >= grey then
        chance = 0
    elseif skill < yellow then
        chance = 100
    else
        -- Linear fall from the yellow level down to zero at the grey level.
        chance = floor((grey - skill) * 100 / (grey - yellow) + 0.5)
    end

    local points = tonumber(info.numSkillUps)
    if not points or points <= 1 then points = nil end
    return chance, yellow, grey, skill, points
end

-------------------------------------------------------------------------------
-- Recipe rows
-------------------------------------------------------------------------------
local ROW_TEXT_INSET = 4    -- distance from the row's right edge
local ROW_NAME_GAP = 6      -- gap kept between the name and the percentage
local ROW_BLIZZARD_RESERVE = 15 -- space Blizzard already leaves at the row end

local rowState = setmetatable({}, { __mode = "k" })
local function RowState(button)
    local state = rowState[button]
    if not state then
        state = {}
        rowState[button] = state
    end
    return state
end

-- Give the recipe name the widest width that neither runs into the row's own
-- widgets (lock, skill-up art, craftable count) nor under our percentage.
local function SizeRowName(button)
    if not (button and button.Label and button.SkillUps) then return end
    local state = rowState[button]
    if not state then return end
    local lock = 0
    if button.LockedIcon and button.LockedIcon:IsShown() then
        lock = button.LockedIcon:GetWidth() or 0
    end
    local count = 0
    if button.Count and button.Count:IsShown() then
        count = button.Count:GetStringWidth() or 0
    end
    local room = button:GetWidth() - 10 - lock - button.SkillUps:GetWidth() - count - (state.taken or 0)
    local natural = button.Label:GetStringWidth() or 0
    button.Label:SetWidth(button:GetWidth())
    button.Label:SetWidth(max(1, min(room, natural)))
end

local function PaintRow(button, recipeInfo)
    if not (button and button.Label and button.SkillUps) or button:IsForbidden() then return end
    local state = RowState(button)
    if not state.percent then
        local percent = button:CreateFontString(nil, "OVERLAY")
        percent:SetFontObject(GameFontNormalSmall)
        percent:SetPoint("RIGHT", button, "RIGHT", -ROW_TEXT_INSET, 0)
        percent:SetJustifyH("RIGHT")
        if percent.SetWordWrap then percent:SetWordWrap(false) end
        if percent.SetMaxLines then percent:SetMaxLines(1) end
        state.percent = percent
        if button.SetCraftableCount then
            hooksecurefunc(button, "SetCraftableCount", SizeRowName)
        end
    end

    -- A multi-rank recipe lists its chance at the highest rank the player knows.
    local target = Professions.GetHighestLearnedRecipe(recipeInfo) or recipeInfo
    local locked = button.LockedIcon and button.LockedIcon:IsShown()
    local chance = (not locked) and RowEnabled() and ComputeChance(target)
    if chance then
        local color = target.learned and COLORS[target.relativeDifficulty] or MUTED
        state.percent:SetTextColor(color[1], color[2], color[3])
        state.percent:SetText(chance .. "%")
        local width = ceil(state.percent:GetStringWidth() or 0)
        state.taken = max(0, width + ROW_TEXT_INSET + ROW_NAME_GAP - ROW_BLIZZARD_RESERVE)
    else
        state.percent:SetText("")
        state.taken = 0
    end
    SizeRowName(button)
end

local function OnRowFrame(_, button, node, redo)
    local data = node and node.GetData and node:GetData()
    local info = data and data.recipeInfo
    if not info then return end
    if redo then info = C_TradeSkillUI.GetRecipeInfo(info.recipeID) or info end
    PaintRow(button, info)
end

local listBox
local queueRowPaint = Coalesce(function()
    if listBox and listBox:IsVisible() then
        listBox:ForEachFrame(function(button, node)
            OnRowFrame(nil, button, node, true)
        end)
    end
end)

-------------------------------------------------------------------------------
-- Recipe panel
-------------------------------------------------------------------------------
local PANEL_FULL_H = 96
local PANEL_COMPACT_H = 56
local PANEL_BAR_H = 8
local STRIP_H = 24
local PANEL_SIDE = 28         -- inset from the form's left and right edges
local PANEL_BOTTOM = 52       -- bottom margin when the quality checkbox is shown
local PANEL_BOTTOM_OPEN = 8   -- bottom margin when it is not
local CONTENT_GAP = 12        -- free space kept below the lowest drawn content
local SCAN_DEPTH = 4

local panel, stripFrame
local ownFrames = {}
local currentForm, currentRecipe
local panelData
local debug = { layout = nil, last = nil, hooked = false }

local function AddBackdrop(frame)
    local rim = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    rim:SetAllPoints(frame)
    rim:SetColorTexture(1, 1, 1, 0.16)
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    fill:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    fill:SetColorTexture(0.02, 0.02, 0.02, 0.55)
end

local function TextWidth(fontString)
    local width = fontString.GetUnboundedStringWidth and fontString:GetUnboundedStringWidth()
        or fontString:GetStringWidth()
    return ceil(width or 0)
end

local function EnsurePanel(form)
    if panel then return panel end
    local frame = CreateFrame("Frame", nil, form)
    frame:SetSize(240, PANEL_FULL_H)
    ownFrames[frame] = true
    AddBackdrop(frame)

    local title = frame:CreateFontString(nil, "OVERLAY")
    title:SetFontObject(GameFontNormalSmall)
    title:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -10)
    title:SetText(text.HEADER)
    frame.title = title

    local level = frame:CreateFontString(nil, "OVERLAY")
    level:SetFontObject(GameFontHighlight)
    level:SetTextColor(1, 1, 1)
    frame.level = level

    local chance = frame:CreateFontString(nil, "OVERLAY")
    chance:SetFontObject(GameFontHighlight)
    chance:SetJustifyH("RIGHT")
    frame.chance = chance

    local bar = CreateFrame("Frame", nil, frame)
    bar:SetHeight(PANEL_BAR_H)
    frame.bar = bar
    frame.segments, frame.ticks = {}, {}
    for i = 1, 4 do
        local color = COLORS[i - 1]
        local segment = bar:CreateTexture(nil, "ARTWORK")
        segment:SetColorTexture(color[1], color[2], color[3], 0.9)
        frame.segments[i] = segment
        if i > 1 then
            local tick = frame:CreateFontString(nil, "OVERLAY")
            tick:SetFontObject(GameFontNormalSmall)
            tick:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
            frame.ticks[i] = tick
        end
    end

    local cursor = bar:CreateTexture(nil, "OVERLAY")
    cursor:SetColorTexture(1, 1, 1, 1)
    cursor:SetSize(2, PANEL_BAR_H + 4)
    frame.cursor = cursor

    frame:Hide()
    panel = frame
    return frame
end

local function EnsureStrip(form)
    if stripFrame then return stripFrame end
    local frame = CreateFrame("Frame", nil, form)
    frame:SetSize(240, STRIP_H)
    ownFrames[frame] = true
    AddBackdrop(frame)

    local title = frame:CreateFontString(nil, "OVERLAY")
    title:SetFontObject(GameFontNormalSmall)
    title:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
    title:SetPoint("LEFT", frame, "LEFT", 12, 0)
    title:SetText(text.HEADER)
    frame.title = title

    local value = frame:CreateFontString(nil, "OVERLAY")
    value:SetFontObject(GameFontHighlight)
    value:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
    frame.value = value

    frame:Hide()
    stripFrame = frame
    return frame
end

local function ChanceColor(percent, skill, yellow, grey)
    if percent >= 100 then return COLORS[ORANGE] end
    if percent <= 0 then return COLORS[GREY] end
    if skill < floor((yellow + grey) / 2) then return COLORS[YELLOW] end
    return COLORS[GREEN]
end

local function SetPanelText(data)
    local percentText
    if data.points then
        percentText = string.format(text.CHANCE_POINTS, data.percent, data.points)
    else
        percentText = string.format(text.CHANCE, data.percent)
    end
    panel.level:SetText(string.format(text.SKILL_LEVEL, data.skill))
    panel.chance:SetText(percentText)
    stripFrame.value:SetText(percentText)
    local color = ChanceColor(data.percent, data.skill, data.yellow, data.grey)
    panel.chance:SetTextColor(color[1], color[2], color[3], 1)
    stripFrame.value:SetTextColor(color[1], color[2], color[3], 1)
end

-- Draw the four difficulty colours over the skill range and mark where the
-- player's skill currently sits.
local function DrawBar(width, data)
    local yellow, grey, skill = data.yellow, data.grey, data.skill
    local green = floor((yellow + grey) / 2)
    local lo = max(1, yellow - (grey - yellow))
    local hi = grey + max(6, floor((grey - lo) * 0.08))
    if hi <= lo then hi = lo + 1 end
    local function Position(value)
        return (value - lo) / (hi - lo) * width
    end
    local stops = { lo, yellow, green, grey, hi }
    for i = 1, 4 do
        local x1, x2 = Position(stops[i]), Position(stops[i + 1])
        local segment = panel.segments[i]
        segment:ClearAllPoints()
        segment:SetPoint("TOPLEFT", panel.bar, "TOPLEFT", x1, 0)
        segment:SetSize(max(1, x2 - x1), PANEL_BAR_H)
        local tick = panel.ticks[i]
        if tick then
            tick:ClearAllPoints()
            tick:SetPoint("TOP", panel.bar, "TOPLEFT", x1, -(PANEL_BAR_H + 3))
            tick:SetText(stops[i])
        end
    end
    panel.cursor:ClearAllPoints()
    panel.cursor:SetPoint("CENTER", panel.bar, "LEFT", Position(min(max(skill, lo), hi)), 0)
end

local function PlacePanel(form, full, x, y, width)
    panel:ClearAllPoints()
    panel:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", x, y)
    panel:SetSize(width, full and PANEL_FULL_H or PANEL_COMPACT_H)
    panel.title:SetShown(full)

    local lineTop = full and -28 or -6
    panel.level:ClearAllPoints()
    panel.level:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, lineTop)
    panel.chance:ClearAllPoints()
    panel.chance:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, lineTop)

    local barTop = full and -48 or -24
    panel.bar:ClearAllPoints()
    panel.bar:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, barTop)
    panel.bar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, barTop)
    DrawBar(max(1, width - 24), panelData)
    panel:Show()
end

local function PlaceStrip(form, x, y, width)
    stripFrame:ClearAllPoints()
    stripFrame:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", x, y)
    stripFrame:SetSize(width, STRIP_H)
    stripFrame.title:SetShown(TextWidth(stripFrame.title) + TextWidth(stripFrame.value) + 10 <= width - 24)
    stripFrame:Show()
end

-------------------------------------------------------------------------------
-- Finding the free space inside the form
--
-- Every drawn rectangle that overlaps the panel's horizontal span and rises
-- above the chosen bottom edge limits how tall the panel may be. Rectangles
-- are measured in the form's coordinate space. A frame that covers (almost)
-- all of the form is a backdrop or container, so only what it contains counts.
-------------------------------------------------------------------------------
local scan = {}

local function RectIn(region, scale)
    local left, right, bottom, top = region:GetLeft(), region:GetRight(), region:GetBottom(), region:GetTop()
    if not (left and right and bottom and top) then return end
    local factor = region:GetEffectiveScale() / scale
    return left * factor, right * factor, bottom * factor, top * factor
end

local function DrawsSomething(region)
    if region:IsForbidden() or not region:IsShown() then return false end
    if region.GetAlpha and region:GetAlpha() <= 0 then return false end
    if region.GetText then
        local value = region:GetText()
        if not value then return false end
        if not issecretvalue(value) and value == "" then return false end
    end
    return true
end

local function NoteRegion(region)
    if not DrawsSomething(region) then return end
    local left, right, bottom, top = RectIn(region, scan.scale)
    if not left or top <= scan.edge or right <= scan.left or left >= scan.right then return end
    if not scan.low or bottom < scan.low then
        scan.low = bottom
        scan.blocker = region
    end
end

local function CoversForm(frame)
    local left, right, bottom, top = RectIn(frame, scan.scale)
    if not left then return false end
    local width, height = scan.formRight - scan.formLeft, scan.formTop - scan.formBottom
    if width <= 0 or height <= 0 then return false end
    local mx, my = width * 0.06, height * 0.06
    return left <= scan.formLeft + mx and right >= scan.formRight - mx
        and bottom <= scan.formBottom + my and top >= scan.formTop - my
end

local function WalkFrame(frame, depth)
    if depth > SCAN_DEPTH or not frame then return end
    if frame:IsForbidden() or not frame:IsShown() or ownFrames[frame] then return end
    if not CoversForm(frame) then
        local regions = { frame:GetRegions() }
        for i = 1, #regions do
            NoteRegion(regions[i])
        end
    end
    if depth == SCAN_DEPTH then return end
    local children = { frame:GetChildren() }
    for i = 1, #children do
        WalkFrame(children[i], depth + 1)
    end
end

local function LowestContent(form, scale, left, right, edge)
    local formLeft, formRight = form:GetLeft(), form:GetRight()
    scan.scale = scale
    scan.formLeft, scan.formRight = formLeft, formRight
    scan.formBottom, scan.formTop = form:GetBottom(), form:GetTop()
    scan.left, scan.right, scan.edge = left, right, edge
    scan.low, scan.blocker = nil, nil

    -- The form's own font strings; its own textures are backgrounds.
    local regions = { form:GetRegions() }
    for i = 1, #regions do
        local region = regions[i]
        if region.GetText then NoteRegion(region) end
    end
    local pool = form.reagentSlotPool
    if pool and pool.EnumerateActive then
        for slot in pool:EnumerateActive() do WalkFrame(slot, 1) end
    end
    local extra = form.extraSlotFrames
    if extra then
        for i = 1, #extra do WalkFrame(extra[i], 1) end
    end
    local children = { form:GetChildren() }
    for i = 1, #children do
        WalkFrame(children[i], 1)
    end

    local low = scan.low
    scan.low = nil
    return low
end

local function LayoutPanel()
    if panel then panel:Hide() end
    if stripFrame then stripFrame:Hide() end
    local form = currentForm
    if not (form and panelData and PanelEnabled()) then return end
    local formWidth, formHeight = form:GetWidth(), form:GetHeight()
    if not formWidth or formWidth <= 0 or not formHeight or formHeight <= 0 then return end
    local scale, base, left, right, top = form:GetEffectiveScale(), form:GetBottom(),
        form:GetLeft(), form:GetRight(), form:GetTop()
    if not (scale and scale > 0 and base and left and right and top) then return end

    local bottomPad = PANEL_BOTTOM_OPEN
    local qualityBox = form.AllocateBestQualityCheckbox
    if qualityBox and not qualityBox:IsForbidden() and qualityBox:IsVisible() then
        bottomPad = PANEL_BOTTOM
    end
    local edge = base + bottomPad
    local low = LowestContent(form, scale, left + PANEL_SIDE, right - PANEL_SIDE, edge)
    local space = (low or top) - edge - CONTENT_GAP
    local mode = "none"
    if space >= PANEL_FULL_H then
        mode = "full"
        PlacePanel(form, true, PANEL_SIDE, bottomPad, formWidth - PANEL_SIDE * 2)
    elseif space >= PANEL_COMPACT_H then
        mode = "compact"
        PlacePanel(form, false, PANEL_SIDE, bottomPad, formWidth - PANEL_SIDE * 2)
    elseif space >= STRIP_H then
        mode = "strip"
        PlaceStrip(form, PANEL_SIDE, bottomPad, formWidth - PANEL_SIDE * 2)
    end
    debug.layout = { pad = bottomPad, low = low, edge = edge, space = space, mode = mode }
end
local queueLayout = Coalesce(LayoutPanel)

local function RefreshPanel()
    local form = currentForm
    if not form then return end
    if not PanelEnabled() then
        if panel then panel:Hide() end
        if stripFrame then stripFrame:Hide() end
        return
    end

    local info = currentRecipe
    if info then info = C_TradeSkillUI.GetRecipeInfo(info.recipeID) or info end
    local chance, yellow, grey, skill, points = ComputeChance(info)
    debug.last = {
        id = info and info.recipeID, chance = chance, yellow = yellow, grey = grey,
        skill = skill, points = points,
    }
    local p = EnsurePanel(form)
    local s = EnsureStrip(form)
    if not chance then
        panelData = nil
        p:Hide()
        s:Hide()
        return
    end
    panelData = { percent = chance, yellow = yellow, grey = grey, skill = skill, points = points }
    SetPanelText(panelData)
    LayoutPanel()
    queueLayout()
end

local function OnFormInit(form, info)
    currentForm = form
    currentRecipe = info
    RefreshPanel()
end

-------------------------------------------------------------------------------
-- Window wiring
-------------------------------------------------------------------------------
local installed
local LIST_EVENTS = {
    "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED", "TRADE_SKILL_CLOSE",
}
local function RegisterListEvents(on)
    for i = 1, #LIST_EVENTS do
        if on then
            events:RegisterEvent(LIST_EVENTS[i])
        else
            events:UnregisterEvent(LIST_EVENTS[i])
        end
    end
end

local queueCloseCheck = Coalesce(function()
    local frame = _G.ProfessionsFrame
    if not (frame and frame:IsShown()) then RegisterListEvents(false) end
end)

local function OnListChanged()
    local before = cachedEffective
    ForgetSkill()
    local after = CurrentSkill()
    if before ~= nil and before ~= (after or false) then
        queueRowPaint()
    end
    RefreshPanel()
end

local function Install()
    local frame = _G.ProfessionsFrame
    if installed or not frame or frame:IsForbidden() then return end
    installed = true
    local page = frame.CraftingPage
    local form = page and page.SchematicForm

    local function OnOpen()
        ForgetSkill()
        queueRowPaint()
        RegisterListEvents(true)
        if form then
            currentForm = form
            currentRecipe = form.GetRecipeInfo and form:GetRecipeInfo() or nil
            RefreshPanel()
        end
    end
    frame:HookScript("OnShow", OnOpen)
    frame:HookScript("OnHide", function() RegisterListEvents(false) end)

    local recipeList = page and page.RecipeList
    if recipeList and recipeList.ScrollBox and ScrollUtil and ScrollUtil.AddInitializedFrameCallback then
        listBox = recipeList.ScrollBox
        ScrollUtil.AddInitializedFrameCallback(listBox, OnRowFrame, nil, false)
        local REASSIGNED = ScrollBoxListMixin and ScrollBoxListMixin.Event
            and ScrollBoxListMixin.Event.OnDataProviderReassigned
        if REASSIGNED and listBox.RegisterCallback then
            listBox:RegisterCallback(REASSIGNED, function() ForgetSkill() end, events)
        end
        queueRowPaint()
    end

    if form and form.Init then
        hooksecurefunc(form, "Init", OnFormInit)
        debug.hooked = true
    end
    if form and form.UpdateOutputItem then
        hooksecurefunc(form, "UpdateOutputItem", function()
            if panelData then queueLayout() end
        end)
    end

    if frame:IsShown() then OnOpen() end
end

-------------------------------------------------------------------------------
-- Slash command
-------------------------------------------------------------------------------
local function Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff8ad4ff" .. text.TITLE .. "|r  " .. message)
end

local function RefreshAfterToggle()
    RefreshPanel()
    queueRowPaint()
end

SLASH_PROFESSIONSKILLUPCHANCE1 = "/psuc"
SLASH_PROFESSIONSKILLUPCHANCE2 = "/skillupchance"
SlashCmdList["PROFESSIONSKILLUPCHANCE"] = function(message)
    local command = (message or ""):lower():match("^%s*(%S*)")
    local db = Settings()
    if command == "row" then
        db.rowChance = (db.rowChance == false)
        queueRowPaint()
        Print(db.rowChance and text.ROW_ON or text.ROW_OFF)
    elseif command == "panel" then
        db.panel = (db.panel == false)
        RefreshAfterToggle()
        Print(db.panel and text.PANEL_ON or text.PANEL_OFF)
    elseif command == "on" then
        db.rowChance, db.panel = true, true
        RefreshAfterToggle()
        Print(text.ALL_ON)
    elseif command == "off" then
        db.rowChance, db.panel = false, false
        RefreshAfterToggle()
        Print(text.ALL_OFF)
    elseif command == "reset" then
        db.rowChance, db.panel = nil, nil
        RefreshAfterToggle()
        Print(text.RESET)
    elseif command == "debug" then
        Print(string.format(text.DEBUG_STATE, tostring(installed), tostring(debug.hooked),
            tostring(panel and panel:IsShown()), tostring(stripFrame and stripFrame:IsShown())))
        local last = debug.last
        if last then
            Print(string.format(text.DEBUG_LAST, tostring(last.id), tostring(last.chance),
                tostring(last.yellow), tostring(last.grey), tostring(last.skill), tostring(last.points)))
        else
            Print(string.format(text.DEBUG_LAST, "-", "-", "-", "-", "-", "-"))
        end
        local layout = debug.layout
        if layout then
            Print(string.format(text.DEBUG_LAYOUT, tostring(layout.pad), tostring(layout.low),
                tostring(layout.space), tostring(layout.mode)))
        else
            Print(string.format(text.DEBUG_LAYOUT, "-", "-", "-", "-"))
        end
    elseif command == "" or command == "status" then
        Print(string.format(text.STATUS, RowEnabled() and text.ON or text.OFF, PanelEnabled() and text.ON or text.OFF))
        Print(text.HELP)
    else
        Print(text.HELP)
    end
end

-------------------------------------------------------------------------------
-- Entry points
-------------------------------------------------------------------------------
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            Settings()
        elseif arg1 == "Blizzard_Professions" then
            Install()
        end
    elseif event == "TRADE_SKILL_CLOSE" then
        queueCloseCheck()
    else
        OnListChanged()
    end
end)
events:RegisterEvent("ADDON_LOADED")
if C_AddOns.IsAddOnLoaded("Blizzard_Professions") then
    Install()
end

-- Helpers for other addons and offline tests.
ns.API = {
    ComputeChance = ComputeChance,
    Breakpoints = Breakpoints,
    ForgetSkill = ForgetSkill,
    RepaintRows = function() queueRowPaint() end,
    RefreshPanel = RefreshPanel,
}
