function JEI_Text(_key) {
    if (!variable_global_exists("__JEI_TextTable")) {
        variable_global_set("__JEI_TextTable", {
            title: ["Just Enough Items", "物品与合成"],
            drag: ["Drag title to move  |  J / Esc: close", "拖动标题栏移动  |  J / Esc 关闭"],
            search: ["Search items...", "搜索物品…"],
            browse: ["Wheel / drag scrollbar  |  Click: recipe", "滚轮 / 拖动滚动条  |  点击查看合成"],
            cheat_hint: ["Left: +1  |  Shift+Left: stack  |  Right: recipe", "左键获取 1 个 | Shift+左键整组 | 右键看配方"],
            cheat_off: ["Cheat: OFF", "作弊获取：关"],
            cheat_on: ["Cheat: ON", "作弊获取：开"],
            toggle: ["Ctrl + Left click: toggle cheat", "Ctrl+左键切换作弊获取"],
            select: ["Click an item to view its crafting path", "点击物品，查看合成来源"],
            none: ["No crafting recipe", "暂无合成配方"],
            material: ["Acquire this material in the world", "此材料需在游戏中获取"],
            acquisition: ["How to obtain", "取得方式"],
            acquisition_unknown: ["No known way to obtain", "暂未发现获取方式"],
            source_eclipse: ["Eclipse boss reward", "首领奖励"],
            source_recycle: ["Recycling", "回收"],
            source_base_drop_chance: ["Drop chance: ", "掉落率："],
            source_open_item: ["Open item", "开启物品"],
            source_starter: ["Character creation", "创建角色"],
            source_mob: ["Monster drop", "怪物掉落"],
            source_biome_mob: ["Monster drops in this area", "区域怪物掉落"],
            source_hard: ["Monster drop - Hard difficulty", "怪物掉落 · 困难难度"],
            source_soul: ["Soul loot - special conditions", "灵魂掉落 · 特殊条件"],
            source_net: ["Catch with a bug net", "使用捕虫网捕获"],
            source_shop: ["NPC trade", "NPC交易"],
            source_quest: ["Quest reward", "任务奖励"],
            source_contract: ["Contract reward", "契约奖励"],
            source_fish: ["Fishing", "钓鱼"],
            source_fish_chest: ["Fishing treasure", "钓鱼宝箱"],
            source_chest: ["Chest loot", "宝箱战利品"],
            source_harvest: ["Gathering", "采集"],
            source_dig_soil: ["Dig up terrain", "挖掘地面"],
            source_amity_gift: ["Max-amity gift", "满好感赠礼"],
            source_amity_shop: ["Trade after reaching max amity", "满好感后购买"],
            source_after_soul: ["After using {item}", "使用{item}后"],
            source_fish_junk: ["Fishing junk", "钓鱼杂物"],
            source_fish_junk_label: ["Reel in junk while fishing", "钓鱼时收竿钓起杂物"],
            source_cook_failed: ["Failed cooking result", "烹饪失败产物"],
            source_interact: ["Interact to collect", "交互领取"],
            source_picker: ["Interact with the pictured object", "与图示物体交互"],
            source_picker_candle: ["Candle statue in Ghostlands", "鬼境的蜡烛雕像"],
            source_picker_jungle: ["Lectern in the Jungle", "丛林里的讲台"],
            source_picker_day: ["Dictionary pedestal on Day Island", "白昼岛的字典台座"],
            source_picker_night: ["Dictionary pedestal on Night Island", "黑夜岛的字典台座"],
            source_picker_hive: ["Royal jelly cradle on Hive Island (second underground level)", "虫巢岛地下二层的蜂王浆台座"],
            source_picker_gun: ["Bent Barrel Gun display table", "陈列枪管弯曲的枪的桌子"],
            source_island_checklist: ["Complete the island item checklist", "集齐岛屿物品清单"],
            item_base_damage: ["Base damage: ", "基础伤害："],
            item_armor: ["Armor: ", "护甲："],
            item_pickaxe_damage: ["Pickaxe damage: ", "镐头伤害："],
            item_axe_damage: ["Axe damage: ", "斧头伤害："],
            item_hoe_damage: ["Hoe damage: ", "锄头伤害："],
            item_fishing_mastery: ["Fishing mastery: ", "钓鱼专精："],
            item_royal_jelly_offering: ["Bring it to the Strange Altar on Hive Island's second underground level to summon the Mother.", "带到虫巢岛地下二层的奇怪祭坛，交互后可召唤虫母。"],
            item_floor_dirt: ["Place it to lay a dirt floor.", "可铺设为泥土地面。"],
            item_kl_altar: ["A world altar used to craft Black Sun, Curse of the Swamp and Corrupted Blood.", "场景祭坛，可制作晦日、沼泽诅咒和腐败的血。"],
            item_map_mystic: ["Retired in Tinkerlands v0.4.1.0. The legacy recipe is no longer available in the game.", "原版 v0.4.1.0 已停用此地图；旧配方不再可用。"],
            item_npc_stylish: ["Represents the tailor's crafting menu for clothing and vanity gear.", "对应裁缝的制作界面，可制作衣服和外观装备。"],
            item_npc_skeleton: ["Represents the Skeleton's crafting menu for Cursed Dolls, pumpkin decorations and Grim Reaper gear.", "对应骷髅的制作界面，可制作受咒娃娃、南瓜装饰和死神装备。"],
            item_laboratory_forge: ["The forge in the Volcano Island laboratory. It makes magma equipment, Day and Night Maps, and the separate portable forge.", "火山岛实验室的锻造台，可制作岩浆装备、白昼与黑夜地图，也能制作独立的便携版锻造台。"],
            item_orku_orku_altar: ["The world altar used to craft the Bloody Idol that summons Orku Orku.", "场景祭坛，用于制作召唤奥库奥库的血迹神像。"],
            source_mine: ["Mining", "开采"],
            source_chop: ["Chopping", "砍伐"],
            source_crop: ["Harvest crops", "收获作物"],
            source_break: ["Destruction", "摧毁"],
            source_container: ["World chest", "环境宝箱"],
            source_object: ["World resource (pictured)", "环境资源"],
            source_block: ["World block", "环境方块"],
            station: ["Station: ", "制作台："],
            hand: ["By hand", "徒手制作"],
            cooking: ["Cooking", "烹饪"],
            cube: ["Transmutation Cube", "转化方块"],
            reforge_scroll: ["Reforge Scroll", "重铸卷轴"],
            pattern: ["Cube layout - click ingredients", "魔方排列 · 点击材料查看来源"],
            totals: ["Total ingredients", "材料总量"],
            config: ["JEI Settings", "JEI 配置"],
            developer: ["Developer mode (If you don't know what this does, please leave it off)", "开发者模式（如果你不知道这是做什么的，请不要打开它）"],
            setting_off: ["OFF", "关"],
            setting_on: ["ON", "开"],
            recipe: ["Recipe ", "配方 "],
            switch_recipe: [" (click to switch)", "（点击切换）"],
            ingredients: ["Ingredients", "所需材料"],
            choose: ["Choose any one", "任选一种"],
            path: ["Path: ", "来源："],
            loading: ["Loading...", "加载中…"],
            empty: ["No matching items", "没有匹配物品"],
            count: [" items", " 个物品"],
            output: ["Output", "成品"],
            more: ["Wheel: more ingredients", "滚动查看更多材料"],
            hint: ["Left / Right click: crafting path", "左键 / 右键：查看合成来源"],
            paused: ["Auto-paused", "自动暂停中"],
            uses: ["Uses", "用途"],
            no_uses: ["No recorded uses", "暂无已记录用途"],
            general: ["General", "常规"],
            shortcuts: ["Key bindings", "快捷键"],
            settings_item_list: ["Item list", "物品列表"],
            settings_gameplay: ["In game", "游戏内"],
            settings_advanced: ["Advanced", "高级"],
            settings_lookup: ["Lookup", "查询"],
            settings_list_search: ["List and search", "列表与搜索"],
            auto_pause_short: ["Auto-pause", "自动暂停"],
            singleplayer_only: ["Single-player only", "仅单人模式"],
            developer_short: ["Developer mode", "开发者模式"],
            developer_note: ["Leave this off if you are unsure what it does.", "如果你不知道这个开关是干什么的，请不要打开它"],
            edit_catalog: ["Edit item list", "编辑物品列表"],
            edit_catalog_note: ["Ctrl-click an item to hide or restore it.", "按住 Ctrl 点击物品，隐藏或恢复"],
            catalog_columns: ["Item list columns", "物品列表列数"],
            catalog_order: ["Item list order", "物品列表排序"],
            catalog_order_default: ["Default", "默认"],
            catalog_order_name: ["Name", "名称"],
            catalog_order_mod: ["Mod", "模组"],
            expand: ["Show", "展开"],
            collapse: ["Hide", "收起"],
            search_help: ["Search", "搜索"],
            auto_pause: ["Pause with inventory (singleplayer)", "人物栏自动暂停（单人）"],
            backdrop: ["Background opacity", "底衬深度"],
            font_size: ["Text size", "字体大小"],
            ime_fix: ["Keep borderless display while typing", "中文输入保持无边框全屏"],
            reset: ["Restore defaults", "恢复默认设置"],
            bind_recipes: ["Show recipes", "查看配方"],
            bind_uses: ["Show uses", "查看用途"],
            bind_overlay: ["Toggle list (inventory open)", "显示 / 隐藏列表（人物栏内）"],
            bind_search: ["Focus search", "选中搜索框"],
            bind_previous: ["Previous page", "上一页"],
            bind_next: ["Next page", "下一页"],
            bind_copy_recipe: ["Copy recipe ID (developer)", "复制配方 ID（开发者）"],
            recipe_id_copied: ["Recipe ID copied: ", "已复制配方 ID："],
            tooltip_recipe_id: ["Recipe ID: ", "配方 ID："],
            press_key: ["Press a key... Esc cancels", "请按快捷键… Esc 取消"],
            binding_conflict: ["Already assigned; choose another key", "此快捷键已使用，请换一个"],
            binding_reserved: ["Reserved key; choose another", "此按键为保留键，请换一个"],
            bind_tip: ["Click to rebind. Ctrl / Shift / Alt supported.", "点击修改，支持 Ctrl / Shift / Alt 组合"],
            search_tip: ["Right click: clear   Up / Down: history", "右键清空；上 / 下方向键浏览搜索历史"],
            search_names: ["Words: name or internal key; spaces mean AND", "关键词匹配名称；空格连接多个条件"],
            search_pinyin: ["Chinese names: full pinyin or initials (fengmi / fm)", "中文名称：fengmi / fm"],
            search_caret: ["Left / Right: caret; Home / End: start / end", "左 / 右移动光标；Home / End 跳到首尾"],
            search_or: ["iron|gold   either term", "铁|金   匹配任意一项"],
            search_not: ["iron -sword   exclude sword", "铁 -剑   排除包含“剑”的物品"],
            search_quote: ["\"iron sword\"   match a phrase", "\"iron sword\"   匹配完整词组"],
            search_mod: ["@mod   mod name / namespace; @vanilla for base game", "@模组名   按模组筛选；@原版 筛选原版"],
            search_tags: ["#Accessories   item tags", "#饰品 / #Accessories   按物品标签搜索"],
            search_tooltip: ["$text   description text", "$文字   匹配物品描述"],
            search_category: ["%category   item category", "%类别   按物品类别筛选"],
            search_id: ["id:32 or 32   exact item ID", "id:32 或 32   精确搜索物品 ID"],
            transfer: ["Transfer ingredients", "填入材料"],
            cooking_fill_missing: ["Missing ingredients in backpack", "背包材料不足"],
            cooking_fill_occupied: ["Empty the ingredient slots first", "请先清空食材槽"],
            cooking_fill_unavailable: ["Cannot transfer ingredients now", "当前无法填入材料"],
            storage_terminal: ["Open a Storage Crafting Interface", "请打开 Storage 制作单元"],
            storage_network: ["Crafting Interface is not connected", "制作单元未接入储物网络"],
            storage_busy: ["Storage is busy or unavailable", "储物网络正忙或暂不可用"],
            storage_locked: ["Recipe not unlocked", "尚未解锁这条配方"],
            storage_station: ["No connected station provides this recipe", "已接入的工位不提供这条配方"],
            storage_unsupported: ["Storage does not support this recipe", "Storage 不支持这条配方"],
            storage_unavailable: ["Recipe cannot be sent to Storage", "这条配方暂不能交给 Storage"],
            material_stock: ["From storage stock: ", "仓库现有分配："],
            material_recursive: ["Crafted as an intermediate: ", "可递归补做："],
            material_short: ["Short from current stock: ", "现有材料缺口："],
            material_blocked: ["The full batch cannot be crafted", "整批暂不可制作"],
            material_no_space: ["Not enough storage space", "存储空间不足"],
            material_alternatives: ["Any of: ", "可替代："],
            material_pick_hold: ["Hold Shift to choose an alternative", "按住 Shift 选择替代材料"],
            material_pick_scroll: ["Scroll for more", "滚轮查看更多"],
            material_page: ["Ingredients", "材料"]
        });
    }
    var _pair = variable_struct_get(variable_global_get("__JEI_TextTable"), _key);
    return is_undefined(_pair) ? _key : _pair[JEI_Locale()];
}

