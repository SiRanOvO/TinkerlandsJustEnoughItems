// Read only explicit acquisition fields. Never execute loot, shop or quest callbacks.
function JEI_AcquisitionDB(_table) {
    var _name = "__DB_" + _table;
    var _schema = "__STR_E_" + _table + "_DATA";
    return {rows: variable_global_exists(_name) ? variable_global_get(_name) : [],
        fields: variable_global_exists(_schema) ? variable_global_get(_schema) : {}};
}

function JEI_AcquisitionField(_db, _row, _field, _fallback = undefined) {
    if (!is_array(_row)) return _fallback;
    var _at = variable_struct_get(_db.fields, _field);
    if (is_undefined(_at) || _at >= array_length(_row)) return _fallback;
    return _row[_at] ?? _fallback;
}

function JEI_AcquisitionRecord(_db, _id) {
    if (JEI_Number(_id)) {
        if (_id > 0 && _id < array_length(_db.rows) && is_array(_db.rows[_id])) return _db.rows[_id];
    } else if (is_string(_id)) {
        for (var _i = 1; _i < array_length(_db.rows); _i++) {
            var _r = _db.rows[_i];
            if (is_array(_r) && array_length(_r) > 1 && (_r[0] == _id || _r[1] == _id)) return _r;
        }
    }
    return undefined;
}

function JEI_AcquisitionName(_name) {
    if (!is_string(_name) || _name == "undefined" || _name == "Null") return "";
    // NPC database names include a save-specific personal-name placeholder.
    _name = string_replace_all(_name, "%Name%", "");
    _name = string_trim(_name);
    if (string_pos("the ", _name) == 1) _name = string_delete(_name, 1, 4);
    return _name;
}

function JEI_AcquisitionSource(_kind, _name, _sprite, _table, _row) {
    return {kind: _kind, name: _name, sprite: _sprite, table: _table, key: _row[1]};
}

function JEI_AcquisitionAdd(_s, _id, _source, _alongsideRecipe = false) {
    if (_id <= 0) return;
    var _key = string(_id);
    var _recipes = variable_struct_get(_s.byItem, _key);
    // A recipe does not replace independent sources. Do not present recycling
    // already-placed furniture or terrain as an alternative way to obtain it.
    if (!_alongsideRecipe && is_array(_recipes) && array_length(_recipes) > 0 &&
        (_source.table == "INTERACTABLE" || _source.table == "BLOCK" || _source.table == "TOP" || _source.table == "TILE")) return;
    // Repeated rolls and visual variants must not flood a single item's list.
    var _visual = variable_struct_exists(_source, "chestType") ? string(_source.chestType) : string(_source.sprite);
    var _visualKey = _source.kind + "|" + _source.name + "|" + _visual;
    var _seenItems = variable_struct_get(_s.acquisitionSeen, _visualKey);
    if (is_undefined(_seenItems)) {
        _seenItems = {};
        variable_struct_set(_s.acquisitionSeen, _visualKey, _seenItems);
    }
    var _previous = variable_struct_get(_seenItems, _key);
    if (!is_undefined(_previous)) {
        if (variable_struct_exists(_previous, "baseDropChance") && (_previous.table != _source.table || _previous.key != _source.key))
            variable_struct_remove(_previous, "baseDropChance");
        return;
    }
    variable_struct_set(_seenItems, _key, _source);
    var _list = variable_struct_get(_s.acquisitions, _key) ?? [];
    array_push(_list, _source);
    variable_struct_set(_s.acquisitions, _key, _list);
}

function JEI_AcquisitionItemIndex(_value, _database) {
    if (_database == asset_get_index("db_item")) return JEI_NativeItemIndex(_value);
    if (_database == asset_get_index("db_recipe")) return JEI_BlueprintIndex(_value);
    return -1;
}

