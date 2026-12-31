# ProfessionSkillUpChance（专业升级几率）

魔兽世界正式服插件。它在专业窗口的两个位置显示配方升级几率：配方列表每行行尾的百分比，以及选中配方后窗体下方的“升级几率”面板。

- 当前版本：2.0.3
- 适用客户端：正式服 12.x（TOC Interface 120000–120200）
- 界面语言：简体中文（zhCN）与英文（其他客户端回退英文）
- 随包数据：暴雪 `SkillLineAbility` 表，构建 12.1.7.71586，7977 条断点
- 第三方依赖：无
- 许可：MIT

## 功能

### 配方列表行尾的几率

- 每个配方行右端显示该配方本次制作的升级几率，例如 `100%`、`86%`、`14%`、`0%`。
- 文字颜色与游戏内配方难度一致：橙（Optimal）、黄（Medium）、绿（Easy）、灰（Trivial）。
- 百分比文字不设固定宽度，三位数的 `100%` 完整显示；配方名称宽度自动扣减，不会压住百分比。
- 多阶级配方按已学会的最高阶级显示。
- 未学会的配方、游戏标记为不能升级的配方、被锁定的配方不显示百分比。
- `/psuc row` 可关闭行内几率。

### 配方下方的升级几率面板

- 选中配方后，在配方窗体底部显示面板。
- 第一行左侧为“技能等级：当前值”，右侧为“NN% 几率”；单次升级获得大于 1 点时追加“（+N 点）”。
- 断点条由橙、黄、绿、灰四段组成，黄、绿、灰位置下方标出对应等级，白色竖线标出本次计算所用的技能等级。
- 几率文字颜色：100% 为橙、0% 为灰；0% 到 100% 之间，所用技能等级低于黄灰中点时为黄，否则为绿。
- 按窗体底部剩余空间自动切换布局：
  - 96px 及以上：完整面板（带标题“升级几率”）。
  - 56px 及以上：无标题紧凑面板，保留技能等级、几率、断点条。
  - 24px 及以上：单行条（标题 + 文本）。
  - 更小：隐藏。
- 底部边距：显示“使用最佳品质材料”复选框时为 52px，否则为 8px。
- 避让规则：只统计实际绘制出来的文字与纹理；覆盖（允许每边 6% 内缩）整个窗体的背景框按背景处理，不计为内容。NDui 等界面的内缩背景框不会让面板消失；其他插件真实绘制的文字或纹理仍会让面板让位。
- `/psuc panel` 可关闭面板。

### 刷新时机

- 技能等级或技能加成变化（获得升级点数）。
- 切换选中配方。
- 配方列表重建、搜索或筛选。
- 打开专业窗口时读取当前配方刷新。
- 游戏更新配方数据时（`SchematicForm` 的 `UpdateOutputItem`）。

### 显示条件

- 配方需为已学会、可升级、未被锁定。
- 仅在本机制作模式（`Professions.InLocalCraftingMode()`）下显示；顾客订单等其他模式不显示。
- 缺少断点数据的配方：难度为橙时行内仍显示 100%，其余情况不显示。

## 界面示意

以下为按插件实际文案离线绘制的示意图，不是游戏内截图；真实效果以游戏内为准。

![配方列表行尾的升级几率](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-rows.png)

![配方下方的升级几率面板](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-panel.png)

## 安装