function JEI_UIFont(_text) {
    if (JEI_Locale() != 1) return "";
    var _font = "fontFusionHans";
    if (!variable_global_exists("__JEI_UIGlyphText")) variable_global_set("__JEI_UIGlyphText", {});
    var _cache = variable_global_get("__JEI_UIGlyphText");
    if (!variable_struct_exists(_cache, _text)) {
        var _ensure = JEI_Runtime().ensureFont;
        if (!is_undefined(_ensure)) _ensure(_text, _font);
        variable_struct_set(_cache, _text, true);
    }
    return _font;
}

function JEI_InlineUI(_text) {
    var _font = JEI_UIFont(_text);
    return _font == "" ? _text : "[" + _font + "]" + _text + "[/font]";
}

// Measure with the same Scribble font and scale conversion as native GUI.DrawText.
function JEI_TextWidth(_text, _scale, _font = "") {
    var _a = JEI_Runtime(); var _measure = _a.textWidth; var _convert = _a.textScale;
    var _fonts = variable_global_get("__FONTS");
    if (_font == "") _font = _fonts.normalString;
    return _measure("[" + _font + "]" + _text) * _convert(_scale);
}

function JEI_FitWidth(_text, _scale, _width, _font = "") {
    if (JEI_TextWidth(_text, _scale, _font) <= _width) return _text;
    while (string_length(_text) > 0 && JEI_TextWidth(_text + "..", _scale, _font) > _width) _text = string_delete(_text, string_length(_text), 1);
    return _text + "..";
}

