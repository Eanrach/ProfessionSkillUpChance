## ProfessionSkillUpChance（专业升点几率）

魔兽世界正式服插件：在专业窗口显示配方升级技能点的概率与断点。当前版本 2.0.1，适用正式服 12.1.7（Interface 120107），MIT 许可。

### 功能

- 配方列表每行右端显示升点概率，文字颜色随难度（橙、黄、绿、灰）。
- 选中配方后，配方窗体下方显示"升点几率"面板：技能等级、概率、单次技能点数（大于 1 时）、橙/黄/绿/灰四段断点条与当前位置标记。
- 面板按剩余空间显示为完整（96px）、无标题紧凑（56px）或单行条（24px）；空间不足时隐藏，不覆盖配方内容与其他插件内容。
- 多阶级配方按已学到的最高阶级计算；未学会、不能升点或被锁定的配方不显示概率。
- 技能变化、切换配方、列表刷新时自动更新；打开专业窗口时按当前配方刷新。

### 界面示意

以下为离线绘制的示意，不是游戏内截图。

![配方列表行内概率](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-rows.png)

![配方下方的升点几率面板](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-panel.png)

### 安装

下载 `ProfessionSkillUpChance-v2.0.1.zip`，解压后把 `ProfessionSkillUpChance` 文件夹放入 `World of Warcraft/_retail_/Interface/AddOns/`，重新加载界面或重启游戏。

### 命令

| 命令 | 作用 |
| --- | --- |
| `/psuc` 或 `/psuc status` | 查看开关状态与命令帮助 |
| `/psuc row` | 开关配方列表行内的概率 |
| `/psuc panel` | 开关配方下方的面板 |
| `/psuc on` / `/psuc off` | 全部打开 / 全部关闭 |
| `/psuc reset` | 恢复默认（两项均打开） |
| `/psuc debug` | 输出安装状态、最近一次计算和布局诊断 |

### 计算方式

- 断点数据来自暴雪游戏数据表 `SkillLineAbility`：黄等级取 `TrivialSkillLineRankLow`，灰等级取 `TrivialSkillLineRankHigh`。随包数据的构建版本为 12.1.7.71586，共 7977 条。
- 橙为必定获得技能点（100%），灰为不再获得技能点（0%）；黄到灰按直线计算：`floor((灰 - 技能) / (灰 - 黄) * 100 + 0.5)`；绿色配色从黄、灰的中点开始。
- 正式服先按基础技能等级判断配方是否落在游戏报告的难度区间；不符合时再用计入技能加成的等级；两者都不符合的黄、绿配方不显示概率。
- 数据生成脚本 `tools/generate_breakpoints.py` 随包提供，版本更新后可自行重新生成。

### 许可与来源

本插件为独立实现，不包含 EllesmereUI 的代码或数据文件。代码、文档与自带断点表以 MIT 许可发布。断点数值来自暴雪游戏数据表；插件的使用同时受暴雪用户协议与插件政策约束。不附属于 Blizzard Entertainment，也未获其认可。

### 项目地址

- GitHub：https://github.com/Eanrach/ProfessionSkillUpChance
- GitHub Releases：https://github.com/Eanrach/ProfessionSkillUpChance/releases/tag/v2.0.1

---

## ProfessionSkillUpChance

A World of Warcraft retail addon that shows how likely each profession recipe is to grant a skill point. Version 2.0.1, Retail 12.1.7 (Interface 120107), MIT license.

### Features

- Shows the skill-up chance at the right end of each recipe row, colored by the recipe's difficulty (orange, yellow, green, grey).
- Shows a "SKILL UP" panel at the bottom of the recipe form: skill level, chance, skill points per craft (when above 1), and a four-segment breakpoint bar with a marker for the current skill.
- The panel uses the free space below the recipe: full (96px), compact without the heading (56px), or a single-line strip (24px). It hides when nothing fits and never covers recipe content or other addons' drawn content.
- Multi-rank recipes are evaluated at the highest learned rank. Unlearned recipes, recipes that cannot grant a skill point, and locked recipes show no percentage.
- Refreshes when skill changes, when another recipe is selected, when the list is rebuilt, and when the profession window opens.

### Preview

Rendered offline from the addon's actual strings; not in-game screenshots.

![Chance on recipe rows](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-rows.png)

![Skill-up panel below the recipe](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-panel.png)

### Installation

Download `ProfessionSkillUpChance-v2.0.1.zip`, extract the `ProfessionSkillUpChance` folder into `World of Warcraft/_retail_/Interface/AddOns/`, then reload the UI or restart the game.

### Commands

| Command | Effect |
| --- | --- |
| `/psuc` or `/psuc status` | Show the current settings and command help |
| `/psuc row` | Toggle the chance shown on recipe rows |
| `/psuc panel` | Toggle the panel below the recipe |
| `/psuc on` / `/psuc off` | Turn both on / both off |
| `/psuc reset` | Restore defaults (both on) |
| `/psuc debug` | Print installation state, the last calculation and the last layout |

### How the chance is calculated

- Breakpoints come from Blizzard's `SkillLineAbility` table: yellow = `TrivialSkillLineRankLow`, grey = `TrivialSkillLineRankHigh`. The bundled data is from build 12.1.7.71586 (7977 entries).
- Orange recipes always grant a skill point (100%); grey recipes no longer do (0%). Between yellow and grey the chance is linear: `floor((grey - skill) / (grey - yellow) * 100 + 0.5)`. The green colour starts at the midpoint of yellow and grey.
- Retail is checked with the plain skill level first against the difficulty reported by the game; if that does not fit, the skill including bonuses is tried. Yellow or green recipes that fit neither show no chance.
- `tools/generate_breakpoints.py` is included so the data can be regenerated after a game patch.

### License and credits

Independent implementation. It contains no EllesmereUI code or data files. Code, documentation and the bundled breakpoint table are released under the MIT License. Breakpoint values come from Blizzard's game data; use of the addon is also subject to Blizzard's Terms of Service and add-on policy. Not affiliated with or endorsed by Blizzard Entertainment.

### Links

- GitHub: https://github.com/Eanrach/ProfessionSkillUpChance
- GitHub Releases: https://github.com/Eanrach/ProfessionSkillUpChance/releases/tag/v2.0.1