function JEI_AcquisitionPool(_s, _id, _path = "", _depth = 0) {
    var _key = string(_id);
    if (_depth > 12 || string_pos("|" + _key + "|", _path) > 0) return [];
    if (variable_struct_exists(_s.acquisitionPools, _key)) return variable_struct_get(_s.acquisitionPools, _key);
    var _db = _s.acquisitionPoolDB;
    var _row = JEI_AcquisitionRecord(_db, _id);
    var _entries = JEI_AcquisitionField(_db, _row, "items", []);
    var _out = [];
    var _seen = {};
    if (!is_array(_entries)) return _out;
    for (var _i = 0; _i < array_length(_entries); _i++) {
        var _e = _entries[_i];
        if (!is_array(_e) || array_length(_e) < 5 || !JEI_Number(_e[1]) || _e[1] <= 0) continue;
        var _ids = [];
        if (_e[4] == asset_get_index("db_item_pool")) {
            _ids = JEI_AcquisitionPool(_s, _e[0], _path + "|" + _key + "|", _depth + 1);
        } else {
            var _item = JEI_AcquisitionItemIndex(_e[0], _e[4]);
            if (_item > 0) array_push(_ids, _item);
        }
        for (var _j = 0; _j < array_length(_ids); _j++) {
            var _itemKey = string(_ids[_j]);
            if (!variable_struct_exists(_seen, _itemKey)) {
                variable_struct_set(_seen, _itemKey, true);
                array_push(_out, _ids[_j]);
            }
        }
    }
    // Cache only complete root traversals, so a cycle cut cannot poison another root.
    if (_depth == 0) variable_struct_set(_s.acquisitionPools, _key, _out);
    return _out;
}

function JEI_AcquisitionLoot(_s, _loot, _source, _standardResource = false, _separateDrop = -1) {
    if (!is_array(_loot) || array_length(_loot) == 0) return;
    var _poolScript = asset_get_index("db_item_pool");
    var _itemScript = asset_get_index("db_item");
    var _directMobDrop = _source.kind == "source_mob" && _source.table == "MOB";
    var _showChance = _directMobDrop;
    if (_standardResource) {
        // Most resource tables have no fractional direct roll to display.
        for (var _i = 0; _i < array_length(_loot); _i++) {
            var _e = _loot[_i];
            if (is_array(_e) && array_length(_e) >= 5 && _e[4] == _itemScript && JEI_Number(_e[1]) && _e[1] > 0 && _e[1] < 1) {
                _showChance = true;
                break;
            }
        }
    }
    var _byItem = _showChance ? {} : undefined;
    var _poolItemsByKey = _showChance ? {} : undefined;
    if (_showChance) {
        for (var _i = 0; _i < array_length(_loot); _i++) {
            var _e = _loot[_i];
            if (!is_array(_e) || array_length(_e) < 5 || !JEI_Number(_e[1]) || _e[1] <= 0 || !JEI_Number(_e[3]) || _e[3] <= 0) continue;
            if (_e[4] == _poolScript) {
                var _poolKey = string(_e[0]);
                if (variable_struct_exists(_poolItemsByKey, _poolKey)) continue;
                var _poolIds = JEI_AcquisitionPool(_s, _e[0]);
                variable_struct_set(_poolItemsByKey, _poolKey, _poolIds);
                for (var _j = 0; _j < array_length(_poolIds); _j++)
                    variable_struct_set(_byItem, string(_poolIds[_j]), -1);
            } else if (_e[4] == _itemScript) {
                var _id = JEI_NativeItemIndex(_e[0]);
                if (_id <= 0) continue;
                var _key = string(_id);
                var _singleRoll = !variable_struct_exists(_byItem, _key) && _id != _separateDrop && _e[1] <= 1 &&
                    JEI_Number(_e[2]) && _e[2] > 0;
                variable_struct_set(_byItem, _key, _singleRoll ? _e[1] : -1);
            }
        }
    }
    // This index lists where items can be found, not the number of rolls.
    // Many native chests roll the same pool several times.
    var _addedPools = {};
    for (var _i = 0; _i < array_length(_loot); _i++) {
        var _e = _loot[_i];
        if (!is_array(_e) || array_length(_e) < 5 || !JEI_Number(_e[1]) || _e[1] <= 0 || !JEI_Number(_e[3]) || _e[3] <= 0) continue;
        if (_e[4] == _poolScript) {
            var _poolKey = string(_e[0]);
            if (variable_struct_exists(_addedPools, _poolKey)) continue;
            variable_struct_set(_addedPools, _poolKey, true);
            var _ids = _showChance ? variable_struct_get(_poolItemsByKey, _poolKey) : JEI_AcquisitionPool(_s, _e[0]);
            for (var _j = 0; _j < array_length(_ids); _j++) JEI_AcquisitionAdd(_s, _ids[_j], _source);
        } else {
            var _id = JEI_AcquisitionItemIndex(_e[0], _e[4]);
            var _p = _showChance ? variable_struct_get(_byItem, string(_id)) : undefined;
            var _entry = _source;
            if (!is_undefined(_p) && _p > 0 && (_directMobDrop || _p < 1)) {
                _entry = {kind:_source.kind, name:_source.name, sprite:_source.sprite, table:_source.table,
                    key:_source.key, baseDropChance:_p};
                if (variable_struct_exists(_source, "uiLabel")) _entry.uiLabel = true;
            }
            JEI_AcquisitionAdd(_s, _id, _entry);
        }
    }
}

