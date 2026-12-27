function JEI_SearchScalar(_v) {
    if (is_undefined(_v)) return "";
    if (is_array(_v)) {
        var _out = "";
        for (var _i = 0; _i < array_length(_v); _i++) _out += " " + JEI_SearchScalar(_v[_i]);
        return _out;
    }
    return string(_v);
}

function JEI_ItemTypeTags(_type) {
    if (!variable_global_exists("__JEI_ItemTypeTags")) {
        variable_global_set("__JEI_ItemTypeTags", {
            weapon:"Weapons|武器", tool:"Tools|工具", etc:"Miscellaneous|杂项|杂类",
            building:"Buildings|建筑|建材", floor:"Floors|地板|地面",
            throwable:"Throwables|投掷物", usable:"Usable|可用物品",
            crafting_table:"Crafting Table|Workstation|制作台|工作站", storage:"Storage|容器|收纳",
            ammo:"Ammo|Ammunition|弹药",
            accessory:"Accessory|Accessories|饰品|配饰|配件",
            head:"Head|Helmet|Armor|头部|头盔|护甲",
            body:"Body|Chest Armor|身体|胸甲|护甲",
            legs:"Legs|Armor|腿部|腿甲|护甲", summon:"Summon|召唤",
            currency:"Currency|货币", hook:"Hooks|钩子|钩索",
            material:"Material|Materials|材料", ingredient:"Ingredients|食材|材料",
            fishing_rod:"Fishing Rod|鱼竿|钓竿", spice:"Spices|香料|香辛料",
            fish:"Fish|鱼", pet:"Pets|宠物", cable:"Cables|缆线",
            portable_storage:"Portable Storage|便携储物", reforge:"Reforge|重铸",
            map:"Maps|地图", rune:"Runes|符文", contract:"Contracts|契约",
            instrument:"Instruments|乐器", mount:"Mounts|坐骑",
            recipe:"Recipes|Blueprints|配方|蓝图", cube_ritual:"Summon Ritual|召唤"
        });
    }
    var _tags = variable_global_get("__JEI_ItemTypeTags");
    var _key = string_replace_all(string_lower(_type), " ", "_");
    if (_key == "accesory") _key = "accessory";
    return variable_struct_exists(_tags, _key) ? variable_struct_get(_tags, _key) : "";
}

function JEI_ItemNamespace(_key) {
    var _at = string_pos("@", _key);
    var _colon = string_pos(":", _key);
    if (_at == 0 || _colon > 0 && _colon < _at) _at = _colon;
    return _at > 1 ? string_copy(_key, 1, _at - 1) : "";
}

function JEI_NewSearchMetadataContext() {
    var _items = JEI_AcquisitionDB("ITEM");
    var _fields = _items.fields;
    var _stockMod = "Tinkerlands 原版 原版遊戲 vanilla";
    var _columns = {description:variable_struct_get(_fields, "description"), type:variable_struct_get(_fields, "type"),
        folder:variable_struct_get(_fields, "folder"), tags:variable_struct_get(_fields, "tags"),
        material:variable_struct_get(_fields, "is_material")};
    return {planCount:0, items:_items, columns:_columns, types:JEI_AcquisitionDB("ITEM_TYPE"), taggedTypes:{},
        stockMod:_stockMod, stockQuery:string_lower(_stockMod + " Tinkerlands"),
        blueprintTooltip:undefined, chinese:JEI_Locale() == 1, shareGroups:JEI_API().searchMetadata == JEI_DefaultSearchMetadata};
}

