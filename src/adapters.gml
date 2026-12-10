// Public extension surface v1. Native schema assumptions are centralized here.
function JEI_API() {
    if (!variable_global_exists("__JEI_API")) {
        variable_global_set("__JEI_API", {version: 1, providers: [], revision: 0, itemAliases: {},
            registerRecipeProvider: JEI_RegisterRecipeProvider, refresh: JEI_Refresh,
            registerItemAliases: JEI_RegisterItemAliases,
            getRecipes: JEI_GetRecipes, getUses: JEI_GetUses, toolbarAction: JEI_DefaultToolbarAction,
            itemPolicy: JEI_DefaultItemPolicy, searchMetadata: JEI_DefaultSearchMetadata,
            runtime: JEI_Runtime(), transferRecipe: undefined, setSearchQuery: JEI_SetExternalSearch,
            getSearchQuery: JEI_GetExternalSearch, sidebarWidth: JEI_ExternalSidebarWidth, supportsGuiExclusions: true,
            isSearchEditing: JEI_ExternalSearchEditing, getSearchMatches: JEI_ExternalSearchMatches,
            capabilities: ["overlay", "uses", "search_v2", "bindings", "pause", "external_search", "search_aliases"]});
    }
    return variable_global_get("__JEI_API");
}

function JEI_RegisterItemAliases(_itemKey, _aliases) {
    if (!is_string(_itemKey) || _itemKey == "" || !is_array(_aliases)) return false;
    var _normalized = [];
    for (var _i = 0; _i < array_length(_aliases); _i++) {
        if (!is_string(_aliases[_i])) return false;
        var _alias = string_lower(string_trim(_aliases[_i]));
        // The packed search index uses these two characters as record delimiters.
        if (string_pos(chr(30), _alias) || string_pos(chr(31), _alias)) return false;
        if (_alias != "") array_push(_normalized, _alias);
    }
    var _api = JEI_API();
    if (array_length(_normalized) > 0) variable_struct_set(_api.itemAliases, _itemKey, _normalized);
    else if (variable_struct_exists(_api.itemAliases, _itemKey)) variable_struct_remove(_api.itemAliases, _itemKey);
    else return true;
    _api.revision += 1;
    return true;
}

function JEI_RegisterRecipeProvider(_key, _callback) {
    var _api = JEI_API();
    for (var _i = 0; _i < array_length(_api.providers); _i++) {
        if (_api.providers[_i].key == _key) {
            _api.providers[_i].load = _callback;
            _api.revision += 1;
            return;
        }
    }
    array_push(_api.providers, {key: _key, load: _callback});
    _api.revision += 1;
}

function JEI_Refresh() { JEI_Rebuild(JEI_State()); }
function JEI_GetRecipes(_id) { return JEI_Recipes(JEI_State(), _id); }
function JEI_GetUses(_id) { return JEI_Uses(JEI_State(), _id); }

function JEI_RecipeIdText(_recipe) {
    var _id = variable_struct_get(_recipe, "id");
    return is_undefined(_id) ? "" : string(_id);
}

function JEI_SetExternalSearch(_query) {
    if (!is_string(_query)) return false;
    var _s = JEI_State();
    if (_s.searchFocused) return false;
    if (_query != _s.search) JEI_SearchEdit(_s, _query);
    return true;
}

function JEI_GetExternalSearch() { return JEI_State().search; }

function JEI_ExternalSearchEditing() { return JEI_State().searchFocused; }

function JEI_ExternalSearchMatches(_query) {
    var _s = JEI_State();
    if (_query != _s.filterQuery || !_s.catalogReady) return undefined;
    var _view = _s.externalSearchView;
    if (is_undefined(_view) || _view.revision != _s.externalSearchRevision) {
        var _ids = {};
        var _items = _s.externalFiltered;
        for (var _i = 0; _i < array_length(_items); _i++) variable_struct_set(_ids, string(_items[_i]), true);
        _view = {revision:_s.externalSearchRevision, ids:_ids};
        _s.externalSearchView = _view;
    }
    return _view;
}

function JEI_ExternalSidebarWidth() {
    var _s = JEI_State();
    if (!_s.open) return 0;
    return JEI_SidebarWidth(min(display_get_gui_width() / 1920, display_get_gui_height() / 1080), _s.settings.columns);
}

