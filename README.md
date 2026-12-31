# Profession SkillUp Chance

![图标](assets/logo.png)

魔兽世界正式服单体插件，在专业窗口显示配方升级技能点的概率。

- 当前版本：2.0.2
- 适用版本：正式服 12.x（TOC Interface 120000–120200；数据构建 12.1.7.71586）
- 许可：MIT（见 [LICENSE](LICENSE)）
- 更新记录：[CHANGELOG.md](CHANGELOG.md)
- English README：[README.en.md](README.en.md)
- 项目主页：[GitHub](https://github.com/Eanrach/ProfessionSkillUpChance)
- 下载：[GitHub Releases](https://github.com/Eanrach/ProfessionSkillUpChance/releases/latest)
- 新手盒子：[专业升级几率](https://www.wclbox.com/games/1/PluginItem/51214)

## 界面示意

以下为按插件实际文案离线绘制的示意，不是游戏内截图。

![配方列表行内概率](assets/preview-rows.png)

![配方下方的升级几率面板](assets/preview-panel.png)

## 功能

- 配方列表每行右端显示本次制作获得技能点的概率，文字颜色与配方难度一致：橙、黄、绿、灰。
- 选中配方后，在配方窗体下方显示"升级几率"面板：技能等级、概率、单次获得的技能点数（大于 1 时），以及带橙、黄、绿、灰四段断点和当前位置标记的进度条。
- 面板按窗体底部剩余空间显示为完整面板（96px）、无标题紧凑版（56px）或单行条（24px）；空间不足时隐藏，不覆盖配方内容或其他插件绘制的内容。
- 多阶级配方按已学到的最高阶级计算；未学会、不能升级或被锁定的配方不显示概率。
- 技能变化、切换配方、列表刷新时自动更新；打开窗口时按当前配方刷新。
- 不依赖其他插件；不修改暴雪界面原有脚本，只用 `hooksecurefunc` 和自建框体。

## 安装

1. 从 [Releases](https://github.com/Eanrach/ProfessionSkillUpChance/releases/latest) 下载 `ProfessionSkillUpChance-v2.0.2.zip`。
2. 解压后把 `ProfessionSkillUpChance` 文件夹放进 `World of Warcraft/_retail_/Interface/AddOns/`。
3. 重新加载界面或重启游戏。

进游戏后打开任意专业窗口（如炼金、锻造、裁缝）即可看到。插件目录中需要包含：

```
ProfessionSkillUpChance.toc
Breakpoints.lua
Locales.lua
Core.lua
LICENSE
README.md
CHANGELOG.md
tools/generate_breakpoints.py
```

仓库中的 `tests/` 与 `dist/` 只用于开发和分发，不需要放进游戏目录。

## 命令

| 命令 | 作用 |
| --- | --- |
| `/psuc` 或 `/psuc status` | 查看开关状态与命令帮助 |
| `/psuc row` | 开关配方列表行内的概率 |
| `/psuc panel` | 开关配方下方的面板 |
| `/psuc on` | 两项全部打开 |
| `/psuc off` | 两项全部关闭 |
| `/psuc reset` | 恢复默认（两项均打开） |
| `/psuc debug` | 输出安装状态、最近一次计算和布局诊断 |

设置保存在 `ProfessionSkillUpChanceDB`。

## 计算方式

- 断点数据来自暴雪游戏数据表 `SkillLineAbility`：黄等级取 `TrivialSkillLineRankLow`，灰等级取 `TrivialSkillLineRankHigh`。随包数据的构建版本为 12.1.7.71586。
- 橙：必定获得技能点，显示 100%；灰：不再获得技能点，显示 0%。
- 黄色到灰色之间按直线计算：`概率 = floor((灰 - 技能) / (灰 - 黄) * 100 + 0.5)`；绿色配色从黄、灰的中点开始。
- 正式服先按基础技能等级判断配方是否落在游戏报告的难度区间；不符合时再用计入技能加成的等级；两者都不符合的黄、绿配方不显示概率。
- 面板断点条从 `max(1, 黄 - (灰 - 黄))` 画到 `灰 + max(6, floor((灰 - 起点) * 0.08))`，白线表示计算所用的技能等级。

## 数据来源与更新

断点数据由 `tools/generate_breakpoints.py` 生成：

1. 从 wago.tools 下载对应构建版本的 `SkillLineAbility` CSV 导出。
2. 运行 `python tools/generate_breakpoints.py SkillLineAbility.csv 构建号 ProfessionSkillUpChance/Breakpoints.lua`。
3. 脚本取 `TrivialSkillLineRankLow > 0` 且 `TrivialSkillLineRankHigh > TrivialSkillLineRankLow` 的行（当前构建共 7977 条），按 ID 升序写入 `Breakpoints.lua`，记录格式为 `"技能行能力ID,黄等级,灰等级;"` 重复。

游戏版本更新后按上述步骤重新生成即可。

## 开发与测试

仓库结构：

```
ProfessionSkillUpChance.toc   插件描述文件
Core.lua                      主逻辑
Breakpoints.lua               断点数据（生成）
Locales.lua                   中英文文案
assets/                       图标与界面示意图片
docs/                         各平台发布用的中文、英文描述
README.en.md                  英文说明
tools/generate_breakpoints.py 断点数据生成脚本
tools/build_release.py        打包发布 zip 与 SHA256SUMS.txt
tests/                        离线测试与语法检查
dist/                         打包产物
```

运行测试（需要 Python 3.10+ 与 `lupa`；语法检查需要 Node.js 与 `luaparse`）：

```
pip install lupa
npm install luaparse
python tests/run_tests.py
node tests/check_syntax.js
python tools/build_release.py
```

测试内容见 [tests/README.md](tests/README.md)。

## 许可

本插件为独立实现，不包含 EllesmereUI 的代码或数据文件。代码、文档与自带断点表以 MIT 许可发布，见 [LICENSE](LICENSE)。

断点数值来自暴雪游戏数据表；插件的使用同时受暴雪用户协议与插件政策约束。
