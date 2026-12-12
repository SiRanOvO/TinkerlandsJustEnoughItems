function JEI_Uses(_s, _id) {
    var _key = string(_id);
    return variable_struct_exists(_s.byUses, _key) ? variable_struct_get(_s.byUses, _key) : [];
}

function JEI_CategoryKey(_r) { return _r.provider + ":" + string(_r.station); }

function JEI_ViewRecipes(_s) {
    if (!JEI_StorageDetailModal(_s)) return JEI_UnsortedViewRecipes(_s);
    if (is_undefined(_s.storageRecipeOrder)) {
        var _recipes = JEI_UnsortedViewRecipes(_s);
        _s.storageRecipeOrder = JEI_StorageOrderRecipes(_recipes);
    }
    return _s.storageRecipeOrder;
}

function JEI_UnsortedViewRecipes(_s) {
    if (_s.viewMode == "category") {
        // Selection and catalog activation invalidate this page's unsorted list.
        if (!is_undefined(_s.categoryRecipes)) return _s.categoryRecipes;
        var _out = [];
        for (var _i = 0; _i < array_length(_s.allRecipes); _i++) {
            var _r = _s.allRecipes[_i];
            if (JEI_CategoryKey(_r) == _s.category) array_push(_out, _r);
        }
        _s.categoryRecipes = _out;
        return _out;
    }
    return _s.viewMode == "uses" ? JEI_Uses(_s, _s.selected) : JEI_Recipes(_s, _s.selected);
}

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
    return {items:_items, columns:_columns, types:JEI_AcquisitionDB("ITEM_TYPE"), taggedTypes:{},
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
    var _typeId = !is_undefined(_cols.type) && _cols.type < _length ? (_row[_cols.type] ?? undefined) : undefined;
    if (!_blueprint && !_ritual && _stock) _tooltip = JEI_ItemDescription(_s, _id, _db, _row, _tooltip, _typeId);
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

function JEI_AddTagQueries(_doc, _labels, _result) {
    if (is_array(_labels)) {
        for (var _i = 0; _i < array_length(_labels); _i++) JEI_AddTagQueries(_doc, _labels[_i], _result);
        return;
    }
    var _label = string_trim(JEI_SearchScalar(_labels));
    if (_label == "" || string_pos(chr(34), _label) || string_pos(chr(10), _label) || string_pos(chr(13), _label)) return;
    var _query = "#" + _label;
    if (string_pos(" ", _label) || string_pos("　", _label) || string_pos(chr(9), _label) ||
        string_pos("|", _label) || string_pos("｜", _label)) _query = "#" + chr(34) + _label + chr(34);
    var _key = string_lower(_query);
    if (!variable_struct_exists(_result.seen, _key) && JEI_SearchMatches(_doc, JEI_ParseSearch(_query))) {
        variable_struct_set(_result.seen, _key, true);
        array_push(_result.queries, _query);
    }
}

function JEI_UpdateSearchName(_row, _doc, _pinyinEnabled) {
    var _key = string(_row[1]);
    var _template = JEI_ItemNameTemplate(_row[2], _key);
    var _name = _template ? JEI_LocalizedItemName(_row, true) : string(_row[2]);
    if (_doc.displayName == _name && _doc.internalKey == _key && _doc.pinyinEnabled == _pinyinEnabled) return;
    _doc.displayName = _name; _doc.internalKey = _key;
    _doc.resourceKey = string_lower(_key);
    _doc.rawName = _row[2];
    _doc.template = _template;
    _doc.pinyinEnabled = _pinyinEnabled;
    _doc.pinyin = _pinyinEnabled ? JEI_Pinyin(_name) : "";
    _doc.name = string_lower(string_concat(_name, " ", _key, " ", _doc.pinyin));
    if (string_pos("v", _doc.pinyin) > 0) _doc.name += " " + string_replace_all(_doc.pinyin, "v", "ü");
    var _aliases = variable_struct_get(_doc, "aliasText");
    if (!is_undefined(_aliases)) _doc.name += _aliases;
}

// Spaces AND terms, | OR branches. Quotes protect spaces and separators.
function JEI_ParseSearch(_text, _developer = false) {
    var _branches = [];
    var _terms = [];
    var _token = "";
    var _quote = false;
    var _literal = false;
    _text = string_lower(_text);
    for (var _i = 1; _i <= string_length(_text) + 1; _i++) {
        var _c = _i <= string_length(_text) ? string_char_at(_text, _i) : " ";
        if (_c == chr(34)) {
            if (!_quote && (_token == "" || _token == "-")) _literal = true;
            _quote = !_quote; continue;
        }
        if (!_quote && (_c == " " || _c == "　" || _c == "|" || _c == "｜" || _c == chr(9)) || _i > string_length(_text)) {
            if (_token != "") {
                var _negative = string_char_at(_token, 1) == "-";
                if (_negative) _token = string_delete(_token, 1, 1);
                var _prefix = string_char_at(_token, 1);
                var _field = "name";
                if (!_literal) {
                    if (_prefix == "@" || _prefix == "＠") _field = "modName";
                    if (_prefix == "#" || _prefix == "＃") _field = "tags";
                    if (_prefix == "$" || _prefix == "＄") _field = "tooltip";
                    if (_prefix == "%" || _prefix == "％") _field = "category";
                    if (_prefix == "&" || _prefix == "＆") _field = "resourceKey";
                    if (_field != "name") _token = string_delete(_token, 1, 1);
                    else if (_developer) {
                        var _idPrefix = string_copy(_token, 1, 3);
                        if (_idPrefix == "id:" || _idPrefix == "id：") {
                            _field = "nativeId"; _token = string_delete(_token, 1, 3);
                        } else if (_token != "" && string_digits(_token) == _token) _field = "nativeId";
                    }
                }
                if (_token != "") array_push(_terms, {field: _field, value: _token, negative: _negative});
                _token = "";
            }
            _literal = false;
            if (_c == "|" || _c == "｜" || _i > string_length(_text)) {
                if (array_length(_terms) > 0) array_push(_branches, _terms);
                _terms = [];
            }
        } else _token += _c;
    }
    return _branches;
}

function JEI_SearchTermMatches(_doc, _term) {
    var _text = variable_struct_get(_doc, _term.field);
    if (_term.field == "nativeId") return _text == _term.value;
    return string_pos(_term.value, _text) > 0;
}

function JEI_SearchMatches(_doc, _branches) {
    if (array_length(_branches) == 0) return true;
    for (var _b = 0; _b < array_length(_branches); _b++) {
        var _terms = _branches[_b];
        var _match = true;
        for (var _t = 0; _t < array_length(_terms); _t++) {
            var _term = _terms[_t];
            var _found = JEI_SearchTermMatches(_doc, _term);
            if (_found == _term.negative) { _match = false; break; }
        }
        if (_match) return true;
    }
    return false;
}

// Synchronous API for explicit callers; the live UI uses bounded search jobs.
function JEI_Filter(_s) {
    JEI_SearchNamesTick(_s, 10000000, true);
    JEI_RequestSearch(_s);
    while (is_struct(_s.searchJob)) JEI_SearchTick(_s, 10000000);
}

function JEI_RememberSearch(_s) {
    var _text = string_trim(_s.search);
    if (_text == "") return;
    var _h = _s.searchHistory;
    if (array_length(_h) == 0 || _h[array_length(_h) - 1] != _text) array_push(_h, _text);
    if (array_length(_h) > 32) array_delete(_h, 0, 1);
    _s.searchHistory = _h;
    _s.searchHistoryAt = array_length(_h);
}