function JEI_ExternalGuiExclusionAreas() {
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return [];
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "getGuiExclusionAreas")) return [];
    var _getAreas = _api.getGuiExclusionAreas;
    return _getAreas();
}

function JEI_IsNativeStorageRecipe(_recipe) {
    return _recipe.provider == "craft" && variable_struct_exists(_recipe, "nativeRecipeIndex");
}

function JEI_CanSelectStorageRecipe(_recipe) {
    if (!JEI_IsNativeStorageRecipe(_recipe) ||
        !variable_global_exists("__TinkerlandsStorageAPI")) return false;
    var _storage = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_storage, "canSelectRecipe") ||
        !variable_struct_exists(_storage, "selectNativeRecipe")) return false;
    var _canSelect = variable_struct_get(_storage, "canSelectRecipe");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _canSelect(_row, _output);
}

function JEI_SelectStorageRecipe(_recipe) {
    var _storage = variable_global_get("__TinkerlandsStorageAPI");
    var _select = variable_struct_get(_storage, "selectNativeRecipe");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _select(_row, _output);
}

function JEI_StorageRecipeReason(_recipe) {
    if (!JEI_IsNativeStorageRecipe(_recipe)) return "unsupported";
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return "unavailable";
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "nativeRecipeReason")) return "unavailable";
    var _reason = variable_struct_get(_api, "nativeRecipeReason");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _reason(_row, _output);
}

function JEI_StorageHoveredItem(_x, _y) {
    if (!variable_global_exists("__TinkerlandsStorageAPI")) return -1;
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "hoveredStockItem")) return -1;
    var _hover = variable_struct_get(_api, "hoveredStockItem");
    return _hover(_x, _y);
}

function JEI_StorageMaterialInfo(_recipe, _group) {
    if (!JEI_IsNativeStorageRecipe(_recipe) || !variable_global_exists("__TinkerlandsStorageAPI")) return undefined;
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "nativeRecipeMaterial")) return undefined;
    var _query = variable_struct_get(_api, "nativeRecipeMaterial");
    var _row = real(_recipe.nativeRecipeIndex);
    var _output = real(_recipe.item);
    return _query(_row, _output, _group);
}

function JEI_StorageMaterialPreview(_s, _l) {
    if (!_l.storageSelect) {
        _s.storageMaterialPreview = undefined;
        return;
    }
    var _slots = _l.materialSlots;
    var _now = get_timer();
    var _preview = _s.storageMaterialPreview;
    // The Storage query runs its crafting planner. Share a short-lived result
    // between the visible slots and their tooltip rather than planning every draw.
    if (is_undefined(_preview) || _preview.recipe != _l.recipe ||
        _preview.page != _s.detailPage || _now >= _preview.expiresAt) {
        var _details = [];
        for (var _i = 0; _i < array_length(_slots); _i++)
            array_push(_details, JEI_StorageMaterialInfo(_l.recipe, _slots[_i].group));
        _preview = {recipe:_l.recipe, page:_s.detailPage, expiresAt:_now + 500000, details:_details};
        _s.storageMaterialPreview = _preview;
    }
    for (var _i = 0; _i < array_length(_slots); _i++) _slots[_i].stockInfo = _preview.details[_i];
}

function JEI_StorageOrderRecipes(_recipes) {
    if (array_length(_recipes) < 2 || !variable_global_exists("__TinkerlandsStorageAPI")) return _recipes;
    var _api = variable_global_get("__TinkerlandsStorageAPI");
    if (!variable_struct_exists(_api, "craftableNativeRecipes")) return _recipes;
    var _pairs = [];
    for (var _i = 0; _i < array_length(_recipes); _i++) {
        var _recipe = _recipes[_i];
        if (JEI_IsNativeStorageRecipe(_recipe)) array_push(_pairs, [real(_recipe.nativeRecipeIndex), real(_recipe.item)]);
    }
    if (array_length(_pairs) == 0) return _recipes;
    var _query = variable_struct_get(_api, "craftableNativeRecipes");
    var _ready = _query(_pairs);
    var _first = []; var _rest = [];
    for (var _i = 0; _i < array_length(_recipes); _i++) {
        var _recipe = _recipes[_i];
        if (JEI_IsNativeStorageRecipe(_recipe) && variable_struct_exists(_ready, string(_recipe.nativeRecipeIndex)))
            array_push(_first, _recipe);
        else array_push(_rest, _recipe);
    }
    return array_concat(_first, _rest);
}

