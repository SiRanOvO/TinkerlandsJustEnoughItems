// Just Enough Items for Tinkerlands @VERSION@.

function JEI_PinyinCharacter(_char, _data = JEI_PinyinData()) {
    return JEI_PinyinReading(ord(_char) - 13312, _data);
}

function JEI_Init(_s) {
    _s.ready = true;
    _s.open = false;
    _s.inventoryWasOpen = false;
    _s.detailOpen = false;
    _s.recipeCopyNotice = undefined;
    _s.ingredientHold = undefined;
    _s.ingredientPicker = undefined;
    _s.ingredientPickerAwaitRelease = false;
    _s.ingredientPaint = undefined;
    _s.storageRecipeOrder = undefined;
    _s.viewMode = "recipes";
    _s.category = "";
    _s.categoryRecipes = undefined;
    _s.paintLayout = undefined;
    _s.page = 0;
    _s.detailPage = 0;
    _s.pauseOwned = false;
    _s.searchFocused = false;
    _s.textInput = undefined;
    _s.cookingEditor = undefined;
    _s.searchHistory = [];
    _s.searchHistoryAt = -1;
    _s.searchCursor = 0;
    _s.searchTail = "";
    _s.searchAllSelected = false;
    _s.cookingFillNotice = "";
    _s.cookingFillPreview = undefined;
    _s.searchViewStart = 0;
    _s.searchCaretAt = 0;
    _s.searchRepeatKey = -1;
    _s.searchRepeatAt = 0;
    _s.searchRenderCache = undefined;
    _s.pinyinEnabled = true;
    _s.filterDeveloper = false;
    _s.catalogJob = undefined;
    _s.catalogReady = false;
    _s.acquisitionsReady = false;
    JEI_SearchIndexStart(_s);
    _s.tooltipCache = undefined;
    _s.storageMaterialPreview = undefined;
    _s.settings = JEI_Settings();
    _s.configTab = 0;
    _s.configScroll = [0, 0];
    _s.configScrollDrag = undefined;
    _s.sourceExpanded = {};
    _s.sourceOffset = 0;
    _s.detailTagLayout = undefined;
    _s.detailDescriptionLayout = undefined;
    _s.detailStationLabel = undefined;
    _s.catalogExclusionLayout = undefined;
    _s.sourceEntries = undefined;
    _s.binding = "";
    _s.bindingNotice = "";
    _s.byUses = {};
    _s.allRecipes = [];
    _s.searchDocs = {};
    _s.configOpen = false;
    _s.configGeometry = undefined;
    _s.cheat = false;
    _s.developer = _s.settings.developer;
    _s.development = {};
    _s.policyColumns = undefined;
    _s.hiddenCount = 0;
    _s.dragTarget = "";
    _s.positioned = false;
    _s.lookupOrigin = undefined;
    _s.x = 0;
    _s.y = 0;
    _s.offsetX = 0;
    _s.offsetY = 0;
    _s.pointerX = -1;
    _s.pointerY = -1;
    _s.search = "";
    _s.filterQuery = undefined;
    _s.language = -1;
    _s.itemCount = -1;
    _s.recipeCount = -1;
    _s.cookCount = -1;
    _s.items = [];
    _s.filtered = [];
    _s.externalSearchView = undefined;
    _s.externalSearchRevision = 0;
    _s.externalFiltered = [];
    _s.editCatalog = false;
    _s.catalogDrawRevision = 0;
    _s.catalogSurface = undefined;
    _s.backdrop = noone;
    _s.nativeSlotObserver = noone;
    _s.nativeSlotShortcut = undefined;
    _s.pendingCatalogShortcut = undefined;
    _s.byItem = {};
    _s.acquisitions = {};
    _s.scroll = 0;
    _s.recipeScroll = 0;
    _s.selected = -1;
    _s.variant = 0;
    _s.rows = [];
    _s.hover = -1;
    _s.hoverToggle = false;
    _s.shielded = false;
    _s.savedInput = [];
    _s.guardContainer = undefined;
    _s.captureLeft = false;
    _s.captureRight = false;
    _s.storageClick = false;
    _s.frameCapture = false;
    _s.cubeGrid = [];
    _s.recipeVisible = 9;
    _s.providerRevision = -1;
    _s.cubeFingerprint = -1;
    _s.skin = {panel: asset_get_index("sprGUI9SliceInventorySlot"), row: asset_get_index("sprGUI9SliceButton02"),
        selected: asset_get_index("sprGUI9SliceWood01"), hover: asset_get_index("sprGUI9SliceButton02"),
        wrench: asset_get_index("sprGUIIngameIconCrafting")};
}