function JEI_SearchTypeMetadata(_context, _typeId) {
    var _key = string(_typeId);
    var _memo = variable_struct_get(_context.taggedTypes, _key);
    if (is_struct(_memo)) return _memo;
    var _type = JEI_SearchScalar(_typeId ?? "Etc");
    var _record = JEI_AcquisitionRecord(_context.types, _typeId);
    var _name = JEI_Description(JEI_AcquisitionField(_context.types, _record, "name", ""));
    var _aliases = JEI_ItemTypeTags(_type);
    var _labels = [];
    var _parts = string_split(_aliases, "|", true);
    for (var _i = 0; _i < array_length(_parts); _i++) {
        var _alias = _parts[_i];
        if ((string_byte_length(_alias) != string_length(_alias)) == _context.chinese) array_push(_labels, _alias);
    }
    _memo = {name:_name, category:_type + " " + _name + " " + string_replace_all(_aliases, "|", " "), labels:_labels, groups:{}};
    variable_struct_set(_context.taggedTypes, _key, _memo);
    return _memo;
}

function JEI_ItemDescription(_s, _id, _db, _row, _tooltip, _type) {
    switch (_row[1]) {
        case "royal_jelly_offering": return JEI_Text("item_royal_jelly_offering");
        case "floor_dirt": return JEI_Text("item_floor_dirt");
        case "kl_altar": return JEI_Text("item_kl_altar");
        case "map_mystic":
            if (array_length(JEI_Recipes(_s, _id)) == 0) return JEI_Text("item_map_mystic");
            break;
        case "npc_stylish": return JEI_Text("item_npc_stylish");
        case "npc_skeleton": return JEI_Text("item_npc_skeleton");
        case "laboratory_forge": return JEI_Text("item_laboratory_forge");
        case "orku_orku_altar": return JEI_Text("item_orku_orku_altar");
    }
    if (_tooltip != "") return _tooltip;

    // Only read stats that apply to this item type. For example, many non-weapons
    // carry a default damage value, which is not a usable attack.
    var _fields; var _first = 0;
    if (_type == "Tool") {
        if (!JEI_Number(JEI_AcquisitionField(_db, _row, "damage_type"))) _first = 1;
        _fields = [["damage", "item_base_damage"], ["pickaxe_damage", "item_pickaxe_damage"],
            ["axe_damage", "item_axe_damage"], ["hoe_damage", "item_hoe_damage"]];
    } else if (_type == "Weapon" || _type == "Throwable" || _type == "Ammo") {
        if (!JEI_Number(JEI_AcquisitionField(_db, _row, "damage_type"))) return "";
        _fields = [["damage", "item_base_damage"]];
    } else if (_type == "Head" || _type == "Body" || _type == "Legs") {
        _fields = [["damage_reduction", "item_armor"]];
    } else if (_type == "Fishing Rod") {
        _fields = [["fishing_mastery", "item_fishing_mastery"]];
    } else return "";
    var _text = "";
    for (var _i = _first; _i < array_length(_fields); _i++) {
        var _field = _fields[_i];
        var _value = JEI_AcquisitionField(_db, _row, _field[0], 0);
        if (JEI_Number(_value) && _value > 0)
            _text += (_text == "" ? "" : " · ") + JEI_Text(_field[1]) + string(_value);
    }
    return _text;
}

function JEI_SearchDescription(_context,_s,_id,_row,_typeId,_blueprint,_stock) {
    var _db = _context.items, _cols = _context.columns, _length = array_length(_row);
    var _tooltip = _blueprint ? _context.blueprintTooltip : undefined;
    if (is_undefined(_tooltip)) {
        var _description = "";
        if (_blueprint) _description = JEI_AcquisitionField(_db, JEI_BlueprintTemplate(), "description", "");
        else if (!is_undefined(_cols.description) && _cols.description < _length) _description = _row[_cols.description] ?? "";
        _tooltip = JEI_Description(_description);
        if (_blueprint) _context.blueprintTooltip = _tooltip;
    }
    if (string_pos("{refAffixNam}", _tooltip) > 0) {
        var _affix = JEI_ReforgeAffixName(_row);
        if (_affix != "") _tooltip = JEI_Description(string_replace_all(_tooltip, "{refAffixNam}", _affix));
    }
    if (!_blueprint && _stock) _tooltip = JEI_ItemDescription(_s, _id, _db, _row, _tooltip, _typeId);
    return _tooltip;
}

