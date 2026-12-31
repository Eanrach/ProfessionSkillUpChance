-- Profession Skill-Up Chance: built-in texts (Simplified Chinese and English).
local _, ns = ...

local text = {}
ns.L = text

if GetLocale() == "zhCN" then
    text.HEADER = "升级几率"
    text.SKILL_LEVEL = "技能等级：%d"
    text.CHANCE = "%d%% 几率"
    text.CHANCE_POINTS = "%d%% 几率（+%d 点）"

    text.TITLE = "专业升级几率"
    text.STATUS = "配方行内：%s；配方面板：%s"
    text.ON = "开"
    text.OFF = "关"
    text.ROW_ON = "配方行内几率已打开。"
    text.ROW_OFF = "配方行内几率已关闭。"
    text.PANEL_ON = "配方面板已打开。"
    text.PANEL_OFF = "配方面板已关闭。"
    text.ALL_ON = "配方行内几率与配方面板已全部打开。"
    text.ALL_OFF = "配方行内几率与配方面板已全部关闭。"
    text.RESET = "已恢复默认设置。"
    text.HELP = "可用命令：/psuc row 开关行内几率；/psuc panel 开关配方面板；/psuc on 全部打开；/psuc off 全部关闭；/psuc status 查看状态；/psuc reset 恢复默认；/psuc debug 输出诊断。"

    text.DEBUG_STATE = "安装：%s，初始化钩子：%s，面板：%s，单行条：%s"
    text.DEBUG_LAST = "最近计算：配方 %s，几率 %s%%，黄 %s，灰 %s，技能 %s，加点 %s"
    text.DEBUG_LAYOUT = "最近布局：底距 %s，内容最低点 %s，可用空间 %s，模式 %s"
else
    text.HEADER = "SKILL UP"
    text.SKILL_LEVEL = "Skill: %d"
    text.CHANCE = "%d%% chance"
    text.CHANCE_POINTS = "%d%% chance (+%d points)"

    text.TITLE = "Profession Skill-Up Chance"
    text.STATUS = "Recipe rows: %s; recipe panel: %s"
    text.ON = "on"
    text.OFF = "off"
    text.ROW_ON = "Chance on recipe rows: on."
    text.ROW_OFF = "Chance on recipe rows: off."
    text.PANEL_ON = "Recipe panel: on."
    text.PANEL_OFF = "Recipe panel: off."
    text.ALL_ON = "Recipe rows and recipe panel: on."
    text.ALL_OFF = "Recipe rows and recipe panel: off."
    text.RESET = "Defaults restored."
    text.HELP = "Commands: /psuc row toggles the chance on recipe rows; /psuc panel toggles the recipe panel; /psuc on or /psuc off toggles both; /psuc status shows the state; /psuc reset restores defaults; /psuc debug prints diagnostics."

    text.DEBUG_STATE = "Installed: %s, Init hook: %s, panel: %s, strip: %s"
    text.DEBUG_LAST = "Last calculation: recipe %s, chance %s%%, yellow %s, grey %s, skill %s, points %s"
    text.DEBUG_LAYOUT = "Last layout: bottom pad %s, lowest content %s, space %s, mode %s"
end