function JEI_StoragePanelOpen(_s) {
    // The current Storage API has no open-panel query. Read the candidate's
    // panel visibility without changing its lifecycle, searches, or quantity.
    if (!_s.open || !variable_global_exists("__StoragePreview")) return false;
    var _storage = variable_global_get("__StoragePreview");
    return _storage.open;
}

function JEI_StorageDetailModal(_s) { return _s.detailOpen && JEI_StoragePanelOpen(_s); }
function JEI_StoragePopupOnTop(_s) { return (_s.configOpen || _s.detailOpen) && JEI_StoragePanelOpen(_s); }

function JEI_DefaultToolbarAction(_s, _input) {
    if (!_input.leftPressed) return;
    if (_input.ctrl) _s.cheat = !_s.cheat;
    else { JEI_StopSearch(_s); _s.configOpen = !_s.configOpen; _s.binding = ""; }
}

function JEI_ToolbarAction(_s, _input) {
    var _api = JEI_API();
    var _callback = _api.toolbarAction;
    _callback(_s, _input);
}

function JEI_VirtualBase() { return 1000000000; }
function JEI_BlueprintBase() { return 2000000000; }
function JEI_Number(_value) {
    return is_numeric(_value) && !is_bool(_value);
}
function JEI_IsRitual(_id) { return JEI_Number(_id) && _id >= JEI_VirtualBase() && _id < JEI_BlueprintBase(); }
function JEI_IsBlueprint(_id) { return JEI_Number(_id) && _id >= JEI_BlueprintBase(); }

function JEI_BlueprintTemplate() {
    return JEI_ItemRow(JEI_NativeItemIndex("recipe_blueprint"));
}

function JEI_BlueprintRecipe(_id) {
    var _recipes = variable_global_get("__DB_RECIPE");
    var _index = _id - JEI_BlueprintBase();
    if (_index <= 0 || _index >= array_length(_recipes)) return undefined;
    var _recipe = _recipes[_index];
    // Field 6 is the native default-unlocked flag.
    if (!is_array(_recipe) || array_length(_recipe) < 7 || _recipe[6] != false) return undefined;
    var _nativeId = _recipe[0];
    if (!(JEI_Number(_nativeId) && _nativeId > 0 || is_string(_nativeId) && _nativeId != "") || !is_array(_recipe[4])) return undefined;
    return _recipe;
}

function JEI_BlueprintIndex(_recipeId) {
    var _recipes = variable_global_get("__DB_RECIPE");
    if (JEI_Number(_recipeId) && _recipeId > 0 && _recipeId < array_length(_recipes)) {
        var _id = JEI_BlueprintBase() + _recipeId;
        var _recipe = JEI_BlueprintRecipe(_id);
        if (is_array(_recipe) && _recipe[0] == _recipeId) return _id;
    }
    if (!JEI_Number(_recipeId) && !is_string(_recipeId)) return -1;
    for (var _i = 1; _i < array_length(_recipes); _i++) {
        var _row = _recipes[_i];
        if (!is_array(_row) || array_length(_row) < 2) continue;
        if (_row[0] != _recipeId && (!is_string(_recipeId) || _row[1] != _recipeId)) continue;
        var _id = JEI_BlueprintBase() + _i;
        return is_array(JEI_BlueprintRecipe(_id)) ? _id : -1;
    }
    return -1;
}

function JEI_BlueprintRow(_id) {
    var _recipe = JEI_BlueprintRecipe(_id);
    if (!is_array(_recipe)) return undefined;
    var _base = JEI_BlueprintTemplate();
    var _output = JEI_ItemRow(JEI_NativeItemIndex(_recipe[2]));
    if (!is_array(_base) || !is_array(_output) || _base[0] == _output[0] || is_undefined(_output[5]) || !sprite_exists(_output[5])) return undefined;
    var _name = JEI_LocalizedItemName(_output) + " · " + string(_base[2]) + " #" + string(_recipe[0]);
    return [_base[0], string(_recipe[1]) + "_blueprint", _name, _base[3], _base[4], _output[5], _base[6], _base[7]];
}

