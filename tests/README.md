# Tests

离线测试，不需要游戏客户端。

## 依赖

- Python 3.10+ 与 `lupa`：`pip install lupa`
- Node.js 18+ 与 `luaparse`（仅语法检查）：在仓库根目录 `npm install luaparse`

依赖装在别的目录时，分别设置 `PYTHONPATH` 和 `NODE_PATH`。

## 运行

```
python tests/run_tests.py
node tests/check_syntax.js
```

`run_tests.py` 通过 `harness.lua` 在模拟的 WoW 环境中加载 `Locales.lua`、`Breakpoints.lua`、`Core.lua`，验证以下内容：

- 断点数据解析（数量、字段范围、抽样值）
- `ComputeChance()`：黄/绿直线公式、橙/灰边界、技能加成回退、无断点、无技能、未学会、不可升级、非本地制作模式、多升级点数
- 配方行：百分比文本与难度颜色、`100%` 自适应宽度、锁定状态、多阶级取最高已学阶级、`/psuc row` 开关、技能变化重绘
- 配方面板：完整/紧凑/单行条/隐藏四档、进度条刻度、升级点数文案、`/psuc panel` 开关、`UpdateOutputItem` 重新布局、窗口打开时按当前配方刷新
- 布局避让：最低内容统计、质量复选框边距（52/8）、外部可见纹理让位、内缩 1px 的整窗体背景框（NDui 风格）被忽略、制作详情按绘制区域计入
- 事件与命令：列表事件随窗口开关注册/注销、状态、重置、`/psuc debug`

语法检查用 `luaparse` 的 Lua 5.1 模式编译三个 Lua 文件。