function JEI_DefaultSearchMetadata(_s, _id, _row, _doc = undefined, _ordinary = false) {
    var _context = _s.searchMetadataContext;
    if (is_undefined(_context)) _context = JEI_NewSearchMetadataContext();
    var _ritual = !_ordinary && JEI_IsRitual(_id);
    var _origin = _ritual ? "" : JEI_ItemNamespace(string(_row[1]));
    if (_origin == "" && is_string(_row[0])) _origin = JEI_ItemNamespace(_row[0]);
    if (_origin == "") _origin = "Tinkerlands";
    var _stock = _origin == "Tinkerlands";
    var _db = _context.items; var _cols = _context.columns; var _length = array_length(_row);
    var _blueprint = !_ordinary && JEI_IsBlueprint(_id);
    var _typeId = !is_undefined(_cols.type) && _cols.type < _length ? (_row[_cols.type] ?? undefined) : undefined;
    var _tooltip = JEI_SearchDescription(_context,_s,_id,_row,_typeId,_blueprint,_stock && !_ritual);
    var _type = JEI_SearchTypeMetadata(_context, _typeId);
    var _folder = !is_undefined(_cols.folder) && _cols.folder < _length ? (_row[_cols.folder] ?? "") : "";
    var _nativeTags = !is_undefined(_cols.tags) && _cols.tags < _length ? (_row[_cols.tags] ?? "") : "";
    var _material = !is_undefined(_cols.material) && _cols.material < _length ? (_row[_cols.material] ?? false) : false;
    // The length marks the folder/tag boundary even when either contains punctuation.
    var _key = _context.shareGroups && is_string(_folder) && is_string(_nativeTags)
        ? string_concat(string_length(_folder), ":", _folder, _nativeTags, _material ? "1" : "0") : undefined;
    var _group = is_undefined(_key) ? undefined : variable_struct_get(_type.groups, _key);
    if (is_undefined(_group)) {
        var _category = _type.category + " " + JEI_SearchScalar(_folder);
        var _tags = _category + " " + JEI_SearchScalar(_nativeTags);
        var _labels = [_type.name, _folder, _nativeTags];
        array_copy(_labels, 3, _type.labels, 0, array_length(_type.labels));
        if (_material) {
            _tags += " Material Materials 材料";
            array_push(_labels, _context.chinese ? "材料" : "Material");
        }
        _group = {category:_category, tags:_tags, labels:_labels,
            searchCategory:string_lower(_category), searchTags:string_lower(_tags)};
        if (!is_undefined(_key)) variable_struct_set(_type.groups, _key, _group);
    }
    // Extensions wrapping the default callback still receive their own metadata record.
    if (is_undefined(_doc)) return {modName:_stock ? _context.stockMod : _origin, modDisplayName:_origin,
        tooltip:_tooltip, tags:_group.tags, category:_group.category, tagLabels:_group.labels, indexGroup:_group};
    _doc.description = _tooltip;
    _doc.origin = _origin;
    if (_stock) _doc.modName = _context.stockQuery;
    else { var _lower = string_lower(_origin); _doc.modName = _lower + " " + _lower; }
    _doc.category = _group.searchCategory;
    _doc.tags = _group.searchTags;
    _doc.tagLabels = _group.labels;
}

function JEI_StartSearchRows(_j) {
    var _w = _j.work, _ctx = JEI_NewSearchMetadataContext();
    _w.searchMetadataContext = _ctx;
    _ctx.packParts = array_create(64);
    _ctx.packFields = ["name", "modName", "tooltip", "tags", "category", "nativeId", "resourceKey"];
    if (!_j.usedNativeIndex) return;
    if (is_struct(_j.plan) && is_undefined(_j.previous)) {
        var _plan = JEI_NativeIndexPart(_j.plan.file, _j.plan.offset, _j.plan.part);
        if (is_array(_plan)) {
            _ctx.plan = {groups:array_create(_plan[0],undefined), slots:_plan[1], words:_plan[2], checks:_plan[3],
                language:JEI_Runtime().language, translated:_j.plan.translated};
            _ctx.planCount = array_length(_plan[1]);
        }
        _j.plan = undefined;
    }
    var _count = array_length(_w.items);
    _w.searchRows = array_create(_count);
    _w.normalItems = array_create(_count - _w.hiddenCount);
    for (var _field = 0; _field < array_length(_ctx.packFields); _field++)
        variable_struct_set(_w.searchBlobs, _ctx.packFields[_field], array_create(ceil(_count / 32)));
    _ctx.visibleAt = 0;
}