function JEI_AcquisitionShop(_s, _entries, _source) {
    if (!is_array(_entries)) return;
    for (var _i = 0; _i < array_length(_entries); _i++) {
        var _e = _entries[_i];
        // Custom shops append payment fields; only columns 0/1 identify the goods.
        if (is_array(_e) && array_length(_e) >= 2) JEI_AcquisitionAdd(_s, JEI_AcquisitionItemIndex(_e[0], _e[1]), _source);
    }
}

function JEI_AcquisitionObjectLabel(_source, _item, _fallback) {
    if (_item > 0) _source.name = JEI_Name(_item);
    else {
        _source.name = JEI_Text(_fallback);
        _source.uiLabel = true;
    }
}

function JEI_AcquisitionStart(_s) {
    _s.acquisitions = {};
    _s.acquisitionSeen = {};
    _s.acquisitionPools = {};
    _s.acquisitionPoolDB = JEI_AcquisitionDB("ITEM_POOL");
    _s.acquisitionFishDB = JEI_AcquisitionDB("FISH");
    _s.acquisitionObjectDB = JEI_AcquisitionDB("INTERACTABLE");
    _s.acquisitionBiomeDB = JEI_AcquisitionDB("BIOME");
    _s.acquisitionQuestOwners = {};
}

function JEI_ReadAcquisitionRow(_s, _table, _db, _r) {
    if (!is_array(_r)) return;
    if (_table == "MOB") {
        var _fields = ["loot", "loot_hard_difficulty", "soul_loot", "bug_net_loot"];
        var _kinds = ["source_mob", "source_hard", "source_soul", "source_net"];
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "name"));
        if (_name == "") return;
        var _icon = JEI_AcquisitionField(_db, _r, "icon");
        for (var _f = 0; _f < array_length(_fields); _f++) {
            var _loot = JEI_AcquisitionField(_db, _r, _fields[_f]);
            if (is_array(_loot) && array_length(_loot) > 0)
                JEI_AcquisitionLoot(_s, _loot, JEI_AcquisitionSource(_kinds[_f], _name, _icon, "MOB", _r));
        }
    } else if (_table == "NPC") {
        var _questOwners = _s.acquisitionQuestOwners;
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "name"));
        if (_name == "") return;
        var _icon = JEI_AcquisitionField(_db, _r, "portrait");
        var _source = JEI_AcquisitionSource("source_shop", _name, _icon, "NPC", _r);
        JEI_AcquisitionShop(_s, JEI_AcquisitionField(_db, _r, "shop"), _source);
        JEI_AcquisitionShop(_s, JEI_AcquisitionField(_db, _r, "shop_custom"), _source);
        var _quests = JEI_AcquisitionField(_db, _r, "quests", []);
        if (!is_array(_quests)) return;
        for (var _q = 0; _q < array_length(_quests); _q++) {
            if (is_array(_quests[_q]) && array_length(_quests[_q]) > 0) variable_struct_set(_questOwners, string(_quests[_q][0]), _source);
        }
    } else if (_table == "QUEST") {
        var _questOwners = _s.acquisitionQuestOwners;
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "title"));
        if (_name == "") return;
        var _icon = undefined;
        if (variable_struct_exists(_questOwners, string(_r[0]))) {
            var _owner = variable_struct_get(_questOwners, string(_r[0]));
            _name = _owner.name + " - " + _name;
            _icon = _owner.sprite;
        }
        JEI_AcquisitionLoot(_s, JEI_AcquisitionField(_db, _r, "reward"), JEI_AcquisitionSource("source_quest", _name, _icon, "QUEST", _r));
    } else if (_table == "CONTRACT") {
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "title"));
        if (_name != "" && JEI_AcquisitionField(_db, _r, "reward_amount", 0) > 0) {
            var _reward = JEI_AcquisitionField(_db, _r, "reward");
            var _id = JEI_IsBlueprint(_reward) ? _reward : JEI_NativeItemIndex(_reward);
            JEI_AcquisitionAdd(_s, _id, JEI_AcquisitionSource("source_contract", _name, undefined, "CONTRACT", _r));
        }
    } else if (_table == "ISLAND") {
        var _reward = JEI_AcquisitionField(_db, _r, "item_list_reward");
        var _checklist = JEI_AcquisitionField(_db, _r, "item_list");
        var _amount = JEI_AcquisitionField(_db, _r, "item_list_reward_amount", 0);
        if (!is_array(_checklist) || array_length(_checklist) == 0 || _amount <= 0) return;
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "name"));
        if (_name == "") return;
        var _source = JEI_AcquisitionSource("source_island_checklist", _name + " ×" + string(_amount),
            JEI_AcquisitionField(_db, _r, "icon"), _table, _r);
        JEI_AcquisitionAdd(_s, JEI_NativeItemIndex(_reward), _source);
    } else if (_table == "TILE") {
        // Only advertise recoverable dirt from actual terrain, not player-placed flooring.
        var _id = JEI_NativeItemIndex(JEI_AcquisitionField(_db, _r, "drop"));
        if (_id <= 0 || JEI_ItemRow(_id)[1] != "floor_dirt" || !JEI_AcquisitionField(_db, _r, "removable", false)) return;
        var _biomes = _s.acquisitionBiomeDB;
        var _biome = JEI_AcquisitionRecord(_biomes, JEI_AcquisitionField(_db, _r, "biome"));
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_biomes, _biome, "name"));
        if (_name == "" && _r[1] != "dirt") return;
        var _source = JEI_AcquisitionSource("source_dig_soil", _name == "" ? JEI_Name(_id) : _name,
            JEI_AcquisitionField(_db, _r, "sprite"), _table, _r);
        JEI_AcquisitionAdd(_s, _id, _source);
    } else if (_table == "BIOME") {
        var _fishDB = _s.acquisitionFishDB;
        var _fields = ["fish", "fish_chests"];
        var _kinds = ["source_fish", "source_fish_chest"];
        var _name = JEI_AcquisitionName(JEI_AcquisitionField(_db, _r, "name"));
        if (_name == "") return;
        // On death the game rolls this table separately from the killed mob's own loot.
        var _biomeLoot = JEI_AcquisitionField(_db, _r, "loot");
        if (is_array(_biomeLoot)) {
            var _regional = JEI_AcquisitionSource("source_biome_mob", _name, JEI_AcquisitionField(_db, _r, "icon"), _table, _r);
            JEI_AcquisitionLoot(_s, _biomeLoot, _regional);
        }
        for (var _f = 0; _f < 2; _f++) {
            var _entries = JEI_AcquisitionField(_db, _r, _fields[_f], []);
            if (!is_array(_entries)) continue;
            for (var _j = 0; _j < array_length(_entries); _j++) {
                var _entry = _entries[_j];
                if (!is_array(_entry) || array_length(_entry) < 2 || _entry[1] <= 0) continue;
                var _fish = JEI_AcquisitionRecord(_fishDB, _entry[0]);
                var _source = JEI_AcquisitionSource(_kinds[_f], _name, JEI_AcquisitionField(_db, _r, "icon"), "BIOME", _r);
                JEI_AcquisitionLoot(_s, JEI_AcquisitionField(_fishDB, _fish, "loot"), _source);
            }
        }
    } else if (_table == "LOOT") {
        var _objects = _s.acquisitionObjectDB;
        if (JEI_AcquisitionField(_db, _r, "type") != "Container") return;
        var _object = JEI_AcquisitionRecord(_objects, JEI_AcquisitionField(_db, _r, "interactable"));
        if (!is_array(_object)) return;
        var _item = JEI_NativeItemIndex(JEI_AcquisitionField(_objects, _object, "item"));
        var _icon = JEI_AcquisitionField(_db, _r, "icon", JEI_AcquisitionField(_objects, _object, "sprite"));
        var _source = JEI_AcquisitionSource("source_chest", "", _icon, "LOOT", _r);
        JEI_AcquisitionObjectLabel(_source, _item, "source_container");
        _source.chestType = _object[0];
        JEI_AcquisitionLoot(_s, JEI_AcquisitionField(_db, _r, "loot"), _source);
    } else {
        if (_table == "INTERACTABLE" && JEI_AcquisitionField(_db, _r, "object") == asset_get_index("objInteractableItemPicker"))
            JEI_AddItemPickerAcquisition(_s, _db, _r);
        var _loot = JEI_AcquisitionField(_db, _r, "loot");
        if (!is_array(_loot) || array_length(_loot) == 0) return;
        var _kind = _table == "INTERACTABLE" ? "source_harvest" : (_table == "BLOCK" ? "source_mine" : "source_break");
        var _fallback = _table == "BLOCK" ? "source_block" : "source_object";
        if (_table == "INTERACTABLE") {
            var _pick = JEI_AcquisitionField(_db, _r, "harvest_pickaxe", false);
            var _axe = JEI_AcquisitionField(_db, _r, "harvest_axe", false);
            var _hoe = JEI_AcquisitionField(_db, _r, "harvest_hoe", false);
            if (_pick && !_axe && !_hoe) _kind = "source_mine";
            if (_axe && !_pick && !_hoe) _kind = "source_chop";
            if (JEI_AcquisitionField(_db, _r, "object") == asset_get_index("objInteractableCrop")) _kind = "source_crop";
        }
        var _item = JEI_NativeItemIndex(JEI_AcquisitionField(_db, _r, _table == "BLOCK" ? "drop" : "item"));
        var _source = JEI_AcquisitionSource(_kind, "", JEI_AcquisitionField(_db, _r, "sprite"), _table, _r);
        JEI_AcquisitionObjectLabel(_source, _item, _fallback);
        // Native block mining and ordinary resource destruction pass this table to generate_loot.
        var _standardResource = _table == "BLOCK" || (_table == "INTERACTABLE" &&
            JEI_AcquisitionField(_db, _r, "object") == asset_get_index("parentResources") &&
            JEI_AcquisitionField(_db, _r, "cs_oninteractabledestroy") == "undefined");
        JEI_AcquisitionLoot(_s, _loot, _source, _standardResource, _item);
    }
}