function JEI_NativeItemIndex(_id) {
    var _db = variable_global_get("__DB_ITEM");
    if (JEI_Number(_id)) return (_id >= 0 && _id < array_length(_db) && is_array(_db[_id])) ? real(_id) : -1;
    if (is_string(_id)) {
        var _cache = variable_global_exists("__JEI_ItemKeys") ? variable_global_get("__JEI_ItemKeys") : undefined;
        if (!is_struct(_cache) || _cache.count != array_length(_db)) _cache = JEI_IndexItemKeys(_db);
        if (variable_struct_exists(_cache.keys, _id)) {
            var _at = variable_struct_get(_cache.keys, _id); var _row = _db[_at];
            if (is_array(_row) && (_row[0] == _id || _row[1] == _id)) return _at;
            _cache = JEI_IndexItemKeys(_db);
            if (variable_struct_exists(_cache.keys, _id)) return variable_struct_get(_cache.keys, _id);
        }
    }
    return -1;
}

function JEI_IndexItemKeys(_db) {
    var _cache = {count:array_length(_db), keys:{}};
    for (var _i = 0; _i < _cache.count; _i++) {
        var _r = _db[_i]; if (!is_array(_r) || array_length(_r) < 2) continue;
        if (is_string(_r[0]) && !variable_struct_exists(_cache.keys, _r[0])) variable_struct_set(_cache.keys, _r[0], _i);
        if (is_string(_r[1]) && !variable_struct_exists(_cache.keys, _r[1])) variable_struct_set(_cache.keys, _r[1], _i);
    }
    variable_global_set("__JEI_ItemKeys", _cache); return _cache;
}

function JEI_ReforgeAffixName(_row) {
    var _key = string(_row[1]);
    if (string_pos("affix_scroll_", _key) != 1 && _key != "reforge_useless") return "";
    var _db = JEI_AcquisitionDB("ITEM");
    var _ref = JEI_AcquisitionField(_db, _row, "ref_data");
    if (!JEI_Number(_ref) || _ref <= 0) return "";
    var _name = db_affix(_ref, E_ITEM_AFFIX_DATA.name);
    return is_string(_name) && _name != "undefined" ? _name : "";
}

function JEI_ItemNameTemplate(_name, _key) {
    return string_pos("{$refMob}", _name) > 0 || string_pos("affix_scroll_", _key) == 1 || _key == "reforge_useless";
}

function JEI_LocalizedItemName(_row, _template = undefined) {
    var _name = string(_row[2]);
    if (is_undefined(_template)) _template = JEI_ItemNameTemplate(_name, string(_row[1]));
    if (!_template) return _name;
    var _affix = JEI_ReforgeAffixName(_row);
    if (_affix != "") {
        var _locale = JEI_Locale();
        if (_name == "Reforge Scroll" || _name == "Reforge") _name = JEI_Text("reforge_scroll");
        return _locale == 0 ? _name + " (" + _affix + ")" : _name + "（" + _affix + "）";
    }
    if (string_pos("{$refMob}", _name) == 0) return _name;
    // Native get_affix_and_name expands this template using the referenced mob.
    var _itemFields = variable_global_get("__STR_E_ITEM_DATA");
    var _mobFields = variable_global_get("__STR_E_MOB_DATA");
    var _mobs = variable_global_get("__DB_MOB");
    if (!is_struct(_itemFields) || !variable_struct_exists(_itemFields, "ref_mob") ||
        !is_struct(_mobFields) || !variable_struct_exists(_mobFields, "name") || !is_array(_mobs)) return _name;
    var _ref = _itemFields.ref_mob;
    if (_ref >= array_length(_row)) return _name;
    var _mob = _row[_ref];
    if (!JEI_Number(_mob) || _mob <= 0 || _mob >= array_length(_mobs)) return _name;
    var _data = _mobs[_mob];
    var _field = _mobFields.name;
    if (!is_array(_data) || _field >= array_length(_data)) return _name;
    var _mobName = _data[_field];
    if (!is_string(_mobName) || _mobName == "") return _name;
    return string_replace_all(_name, "{$refMob}", _mobName);
}

