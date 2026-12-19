# JEI 扩展接口 v1

[English](extension-api.en.md)

通过 `JEI_API()` 或全局 `__JEI_API` 获取接口。字段 `version` 当前为 `1`。在 JEI 脚本加载完成后使用；可在 `OnModLoad` 或后续更新事件接入。

## 固定配方与动态提供器

从 1.10.0 起，API 保持 v1，新增 `static_recipes` 能力。JEI 自动读取原生制作表、烹饪表和转化方块表。其他 Mod 在私有列表中定义的配方需要主动登记。原生材料可以是数字行号，也可以是数据库能解析的字符串键。

固定配方可使用 `registerStaticRecipes(key, recipes)`。登记时传入已经解析的数据库行号，工作站使用交互实体行号。下面示例将一张仅用于显示的卡片登记在示例 Mod 名下。调用前应保证物品与工位都已注册。

```gml
var _api = variable_global_get("__JEI_API");
if (variable_struct_exists(_api, "registerStaticRecipes")) {
    var _register = _api.registerStaticRecipes;
    var _station = variable_global_get("__DB_ITEM")[_tableItem][E_ITEM_DATA.build_block];
    _register("my_mod", [{id: 1, item: _outputItem, station: _station, amount: 1,
        groups: [{ids: [_woodItem, _palmItem], amount: 2}]}]);
}
```

- `key` 是非空提供器名。同名调用替换整组，空数组移除，相同内容不重复登记。成功返回 `true`。无效行、空材料组、重复编号或无效用量返回 `false`，保留原有内容。
- 每张卡片的 `id` 使用本组内唯一的正整数或非空字符串。物品、制作台、每个替代材料都用正整数行号，数量为正整数。每组的 `ids` 表示任选一种。目录中的提供器为 `static:<key>`。不执行原生制作或奖励代码。
- JEI 按顺序保存实际数据的独立副本。物品、工位、产量、材料、用量及顺序都参与缓存校验。只改一个用量也会失效。固定配方与核心、获取途径共享同一签名，不适用的内置索引会被跳过。
- 需要运行代码生成配方的 Mod 继续用下面的动态入口。动态回调、搜索别名及自定义可见性或搜索策略仍绕过磁盘缓存。

## 动态配方提供器

`registerRecipeProvider(key, callback)` 按稳定键注册，重复注册同一个键会替换旧回调并增加 `revision`。回调接收当前状态，使用 `JEI_AddRecipe(state, recipe)` 添加配方。每帧检测版本变化并安排分帧重建；调用 `refresh()` 可同步完成。提供器回调仍执行一次，应避免在回调中执行昂贵或有副作用的工作。

```gml
var api = JEI_API();
var register = api.registerRecipeProvider;
register("my_mod:recipes", function(state) {
    var output = JEI_NativeItemIndex("my_mod:item");
    var wood = JEI_NativeItemIndex("wood");
    if (output < 0 || wood < 0) return;
    JEI_AddRecipe(state, {
        id: "my_mod:recipe_1", item: output, amount: 1,
        station: undefined, cooking: false, provider: "my_mod",
        groups: [{ids: [wood], amount: 10}]
    });
});
```

`item` 与 `groups[].ids[]` 均使用数据库行索引；先用 `JEI_NativeItemIndex` 解析原生 ID 或键。`station` 使用交互物数据库索引。一个材料组可包含多个替代材料 ID，表示任选其一。可选字段 `grid` 为三个列数组，每列三个 `{id, amount}` 格子。原生转化方块提供器使用 `provider: "cube"` 启用此布局，并将游戏的 `recipe[row][column]` 转为 `grid[column][row]`。

`getRecipes(itemIndex)` 查询产出该物品的配方，`getUses(itemIndex)` 查询使用该物品作为材料或工位的配方。两者均返回数组。注册提供器后，`refresh()` 重新读取数据库和提供器；新增数据库内容无需重建 ZIP。

原版具体配方蓝图有各自的 JEI 目录索引。蓝图的 `getUses()` 返回其解锁的原版配方；获取途径独立按道具蓝图记录。`Item.CreateRecipe` 接收配方的原生 ID，开发者 ID 搜索使用物品模板的原生 ID。

## 可见性策略

`api.itemPolicy(state, itemIndex, row)` 返回空字符串表示正常展示，返回原因字符串表示开发条目。默认实现为 `JEI_DefaultItemPolicy`。策略读取 `state.sources` 中的获取来源索引及 `state.scriptKeys` 中的已加载脚本键。

若后续原版增加可靠的发布标记，可集中修改 `catalog_adapter.gml`，或替换 `itemPolicy` 后增加 `api.revision` / 调用 `refresh()`。隐藏条目由开发者模式显示，可生成的隐藏物品须同时开启作弊模式才可发放。配方效果回调始终只读。

## 工具图标

`api.toolbarAction(state, input)` 是右下角工具图标的点击入口。默认处理普通左键切换 `state.configOpen`，Ctrl＋左键切换 `state.cheat`。配置页操作 `state.developer`，普通物品列表使用相同的索引和搜索状态。

## 游戏更新后的检查位置

- `adapters.gml`：数字与 int64 ID、魔方延迟初始化及配方结构。
- `catalog_adapter.gml`：物品来源表、字段名称、资源检查及 WIP 稳定键。
- `input_adapter.gml`：原生容器函数、打开容器列表、原生标题高度偏移和角色输入字段。
- `events.gml`：Step 阶段处理、文本输入/其他游戏界面的交接、Draw 阶段遮挡。
- `runtime_adapter.gml`：人物栏、联网、暂停、原生悬停和 IME 窗口管理。
- `search.gml`、`settings.gml`、`overlay.gml`：查询语法、持久设置、分页布局。