// Only the verified numeric prefix has one origin and a known class per
// row. Decode a range in place, keeping the per-row deadline and the same
// 32-row search blocks as the ordinary and extension builders.
function JEI_ApplySearchPlan(_s, _at, _deadline) {
    var _ctx = _s.searchMetadataContext, _plan = _ctx.plan, _ids = _s.items;
    var _rows = _ctx.items.rows, _count = _ctx.planCount;
    var _docs = _s.searchRows, _byId = _s.searchDocs, _visible = _s.normalItems;
    var _dev = _s.development, _pinyin = _s.pinyinEnabled, _next = _ctx.visibleAt;
    var _lookup = _plan.language, _desc = _ctx.columns.description, _type = _ctx.columns.type;
    var _readings = _plan.words, _check = array_length(_readings) > 0;
    while (_at < _count) {
        var _id = _ids[_at], _key = string(_id), _row = _rows[_id];
        var _reading = undefined;
        if (_check) {
            var _slot = _at mod 32;
            if (_slot == 0) {
                // A late translation even after the block check uses the live reading.
                var _end = min(_at + 32, _count), _names = array_create(_end - _at);
                for (var _i = _at; _i < _end; _i++) _names[@ _i - _at] = _rows[_ids[_i]][2];
                _plan.names = md5_string_utf8(json_stringify(_names)) == _plan.checks[_at div 32] ? _names : undefined;
            }
            if (is_array(_plan.names) && _plan.names[_slot] == _row[2]) _reading = _readings[_at];
        }
        var _doc = {id:_id, hidden:variable_struct_exists(_dev,_key), nativeId:_key, displayName:undefined};
        JEI_UpdateSearchName(_row, _doc, _pinyin, _reading);
        var _flag = _plan.slots[_at], _index = _flag div 4;
        var _group = _plan.groups[_index];
        if (is_undefined(_group)) {
            JEI_DefaultSearchMetadata(_s, _id, _row, _doc, true);
            _plan.groups[@ _index] = _doc;
        } else {
            _doc.category = _group.category; _doc.tags = _group.tags; _doc.tagLabels = _group.tagLabels;
            _doc.origin = _group.origin; _doc.modName = _group.modName;
            // New translations may contain markup, item references or a
            // missing tooltip. The original direct lookup no longer suffices.
            switch (_plan.translated ? 0 : _flag mod 4) {
                case 1: _doc.description = ""; break;
                case 2: _doc.description = _lookup(_row[_desc]); break;
                case 3: _doc.description = _lookup(_row[_desc][0]); break;
                default: _doc.description = JEI_SearchDescription(_ctx, _s, _id, _row, _row[_type], false, true);
            }
        }
        _doc.tooltip = string_lower(_doc.description);
        variable_struct_set(_byId, _key, _doc);
        _docs[@ _at] = _doc;
        if (!_doc.hidden) {
            if (!_next) JEI_IndexOrigin(_s, _doc);
            _visible[@ _next] = _id;
            _next++;
        }
        _at++;
        if (_at mod 32 == 0 || _at == array_length(_ids)) JEI_PackSearchRows(_s, _ctx, _at, true);
        if (_deadline == 0 || get_timer() >= _deadline) break;
    }
    _ctx.visibleAt = _next;
    _s.origins.count = _next;
    return _at;
}