function JEI_State() {
    var _s = ModInstance.Find("jei");
    if (!ModInstance.Exists(_s)) _s = ModInstance.Create("jei", undefined, undefined, undefined, undefined, "");
    if (!variable_instance_exists(_s, "ready")) JEI_Init(_s);
    return _s;
}

function JEI_ItemRow(_id) {
    if (!JEI_Number(_id) || _id < 0) return undefined;
    var _db = variable_global_get("__DB_ITEM");
    if (_id >= array_length(_db)) {
        if (_id >= JEI_BlueprintBase()) return JEI_BlueprintRow(_id);
        if (_id >= JEI_VirtualBase()) return JEI_RitualRow(_id);
        return undefined;
    }
    var _row = _db[_id];
    if (!is_array(_row) || array_length(_row) <= 7) return undefined;
    return _row;
}

function JEI_Name(_id) {
    var _row = JEI_ItemRow(_id);
    if (is_undefined(_row)) return "#" + string(_id);
    return JEI_LocalizedItemName(_row);
}

function JEI_Alternatives(_entry) {
    var _out = [];
    if (!is_array(_entry) || array_length(_entry) < 2) return _out;
    // Current native recipes can use db_item_pool (e.g. any wood).
    var _pool = false;
    if (array_length(_entry) > 2) _pool = _entry[2] == asset_get_index("db_item_pool");
    if (!_pool) {
        var _itemId = is_string(_entry[0]) ? JEI_NativeItemIndex(_entry[0]) : _entry[0];
        if (!is_undefined(JEI_ItemRow(_itemId))) array_push(_out, _itemId);
        return _out;
    }
    var _db = variable_global_get("__DB_ITEM_POOL");
    var _id = _entry[0];
    if (_id < 0 || _id >= array_length(_db)) return _out;
    var _row = _db[_id];
    if (!is_array(_row) || array_length(_row) < 3 || !is_array(_row[2])) return _out;
    var _items = _row[2];
    for (var _i = 0; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        if (!is_array(_item) || array_length(_item) == 0) continue;
        var _itemId = is_string(_item[0]) ? JEI_NativeItemIndex(_item[0]) : _item[0];
        if (!is_undefined(JEI_ItemRow(_itemId))) array_push(_out, _itemId);
    }
    return _out;
}

function JEI_AddRecipe(_s, _recipe) {
    if (!variable_struct_exists(_recipe, "provider")) _recipe.provider = _recipe.cooking ? "cooking" : "craft";
    if (!variable_struct_exists(_recipe, "grid")) _recipe.grid = [];
    if (!variable_struct_exists(_recipe, "ritual")) _recipe.ritual = false;
    array_push(_s.allRecipes, _recipe);
    return JEI_IndexRecipe(_s, _recipe);
}

function JEI_IndexRecipe(_s, _recipe) {
    var _key = string(_recipe.item);
    var _list = [];
    if (variable_struct_exists(_s.byItem, _key)) _list = variable_struct_get(_s.byItem, _key);
    array_push(_list, _recipe);
    variable_struct_set(_s.byItem, _key, _list);
    var _seen = {};
    var _station = JEI_StationItem(_recipe);
    if (_station >= 0) JEI_AddRecipeUse(_s, _recipe, _station, _seen);
    for (var _g = 0; _g < array_length(_recipe.groups); _g++) {
        var _ids = _recipe.groups[_g].ids;
        for (var _j = 0; _j < array_length(_ids); _j++) JEI_AddRecipeUse(_s, _recipe, _ids[_j], _seen);
    }
    if (!variable_struct_exists(_recipe, "nativeRecipeIndex")) return -1;
    var _blueprint = JEI_BlueprintBase() + _recipe.nativeRecipeIndex;
    if (!is_array(JEI_BlueprintRow(_blueprint)) || JEI_BlueprintIndex(_recipe.id) != _blueprint) return -1;
    variable_struct_set(_s.byUses, string(_blueprint), [_recipe]);
    return _blueprint;
}

