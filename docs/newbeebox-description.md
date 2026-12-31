## 专业升级几率

魔兽世界正式服插件：在专业窗口显示配方升级技能点的概率与断点。当前版本 2.0.2，适用正式服 12.1.7，MIT 许可。

### 功能

- 配方列表每行右端显示升级概率，文字颜色随难度（橙、黄、绿、灰）。
- 选中配方后，配方窗体下方显示"升级几率"面板：技能等级、概率、单次技能点数（大于 1 时）、橙/黄/绿/灰四段断点条与当前位置标记。
- 面板按剩余空间显示为完整（96px）、无标题紧凑（56px）或单行条（24px）；空间不足时隐藏，不覆盖配方内容与其他插件内容。
- 多阶级配方按已学到的最高阶级计算；未学会、不能升级或被锁定的配方不显示概率。
- 技能变化、切换配方、列表刷新时自动更新；打开专业窗口时按当前配方刷新。

### 界面示意

以下为离线绘制的示意，不是游戏内截图。

![配方列表行内概率](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-rows.png)

![配方下方的升级几率面板](https://raw.githubusercontent.com/Eanrach/ProfessionSkillUpChance/main/assets/preview-panel.png)

### 安装

下载 `ProfessionSkillUpChance-v2.0.2.zip`，解压后把其中的文件夹放入 `World of Warcraft/_retail_/Interface/AddOns/`，重新加载界面或重启游戏。也可以在新手盒子客户端中搜索“专业升级几率”并安装。

### 常用命令

- `/psuc`：查看状态与命令帮助
- `/psuc row`：开关配方列表行内概率
- `/psuc panel`：开关配方下方面板
- `/psuc on`、`/psuc off`：全部打开、全部关闭
- `/psuc reset`：恢复默认
- `/psuc debug`：输出诊断信息

### 计算方式

- 断点来自暴雪游戏数据表 `SkillLineAbility`：黄等级取 `TrivialSkillLineRankLow`，灰等级取 `TrivialSkillLineRankHigh`（随包数据为构建 12.1.7.71586，共 7977 条）。
- 橙为必定升级（100%），灰为不再升级（0%）；黄到灰按直线计算：`floor((灰 - 技能) / (灰 - 黄) * 100 + 0.5)`；绿色从黄、灰的中点开始。
- 正式服先按基础技能等级判断配方是否落在游戏报告的难度区间；不符合时再用计入技能加成的等级；两者都不符合的黄、绿配方不显示概率。
- 数据生成脚本随包提供，版本更新后可自行重新生成。

### 更新日志

**2.0.2**

- 界面与说明统一使用“升级”措辞，界面示意图同步更新。
- 功能、数据与 2.0.1 相同。

**2.0.1**

- 图标改为无文字图形。
- 补充简体中文与英文的插件标题、说明和文档。

**2.0.0**

- 首个独立实现版本，代码、数据与文案全部重写，采用 MIT 许可。
- 修复“100%”被截断，以及皮肤内缩背景框导致面板不显示的问题。

### 项目地址

- 项目主页：https://github.com/Eanrach/ProfessionSkillUpChance
- 发布页：https://github.com/Eanrach/ProfessionSkillUpChance/releases
- 开源协议：MIT。独立实现，不包含其他插件的代码或数据文件；不附属于暴雪娱乐，也未获其认可。
