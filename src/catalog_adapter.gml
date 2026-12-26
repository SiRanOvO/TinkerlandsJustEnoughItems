// Catalog visibility is separate from cheat permission and uses stable item keys.
// The shipped game strips the optional implementation column from every item.
// Use explicit WIP/placeholder markers, resource integrity, and runtime sources.
function JEI_NativeCatalogDisposition(_key) {
    switch (_key) {
        case "tricolor_blue_wood": case "tricolor_red_wood": case "tricolor_yellow_wood":
            return "omit_from_catalog";
        case "kl_altar": case "npc_stylish": case "npc_skeleton": case "laboratory_forge": case "orku_orku_altar":
            return "native_station_only";
        case "prisma_sword": case "prisma_staff": case "prisma_bow":
            return "native_unreleased";
    }
    return "";
}

function JEI_AddCatalogItem(_state, _index, _row, _seen) {
    if (!is_array(_row) || array_length(_row) <= 7 || _row[0] == 1024 ||
        is_undefined(_row[5]) || !sprite_exists(_row[5])) return;
    var _native = _row[0];
    var _numeric = JEI_Number(_native);
    if (_numeric && JEI_NativeCatalogDisposition(_row[1]) == "omit_from_catalog") return;
    if (_numeric && _native != _index) {
        var _canonical = JEI_ItemRow(_native);
        if (is_array(_canonical) && _canonical[0] == _native &&
            !is_undefined(_canonical[5]) && sprite_exists(_canonical[5])) return;
    }
    var _identity = (_numeric ? "native:" : "mod:") + string(_native);
    if (variable_struct_exists(_seen, _identity)) return;
    variable_struct_set(_seen, _identity, true);
    array_push(_state.items, _index);
}

function JEI_SourceAdd(_s, _value) {
    var _id = JEI_NativeItemIndex(_value);
    if (_id >= 0) variable_struct_set(_s.sources, string(_id), true);
}

function JEI_SourceWalk(_s, _value, _depth, _itemScript) {
    if (!is_array(_value) || _depth > 9) return;
    var _n = array_length(_value);
    if (_n > 1 && _value[_n - 1] == _itemScript) {
        JEI_SourceAdd(_s, _value[0]);
        return;
    }
    for (var _i = 0; _i < _n; _i++) {
        if (is_array(_value[_i])) JEI_SourceWalk(_s, _value[_i], _depth + 1, _itemScript);
    }
}

function JEI_ConfirmedNativeWip(_key) {
    if (!variable_global_exists("__JEI_ConfirmedNativeWip")) {
        var _keys = ["wall_flesh", "wall_miasma_01", "wall_miasma_02", "miasma_wood", "chest_miasma", "miasma_door_01", "miasma_door_02",
            "floor_grass_miasma_01", "floor_grass_miasma_02", "floor_grass_miasma_03", "floor_wood_miasma", "floor_flesh_miasma", "floor_dirt_miasma", "map_miasma",
            "floor_pirate_01", "floor_pirate_02", "floor_pirate_03", "roof_pirate_01", "roof_pirate_02", "roof_pirate_03"];
        var _wip = {};
        for (var _i = 0; _i < array_length(_keys); _i++) variable_struct_set(_wip, _keys[_i], true);
        variable_global_set("__JEI_ConfirmedNativeWip", _wip);
    }
    return variable_struct_exists(variable_global_get("__JEI_ConfirmedNativeWip"), _key);
}

function JEI_ItemPolicyColumns() {
    var _schema = variable_global_get("__STR_E_ITEM_DATA");
    var _names = ["cs_onitemuse", "cs_onitemgenerate", "cs_onweapontrigger", "cs_onweaponcharged", "cs_onweaponhit", "cs_onweaponkill"];
    var _scripts = [];
    for (var _i = 0; _i < array_length(_names); _i++) {
        var _at = variable_struct_get(_schema, _names[_i]);
        if (!is_undefined(_at)) array_push(_scripts, _at);
    }
    return {implementation:variable_struct_get(_schema, "implementation"), scripts:_scripts,
        animations:[_schema.use_animation, _schema.use_animation_charged]};
}

