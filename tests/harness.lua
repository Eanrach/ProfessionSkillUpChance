-- Offline test harness for the rewritten ProfessionSkillUpChance 2.0.
-- Executed by run_tests.py through lupa (Lua 5.5). Syntax is checked separately
-- with luaparse in Lua 5.1 mode, since WoW runs Lua 5.1.
local ADDON_NAME = "ProfessionSkillUpChance"
local unpack = table.unpack or unpack

local function eq(got, want, msg)
    if got ~= want then
        error(("TEST FAIL: %s (got %s, want %s)"):format(msg, tostring(got), tostring(want)), 2)
    end
end
local function ok(cond, msg)
    if not cond then error("TEST FAIL: " .. msg, 2) end
end
local passed = 0
local function pass(name)
    passed = passed + 1
    print("PASS  " .. name)
end

-------------------------------------------------------------------------------
-- WoW API stubs
-------------------------------------------------------------------------------
local timers = {}
local function FlushTimers()
    local n = 0
    while #timers > 0 do
        n = n + 1
        if n > 100 then error("timer loop") end
        local fn = table.remove(timers, 1)
        fn()
    end
end

local Obj = {}
Obj.__index = Obj
local allFrames = {}
local function NewObj(kind, parent, isFrame)
    local o = setmetatable({
        _kind = kind, _parent = parent,
        _children = {}, _regions = {},
        _w = 0, _h = 0, _left = 0, _bottom = 0,
        _shown = true, _forbidden = false,
        _text = "", _color = { 1, 1, 1, 1 },
        _events = {}, _scripts = {}, _hooks = {},
    }, Obj)
    -- Only font strings have GetText in WoW; textures and frames do not.
    if kind ~= "FontString" then o.GetText = false end
    if parent then
        if isFrame then table.insert(parent._children, o) else table.insert(parent._regions, o) end
    end
    if isFrame then allFrames[#allFrames + 1] = o end
    return o
end

function Obj:SetPoint(p, rel, rp, x, y) self._point = { p, rel, rp, x, y } end
function Obj:ClearAllPoints() self._point = nil end
function Obj:SetAllPoints(other)
    self._allPoints = other or true
end
function Obj:SetSize(w, h) self._w, self._h = w, h end
function Obj:SetWidth(w) self._w = w end
function Obj:SetHeight(h) self._h = h end
function Obj:GetWidth() return self._w end
function Obj:GetHeight() return self._h end
function Obj:SetShown(b) self._shown = b and true or false end
function Obj:Show() self._shown = true end
function Obj:Hide() self._shown = false end
function Obj:IsShown() return self._shown end
function Obj:IsVisible()
    local o = self
    while o do
        if not o._shown then return false end
        o = o._parent
    end
    return true
end
function Obj:IsForbidden() return self._forbidden end
function Obj:GetLeft() return self._left end
function Obj:GetRight() return self._left + self._w end
function Obj:GetBottom() return self._bottom end
function Obj:GetTop() return self._bottom + self._h end
function Obj:GetEffectiveScale() return 1 end
function Obj:GetParent() return self._parent end
function Obj:GetChildren() return unpack(self._children) end
function Obj:GetRegions() return unpack(self._regions) end
function Obj:GetName() return self._name end
function Obj:SetText(t) self._text = (t == nil) and "" or tostring(t) end
function Obj:GetText() return self._text end
function Obj:SetTextColor(r, g, b, a) self._color = { r, g, b, a or 1 } end
function Obj:GetTextColor() return unpack(self._color) end
function Obj:SetFontObject(f) self._font = f end
function Obj:GetAlpha() return self._alpha or 1 end
function Obj:SetAlpha(a) self._alpha = a end
function Obj:SetJustifyH() end
function Obj:SetWordWrap() end
function Obj:SetMaxLines() end
function Obj:SetColorTexture(r, g, b, a) self._color = { r, g, b, a } end
function Obj:GetStringWidth() return #self._text * 6 end
function Obj:GetUnboundedStringWidth() return #self._text * 6 end
function Obj:SetFrameLevel(l) self._frameLevel = l end
function Obj:GetFrameLevel() return self._frameLevel or 1 end
function Obj:SetScript(name, fn) self._scripts[name] = fn end
function Obj:HookScript(name, fn)
    self._hooks[name] = self._hooks[name] or {}
    table.insert(self._hooks[name], fn)
end
function Obj:FireHook(name, ...)
    local h = self._hooks[name]
    if h then for i = 1, #h do h[i](self, ...) end end
end
function Obj:RegisterEvent(e) self._events[e] = true end
function Obj:UnregisterEvent(e) self._events[e] = nil end
function Obj:CreateFontString() return NewObj("FontString", self, false) end
function Obj:CreateTexture() return NewObj("Texture", self, false) end
function Obj:IsMouseOver() return false end

function CreateFrame(kind, name, parent, template)
    local f = NewObj(kind, parent, true)
    f._name = name
    if name then _G[name] = f end
    return f
end

local function FireEventGlobal(event, ...)
    for i = 1, #allFrames do
        local f = allFrames[i]
        if f._events[event] then
            local h = f._scripts.OnEvent
            if h then h(f, event, ...) end
        end
    end
end

function wipe(t)
    for k in pairs(t) do t[k] = nil end
end
function issecurevariable() return false end
function issecretvalue() return false end
function hooksecurefunc(a, b, c)
    local target, name, fn
    if type(a) == "table" then target, name, fn = a, b, c
    else target, name, fn = _G, a, b end
    local orig = target[name]
    target[name] = function(...)
        local r = orig and orig(...) or nil
        fn(...)
        return r
    end
end

GetLocale = function() return "zhCN" end
C_AddOns = { IsAddOnLoaded = function(name) return name == "Blizzard_Professions" end }
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
GameFontNormalSmall = { name = "GameFontNormalSmall" }
GameFontHighlight = { name = "GameFontHighlight" }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = {
    messages = {},
    AddMessage = function(self, msg) self.messages[#self.messages + 1] = msg end,
}
local function Slash(input)
    assert(SlashCmdList["PROFESSIONSKILLUPCHANCE"], "slash command not registered")
    SlashCmdList["PROFESSIONSKILLUPCHANCE"](input)
end
local function LastChat()
    local m = DEFAULT_CHAT_FRAME.messages
    return m[#m]
end

ScrollUtil = {
    AddInitializedFrameCallback = function(box, cb, owner, once)
        box._initCallback = cb
        box._initOwner = owner
    end,
}
ScrollBoxListMixin = { Event = { OnDataProviderReassigned = "OnDataProviderReassigned" } }

-- Game state stubs
local profState = { skillLevel = 50, skillModifier = 0, localMode = true }
local highestFn
Professions = {
    GetProfessionInfo = function()
        return { skillLevel = profState.skillLevel, skillModifier = profState.skillModifier }
    end,
    InLocalCraftingMode = function() return profState.localMode end,
    GetHighestLearnedRecipe = function(info)
        if highestFn then return highestFn(info) end
        return info
    end,
}
local recipes = {}
C_TradeSkillUI = { GetRecipeInfo = function(id) return recipes[id] end }

-------------------------------------------------------------------------------
-- Professions window stub (12.1.7 shape)
-------------------------------------------------------------------------------
local pf = CreateFrame("Frame", "ProfessionsFrame", nil)
pf._w, pf._h, pf._left, pf._bottom = 640, 520, 100, 100
local page = CreateFrame("Frame", nil, pf)
local form = CreateFrame("Frame", nil, page)
form._w, form._h, form._left, form._bottom = 300, 400, 400, 120
form.Init = function(self, recipeInfo) self._lastInit = recipeInfo end
form.UpdateOutputItem = function(self) self._outputUpdates = (self._outputUpdates or 0) + 1 end
form._currentRecipe = nil
form.GetRecipeInfo = function(self) return self._currentRecipe end
local description = form:CreateFontString(nil, "OVERLAY")
description:SetText("Crafting description")
description._left, description._bottom, description._w, description._h = 400, 300, 200, 10
form.Description = description

local qualityBox = CreateFrame("CheckButton", nil, form)
qualityBox._w, qualityBox._h = 26, 26
qualityBox._left, qualityBox._bottom = 430, 140
qualityBox:Hide()
form.AllocateBestQualityCheckbox = qualityBox

local recipeList = CreateFrame("Frame", nil, page)
local box = NewObj("ScrollBox", recipeList, true)
box._w, box._h = 200, 300
box._frames = {}
box._dataProvider = {}
function box:ForEachFrame(fn)
    for i = 1, #self._frames do fn(self._frames[i].btn, self._frames[i].node) end
end
function box:GetDataProvider() return self._dataProvider end
function box:RegisterCallback(event, fn, owner)
    self._callbacks = self._callbacks or {}
    self._callbacks[event] = fn
end
recipeList.ScrollBox = box

page.SchematicForm = form
page.RecipeList = recipeList
pf.CraftingPage = page

-------------------------------------------------------------------------------
-- Load the addon
-------------------------------------------------------------------------------
local ns = {}
local function Load(name, src)
    local chunk = assert(load(src, "@" .. name))
    chunk(ADDON_NAME, ns)
end
Load("Locales.lua", SRC_LOCALES)
Load("Breakpoints.lua", SRC_BREAKPOINTS)
local rawData, rawBuild = ns.BREAKPOINTS, ns.BREAKPOINTS_BUILD
assert(type(rawData) == "string" and #rawData > 50000, "Breakpoints.lua did not set ns.BREAKPOINTS")
assert(rawBuild == "12.1.7.71586", "build tag")
Load("Core.lua", SRC_CORE)
ok(type(ns.API) == "table" and type(ns.API.ComputeChance) == "function", "API exposed")
ok(box._initCallback, "scroll box frame callback registered")
FlushTimers()

local function MakeRecipe(over)
    local r = {
        recipeID = 1, skillLineAbilityID = 1353, relativeDifficulty = 1,
        learned = true, canSkillUp = true, numSkillUps = 1, name = "Test Recipe",
    }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
end
local function ChanceWith(prof, info)
    profState.skillLevel = prof.skill or 0
    profState.skillModifier = prof.mod or 0
    profState.localMode = prof.localMode ~= false
    ns.API.ForgetSkill()
    return ns.API.ComputeChance(info)
end
local function FindFrames()
    local p, s
    for i = 1, #form._children do
        local k = form._children[i]
        if k.bar then p = k elseif k.value then s = k end
    end
    return p, s
end
local function TogglePanelTwice()
    Slash("panel")
    Slash("panel")
    FlushTimers()
end

-------------------------------------------------------------------------------
-- 1. Breakpoint data
-------------------------------------------------------------------------------
do
    local bps = ns.API.Breakpoints()
    eq(bps[1353][1], 40, "yellow of 1353"); eq(bps[1353][2], 70, "grey of 1353")
    eq(bps[1355][1], 45, "yellow of 1355"); eq(bps[1355][2], 75, "grey of 1355")
    eq(bps[1356][1], 30, "yellow of 1356"); eq(bps[1356][2], 60, "grey of 1356")
    eq(bps[999999999], nil, "unknown id has no breakpoints")
    local count, bad = 0, 0
    for id, yellow, grey in rawData:gmatch("(%d+),(%d+),(%d+);") do
        count = count + 1
        if not (tonumber(id) and tonumber(yellow) > 0 and tonumber(grey) > tonumber(yellow)) then bad = bad + 1 end
    end
    eq(count, 7977, "7977 breakpoint records")
    eq(bad, 0, "every record has yellow > 0 and grey > yellow")
    pass("breakpoint data parses (own format)")
end

-------------------------------------------------------------------------------
-- 2. ComputeChance() math
-------------------------------------------------------------------------------
do
    local r = MakeRecipe()
    local pct, yellow, grey, skill, points = ChanceWith({ skill = 50 }, r)
    eq(pct, 67, "yellow recipe at 50/40/70 -> 67%")
    eq(yellow, 40, "yellow returned"); eq(grey, 70, "grey returned")
    eq(skill, 50, "skill returned"); eq(points, nil, "no points for numSkillUps=1")

    eq(ChanceWith({ skill = 50 }, MakeRecipe({ relativeDifficulty = 2 })), 67, "green difficulty uses the same line")
    eq(ChanceWith({ skill = 30 }, MakeRecipe({ relativeDifficulty = 0 })), 100, "orange below yellow -> 100%")
    eq(ChanceWith({ skill = 50 }, MakeRecipe({ relativeDifficulty = 0 })), 100, "orange by the game -> 100%")
    eq(ChanceWith({ skill = 70 }, MakeRecipe({ relativeDifficulty = 3 })), 0, "trivial at grey -> 0%")
    eq(ChanceWith({ skill = 50 }, MakeRecipe({ relativeDifficulty = 3 })), 0, "trivial by the game -> 0%")
    eq(ChanceWith({ skill = 30 }, r), nil, "yellow recipe below yellow -> none")
    eq(ChanceWith({ skill = 70 }, r), nil, "yellow recipe at grey -> none")

    -- Plain skill first on retail, then the skill with bonuses.
    local _p, _y, _g, used = ChanceWith({ skill = 30, mod = 20 }, r)
    eq(_p, 67, "bonus skill used when plain skill does not fit")
    eq(used, 50, "bonus skill is the one returned")
    _p, _y, _g, used = ChanceWith({ skill = 50, mod = 30 }, r)
    eq(_p, 67, "plain skill preferred when it fits")
    eq(used, 50, "plain skill is the one returned")
    eq(ChanceWith({ skill = 80, mod = 10 }, MakeRecipe({ relativeDifficulty = 2 })), nil,
        "neither skill fits an easy recipe -> none")

    eq(ChanceWith({ skill = 10 }, MakeRecipe({ skillLineAbilityID = 999999999, relativeDifficulty = 0 })), 100,
        "orange without breakpoints -> 100%")
    eq(ChanceWith({ skill = 10 }, MakeRecipe({ skillLineAbilityID = 999999999, relativeDifficulty = 1 })), nil,
        "yellow without breakpoints -> none")

    local _p2, _, _, _, pts = ChanceWith({ skill = 50 }, MakeRecipe({ numSkillUps = 3 }))
    eq(_p2, 67, "pct with points")
    eq(pts, 3, "numSkillUps > 1 returned as points")
    local _, _, _, _, pts1 = ChanceWith({ skill = 50 }, MakeRecipe({ numSkillUps = 1 }))
    eq(pts1, nil, "numSkillUps == 1 shows no points")

    eq(ChanceWith({ skill = 50, localMode = false }, r), nil, "not in local crafting mode -> none")
    eq(ChanceWith({ skill = 50 }, MakeRecipe({ learned = false })), nil, "unlearned -> none")
    eq(ChanceWith({ skill = 50 }, MakeRecipe({ canSkillUp = false })), nil, "cannot skill up -> none")
    eq(ChanceWith({ skill = 0 }, r), nil, "no profession skill -> none")
    pass("ComputeChance() math and guards")
end

-------------------------------------------------------------------------------
-- 3. Recipe rows
-------------------------------------------------------------------------------
local function NewRow(text)
    local row = CreateFrame("Button", nil, recipeList)
    row._w, row._h = 200, 20
    local label = row:CreateFontString(nil, "OVERLAY")
    label:SetText(text or "Test Recipe")
    row.Label = label
    row.SkillUps = CreateFrame("Frame", nil, row)
    row.SkillUps._w = 26
    row.LockedIcon = CreateFrame("Frame", nil, row)
    row.LockedIcon._w = 16
    row.LockedIcon:Hide()
    row.SetCraftableCount = function(self, count) self._craftable = count end
    return row
end
local function NewNode(recipeInfo)
    return { data = { recipeInfo = recipeInfo }, GetData = function(self) return self.data end }
end
local function InitRow(row, recipeInfo, again)
    box._initCallback(nil, row, NewNode(recipeInfo), again)
end
local row1, node1
do
    profState.skillLevel = 50
    profState.skillModifier = 0
    ns.API.ForgetSkill()
    row1 = NewRow("Test Recipe")
    local r1 = MakeRecipe({ recipeID = 101 })
    recipes[101] = r1
    node1 = NewNode(r1)
    box._frames[1] = { btn = row1, node = node1 }
    box._initCallback(nil, row1, node1, false)
    local pct = row1._regions[2]
    ok(pct and pct:GetText() == "67%", "row shows 67%")
    eq(pct._color[1], 1.00, "row chance color r"); eq(pct._color[2], 0.82, "row chance color g")
    eq(pct._color[3], 0.00, "row chance color b")
    ok(row1.Label:GetWidth() == 66, "label keeps its text width when there is room, got " .. tostring(row1.Label:GetWidth()))
    pass("row shows the chance in the difficulty color")

    -- "100%" is auto-sized: no fixed width that clips it.
    local row100 = NewRow("Certain Recipe")
    InitRow(row100, MakeRecipe({ recipeID = 105, relativeDifficulty = 0 }), false)
    local pct100 = row100._regions[2]
    eq(pct100:GetText(), "100%", "certain recipes show 100%")
    eq(pct100._w, 0, "chance text has no fixed width")
    pass("100% shows in full")

    -- A skill change repaints rows.
    profState.skillLevel = 55
    FireEventGlobal("TRADE_SKILL_LIST_UPDATE")
    FlushTimers()
    eq(pct:GetText(), "50%", "row follows the new skill (55/40/70 -> 50%)")
    pass("row repaints after skill change")

    -- Highest learned rank of a multi-rank recipe.
    local lower = MakeRecipe({ recipeID = 102 })
    local higher = MakeRecipe({ recipeID = 103, skillLineAbilityID = 1355, relativeDifficulty = 1 })
    lower.highest = higher
    highestFn = function(info) return info.highest end
    local row2 = NewRow("Ranked Recipe")
    InitRow(row2, lower, false)
    local pct2 = row2._regions[2]
    eq(pct2:GetText(), "67%", "row uses the highest learned rank (55/45/75 -> 67%)")
    highestFn = nil
    pass("row uses the highest learned rank")

    -- Locked recipe: no chance while locked.
    profState.skillLevel = 60
    row1.LockedIcon:Show()
    FireEventGlobal("TRADE_SKILL_LIST_UPDATE")
    FlushTimers()
    eq(pct:GetText(), "", "locked recipe shows no chance")
    profState.skillLevel = 65
    row1.LockedIcon:Hide()
    FireEventGlobal("TRADE_SKILL_LIST_UPDATE")
    FlushTimers()
    eq(pct:GetText(), "17%", "unlocked recipe shows the chance again")
    pass("locked recipes hide the chance")

    -- /psuc row toggle
    Slash("row")
    FlushTimers()
    eq(pct:GetText(), "", "row chance switched off")
    ok(LastChat():find("关闭", 1, true) ~= nil, "row off message")
    Slash("row")
    FlushTimers()
    eq(pct:GetText(), "17%", "row chance switched back on")
    ok(LastChat():find("打开", 1, true) ~= nil, "row on message")
    pass("row toggle via /psuc row")

    local row3 = NewRow("No skill-up")
    InitRow(row3, MakeRecipe({ recipeID = 104, canSkillUp = false }), false)
    eq(row3._regions[2]:GetText(), "", "ineligible recipe shows no chance")
    pass("ineligible row shows no chance")
end

-------------------------------------------------------------------------------
-- 4. Panel
-------------------------------------------------------------------------------
do
    profState.skillLevel = 50
    profState.skillModifier = 0
    profState.localMode = true
    highestFn = nil
    local r = MakeRecipe({ recipeID = 201 })
    recipes[201] = r
    description._bottom = 300
    ns.API.ForgetSkill()
    form._currentRecipe = r
    form:Init(r)
    FlushTimers()
    local panel, strip = FindFrames()
    ok(panel and strip, "panel and strip created")
    ok(panel:IsShown(), "full panel shown")
    ok(not strip:IsShown(), "strip hidden")
    eq(panel._h, 96, "full panel height")
    eq(panel._w, 244, "full panel width")
    eq(panel.level:GetText(), "技能等级：50", "level line")
    eq(panel.chance:GetText(), "67% 几率", "chance line")
    eq(panel.chance._color[2], 0.82, "chance text yellow below the green start")
    eq(panel.title:GetText(), "升点几率", "panel title")
    ok(panel.title:IsShown(), "full panel shows its title")
    eq(panel.ticks[2]:GetText(), "40", "yellow tick")
    eq(panel.ticks[3]:GetText(), "55", "green tick")
    eq(panel.ticks[4]:GetText(), "70", "grey tick")
    pass("full panel at the bottom of the form")

    -- Compact panel: 56..95 px of space.
    description._bottom = 200
    TogglePanelTwice()
    ok(panel:IsShown(), "compact panel shown")
    eq(panel._h, 56, "compact panel height")
    ok(not panel.title:IsShown(), "compact panel hides its title")
    pass("compact panel when space is short")

    -- One-line strip: 24..55 px of space.
    description._bottom = 170
    TogglePanelTwice()
    ok(not panel:IsShown(), "panel hidden for the strip")
    ok(strip:IsShown(), "strip shown")
    eq(strip._h, 24, "strip height")
    eq(strip._w, 244, "strip width")
    eq(strip.value:GetText(), "67% 几率", "strip value")
    ok(strip.title:IsShown(), "strip title fits")
    pass("single-line strip when only a little space is left")

    -- No space: everything hides.
    description._bottom = 140
    TogglePanelTwice()
    ok(not panel:IsShown() and not strip:IsShown(), "nothing shown without room")
    pass("panel steps aside without room")

    -- The best-quality checkbox reserves the higher bottom margin.
    description._bottom = 300
    qualityBox:Show()
    TogglePanelTwice()
    ok(panel:IsShown(), "panel shown above the quality checkbox")
    eq(panel._h, 96, "full height while the checkbox is visible")
    eq(panel._point[5], 52, "bottom margin 52 with the quality checkbox")
    qualityBox:Hide()
    TogglePanelTwice()
    eq(panel._point[5], 8, "bottom margin 8 without the quality checkbox")
    pass("bottom margin follows the quality checkbox")

    -- Content drawn by another addon (here a visible texture) over the bottom
    -- area limits the panel: it falls back to the strip.
    local otherPanel = CreateFrame("Frame", nil, form)
    otherPanel._left, otherPanel._bottom, otherPanel._w, otherPanel._h = 410, 180, 200, 80
    local otherTex = otherPanel:CreateTexture(nil, "ARTWORK")
    otherTex._left, otherTex._bottom, otherTex._w, otherTex._h = 410, 180, 200, 80
    TogglePanelTwice()
    ok(not panel:IsShown(), "panel yields to a visible foreign texture at the bottom")
    ok(strip:IsShown(), "strip shown instead")
    otherPanel:Hide()
    TogglePanelTwice()
    ok(panel:IsShown(), "full panel returns once the foreign texture is hidden")
    pass("visible foreign content limits the panel")

    -- A skin backdrop inset 1px over the whole form (NDui style) is ignored.
    local skinBackdrop = CreateFrame("Frame", nil, form)
    skinBackdrop._left, skinBackdrop._bottom = form._left + 1, form._bottom + 1
    skinBackdrop._w, skinBackdrop._h = form._w - 2, form._h - 2
    TogglePanelTwice()
    ok(panel:IsShown(), "inset skin backdrop does not hide the panel")
    eq(panel._h, 96, "full panel with a skin backdrop present")
    skinBackdrop:Hide()
    pass("inset skin backdrop is ignored")

    -- The crafting-details box counts by what it draws.
    local details = CreateFrame("Frame", nil, form)
    details._left, details._bottom, details._w, details._h = 410, 180, 200, 80
    local detailsTex = details:CreateTexture(nil, "ARTWORK")
    detailsTex._left, detailsTex._bottom, detailsTex._w, detailsTex._h = 410, 180, 200, 80
    TogglePanelTwice()
    ok(strip:IsShown() and not panel:IsShown(), "visible details art at bottom 180 leaves room for the strip only")
    details:Hide()
    TogglePanelTwice()
    ok(panel:IsShown() and not strip:IsShown(), "panel returns when the details box hides")
    pass("details box counted by its drawn regions")

    -- More than one skill point at once.
    local rp = MakeRecipe({ recipeID = 202, numSkillUps = 3 })
    recipes[202] = rp
    form._currentRecipe = rp
    ns.API.ForgetSkill()
    form:Init(rp)
    FlushTimers()
    eq(panel.chance:GetText(), "67% 几率（+3 点）", "points in the chance line")
    eq(strip.value:GetText(), "67% 几率（+3 点）", "points in the strip text")
    pass("panel shows skill points above one")

    -- /psuc panel toggles the panel; switching it back re-shows it.
    Slash("panel")
    ok(not panel:IsShown() and not strip:IsShown(), "panel switched off")
    ok(LastChat():find("关闭", 1, true) ~= nil, "panel off message")
    Slash("panel")
    FlushTimers()
    ok(panel:IsShown(), "panel back on")
    eq(panel.chance:GetText(), "67% 几率（+3 点）", "panel text restored")
    pass("panel toggle via /psuc panel")

    -- Late layout data moves the content bottom; UpdateOutputItem refits.
    description._bottom = 200
    form:UpdateOutputItem()
    FlushTimers()
    ok(panel:IsShown() and panel._h == 56, "UpdateOutputItem refits to compact")
    description._bottom = 300
    form:UpdateOutputItem()
    FlushTimers()
    ok(panel:IsShown() and panel._h == 96, "UpdateOutputItem refits back to full")
    pass("UpdateOutputItem refit hook")

    -- Window reopens with a recipe already selected: OnShow reads it from the form.
    local r3 = MakeRecipe({ recipeID = 203 })
    recipes[203] = r3
    form._currentRecipe = r3
    ns.API.ForgetSkill()
    pf:FireHook("OnHide")
    pf:Show()
    pf:FireHook("OnShow")
    FlushTimers()
    ok(panel:IsShown(), "OnShow shows the panel for the already-selected recipe")
    eq(panel.chance:GetText(), "67% 几率", "OnShow uses the form's current recipe")
    pass("window open refreshes the panel for the current recipe")
end

-------------------------------------------------------------------------------
-- 5. Events and commands
-------------------------------------------------------------------------------
do
    profState.skillLevel = 50
    FireEventGlobal("TRADE_SKILL_LIST_UPDATE")
    FlushTimers()
    profState.skillLevel = 70
    FireEventGlobal("TRADE_SKILL_LIST_UPDATE")
    FlushTimers()
    local r = MakeRecipe({ recipeID = 201, relativeDifficulty = 3, canSkillUp = false })
    recipes[201] = r
    form._currentRecipe = r
    ns.API.ForgetSkill()
    form:Init(r)
    FlushTimers()
    local panel, strip = FindFrames()
    ok(not panel:IsShown() and not strip:IsShown(), "no panel for a recipe that cannot skill up")
    pass("panel hides when the recipe can no longer give a point")

    local eventsFrame
    for i = 1, #allFrames do
        if allFrames[i]._events["TRADE_SKILL_LIST_UPDATE"] then eventsFrame = allFrames[i] end
    end
    ok(eventsFrame, "list events registered while the window is open")
    pf:Hide()
    FireEventGlobal("TRADE_SKILL_CLOSE")
    FlushTimers()
    ok(eventsFrame and not eventsFrame._events["TRADE_SKILL_LIST_UPDATE"], "list events dropped on close")
    pf:Show()
    pf:FireHook("OnShow")
    FlushTimers()
    ok(eventsFrame and eventsFrame._events["TRADE_SKILL_LIST_UPDATE"], "list events back on open")
    pass("window open/close event lifecycle")

    local messages = DEFAULT_CHAT_FRAME.messages
    Slash("status")
    ok(messages[#messages - 1]:find("配方行内", 1, true) ~= nil, "status prints")
    Slash("reset")
    FlushTimers()
    eq(_G.ProfessionSkillUpChanceDB.rowChance, nil, "reset clears rowChance")
    eq(_G.ProfessionSkillUpChanceDB.panel, nil, "reset clears panel")
    ok(LastChat():find("已恢复默认设置", 1, true) ~= nil, "reset message")
    pass("status and reset slash commands")

    local first = #messages + 1
    Slash("debug")
    local sawState, sawLayout = false, false
    for i = first, #messages do
        local m = messages[i]
        if m:find("最近计算", 1, true) then sawState = true end
        if m:find("最近布局", 1, true) then sawLayout = true end
    end
    ok(sawState and sawLayout, "debug prints calculation and layout lines")
    pass("debug diagnostics via /psuc debug")
end

print(("ALL TESTS PASSED (%d groups)"):format(passed))