function JEI_AddRecipeUse(_s, _recipe, _item, _seen) {
    var _key = string(_item);
    if (variable_struct_exists(_seen, _key)) return;
    variable_struct_set(_seen, _key, true);
    var _uses = variable_struct_exists(_s.byUses, _key) ? variable_struct_get(_s.byUses, _key) : [];
    array_push(_uses, _recipe);
    variable_struct_set(_s.byUses, _key, _uses);
}

function JEI_EnsureCatalog(_s) {
    var _api = JEI_API();
    var _items = variable_global_get("__DB_ITEM");
    var _recipes = variable_global_get("__DB_RECIPE");
    if (!is_array(_items) || !is_array(_recipes)) return;
    var _cooks = variable_global_exists("__DB_COOK") ? variable_global_get("__DB_COOK") : undefined;
    var _cookCount = is_array(_cooks) ? array_length(_cooks) : 0;
    if (_s.language != variable_global_get("__LANG_ENUM") || _s.providerRevision != _api.revision ||
        _s.cubeFingerprint != JEI_CubeFingerprint() || _s.itemCount != array_length(_items) ||
        _s.recipeCount != array_length(_recipes) || _s.cookCount != _cookCount) JEI_Rebuild(_s);
}

function JEI_Rebuild(_s) {
    // Explicit refresh keeps the caller's state for provider callbacks and
    // finishes the same catalog steps before returning, bypassing disk I/O.
    JEI_CancelCatalog(_s);
    var _empty = JEI_NewCatalogWork();
    JEI_CatalogCopy(_empty, _s);
    _s.keyCache = _empty.keyCache;
    var _job = JEI_NewCatalogJob(_s, false);
    while (!_job.coreReady) JEI_CatalogStep(_job);
    JEI_ActivateCatalog(_s);
    JEI_Filter(_s);
}

function JEI_Recipes(_s, _id) {
    var _key = string(_id);
    if (variable_struct_exists(_s.byItem, _key)) return variable_struct_get(_s.byItem, _key);
    return [];
}

function JEI_RecipeRows(_s) {
    _s.paintLayout = undefined;
    _s.sourceEntries = undefined;
    _s.rows = [];
    _s.cubeGrid = [];
    _s.recipeVisible = 9;
    var _recipes = JEI_ViewRecipes(_s);
    if (array_length(_recipes) == 0) {
        var _sources = _s.viewMode == "recipes" ? JEI_Acquisitions(_s, _s.selected) : [];
        for (var _i = 0; _i < array_length(_sources); _i++) array_push(_s.rows, {id: -1, source: _sources[_i]});
        return;
    }
    _s.variant = clamp(_s.variant, 0, array_length(_recipes) - 1);
    var _recipe = _recipes[_s.variant];
    if (_recipe.provider == "cube") { _s.cubeGrid = _recipe.grid; _s.recipeVisible = 5; }
    for (var _g = 0; _g < array_length(_recipe.groups); _g++) {
        var _group = _recipe.groups[_g];
        if (array_length(_group.ids) > 1) array_push(_s.rows, {id: -1, amount: _group.amount, choice: true});
        for (var _i = 0; _i < array_length(_group.ids); _i++) {
            array_push(_s.rows, {id: _group.ids[_i], amount: _group.amount, choice: array_length(_group.ids) > 1});
        }
    }
}