1. 下载 `ProfessionSkillUpChance-v2.0.3.zip`。
2. 解压到正式服插件目录 `World of Warcraft\_retail_\Interface\AddOns\`，确认最终路径为 `...\Interface\AddOns\ProfessionSkillUpChance\ProfessionSkillUpChance.toc`。
3. 重启游戏，或在游戏内输入 `/reload`。
4. 在角色选择界面的插件列表中确认启用“专业升级几率”（英文客户端为 Profession Skill-Up Chance）。
5. 打开任一专业窗口（炼金、锻造、裁缝、附魔、工程学等），切换到“配方”页。

不需要安装其他库或插件。

## 命令与设置

| 命令 | 作用 |
| --- | --- |
| `/psuc` 或 `/psuc status` | 查看行内与面板的开关状态、命令帮助 |
| `/psuc row` | 开关配方列表行尾几率 |
| `/psuc panel` | 开关配方下方的面板 |
| `/psuc on` | 两项全部打开 |
| `/psuc off` | 两项全部关闭 |
| `/psuc reset` | 恢复默认（两项均打开） |
| `/psuc debug` | 输出安装状态、最近一次计算与最近一次布局诊断 |

设置保存在账号级 SavedVariables `ProfessionSkillUpChanceDB` 中：`rowChance`（默认 `true`）、`panel`（默认 `true`）。

## 升级几率怎么算

- 断点来自暴雪游戏数据表 `SkillLineAbility`：黄等级取 `TrivialSkillLineRankLow`，灰等级取 `TrivialSkillLineRankHigh`。
- 橙（Optimal）：必定升级，显示 100%。
- 灰（Trivial）：不会升级，显示 0%。
- 黄到灰之间按直线计算：`几率 = floor((灰 - 技能) / (灰 - 黄) * 100 + 0.5)`。
- 绿色配色从黄、灰的中点 `floor((黄 + 灰) / 2)` 开始。
- 例：某配方黄等级 80、灰等级 170。技能 120 时为 `(170-120)/(170-80)×100 = 55.56`，取 56%；技能 130 时为 44%；技能 80 时为 100%；技能达到 170 后为 0%。绿色从 125 开始。
- 技能加成：正式服先按基础技能等级判断配方是否落在游戏报告的难度区间；不符合时再用计入技能加成的等级；两者都不符合的黄、绿配方不显示几率。
- 断点条范围：从 `max(1, 黄 - (灰 - 黄))` 画到 `灰 + max(6, floor((灰 - 起点) * 0.08))`；白线为本次计算所用的技能等级。

## 数据与更新

- 随包构建 `Breakpoints.lua` 由暴雪 `SkillLineAbility` 表（构建 12.1.7.71586，经 wago.tools 导出 CSV）生成。
- 过滤条件：`TrivialSkillLineRankLow > 0` 且 `TrivialSkillLineRankHigh > TrivialSkillLineRankLow`，当前构建共 7977 条。
- 文件格式：`"技能行能力ID,黄等级,灰等级;"` 重复，按 ID 升序。
- 游戏更新后，用随包脚本重新生成：

```
python tools/generate_breakpoints.py SkillLineAbility.csv 构建号 ProfessionSkillUpChance/Breakpoints.lua
```

- 未收录的配方不显示几率；不会把错误的断点套到新配方上。

## 兼容性

- 不修改暴雪原有脚本逻辑；只通过 `hooksecurefunc` 挂钩 `SchematicForm:Init`、`UpdateOutputItem` 与配方行的 `SetCraftableCount`，其余均为自建框体与纹理。
- 与 NDui 等界面插件共存：整窗体内缩背景框按背景处理，不参与避让统计。
- 若同时启用 EllesmereUI 的“专业窗口美化”模块，可能出现两套几率显示；可用各自开关关闭（本插件：`/psuc row`、`/psuc panel`）。
- Auctionator 的制造信息等挂在窗体上的文字/框体按实际绘制内容参与避让。
- 不适用于经典旧世、探索赛季、周年服、Mists 等非正式服客户端。

## 故障排查

- 确认插件已在角色选择界面的插件列表中启用，并已 `/reload` 或重启。
- `/psuc status` 查看两个开关是否打开。
- `/psuc debug` 输出安装状态、最近一次计算（配方、几率、黄/灰断点、所用技能、点数）与最近一次布局（底距、内容最低点、可用空间、模式 `full` / `compact` / `strip` / `none`）。
- 面板不显示时：若 debug 的“模式”为 `none`，表示当前窗体底部没有可用空间或配方不满足显示条件；可先 `/psuc panel` 关闭再打开以重试布局。
- 反馈问题时请附 `/psuc debug` 输出、复现步骤与截图。

## 更新记录

### 2.0.3

- 修正措辞：统一使用“升级”。
- 扩写 CurseForge 中英文描述与 Summary。
- 功能、数据与 2.0.2 相同。

### 2.0.2

- 界面文案、描述文件与平台描述统一使用“升级”措辞。

### 2.0.1

- 图标改为无文字图形。
- TOC 增加本地化标题与说明字段。
- 新增英文 README 与双语平台描述。

### 2.0.0

- 首个公开版本，独立实现，MIT 许可。
- 配方列表行内百分比与配方下方的升级几率面板。
- 断点数据从暴雪 `SkillLineAbility` 表生成，生成脚本随包提供。

## 许可与来源

本插件为独立实现，不包含 EllesmereUI 的代码或数据文件。代码、文档与自带断点表以 MIT 许可发布。断点数值来自暴雪游戏数据表；插件的使用同时受暴雪用户协议与插件政策约束。不附属于 Blizzard Entertainment，也未获其认可。

## 链接

- GitHub：https://github.com/Eanrach/ProfessionSkillUpChance
- GitHub Releases：https://github.com/Eanrach/ProfessionSkillUpChance/releases/tag/v2.0.3
- 新手盒子：https://www.wclbox.com/games/1/PluginItem/51214

---

# ProfessionSkillUpChance

A World of Warcraft retail addon that shows the profession upgrade chance in two places: a percentage at the end of every recipe row, and an "upgrade chance" panel below the selected recipe.

- Version: 2.0.3
- Client: Retail 12.x (TOC Interface 120000–120200)
- UI languages: Simplified Chinese (zhCN) and English (fallback for other clients)
- Bundled data: Blizzard `SkillLineAbility` table, build 12.1.7.71586, 7977 breakpoint records
- Dependencies: none
- License: MIT

## Features

### Chance at the end of each recipe row

- Shows the upgrade chance at the right end of each recipe row, e.g. `100%`, `86%`, `14%`, `0%`.
- The text colour matches the game's recipe difficulty: orange (Optimal), yellow (Medium), green (Easy), grey (Trivial).
- The percentage has no fixed width, so `100%` is never clipped; the recipe name shrinks to make room.
- Multi-rank recipes are evaluated at the highest learned rank.
- Unlearned recipes, recipes that cannot give an upgrade, and locked recipes show no percentage.
- `/psuc row` toggles the row chance.

### Upgrade chance panel below the recipe

- Appears at the bottom of the recipe form for the selected recipe.
- First line: "Skill: current value" on the left, "NN% chance" on the right; when one craft gives more than 1 point, "(+N points)" is appended.
- The bar has four segments (orange, yellow, green, grey) with the yellow, green and grey levels printed below and a white marker at the skill level used for the calculation.
- Chance colour: orange at 100%, grey at 0%; in between it is yellow while the calculated skill is below the yellow/grey midpoint, otherwise green.
- Layout follows the free space below the recipe:
  - 96px or more: full panel with the "SKILL UP" title.
  - 56px or more: compact panel without the title, keeping skill, chance and bar.
  - 24px or more: single-line strip.
  - less: hidden.
- Bottom margin: 52px when the "use best quality reagents" checkbox is shown, otherwise 8px.
- Overlap avoidance counts only what is actually drawn (visible text and textures). A frame covering (within 6%) the whole form is treated as a backdrop and ignored, so an inset skin background such as NDui's does not hide the panel; real text or panels drawn by other addons still push the panel aside.
- `/psuc panel` toggles the panel.

### Refresh triggers

- Skill level or skill bonus changes (a point is gained).
- Selecting another recipe.
- Recipe list rebuilds, search or filter changes.
- Opening the profession window (reads the current recipe).
- Recipe data updates (`SchematicForm:UpdateOutputItem`).

### Show conditions

- The recipe must be learned, able to give an upgrade, and not locked.
- Shown only in local crafting mode (`Professions.InLocalCraftingMode()`); customer orders and other modes are not shown.
- Recipes without breakpoint data: an orange recipe still shows 100% on the row; other cases show nothing.

## Preview

Offline renders using the addon's actual strings; not in-game screenshots. Actual display depends on your client.

![Upgrade chance at the end of recipe rows](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-rows.png)

![Upgrade chance panel below the recipe](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-panel.png)

## Installation

1. Download `ProfessionSkillUpChance-v2.0.3.zip`.
2. Extract into `World of Warcraft\_retail_\Interface\AddOns\`; the final path must be `...\Interface\AddOns\ProfessionSkillUpChance\ProfessionSkillUpChance.toc`.
3. Restart the game or type `/reload`.
4. In the AddOns list on the character screen, enable "Profession Skill-Up Chance" (显示为“专业升级几率” on zhCN clients).
5. Open any profession window (Alchemy, Blacksmithing, Tailoring, Enchanting, Engineering, ...) and go to the Recipes page.

No libraries or other addons are required.

## Commands and settings

| Command | Effect |
| --- | --- |
| `/psuc` or `/psuc status` | Show the row/panel switches and command help |
| `/psuc row` | Toggle the chance at the end of recipe rows |
| `/psuc panel` | Toggle the panel below the recipe |
| `/psuc on` | Turn both on |
| `/psuc off` | Turn both off |
| `/psuc reset` | Restore defaults (both on) |
| `/psuc debug` | Print installation state, the last calculation and the last layout |

Settings live in the account-wide SavedVariables `ProfessionSkillUpChanceDB`: `rowChance` (default `true`), `panel` (default `true`).

## How the chance is calculated

- Breakpoints come from Blizzard's `SkillLineAbility` table: yellow = `TrivialSkillLineRankLow`, grey = `TrivialSkillLineRankHigh`.
- Orange (Optimal): always an upgrade, 100%.
- Grey (Trivial): no longer upgrades, 0%.
- Between yellow and grey the chance is linear: `chance = floor((grey - skill) / (grey - yellow) * 100 + 0.5)`.
- The green colour starts at the midpoint `floor((yellow + grey) / 2)`.
- Example: yellow 80, grey 170. At skill 120 the chance is `(170-120)/(170-80)×100 = 55.56`, shown as 56%; at skill 130 it is 44%; at skill 80 it is 100%; at 170 or above it is 0%. Green starts at 125.
- Skill bonuses: retail is checked with the plain skill level first against the difficulty reported by the game; if that does not fit, the skill including bonuses is tried; yellow/green recipes that fit neither show no chance.
- Bar range: from `max(1, yellow - (grey - yellow))` to `grey + max(6, floor((grey - start) * 0.08))`; the white line is the skill used for the calculation.

## Data and updates

- The bundled `Breakpoints.lua` is generated from Blizzard's `SkillLineAbility` table (build 12.1.7.71586, CSV exported via wago.tools).
- Filter: `TrivialSkillLineRankLow > 0` and `TrivialSkillLineRankHigh > TrivialSkillLineRankLow`; 7977 records for the current build.
- Record format: `"skillLineAbilityID,yellow,grey;"` repeated, sorted by ID.
- Regenerate after a game patch with the bundled tool:

```
python tools/generate_breakpoints.py SkillLineAbility.csv <build> ProfessionSkillUpChance/Breakpoints.lua
```

- Recipes not present in the data show no chance; no breakpoints are guessed.

## Compatibility

- Does not change Blizzard's script logic; only post-hooks `SchematicForm:Init`, `UpdateOutputItem` and the recipe row's `SetCraftableCount` via `hooksecurefunc`. Everything else is its own frames and textures.
- Coexists with NDui and similar skins: a backdrop frame inset over the whole form is treated as a background and does not block the panel.
- If EllesmereUI's profession window skin module is enabled at the same time, two chance displays may appear; each can be turned off with its own switch (`/psuc row`, `/psuc panel` for this addon).
- Text and frames drawn on the form by other addons (for example Auctionator's crafting info) take part in the overlap avoidance as drawn content.
- Not available for Classic, Season of Discovery, Anniversary, Mists or other non-retail clients.

## Troubleshooting

- Check that the addon is enabled in the character-screen AddOns list, then `/reload` or restart.
- `/psuc status` shows whether both switches are on.
- `/psuc debug` prints installation state, the last calculation (recipe, chance, yellow/grey breakpoints, skill used, points) and the last layout (bottom pad, lowest content, free space, mode `full` / `compact` / `strip` / `none`).
- If the panel is missing and the debug mode is `none`, there is either no free space below the recipe or the recipe does not meet the show conditions; toggle `/psuc panel` off and on to retry the layout.
- When reporting a problem, include the `/psuc debug` output, steps to reproduce and a screenshot.

## Changelog

### 2.0.3

- Wording fixes: unified to "upgrade".
- Expanded the bilingual CurseForge description and summary.
- No functional or data changes since 2.0.2.

### 2.0.2

- Unified the interface, docs and platform descriptions to "upgrade" wording.

### 2.0.1

- Text-free logo; localized TOC title/notes; English README and bilingual platform docs.

### 2.0.0

- First public release, independent implementation under MIT.
- Row percentages and the upgrade chance panel below the recipe.
- Breakpoint data generated from Blizzard's `SkillLineAbility` table; generator included.

## License and credits

Independent implementation. Contains no EllesmereUI code or data files. Code, documentation and the bundled breakpoint table are released under the MIT License. Breakpoint values come from Blizzard's game data; use of the addon is also subject to Blizzard's Terms of Service and add-on policy. Not affiliated with or endorsed by Blizzard Entertainment.

## Links

- GitHub: https://github.com/Eanrach/ProfessionSkillUpChance
- GitHub Releases: https://github.com/Eanrach/ProfessionSkillUpChance/releases/tag/v2.0.3
- NewBeeBox (Chinese): https://www.wclbox.com/games/1/PluginItem/51214