function JEI_BuildSearchRow(_s, _id, _nativeAt) {
    var _verified = _nativeAt >= 0;
    var _api = _verified ? undefined : JEI_API();
    var _fn = _verified ? JEI_DefaultSearchMetadata : _api.searchMetadata;
    // A verified catalog already validated this table and its numeric row ordinals.
    var _ordinary = _verified && _id < _s.itemCount;
    var _row = _ordinary ? _s.searchMetadataContext.items.rows[_id] : JEI_ItemRow(_id);
    var _default = _verified || _fn == JEI_DefaultSearchMetadata;
    var _m = _default ? undefined : _fn(_s, _id, _row);
    var _nativeId = _row[0];
    var _doc = {id:_id, hidden:JEI_DevelopmentItem(_s, _id), name:"", displayName:undefined, rawName:undefined,
        template:false, internalKey:"", pinyin:"", pinyinEnabled:false, modName:"", tooltip:"", tags:"", category:"",
        nativeId:(_ordinary || !JEI_IsRitual(_id)) && (JEI_Number(_nativeId) || is_string(_nativeId)) ? string_lower(string(_nativeId)) : ""};
    // An indexed build is eligible only when no search aliases are registered.
    var _aliases = _verified ? undefined : variable_struct_get(_api.itemAliases, string(_row[1]));
    if (is_array(_aliases)) {
        var _text = "";
        for (var _i = 0; _i < array_length(_aliases); _i++) {
            var _alias = _aliases[_i];
            _text += " " + _alias;
            if (_s.pinyinEnabled) _text += " " + JEI_Pinyin(_alias);
        }
        _doc.aliasText = string_lower(_text);
    }
    JEI_UpdateSearchName(_default ? _row : JEI_ItemRow(_id), _doc, _s.pinyinEnabled);
    if (_default) JEI_DefaultSearchMetadata(_s, _id, _row, _doc, _ordinary);
    else {
        if (!is_struct(_m)) _m = {};
        _doc.description = variable_struct_exists(_m, "tooltip") ? JEI_Description(_m.tooltip) : "";
        _doc.origin = variable_struct_exists(_m, "modDisplayName") ? JEI_SearchScalar(_m.modDisplayName) : (variable_struct_exists(_m, "modName") ? JEI_SearchScalar(_m.modName) : "Tinkerlands");
        var _fields = ["modName", "tags", "category"];
        for (var _k = 0; _k < array_length(_fields); _k++) {
            var _field = _fields[_k];
            if (variable_struct_exists(_m, _field)) variable_struct_set(_doc, _field, string_lower(JEI_SearchScalar(variable_struct_get(_m, _field))));
        }
        _doc.tagLabels = variable_struct_get(_m, "tags");
        if (variable_struct_exists(_m, "modDisplayName")) _doc.modName += " " + string_lower(_doc.origin);
    }
    _doc.tooltip = string_lower(_doc.description);
    variable_struct_set(_s.searchDocs, string(_id), _doc);
    JEI_SearchIndexAdd(_s, _doc, _nativeAt);
}

function JEI_UpdateSearchName(_row, _doc, _pinyinEnabled, _reading = undefined) {
    var _key = string(_row[1]);
    var _template = JEI_ItemNameTemplate(_row[2], _key);
    var _name = _template ? JEI_LocalizedItemName(_row, true) : string(_row[2]);
    if (_doc.displayName == _name && _doc.internalKey == _key && _doc.pinyinEnabled == _pinyinEnabled) return;
    _doc.displayName = _name; _doc.internalKey = _key;
    _doc.resourceKey = string_lower(_key);
    _doc.rawName = _row[2];
    _doc.template = _template;
    _doc.pinyinEnabled = _pinyinEnabled;
    if (_template) _reading = undefined;
    _doc.pinyin = _pinyinEnabled ? (_reading ?? JEI_Pinyin(_name)) : "";
    _doc.name = string_lower(string_concat(_name, " ", _key, " ", _doc.pinyin));
    if (string_pos("v", _doc.pinyin) > 0) _doc.name += " " + string_replace_all(_doc.pinyin, "v", "ü");
    var _aliases = variable_struct_get(_doc, "aliasText");
    if (!is_undefined(_aliases)) _doc.name += _aliases;
}