function JEI_RitualRow(_id) {
    if (!variable_global_exists("__DB_CUBE")) return undefined;
    var _db = variable_global_get("__DB_CUBE");
    var _at = _id - JEI_VirtualBase();
    if (_at < 0 || _at >= array_length(_db)) return undefined;
    var _r = _db[_at];
    if (!is_array(_r) || array_length(_r) < 7) return undefined;
    return [_id, "cube:" + string(_r[1]), _r[5], 1, 1, _r[2], 1, "Cube ritual"];
}

function JEI_CubeFingerprint() {
    if (!variable_global_exists("__CUBE_RECIPES")) return -1;
    var _db = variable_global_get("__CUBE_RECIPES");
    if (!is_array(_db)) return -1;
    return array_length(_db);
}

function JEI_LoadCubeRecipes(_s) { JEI_LoadCubeRecipeRange(_s, 1, 1000000000); }
function JEI_LoadCubeRecipeRange(_s, _from, _to) {
    if (_from == 1) { _s.cubeCount = 0; _s.cubeSkipped = 0; }
    if (!variable_global_exists("__CUBE_RECIPES")) return;
    var _db = variable_global_get("__CUBE_RECIPES");
    if (!is_array(_db)) return;
    // Native recipes store rows; the public JEI grid stores columns.
    // The fourth entry is [output, amount, callback, cubeId].
    // Read the completed runtime table. Never execute a recipe's reward callback.
    for (var _i = _from; _i < min(_to, array_length(_db)); _i++) {
        var _r = _db[_i];
        if (!is_array(_r)) continue;
        if (array_length(_r) != 4 || !is_array(_r[3]) || array_length(_r[3]) < 4) { _s.cubeSkipped += 1; continue; }
        var _valid = true;
        var _grid = [];
        var _groups = [];
        for (var _y = 0; _y < 3; _y++) {
            if (!is_array(_r[_y]) || array_length(_r[_y]) != 3) { _valid = false; break; }
        }
        if (!_valid) { _s.cubeSkipped += 1; continue; }
        for (var _x = 0; _x < 3 && _valid; _x++) {
            var _column = [];
            for (var _y = 0; _y < 3; _y++) {
                var _cell = _r[_y][_x];
                if (!is_array(_cell) || array_length(_cell) < 2 || !JEI_Number(_cell[1])) { _valid = false; break; }
                var _id = JEI_NativeItemIndex(_cell[0]);
                if (_cell[1] > 0 && _id < 0) { _valid = false; break; }
                array_push(_column, {id: _id, amount: _cell[1]});
                if (_id >= 0 && _cell[1] > 0) {
                    var _found = false;
                    for (var _g = 0; _g < array_length(_groups); _g++) {
                        if (_groups[_g].ids[0] == _id) { _groups[_g].amount += _cell[1]; _found = true; break; }
                    }
                    if (!_found) array_push(_groups, {ids: [_id], amount: _cell[1]});
                }
            }
            array_push(_grid, _column);
        }
        if (!_valid) { _s.cubeSkipped += 1; continue; }
        var _out = _r[3];
        var _id = JEI_NativeItemIndex(_out[0]);
        var _ritual = _id < 0 && !is_undefined(_out[2]);
        var _cubeId = _out[3];
        if (!JEI_Number(_cubeId)) { _s.cubeSkipped += 1; continue; }
        if (_ritual) {
            _id = JEI_VirtualBase() + _cubeId;
            if (is_undefined(JEI_RitualRow(_id))) { _s.cubeSkipped += 1; continue; }
            array_push(_s.items, _id);
        }
        if (_id < 0) { _s.cubeSkipped += 1; continue; }
        JEI_AddRecipe(_s, {id: _cubeId, item: _id, station: undefined, amount: _ritual ? 0 : _out[1],
            groups: _groups, cooking: false, provider: "cube", grid: _grid, ritual: _ritual});
        _s.cubeCount += 1;
    }
    if (_s.cubeSkipped > 0) show_debug_message("JustEnoughItems: skipped " + string(_s.cubeSkipped) + " incompatible cube rows");
}