function JEI_WrapText(_text, _scale, _width, _font = "") {
    if (_text == "") return [];
    // Most labels fit on one line. Measure them once instead of measuring every prefix.
    if (string_pos(chr(10), _text) == 0 && string_pos(chr(13), _text) == 0 && JEI_TextWidth(_text, _scale, _font) <= _width) {
        return [string_trim(_text)];
    }
    var _lines = []; var _line = "";
    for (var _i = 1; _i <= string_length(_text); _i++) {
        var _c = string_char_at(_text, _i);
        if (_c == chr(13)) continue;
        if (_c == chr(10)) { array_push(_lines, string_trim(_line)); _line = ""; continue; }
        if (_line != "" && JEI_TextWidth(_line + _c, _scale, _font) > _width) {
            var _space = 0;
            for (var _j = string_length(_line); _j > 0; _j--) if (string_char_at(_line, _j) == " ") { _space = _j; break; }
            if (_space > 0) {
                array_push(_lines, string_copy(_line, 1, _space - 1));
                _line = string_delete(_line, 1, _space);
            } else { array_push(_lines, _line); _line = ""; }
        }
        _line += _c;
    }
    if (_line != "") array_push(_lines, string_trim(_line));
    return _lines;
}

function JEI_Description(_value) {
    if (!is_string(_value)) {
        if (is_array(_value)) {
            var _parts = "";
            for (var _i = 0; _i < array_length(_value); _i++) _parts += (_i == 0 ? "" : chr(10)) + JEI_Description(_value[_i]);
            return _parts;
        }
        if (!JEI_Number(_value) || _value <= 0) return "";
        var _lang = JEI_Runtime().language; _value = _lang(_value);
        if (!is_string(_value)) return "";
    }
    if (_value == "") return "";
    // Expand explicit item references without running reward or gameplay callbacks.
    var _at = string_pos("||Item:", _value);
    while (_at > 0) {
        var _tail = string_delete(_value, 1, _at + 6);
        var _end = string_pos("||", _tail);
        if (_end == 0) break;
        var _key = string_copy(_tail, 1, _end - 1);
        var _id = JEI_NativeItemIndex(_key);
        if (_id < 0 && string_digits(_key) == _key && _key != "") _id = JEI_NativeItemIndex(real(_key));
        var _name = _id >= 0 ? JEI_Name(_id) : _key;
        _value = string_copy(_value, 1, _at - 1) + _name + string_delete(_tail, 1, _end + 1);
        _at = string_pos("||Item:", _value);
    }
    // Skip markup in spans. Walking each UTF-8 character individually repeats
    // length/index scans and allocates a new prefix for every character.
    _at = string_pos("[", _value);
    if (_at > 0) {
        var _plain = "";
        var _start = 1;
        while (_at > 0) {
            _plain += string_copy(_value, _start, _at - _start);
            var _end = string_pos_ext("]", _value, _at + 1);
            if (_end <= 0) {
                // The old scanner never flushed a line ending inside an open tag.
                var _lastLine = string_last_pos(chr(10), _plain);
                _plain = string_copy(_plain, 1, _lastLine);
                break;
            }
            _start = _end + 1;
            _at = string_pos_ext("[", _value, _start);
        }
        if (_at <= 0) _plain += string_copy(_value, _start, string_length(_value) - _start + 1);
        _value = _plain;
    }
    if (string_pos(chr(13), _value)) _value = string_replace_all(_value, chr(13), "");
    if (string_pos("<", _value)) _value = string_replace_all(_value, "<", "");
    if (string_pos(">", _value)) _value = string_replace_all(_value, ">", "");
    if (string_pos(chr(10), _value) <= 0) return string_pos("%verb_", _value) > 0 ? "" : string_trim(_value);
    var _lines = string_split(_value, chr(10), true);
    var _out = "";
    for (var _i = 0; _i < array_length(_lines); _i++) {
        var _line = string_trim(_lines[_i]);
        if (_line != "" && string_pos("%verb_", _line) <= 0) _out += (_out == "" ? "" : chr(10)) + _line;
    }
    return _out;
}