function JEI_Select(_s, _id, _mode = "recipes", _category = "", _stationItem = -1) {
    _s.recipeCopyNotice = undefined;
    _s.cookingFillNotice = "";
    _s.cookingFillPreview = undefined;
    _s.ingredientPicker = undefined;
    var _sameItem = _s.detailOpen && _s.selected == _id;
    if (_sameItem && _s.viewMode == _mode && _mode != "category") return;
    _s.selected = _id;
    _s.ingredientHold = undefined;
    _s.ingredientPaint = undefined;
    _s.tooltipCache = undefined;
    _s.detailOpen = true;
    _s.viewMode = _mode;
    _s.storageRecipeOrder = undefined;
    _s.category = _category;
    _s.categoryRecipes = _mode == "category" ? JEI_CategoryRecipes(_s, _category, _stationItem) : undefined;
    _s.sourceExpanded = {};
    _s.sourceOffset = 0;
    _s.detailPage = 0;
    _s.variant = 0;
    _s.recipeScroll = 0;
    JEI_RecipeRows(_s);
}

function JEI_InputKeys() {
    return ["__MOUSE_WINDOW_X__", "__MOUSE_WINDOW_Y__", "__MOUSE_X__", "__MOUSE_Y__",
        "__K_MENU_LEFT_CLICK", "__K_MENU_LEFT_CLICK_PRESSED", "__K_MENU_LEFT_CLICK_RELEASED",
        "__K_MENU_RIGHT_CLICK", "__K_MENU_RIGHT_CLICK_PRESSED", "__K_MENU_RIGHT_CLICK_RELEASED"];
}

function JEI_BlockNative(_s) {
    if (_s.shielded) return;
    var _keys = JEI_InputKeys();
    _s.savedInput = [];
    for (var _i = 0; _i < array_length(_keys); _i++) {
        var _key = _keys[_i];
        var _exists = variable_global_exists(_key);
        var _value = undefined;
        if (_exists) _value = variable_global_get(_key);
        array_push(_s.savedInput, {exists: _exists, value: _value});
        if (_exists) variable_global_set(_key, _i < 4 ? -100000 : false);
    }
    _s.shielded = true;
}

function JEI_RestoreNative(_s) {
    if (!_s.shielded) return;
    var _keys = JEI_InputKeys();
    for (var _i = 0; _i < array_length(_keys); _i++) {
        var _saved = _s.savedInput[_i];
        if (_saved.exists) variable_global_set(_keys[_i], _saved.value);
    }
    _s.shielded = false;
}

function JEI_ReleaseFrame(_s) {
    if (!_s.shielded) return;
    // Input may already have refreshed in Begin Step. Keep fresh pointer/button
    // values, and never replay last frame's captured clicks into the next frame.
    var _keys = JEI_InputKeys();
    for (var _i = 0; _i < 4; _i++) {
        var _saved = _s.savedInput[_i];
        if (_saved.exists && variable_global_get(_keys[_i]) == -100000) variable_global_set(_keys[_i], _saved.value);
    }
    _s.shielded = false;
}

function JEI_StationName(_recipe) {
    if (_recipe.provider == "cube") {
        var _item = JEI_StationItem(_recipe);
        return _item >= 0 ? JEI_Name(_item) : JEI_Text("cube");
    }
    if (_recipe.cooking) {
        var _item = JEI_StationItem(_recipe);
        return _item >= 0 ? JEI_Name(_item) : JEI_Text("cooking");
    }
    if (is_undefined(_recipe.station) || _recipe.station <= 0) return JEI_Text("hand");
    var _db = variable_global_get("__DB_INTERACTABLE");
    if (_recipe.station < array_length(_db)) {
        var _row = _db[_recipe.station];
        if (is_array(_row) && array_length(_row) > 9 && is_real(_row[9])) return JEI_Name(_row[9]);
    }
    return "#" + string(_recipe.station);
}

function JEI_Box(_s, _r, _selected, _z, _interactive = true) {
    var _hover = _interactive && JEI_Hit(_r, _s.pointerX, _s.pointerY);
    JEI_Fill(_r, _selected ? make_color_rgb(91, 69, 48) : (_hover ? make_color_rgb(66, 56, 57) : JEI_SurfaceColor()), !_interactive ? 0 : (_selected || _hover ? 0.96 : 0.18));
    draw_set_color(_selected ? make_color_rgb(222, 189, 137) : make_color_rgb(117, 98, 87));
    draw_rectangle(_r[0], _r[1], _r[2], _r[3], true);
    draw_set_color(c_white);
}

