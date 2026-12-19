// Generated from SiRanLib/src/ui.gml. Native actions are selected by the caller.
function JEI_Locale() {
    var _language = variable_global_get("__ALL_LANGS__")[variable_global_get("__LANG_ENUM")];
    return (_language == "chinese_simplified" || _language == "chinese_traditional") ? 1 : 0;
}

// Half-open bounds keep adjacent slots from sharing the same click.
function JEI_Hit(_r, _x, _y) {
    return _x >= _r[0] && _x < _r[2] && _y >= _r[1] && _y < _r[3];
}

function JEI_ClearActions(_keys) {
    for (var _i = 0; _i < array_length(_keys); _i++) {
        if (variable_global_exists(_keys[_i])) variable_global_set(_keys[_i], false);
    }
}
