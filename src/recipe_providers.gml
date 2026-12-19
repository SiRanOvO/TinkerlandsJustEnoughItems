// Declarative recipe sets are safe to cache. Store ordered scalar arrays so the
// signature includes every consumed field and never depends on struct key order.
function JEI_StaticRowExists(_rows, _id) {
    return JEI_Number(_id) && floor(_id) == _id && _id > 0 && _id < array_length(_rows) && is_array(_rows[_id]);
}

function JEI_StaticAmount(_amount) {
    return JEI_Number(_amount) && _amount > 0 && floor(_amount) == _amount;
}

function JEI_RegisterStaticRecipes(_key, _recipes) {
    if (!is_string(_key) || _key == "" || !is_array(_recipes)) return false;
    var _items = variable_global_get("__DB_ITEM");
    var _stations = variable_global_get("__DB_INTERACTABLE");
    var _rows = [], _seen = {};
    for (var _n = 0; _n < array_length(_recipes); _n++) {
        var _entry = _recipes[_n];
        if (!is_struct(_entry)) return false;
        var _id = variable_struct_get(_entry, "id");
        var _item = variable_struct_get(_entry, "item");
        var _station = variable_struct_get(_entry, "station");
        var _amount = variable_struct_get(_entry, "amount");
        var _needs = variable_struct_get(_entry, "groups");
        if (!((is_string(_id) && _id != "") || JEI_StaticAmount(_id)) ||
            variable_struct_exists(_seen, string(_id)) || !JEI_StaticRowExists(_items, _item) ||
            !JEI_StaticRowExists(_stations, _station) || !JEI_StaticAmount(_amount) ||
            !is_array(_needs) || array_length(_needs) == 0) return false;
        variable_struct_set(_seen, string(_id), true);
        var _groups = [];
        for (var _g = 0; _g < array_length(_needs); _g++) {
            var _need = _needs[_g];
            if (!is_struct(_need)) return false;
            var _ids = variable_struct_get(_need, "ids");
            var _quantity = variable_struct_get(_need, "amount");
            if (!is_array(_ids) || array_length(_ids) == 0 || !JEI_StaticAmount(_quantity)) return false;
            var _choices = [];
            for (var _i = 0; _i < array_length(_ids); _i++) {
                if (!JEI_StaticRowExists(_items, _ids[_i])) return false;
                array_push(_choices, real(_ids[_i]));
            }
            array_push(_groups, [_choices, real(_quantity)]);
        }
        array_push(_rows, [is_string(_id) ? _id : real(_id), real(_item), real(_station), real(_amount), _groups]);
    }
    var _api = JEI_API();
    for (var _i = 0; _i < array_length(_api.staticRecipes); _i++) {
        if (_api.staticRecipes[_i][0] != _key) continue;
        if (array_length(_rows) == 0) array_delete(_api.staticRecipes, _i, 1);
        else {
            if (json_stringify(_api.staticRecipes[_i][1]) == json_stringify(_rows)) return true;
            _api.staticRecipes[_i] = [_key, _rows];
        }
        _api.revision += 1;
        return true;
    }
    if (array_length(_rows) > 0) {
        array_push(_api.staticRecipes, [_key, _rows]);
        _api.revision += 1;
    }
    return true;
}

function JEI_AddStaticRecipe(_work, _key, _row) {
    var _groups = [];
    for (var _i = 0; _i < array_length(_row[4]); _i++) {
        var _group = _row[4][_i];
        array_push(_groups, {ids: variable_clone(_group[0]), amount: _group[1]});
    }
    JEI_AddRecipe(_work, {provider: "static:" + _key, id: _row[0], item: _row[1],
        station: _row[2], amount: _row[3], groups: _groups, cooking: false});
}