function JEI_Fit(_text, _chars) {
    if (string_length(_text) <= _chars) return _text;
    return string_copy(_text, 1, max(1, _chars - 2)) + "..";
}

function JEI_Icon(_id, _x, _y, _size, _blueprint = false) {
    var _row = JEI_ItemRow(_id);
    if (!is_undefined(_row)) JEI_SpriteIcon(_row[5], _x, _y, _size, _blueprint);
}

function JEI_SpriteIcon(_sprite, _x, _y, _size, _blueprint = false) {
    if (is_undefined(_sprite) || !sprite_exists(_sprite)) return;
    var _w = sprite_get_width(_sprite);
    var _h = sprite_get_height(_sprite);
    var _scale = _size / max(_w, _h);
    var _ox = sprite_get_xoffset(_sprite);
    var _oy = sprite_get_yoffset(_sprite);
    var _sx = _x + (_ox - _w / 2) * _scale;
    var _sy = _y + (_oy - _h / 2) * _scale;
    draw_sprite_ext(_sprite, 0, _sx, _sy, _scale, _scale, 0, c_white, 1);
    if (_blueprint) {
        var _badge = JEI_Runtime().drawBlueprintBadge;
        if (!is_undefined(_badge)) _badge(_sx, _sy, _scale, _scale, 0, c_white, 1, _scale);
    }
}


function JEI_BuildRecipeRow(_s, _row, _index) {
    if (!is_array(_row) || array_length(_row) < 6 || !is_array(_row[4])) return;
    // v0.4.1.0 retired the Mystic Map. Its locked legacy recipe remains in the DB.
    if (_row[1] == "map_mystic" && array_length(_row) > 8 && _row[8]) return;
    var _item = JEI_NativeItemIndex(_row[2]);
    if (_item <= 0) return;
    var _groups = [];
    var _raw = _row[4];
    for (var _g = 0; _g < array_length(_raw); _g++) {
        var _entry = _raw[_g];
        var _ids = JEI_Alternatives(_entry);
        if (array_length(_ids) > 0) array_push(_groups, {ids: _ids, amount: _entry[1]});
    }
    var _recipe = {id: _row[0], nativeRecipeIndex: _index, item: _item, station: _row[3],
        amount: max(1, _row[5]), groups: _groups, cooking: false};
    var _blueprint = JEI_AddRecipe(_s, _recipe);
    if (_blueprint >= 0) array_push(_s.items, _blueprint);
}

function JEI_BuildCookRow(_s, _row) {
    if (!is_array(_row) || array_length(_row) < 7 || !is_real(_row[6]) || !is_array(_row[3])) return;
    if (!variable_struct_exists(_s, "nativeCookingStation")) {
        var _item = JEI_NativeItemIndex("cooking_pot");
        var _station = JEI_AcquisitionField(JEI_AcquisitionDB("ITEM"), JEI_ItemRow(_item), "build_block");
        var _objects = JEI_AcquisitionDB("INTERACTABLE");
        var _pot = JEI_AcquisitionRecord(_objects, _station);
        // The item's placement reference is authoritative; the interactable's reverse item field is empty.
        _s.nativeCookingStation = JEI_AcquisitionField(_objects, _pot, "object") == asset_get_index("objInteractableCookingPot")
            ? {id:_station, item:_item} : {id:undefined, item:-1};
    }
    var _groups = [];
    var _raw = _row[3];
    for (var _g = 0; _g < array_length(_raw); _g++) {
        var _ids = _raw[_g];
        if (is_array(_ids) && array_length(_ids) > 0) array_push(_groups, {ids: _ids, amount: 1});
    }
    var _station = _s.nativeCookingStation;
    JEI_AddRecipe(_s, {id:_row[0], item:_row[6], station:_station.id, nativeCookingStationItem:_station.item,
        amount:1, groups:_groups, cooking:true});
}