function JEI_DefaultItemPolicy(_s, _id, _row) {
    if (JEI_IsRitual(_id)) return "";
    if (JEI_IsBlueprint(_id)) {
        var _recipe = JEI_BlueprintRecipe(_id);
        var _output = JEI_NativeItemIndex(_recipe[2]);
        var _reason = JEI_DefaultItemPolicy(_s, _output, JEI_ItemRow(_output));
        if (_reason != "") return _reason;
        // A native recipe row does not establish that a blueprint item is distributed.
        if (JEI_Number(_recipe[0]) && array_length(JEI_Acquisitions(_s, _id)) == 0) return "blueprint_no_native_source";
        return "";
    }
    var _key = string_lower(string(_row[1]));
    var _name = string_lower(string(_row[2]));
    var _disposition = JEI_Number(_row[0]) ? JEI_NativeCatalogDisposition(_key) : "";
    if (_disposition != "") return _disposition;
    if (_key == "map_mystic" && array_length(JEI_Recipes(_s, _id)) == 0 && array_length(JEI_Acquisitions(_s, _id)) == 0)
        return "native_retired";
    // Native blueprint items require additional per-instance recipe data.
    if (_key == "recipe_blueprint") return "requires_instance_data";
    if (string_pos("spare", _key) > 0 || string_pos("placeholder", _key) > 0 ||
        string_pos("unused", _key) > 0 || string_pos("unimplemented", _key) > 0 ||
        string_pos("test_", _key) == 1 || string_pos("debug_", _key) == 1 || string_pos("dev_", _key) == 1 || string_pos("nea_", _key) == 1) return "development_marker";
    if (JEI_Number(_row[0]) && (_name == "wip" || _name == "contract: wip" ||
        string_pos("wip ", _name) == 1 || string_copy(_name, max(1, string_length(_name) - 4), 5) == "(wip)")) return "native_wip_label";
    // These keys carry explicit WIP names in the shipped English language file;
    // stable keys keep the decision identical after translations are applied.
    if (JEI_ConfirmedNativeWip(_key)) return "native_wip";
    if (!JEI_Number(_row[6]) || _row[6] < 1 || _name == "" || _name == "undefined") return "incomplete_record";
    var _columns = _s.policyColumns ?? JEI_ItemPolicyColumns();
    if (!is_undefined(_columns.implementation)) {
        var _flag = _row[_columns.implementation];
        if (!is_undefined(_flag) && (_flag == false || _flag == "WIP" || _flag == "unimplemented")) return "implementation_flag";
    }
    for (var _f = 0; _f < array_length(_columns.scripts); _f++) {
        var _code = _row[_columns.scripts[_f]];
        if (is_string(_code) && _code != "undefined" && _code != "" &&
            !variable_struct_exists(_s.scriptKeys, _code) && asset_get_index(_code) == -1) return "missing_script";
    }
    for (var _f = 0; _f < array_length(_columns.animations); _f++) {
        var _animation = _row[_columns.animations[_f]];
        if (is_string(_animation) && _animation != "undefined" && _animation != "" && asset_get_index(_animation) == -1) return "missing_animation";
    }
    if (is_string(_row[0])) return ""; // Valid mod entries have their own acquisition code.
    // The complete Day / Night dictionary series has native use scripts.
    if (string_pos("dictionary_", _key) == 1) return "";
    if (!variable_struct_exists(_s.sources, string(_id))) return "no_runtime_source";
    return "";
}

function JEI_DevelopmentItem(_s, _id) { return variable_struct_exists(_s.development, string(_id)); }
function JEI_CanGive(_s, _id) {
    if (!_s.cheat || JEI_IsRitual(_id) || (!_s.developer && JEI_DevelopmentItem(_s, _id))) return false;
    var _row = JEI_ItemRow(_id);
    // Concrete blueprint rows carry a validated recipe binding. The base template never does.
    return is_array(_row) && _row[1] != "recipe_blueprint" && JEI_Number(_row[6]) && _row[6] >= 1;
}

function JEI_ToggleDeveloper(_s) {
    _s.developer = !_s.developer;
    if (!_s.developer && JEI_DevelopmentItem(_s, _s.selected)) {
        _s.detailOpen = false;
        _s.selected = -1;
        JEI_RecipeRows(_s);
    }
    _s.filterQuery = undefined;
    JEI_RequestSearch(_s);
}