改动后运行原生引擎验证，更新 `verification/code-notes.md` 的实际依据。接口版本变更须同步本文档。

## 1.4.0 附加能力

保持 `version: 1`，`capabilities` 包含 `overlay`、`uses`、`search_v2`、`bindings`、`pause`。已有配方提供器无需修改。

`api.searchMetadata(state, itemIndex, row)` 返回 `{modName, tooltip, tags, category}`，字段可为字符串或数组，对应 `@`、`$`、`#`、`%` 搜索。默认从原生字段及物品键命名空间读取；可包装 `JEI_DefaultSearchMetadata` 后补充自定义信息，随后调用 `refresh()`。名称搜索使用当前本地化名称与稳定键，后台分批同步同语言下的名称修改。1.5.1 按实际中文显示名称生成全拼和首字母，覆盖官方中文与其他汉化来源；API 版本保持 1。目录与查询任务实现位于 `catalog_jobs.gml`、`search_jobs.gml`，完成后的目录在世界切换时复用。

默认标签包含原生类型、当前语言类型名、中英文常用类型名、目录字段、材料标记和原生标签。`@` 匹配模组名称或命名空间。开发者模式下 `id:` 按物品原生 ID 精确查找，ID 取自数据库记录的第一个字段。

### 搜索别名

能力 `search_aliases` 提供 `registerItemAliases(itemKey, aliases)`。传入物品数据库第二字段的稳定字符串键（例如 `"honey"`）以及字符串数组。返回 `true` 表示接受注册；重复注册同一键替换之前的别名，空数组移除；无效输入返回 `false`，不改旧注册。不要求物品已进入 JEI 目录，匹配在下一次目录构建时生效；需要同步生效可显式调用 `refresh()`。

```gml
var api = JEI_API();
var register = api.registerItemAliases;
register("example_mod@item", ["example search name"]);
```

别名作为普通名称关键词参与搜索，中文也可用拼音；不改显示名、原版 ID、标签或可见性。只在当前游戏进程保留，可在 `OnModLoad` 注册。已注册别名时绕过默认磁盘目录缓存，避免跨次启动遗留别名。JEI 自身不内置别名。

物品、搜索、配方和获取途径在目录发布时一并可用，`state.catalogReady` 与 `state.acquisitionsReady` 均已就绪。直接修改原生表的翻译 Mod 可复用匹配缓存。运行中修改同长度的非名称数据仍须增加 `revision` 或调用 `refresh()`。显式刷新同步重建目录。

1.4.1 增加可选 `modDisplayName`，作为悬停卡的模组署名；缺省使用 `modName`。默认原生物品显示 `Tinkerlands`，搜索仍接受 `@原版` 等别名。`tooltip` 同时供悬停说明使用，原生数字描述 ID 会先通过语言表解析，保留原文大小写；格式颜色由 JEI 统一绘制。

`api.runtime` 与 `JEI_Runtime()` 引用同一适配对象。替换以下函数字段即可接入新的原生生命周期；保留该对象身份：

| 字段 | 参数与返回值 |
| --- | --- |
| `inventoryOpen` | 无参数，返回人物栏是否打开 |
| `closeInventory` | 无参数，关闭原生人物栏 |
| `multiplayer` | 无参数，返回是否联机；默认无法确认联网接口时保持游戏运行 |
| `setPaused` | 接收布尔值，返回是否成功；同时维护 `__PAUSE_ENTITIES` 可观察状态 |
| `hoveredItem` | 无参数，返回原生背包当前悬停物品行索引，无物品返回 `-1` |

可选 `api.transferRecipe(state, recipe, shiftHeld)` 默认值为 `undefined`。赋值后可在未打开 Storage 面板的普通详情窗中显示 `+`，且仅在用户点击该按钮时调用。提供器负责检查所属工作站、玩家库存和转移规则；浏览配方不会触发回调。

`external_search` 能力为外部存储界面提供 `api.setSearchQuery(text)`、`api.getSearchQuery()` 和 `api.sidebarWidth()`。设置搜索词仅更新过滤，不主动打开侧栏、不抢占 JEI 搜索框；JEI 正在编辑时返回 `false`。侧栏隐藏时宽度为 0，否则返回当前 GUI 坐标中的像素宽度。这个能力不启用配方转移。

`api.supportsGuiExclusions` 表示 JEI 能避开 Storage 的 `getGuiExclusionAreas()` 矩形。为避免两个界面互相挪动，`sidebarWidth()` 始终报告名义宽度，不扣掉避让的格位。

可选 `isSearchEditing()` 表明 JEI 文本框当前正在编辑；`getSearchMatches(query)` 仅当查询结果已发布时返回只读的 `{revision, ids}`，其中 `ids` 是以 JEI 物品行索引字符串为键的集合。只在结果修订号变化后重做外部过滤。JEI 侧栏的显示排列和玩家手动隐藏的目录条目都不影响这个结果；查询集合不额外运行搜索。

Storage 页面已打开时，左键、右键和 R / U 都使用 JEI 普通浮窗。Esc 关闭详情。普通制作使用原生配方和产物行索引。Storage 可用独立的自有配方接口接收提供器、配方编号、产物行号，逐项核对后选中专家单元或六种组合工位。仅选方成功才关闭详情，不搬运或消耗物品。这个联动不注册、不覆盖 `transferRecipe`。
